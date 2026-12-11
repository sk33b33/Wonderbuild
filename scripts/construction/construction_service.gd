class_name ConstructionService
extends Node
## Owns the placed parts: validates, adds, moves and removes them, and keeps
## the ConnectionGraph up to date. Knows nothing about input, UI or undo.

signal part_added(instance_id: String)
signal part_removed(instance_id: String)
signal part_moved(instance_id: String)
signal connections_changed
## A part was hidden, highlighted or started/stopped animating: how it is drawn
## changed (WB-034: PartBatcher draws settled parts together).
signal part_look_changed(instance_id: String)

const WORLD_LAYER: int = 1
const PARTS_LAYER: int = 2
## Physics mask for build rays and overlap checks: world + parts, not the player.
const BUILD_MASK: int = WORLD_LAYER | PARTS_LAYER
## The player's layer (3, bit value 4): parts may not be placed inside them (BUG-006).
const PLAYER_LAYER: int = 4
const INSTANCE_META: StringName = &"wb_instance_id"
const LINK_DISTANCE: float = 0.05

## Parts must be placed with their origin inside this box.
@export var build_area: AABB = AABB(Vector3(-20, -1, -20), Vector3(40, 31, 40))
## Performance budget for one build (see WB-020); validation refuses more.
@export var max_parts: int = 200

var graph: ConnectionGraph = ConnectionGraph.new()

var _catalog: PartCatalog
var _parts_root: Node3D
var _parts: Dictionary = {}  # instance_id -> PlacedPart
var _highlight_material: StandardMaterial3D


class PlacedPart:
	var instance_id: String
	## The id that was asked for; kept even when a placeholder stands in.
	var part_id: StringName
	var definition: PartDefinition
	var node: Node3D
	## Drawn on its own, not with the batch: selected (highlight), hidden while
	## being moved, or playing an effect.
	var highlighted: bool = false
	var hidden: bool = false
	var animating: bool = false


func setup(catalog: PartCatalog, parts_root: Node3D) -> void:
	_catalog = catalog
	_parts_root = parts_root
	_highlight_material = StandardMaterial3D.new()
	_highlight_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_material.albedo_color = Color(1.0, 0.95, 0.4, 0.35)


func get_catalog() -> PartCatalog:
	return _catalog


func part_count() -> int:
	return _parts.size()


func has_part(instance_id: String) -> bool:
	return _parts.has(instance_id)


func get_part_ids() -> PackedStringArray:
	return PackedStringArray(_parts.keys())


func get_definition(instance_id: String) -> PartDefinition:
	var part: PlacedPart = _parts.get(instance_id)
	return part.definition if part else null


func get_part_transform(instance_id: String) -> Transform3D:
	var part: PlacedPart = _parts.get(instance_id)
	return part.node.global_transform if part else Transform3D.IDENTITY


func get_part_node(instance_id: String) -> Node3D:
	var part: PlacedPart = _parts.get(instance_id)
	return part.node if part else null


## Instance id of the placed part that owns a collider, or "" if it isn't one.
func find_part_id(collider: Variant) -> String:
	if collider is Node and (collider as Node).has_meta(INSTANCE_META):
		var id: String = (collider as Node).get_meta(INSTANCE_META)
		return id if _parts.has(id) else ""
	return ""


func new_instance_id() -> String:
	var id: String = ""
	while id == "" or _parts.has(id):
		id = "p%08x%04x" % [randi(), randi() & 0xffff]
	return id


## Checks a placement against definition, part budget, build area and overlaps.
## ignore_id is a part to leave out of the overlap check (the one being moved).
func validate_placement(definition: PartDefinition, at: Transform3D, ignore_id: String = "", is_new: bool = true) -> PlacementResult:
	if definition == null or definition.is_placeholder or definition.scene == null:
		return PlacementResult.fail(PlacementResult.Reason.NO_DEFINITION, "That part isn't available.", at)
	if is_new and _parts.size() >= max_parts:
		return PlacementResult.fail(PlacementResult.Reason.PART_LIMIT,
			"This island is full (%d parts). Remove a part to add more." % max_parts, at)
	if not build_area.has_point(at.origin):
		return PlacementResult.fail(PlacementResult.Reason.OUT_OF_BOUNDS, "Build inside the island area.", at)
	var blocker: String = _find_overlap(definition, at, ignore_id)
	if blocker != "":
		return PlacementResult.fail(PlacementResult.Reason.OVERLAP, blocker, at)
	return PlacementResult.ok(at)


## Adds a part. Unknown part ids get a placeholder (and a warning) so data isn't lost.
func add_part(part_id: StringName, at: Transform3D, instance_id: String = "") -> String:
	if instance_id == "":
		instance_id = new_instance_id()
	if _parts.has(instance_id):
		push_warning("Part %s already exists; not added again." % instance_id)
		return ""
	var definition: PartDefinition = _catalog.get_or_placeholder(part_id)
	var node: Node3D = definition.scene.instantiate() as Node3D
	if node == null:
		push_error("Scene for part %s has no Node3D root." % part_id)
		return ""
	node.name = "Part_%s" % instance_id
	node.set_meta(INSTANCE_META, instance_id)
	_parts_root.add_child(node)
	node.global_transform = at
	var part := PlacedPart.new()
	part.instance_id = instance_id
	part.part_id = part_id
	part.definition = definition
	part.node = node
	_parts[instance_id] = part
	_refresh_links(instance_id)
	part_added.emit(instance_id)
	return instance_id


