extends RefCounted
## WB-035: drifting clouds, circling seagulls and dust behind the test cart.
## All of it stills with Reduced motion and costs no per-frame script.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(10)
	return main


func test_clouds_and_gulls_are_small_separate_nodes() -> void:
	var decor: Node3D = (load("res://scenes/world/island_decor.tscn") as PackedScene).instantiate()
	var clouds: MeshInstance3D = decor.get_node(^"Clouds")
	runner.check(clouds.mesh.get_surface_count() == 1 and clouds.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"clouds: one surface, no shadow")
	runner.check(clouds.has_meta(&"drift_seconds"), "clouds should drift")
	var gulls: Node3D = decor.get_node(^"Gulls")
	runner.check(gulls.get_child_count() == 4, "four gulls circle the island")
	var phases: Array = []
	var angles: Array = []
	for orbit: Node in gulls.get_children():
		var bird: MeshInstance3D = orbit.get_node(^"Gull")
		runner.check(orbit.has_meta(&"drift_seconds") and float(orbit.get_meta(&"drift_seconds")) > 30.0, "%s should circle slowly" % orbit.name)
		runner.check(bird.position.length() > 22.0 and bird.position.y > 5.0,
			"%s flies outside the island and high up (%s)" % [orbit.name, bird.position])
		runner.check(bird.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "gulls need no shadow")
		var triangles: int = (bird.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		runner.check(triangles > 50 and triangles <= 500, "a gull is a few hundred triangles at most (%d)" % triangles)
		var phase: float = (bird.material_override as ShaderMaterial).get_shader_parameter(&"phase")
		runner.check(not phases.has(phase), "each gull beats its wings at its own time")
		phases.append(phase)
		runner.check(not angles.has(orbit.rotation.y), "gulls start at different places round the island")
		angles.append(orbit.rotation.y)
	decor.free()


func test_drift_runs_and_reduced_motion_stills_it() -> void:
	var main: Main = await _main()
	var world: WorldLook = main.get_node(^"World") as WorldLook
	var clouds: Node3D = world.find_child("Clouds", true, false)
	var gulls: Node3D = world.find_child("Gulls", true, false)
	runner.check(world.is_drifting(), "clouds and gulls should be turning")
	var turned: float = clouds.rotation.y
	await runner.create_timer(0.6).timeout
	runner.check(clouds.rotation.y > turned, "the clouds should have moved on")
	var orbit: Node3D = gulls.get_child(0)
	var before: float = orbit.rotation.y
	await runner.create_timer(0.4).timeout
	runner.check(not is_equal_approx(orbit.rotation.y, before), "a gull should have moved on")
	main.settings.set_value(&"reduced_motion", true)
	await _frames(2)
	runner.check(not world.is_drifting() and not gulls.visible, "reduced motion: clouds hold still and gulls go")
	var held: float = clouds.rotation.y
	await runner.create_timer(0.4).timeout
	runner.check(is_equal_approx(clouds.rotation.y, held), "the clouds really stopped")
	main.settings.set_value(&"reduced_motion", false)
	await _frames(2)
	runner.check(world.is_drifting() and gulls.visible, "and they come back")
	main.free()


func _drive_until_fast(main: Main) -> bool:
	for i: int in 240:
		await runner.physics_frame
		var cart: TestCart = main.simulation.get_cart()
		if cart != null and cart.get_forward_speed() > 1.2 and cart.is_dust_on():
			return true
	return false


func test_cart_kicks_up_dust_while_driving() -> void:
	var main: Main = await _main()
	runner.check(main.simulation.start_test(), "the test should start")
	var cart: TestCart = main.simulation.get_cart()
	runner.check(cart != null and cart.find_children("*", "CPUParticles3D", false, false).size() == 2, "the cart has dust at both rear wheels")
	runner.check(not cart.is_dust_on(), "no dust standing still")
	runner.check(await _drive_until_fast(main), "driving along the ground should raise dust")
	main.simulation.stop_test()
	main.free()


func test_no_dust_with_reduced_motion() -> void:
	var main: Main = await _main()
	main.settings.set_value(&"reduced_motion", true)
	main.simulation.start_test()
	var cart: TestCart = main.simulation.get_cart()
	runner.check(not cart.dust_enabled, "reduced motion should switch the dust off")
	var fast: bool = false
	for i: int in 200:
		await runner.physics_frame
		fast = fast or cart.get_forward_speed() > 1.2
		runner.check(not cart.is_dust_on(), "no dust with reduced motion")
		if fast and i > 150:
			break
	runner.check(fast, "the cart should still drive")
	main.settings.set_value(&"reduced_motion", false)
	await _frames(2)
	runner.check(cart.dust_enabled, "turning it back on is allowed mid-test")
	main.simulation.stop_test()
	main.free()
