extends RefCounted
## WB-029: the island's look (lighting, sea, rounded ground, beach).

const Helpers = preload("res://tests/test_helpers.gd")
const WORLD_SCENE: String = "res://scenes/world/world_test_island.tscn"

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func test_rounded_box_is_closed_the_right_size_and_faces_out() -> void:
	var size := Vector3(2, 0.5, 1)
	var mesh: ArrayMesh = RoundedBox.build(size, 0.1, 3)
	runner.check(mesh.get_aabb().size.is_equal_approx(size), "rounded box size %s" % mesh.get_aabb().size)
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var wrong: int = 0
	var area: float = 0.0
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = verts[indices[t]]
		var b: Vector3 = verts[indices[t + 1]]
		var c: Vector3 = verts[indices[t + 2]]
		# Godot's front faces are clockwise, so (c - a) × (b - a) points outwards.
		var face: Vector3 = (c - a).cross(b - a)
		area += face.length() * 0.5
		if face.length() > 1e-8 and face.dot(normals[indices[t]] + normals[indices[t + 1]] + normals[indices[t + 2]]) <= 0.0:
			wrong += 1
	runner.check(wrong == 0, "%d triangles face inwards" % wrong)
	# Exact area of a rounded box: flat faces + quarter cylinders on the edges + a sphere at the corners.
	var r: float = 0.1
	var i: Vector3 = size - Vector3.ONE * 2.0 * r
	var exact: float = 2.0 * (i.x * i.y + i.x * i.z + i.y * i.z) + PI * r * (i.x + i.y + i.z) * 2.0 + 4.0 * PI * r * r
	runner.check(absf(area - exact) / exact < 0.01, "surface area %.3f vs %.3f: holes or overlaps" % [area, exact])


func test_generated_meshes_match_the_collision_boxes() -> void:
	var world: Node3D = (load(WORLD_SCENE) as PackedScene).instantiate()
	for body_name: String in ["Ground", "WestBank", "EastBank", "WestRamp", "Beach"]:
		var shape: BoxShape3D = (world.get_node(body_name + "/Collision") as CollisionShape3D).shape
		var mesh_node: MeshInstance3D = world.get_node(body_name + "/Mesh")
		var top_of_mesh: float = mesh_node.position.y + mesh_node.mesh.get_aabb().end.y
		runner.check(is_equal_approx(top_of_mesh, shape.size.y * 0.5), "%s: the top you see is the top you stand on" % body_name)
		var mesh_size: Vector3 = mesh_node.mesh.get_aabb().size
		runner.check(is_equal_approx(mesh_size.x, shape.size.x) and is_equal_approx(mesh_size.z, shape.size.z),
			"%s: mesh %s vs collision %s" % [body_name, mesh_size, shape.size])
		runner.check(mesh_node.get_surface_override_material(0) != null, "%s has its material" % body_name)
	world.free()


func test_walking_off_the_edge_lands_on_the_beach() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false)
	await _frames(10)
	main.player.global_position = Vector3(21.0, 1.0, 0.0)
	await _frames(60)
	var y: float = main.player.global_position.y
	runner.check(y > -0.5 and y < 0.0, "the player should stand on the beach, not fall into the sea (y = %.2f)" % y)
	main.free()


func test_reduced_motion_stills_the_sea() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false)
	await _frames(5)
	var sea := (main.get_node("World/Water") as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	main.settings.set_value(&"reduced_motion", true)
	runner.check(is_zero_approx(sea.get_shader_parameter(&"wave_speed")), "reduced motion stops the waves")
	main.settings.set_value(&"reduced_motion", false)
	runner.check(is_equal_approx(sea.get_shader_parameter(&"wave_speed"), 1.0), "and they come back")
	main.free()


func test_compatibility_look_leaves_the_mobile_look_alone() -> void:
	var world: WorldLook = (load(WORLD_SCENE) as PackedScene).instantiate()
	var shared: Environment = world.environment.environment
	var mobile_tonemap: int = shared.tonemap_mode
	world._use_compatibility_look()
	runner.check(world.environment.environment != shared, "the compatibility look uses its own copy")
	runner.check(world.environment.environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "linear tonemap on Compatibility")
	runner.check(shared.tonemap_mode == mobile_tonemap, "the saved environment keeps the Mobile look")
	world.free()
