extends RefCounted
## WB-030: toy parts, test cart and builder character.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


## Number of triangles that face inwards (Godot front faces are clockwise).
static func inward_triangles(mesh: Mesh) -> int:
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var wrong: int = 0
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = verts[indices[t]]
		var face: Vector3 = (verts[indices[t + 2]] - a).cross(verts[indices[t + 1]] - a)
		var n: Vector3 = normals[indices[t]] + normals[indices[t + 1]] + normals[indices[t + 2]]
		if face.length() > 1e-8 and face.dot(n) <= 0.0:
			wrong += 1
	return wrong


func test_rounded_ramp_matches_the_prism_and_faces_out() -> void:
	var mesh: ArrayMesh = RoundedBox.build_wedge(Vector3(2, 1, 2), 0.07, 3)
	runner.check(mesh.get_aabb().size.is_equal_approx(Vector3(2, 1, 2)), "wedge size %s" % mesh.get_aabb().size)
	runner.check(inward_triangles(mesh) == 0, "%d wedge triangles face inwards" % inward_triangles(mesh))
	# The tall side is at -X like PrismMesh(left_to_right = 0): the highest point is there.
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := Vector3(0, -INF, 0)
	for v: Vector3 in verts:
		if v.y > top.y:
			top = v
	runner.check(top.x < -0.8, "the slope rises towards -X (top at %s)" % top)


func test_every_part_looks_the_size_it_is() -> void:
	var catalog: PartCatalog = load("res://resources/parts/starter_catalog.tres")
	for definition: PartDefinition in catalog.definitions:
		var part: Node3D = definition.scene.instantiate()
		var mesh_node: MeshInstance3D = part.get_node("Mesh")
		var size: Vector3 = (mesh_node.transform * mesh_node.mesh.get_aabb()).size
		runner.check(size.is_equal_approx(definition.size) or (size - definition.size).abs().length() < 0.02,
			"%s looks %s but is %s" % [definition.part_id, size, definition.size])
		runner.check(mesh_node.get_surface_override_material(0) is ShaderMaterial, "%s uses the toy material" % definition.part_id)
		if mesh_node.mesh is ArrayMesh:
			runner.check(inward_triangles(mesh_node.mesh) == 0, "%s has inward faces" % definition.part_id)
		part.free()


func test_preview_still_shows_over_toy_parts() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false)
	await _frames(5)
	main.build_controller.perform(&"build_toggle")
	await _frames(3)
	var ghost: Node3D = main.get_node("PlacementGhost")
	var meshes: Array[Node] = ghost.find_children("*", "MeshInstance3D", true, false)
	runner.check(not meshes.is_empty(), "the preview has meshes")
	for node: Node in meshes:
		runner.check((node as MeshInstance3D).material_override != null, "the preview's see-through colour replaces the toy material")
	main.free()


func test_builder_walks_and_stands_still() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false)
	await _frames(10)
	var leg: Node3D = main.player.get_node("Model/LegLeft")
	var height: float = 0.0
	for node: Node in main.player.get_node("Model").find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		height = maxf(height, (main.player.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()).end.y)
	runner.check(height > 1.4 and height < 1.75, "the builder is about as tall as the collision capsule (%.2f m)" % height)
	runner.check(is_zero_approx(leg.rotation.x), "standing still: legs straight")
	Input.action_press(&"move_forward")
	var biggest: float = 0.0
	for i: int in 30:
		await runner.physics_frame
		biggest = maxf(biggest, absf(leg.rotation.x))
	Input.action_release(&"move_forward")
	runner.check(biggest > 0.2, "walking swings the legs (%.2f rad)" % biggest)
	main.settings.set_value(&"reduced_motion", true)
	Input.action_press(&"move_forward")
	biggest = 0.0
	for i: int in 30:
		await runner.physics_frame
		biggest = maxf(biggest, absf(leg.rotation.x))
	Input.action_release(&"move_forward")
	runner.check(biggest < 0.01, "reduced motion: no swinging (%.2f rad)" % biggest)
	main.settings.set_value(&"reduced_motion", false)
	main.free()
