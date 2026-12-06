class_name SnapSolver
extends RefCounted
## Works out where a part goes from what the player is aiming at:
## connector snap onto a placed part, otherwise surface snap with optional grid.

## Target connectors further than this from the aim point are ignored.
const CONNECTOR_SNAP_RADIUS: float = 0.75
## Once snapped to a connector, stay on it until the aim is this much further
## away, so the preview doesn't flip between snapped and loose (or between two
## connectors) when the aim sits near the edge of the snap range.
const CONNECTOR_KEEP_RADIUS: float = 1.0
const OPPOSITE_DOT: float = -0.9

var grid_enabled: bool = true
var grid_cell: float = 0.5
## World position of the connector the last preview snapped to (INF = none).
var _held_target: Vector3 = Vector3.INF


## hit is a PhysicsDirectSpaceState3D.intersect_ray result (empty = nothing hit).
func solve(definition: PartDefinition, yaw: float, hit: Dictionary, construction: ConstructionService) -> PlacementResult:
	if hit.is_empty():
		_held_target = Vector3.INF
		return PlacementResult.fail(PlacementResult.Reason.NO_SURFACE, "Aim at the ground or a part.")
	var basis := Basis(Vector3.UP, yaw)
	var hit_position: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	if construction != null:
		var target_id: String = construction.find_part_id(hit.get("collider"))
		if target_id == "":
			_held_target = Vector3.INF
		else:
			var snapped: PlacementResult = _connector_snap(definition, basis, hit_position, hit_normal, target_id, construction)
			if snapped != null:
				return snapped
	return surface_snap(definition, basis, hit_position, hit_normal)


## Rests the part on the surface, then snaps the in-plane axes to the grid.
func surface_snap(definition: PartDefinition, basis: Basis, point: Vector3, normal: Vector3) -> PlacementResult:
	var position: Vector3 = point + normal * half_extent_along(definition.size, basis, normal)
	if grid_enabled and grid_cell > 0.0:
		for axis: int in 3:
			if absf(normal[axis]) < 0.7:
				var axis_dir := Vector3.ZERO
				axis_dir[axis] = 1.0
				var extent: float = half_extent_along(definition.size, basis, axis_dir)
				position[axis] = snappedf(position[axis] - extent, grid_cell) + extent
	return PlacementResult.ok(Transform3D(basis, position))


## Half the size of the rotated box measured along a world direction.
static func half_extent_along(size: Vector3, basis: Basis, direction: Vector3) -> float:
	var n: Vector3 = direction.normalized()
	return 0.5 * (absf(n.dot(basis.x)) * size.x + absf(n.dot(basis.y)) * size.y + absf(n.dot(basis.z)) * size.z)


func _connector_snap(definition: PartDefinition, basis: Basis, hit_position: Vector3, hit_normal: Vector3,
		target_id: String, construction: ConstructionService) -> PlacementResult:
	var target: Dictionary = {}
	var best_distance: float = CONNECTOR_SNAP_RADIUS
	for connector: Dictionary in construction.get_world_connectors(target_id):
		var normal: Vector3 = connector["normal"]
		var distance: float = (connector["position"] as Vector3).distance_to(hit_position)
		if normal.dot(hit_normal) <= 0.5:
			continue
		# The connector held last time wins while the aim stays within the keep radius.
		if (connector["position"] as Vector3).is_equal_approx(_held_target) and distance < CONNECTOR_KEEP_RADIUS:
			target = connector
			break
		if distance < best_distance:
			best_distance = distance
			target = connector
	if target.is_empty():
		_held_target = Vector3.INF
		return null
	_held_target = target["position"]

	var target_position: Vector3 = target["position"]
	var target_normal: Vector3 = target["normal"]
	var target_type: StringName = target["connector_type"]
	var best: Transform3D
	var best_score: float = INF
	var mismatch: PartConnector = null
	var mismatch_transform: Transform3D
	for connector: PartConnector in definition.connectors:
		if (basis * connector.normal).normalized().dot(target_normal) > OPPOSITE_DOT:
			continue
		var candidate := Transform3D(basis, target_position - basis * connector.position)
		if not ConnectorRules.are_compatible(connector.connector_type, target_type):
			if mismatch == null:
				mismatch = connector
				mismatch_transform = candidate
			continue
		var score: float = candidate.origin.distance_to(hit_position + target_normal)
		if score < best_score:
			best_score = score
			best = candidate
	if best_score < INF:
		return PlacementResult.ok(best, true)
	if mismatch != null:
		return PlacementResult.fail(PlacementResult.Reason.INCOMPATIBLE_CONNECTOR,
			ConnectorRules.explain_mismatch(mismatch.connector_type, target_type), mismatch_transform)
	return null
