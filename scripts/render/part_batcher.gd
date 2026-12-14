class_name PartBatcher
extends Node3D
## Draws the placed parts of one kind together (WB-034). Every part is its own
## physics body with its own meshes, which cost about two draw calls each (the
## picture and its shadow), so 200 parts took nearly the whole draw-call budget.
## This node switches off the meshes of settled parts and draws them with one
## MultiMeshInstance3D per mesh and material instead: the same pictures, a few
## draw calls in all.
##
## - Only the picture changes. Bodies, collision, snapping, undo and saves still
##   use the part nodes, which stay where they are.
## - A part is drawn on its own while it is highlighted, hidden (being moved) or
##   playing an effect (ConstructionService.is_part_settled).
## - While a test runs, parts that move are drawn by the test's own copies.
##   Parts of anchored groups never move, so they stay in the batches (WB-038);
##   the rest of the batches are emptied, and everything comes back when the
##   test ends.
## - Changes are collected and applied once per frame, before drawing, so
##   loading a save of 200 parts is one rebuild.

var _construction: ConstructionService
var _simulation: SimulationController
var _dirty: bool = false
var _flush_queued: bool = false
var _groups: Dictionary = {}  # group key -> MultiMeshInstance3D
var _batched_parts: Dictionary = {}  # instance id -> true
var _batched_meshes: int = 0
## What was sent to each group (the headless renderer can't be asked, so tests read this).
var _sent: Dictionary = {}  # group key -> Array of Transform3D


func setup(construction: ConstructionService, simulation: SimulationController) -> void:
	_construction = construction
	_simulation = simulation
	construction.part_added.connect(_mark_dirty.unbind(1))
	construction.part_removed.connect(_mark_dirty.unbind(1))
	construction.part_moved.connect(_mark_dirty.unbind(1))
	construction.part_look_changed.connect(_mark_dirty.unbind(1))
	simulation.test_started.connect(_mark_dirty)
	simulation.test_stopped.connect(_mark_dirty)


## How many MultiMesh groups are drawing (one draw call each, plus its shadow).
func group_count() -> int:
	var count: int = 0
	for group: MultiMeshInstance3D in _groups.values():
		if group.multimesh.instance_count > 0:
			count += 1
	return count


## How many part meshes are drawn through the groups.
func batched_mesh_count() -> int:
	return _batched_meshes


## True if some group draws a mesh with this world transform.
func is_drawn_at(world_transform: Transform3D) -> bool:
	var wanted: Transform3D = global_transform.affine_inverse() * world_transform
	for sent: Array in _sent.values():
		for transform: Transform3D in sent:
			if transform.is_equal_approx(wanted):
				return true
	return false


func is_part_batched(instance_id: String) -> bool:
	return _batched_parts.has(instance_id)


func _mark_dirty() -> void:
	_dirty = true
	if not _flush_queued:
		_flush_queued = true
		flush.call_deferred()


## Applies pending changes now. Normally runs by itself at the end of the frame.
func flush() -> void:
	_flush_queued = false
	if not _dirty:
		return
	_dirty = false
	var testing: bool = _simulation.is_testing()
	_batched_parts.clear()
	_batched_meshes = 0
	var buckets: Dictionary = {}  # key -> {"mesh", "material", "shadow", "transforms"}
	var to_world_of_self: Transform3D = global_transform.affine_inverse()
	for id: String in _construction.get_part_ids():
		var node: Node3D = _construction.get_part_node(id)
		var meshes: Array[MeshInstance3D] = []
		for found: Node in node.find_children("*", "MeshInstance3D", true, false):
			meshes.append(found as MeshInstance3D)
		var together: bool = _construction.is_part_settled(id) and not meshes.is_empty()
		if testing:
			together = together and _simulation.is_part_static(id)
		for mesh_instance: MeshInstance3D in meshes:
			together = together and _can_batch(mesh_instance)
		for mesh_instance: MeshInstance3D in meshes:
			mesh_instance.visible = not together
			if not together:
				continue
			var material: Material = _material_of(mesh_instance)
			var key: String = "%d|%d|%d" % [mesh_instance.mesh.get_instance_id(),
				material.get_instance_id() if material else 0, mesh_instance.cast_shadow]
			if not buckets.has(key):
				buckets[key] = {"mesh": mesh_instance.mesh, "material": material,
					"shadow": mesh_instance.cast_shadow, "transforms": []}
			(buckets[key]["transforms"] as Array).append(to_world_of_self * mesh_instance.global_transform)
			_batched_meshes += 1
		if together:
			_batched_parts[id] = true
	for key: String in buckets:
		_apply_bucket(key, buckets[key])
	for key: String in _groups.keys():
		if not buckets.has(key):
			var empty: MultiMeshInstance3D = _groups[key]
			empty.multimesh.instance_count = 0  # nothing left of this kind: draws nothing
			_sent.erase(key)


func _apply_bucket(key: String, bucket: Dictionary) -> void:
	var group: MultiMeshInstance3D = _groups.get(key)
	if group == null:
		group = MultiMeshInstance3D.new()
		group.name = "Batch%d" % _groups.size()
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = bucket["mesh"]
		group.multimesh = multimesh
		group.material_override = bucket["material"]
		group.cast_shadow = bucket["shadow"]
		add_child(group)
		_groups[key] = group
	var transforms: Array = bucket["transforms"]
	if group.multimesh.instance_count != transforms.size():
		group.multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		group.multimesh.set_instance_transform(i, transforms[i])
	_sent[key] = transforms


## One surface, drawn normally: anything else keeps its own MeshInstance3D.
static func _can_batch(mesh_instance: MeshInstance3D) -> bool:
	return mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() == 1 \
		and mesh_instance.material_override == null and mesh_instance.material_overlay == null


static func _material_of(mesh_instance: MeshInstance3D) -> Material:
	var material: Material = mesh_instance.get_surface_override_material(0)
	return material if material != null else mesh_instance.mesh.surface_get_material(0)