func remove_part(instance_id: String) -> bool:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return false
	_parts.erase(instance_id)
	if not graph.remove_links_of(instance_id).is_empty():
		connections_changed.emit()
	# Leave the physics space right away so the next validation is accurate.
	_parts_root.remove_child(part.node)
	part.node.queue_free()
	part_removed.emit(instance_id)
	return true


func move_part(instance_id: String, at: Transform3D) -> bool:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return false
	part.node.global_transform = at
	_refresh_links(instance_id)
	part_moved.emit(instance_id)
	return true


## Everything needed to put the part back exactly (undo, and later saving).
func capture_part_state(instance_id: String) -> Dictionary:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return {}
	return {"instance_id": instance_id, "part_id": part.part_id, "transform": part.node.global_transform}


func restore_part_state(state: Dictionary) -> String:
	if not (state.has("instance_id") and state.has("part_id") and state.get("transform") is Transform3D):
		push_warning("Ignoring malformed part state: %s" % state)
		return ""
	return add_part(StringName(state["part_id"]), state["transform"], String(state["instance_id"]))


func clear_parts() -> void:
	for id: String in get_part_ids():
		remove_part(id)


## Removes every part, then adds the given states (used by loading and its undo).
func replace_all(states: Array[Dictionary]) -> void:
	clear_parts()
	for state: Dictionary in states:
		restore_part_state(state)


## Connector positions and normals in world space, with their index and type.
func get_world_connectors(instance_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return result
	var at: Transform3D = part.node.global_transform
	for index: int in part.definition.connectors.size():
		var connector: PartConnector = part.definition.connectors[index]
		result.append({
			"index": index,
			"position": at * connector.position,
			"normal": (at.basis * connector.normal).normalized(),
			"connector_type": connector.connector_type,
		})
	return result


func set_part_hidden(instance_id: String, hidden: bool) -> void:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return
	part.node.visible = not hidden
	part.hidden = hidden
	part_look_changed.emit(instance_id)


func set_part_highlighted(instance_id: String, highlighted: bool) -> void:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null:
		return
	part.highlighted = highlighted
	for mesh: Node in part.node.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = _highlight_material if highlighted else null
	part_look_changed.emit(instance_id)


## Effects that move a part's meshes (the placement pop) ask for it to be drawn on its own meanwhile.
func set_part_animating(instance_id: String, animating: bool) -> void:
	var part: PlacedPart = _parts.get(instance_id)
	if part == null or part.animating == animating:
		return
	part.animating = animating
	part_look_changed.emit(instance_id)


## True when the part can be drawn together with others of its kind: nothing is
## highlighting, hiding or animating it right now.
func is_part_settled(instance_id: String) -> bool:
	var part: PlacedPart = _parts.get(instance_id)
	return part != null and not (part.highlighted or part.hidden or part.animating)


func _find_overlap(definition: PartDefinition, at: Transform3D, ignore_id: String) -> String:
	var shape: Shape3D = definition.get_query_shape()
	if shape == null or _parts_root == null or not _parts_root.is_inside_tree():
		return ""
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at * definition.get_shape_transform()
	query.collision_mask = BUILD_MASK | PLAYER_LAYER
	if _parts.has(ignore_id):
		var body := (_parts[ignore_id] as PlacedPart).node as CollisionObject3D
		if body:
			query.exclude = [body.get_rid()]
	var hits: Array[Dictionary] = _parts_root.get_world_3d().direct_space_state.intersect_shape(query, 1)
	if hits.is_empty():
		return ""
	var collider: Variant = hits[0].get("collider")
	if collider is CharacterBody3D:
		return "That's where you are standing. Step aside first."
	var other: String = find_part_id(collider)
	if other != "":
		return "Overlaps the %s." % get_definition(other).display_name.to_lower()
	return "Something is in the way."


func _refresh_links(instance_id: String) -> void:
	var changed: bool = not graph.remove_links_of(instance_id).is_empty()
	var part: PlacedPart = _parts[instance_id]
	var mine: Array[Dictionary] = get_world_connectors(instance_id)
	if not mine.is_empty():
		var reach: float = part.definition.size.length() * 0.5
		for other_id: String in _parts:
			if other_id == instance_id:
				continue
			var other: PlacedPart = _parts[other_id]
			if part.node.global_position.distance_to(other.node.global_position) > reach + other.definition.size.length() * 0.5 + LINK_DISTANCE:
				continue
			for a: Dictionary in mine:
				for b: Dictionary in get_world_connectors(other_id):
					if (a["position"] as Vector3).distance_to(b["position"]) <= LINK_DISTANCE \
							and (a["normal"] as Vector3).dot(b["normal"]) < SnapSolver.OPPOSITE_DOT \
							and ConnectorRules.are_compatible(a["connector_type"], b["connector_type"]):
						graph.add_link(instance_id, a["index"], other_id, b["index"], a["connector_type"])
						changed = true
	if changed:
		connections_changed.emit()
