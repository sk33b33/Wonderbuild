extends RefCounted
## WB-032 and WB-033: island decorations stay cheap and out of the way, sway stops
## with Reduced motion, the goal flag is the new mesh, and building effects play,
## clean up after themselves and respect Reduced motion.

const Helpers = preload("res://tests/test_helpers.gd")
const DECOR_SCENE: String = "res://scenes/world/island_decor.tscn"
## Triangles for all decorations together (near + small + far).
const DECOR_TRIANGLES: int = 40000

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _seconds(time: float) -> void:
	await runner.create_timer(time).timeout


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(10)
	return main


static func _triangles(mesh: Mesh) -> int:
	var count: int = 0
	for surface: int in mesh.get_surface_count():
		var indices: PackedInt32Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
		count += indices.size() / 3
	return count


func test_decor_is_cheap_and_shares_one_material() -> void:
	var decor: Node3D = (load(DECOR_SCENE) as PackedScene).instantiate()
	var near: MeshInstance3D = decor.get_node(^"Near")
	var small: MeshInstance3D = decor.get_node(^"Small")
	var far: MeshInstance3D = decor.get_node(^"Far")
	var material: Material = load("res://resources/materials/toy_decor.tres")
	var total: int = 0
	for mesh_instance: MeshInstance3D in [near, small, far]:
		runner.check(mesh_instance.mesh.get_surface_count() == 1, "%s should be one surface (one draw call)" % mesh_instance.name)
		runner.check(mesh_instance.mesh.surface_get_material(0) == material, "%s should use the shared decor material" % mesh_instance.name)
		total += _triangles(mesh_instance.mesh)
	runner.check(total > 5000 and total <= DECOR_TRIANGLES, "decor has %d triangles (budget %d)" % [total, DECOR_TRIANGLES])
	runner.check(near.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "trees and rocks should cast shadows")
	runner.check(small.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "flowers and grass need no shadows")
	runner.check(far.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "far islands and clouds need no shadows")
	decor.free()


func test_decor_collision_stays_out_of_the_way() -> void:
	var decor: Node3D = (load(DECOR_SCENE) as PackedScene).instantiate()
	var bodies: StaticBody3D = decor.get_node(^"Bodies")
	runner.check(bodies.collision_layer == ConstructionService.WORLD_LAYER, "decor should be world, so parts can't overlap it")
	runner.check(bodies.get_child_count() >= 20, "trees, bushes and big rocks should be solid")
	# Areas the player builds on or a challenge uses (x_min, z_min, x_max, z_max).
	var keep_clear: Array[Rect2] = [Rect2(-15, -13, 30, 26), Rect2(8.5, -0.5, 7, 19), Rect2(0, 9.5, 20, 7)]
	for shape: CollisionShape3D in bodies.get_children():
		var at := Vector2(shape.position.x, shape.position.z)
		runner.check(at.length() > VisitorService.EDGE_DISTANCE + 0.5,
			"%s at %s is inside the circle visitors walk in from" % [shape.name, at])
		for area: Rect2 in keep_clear:
			runner.check(not area.has_point(at), "%s at %s is on building or challenge ground" % [shape.name, at])
	decor.free()


func test_world_has_decor_and_reduced_motion_stills_it() -> void:
	var main: Main = await _main()
	var world: WorldLook = main.get_node(^"World") as WorldLook
	runner.check(world.find_child("Decor", true, false) != null, "the island should have its decorations")
	runner.check(world.decor_material != null, "WorldLook needs the decor material")
	main.settings.set_value(&"reduced_motion", true)
	runner.check(world.decor_material.get_shader_parameter(&"sway") == 0.0, "reduced motion should stop trees and flag swaying")
	runner.check(main.build_effects.reduced_motion, "reduced motion should reach the build effects")
	main.settings.set_value(&"reduced_motion", false)
	runner.check(world.decor_material.get_shader_parameter(&"sway") == 1.0, "sway should come back")
	var flag: Node3D = main.evaluator.get_props().find_child("GoalFlag", true, false)
	var flag_mesh: MeshInstance3D = flag.get_node_or_null(^"Mesh") if flag else null
	runner.check(flag_mesh != null and flag_mesh.mesh == load("res://resources/meshes/goal_flag.res"),
		"the goal flag should use the chequered flag mesh")
	main.free()


func test_placing_pops_and_puffs_then_cleans_up() -> void:
	var main: Main = await _main()
	var id: String = main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(4, 0.5, 4)))
	var node: Node3D = main.construction.get_part_node(id)
	var mesh: MeshInstance3D = BuildEffects._visual_meshes(node)[0]
	var rest: Transform3D = mesh.transform
	var body_basis: Basis = node.global_basis
	main.build_controller.acted.emit(&"snapped", id)
	await _frames(2)
	runner.check(not mesh.transform.is_equal_approx(rest), "a placed part should pop")
	runner.check(node.global_basis.is_equal_approx(body_basis), "the physics body must never be scaled")
	runner.check(main.build_effects.active_count() == 1, "a puff should play")
	# Place again mid-pop: it must still settle exactly where it rests.
	main.build_controller.acted.emit(&"moved", id)
	await _seconds(BuildEffects.POP_TIME + 0.15)
	runner.check(mesh.transform.is_equal_approx(rest), "the part should settle back to its normal size")
	await _seconds(0.6)
	runner.check(main.build_effects.active_count() == 0, "puffs should hide when done (nothing drawn while idle)")
	main.free()


func test_delete_and_success_effects() -> void:
	var main: Main = await _main()
	main.build_controller.last_deleted_position = Vector3(2, 0, 3)
	main.build_controller.acted.emit(&"deleted", "")
	await _frames(1)
	runner.check(main.build_effects.active_count() == 1, "deleting should leave a small puff")
	await _seconds(0.8)
	main.evaluator.finished.emit(ChallengeEvaluator.Result.FELL, "", "")
	await _frames(1)
	runner.check(main.build_effects.active_count() == 0, "a failed test gets no confetti")
	main.evaluator.finished.emit(ChallengeEvaluator.Result.SUCCESS, "", "")
	await _frames(1)
	var confetti: CPUParticles3D = main.build_effects.get_node(^"Confetti")
	var flag: Node3D = main.evaluator.get_props().find_child("GoalFlag", true, false)
	runner.check(confetti.visible and confetti.global_position.distance_to(flag.global_position) < 4.0,
		"success should throw confetti over the flag")
	main.free()


func test_reduced_motion_skips_effects() -> void:
	var main: Main = await _main()
	main.settings.set_value(&"reduced_motion", true)
	var id: String = main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(4, 0.5, 4)))
	var mesh: MeshInstance3D = BuildEffects._visual_meshes(main.construction.get_part_node(id))[0]
	var rest: Transform3D = mesh.transform
	main.build_controller.acted.emit(&"placed", id)
	main.evaluator.finished.emit(ChallengeEvaluator.Result.SUCCESS, "", "")
	await _frames(2)
	runner.check(mesh.transform.is_equal_approx(rest), "no pop with reduced motion")
	runner.check(main.build_effects.active_count() == 0, "no puffs or confetti with reduced motion")
	main.settings.set_value(&"reduced_motion", false)
	main.free()
