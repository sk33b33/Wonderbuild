extends RefCounted
## WB-012 to WB-014: test mode locks building, runs physics on copies, and
## reset always restores the exact build; the bridge challenge reports results.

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


func _place(main: Main, part: StringName, at: Vector3, yaw_degrees: float = 0.0) -> String:
	return main.undo_redo.place(part, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), at))


func _bridge(main: Main) -> void:
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		_place(main, &"panel", Vector3(x, 2.1, -8))


func _run_until_finished(main: Main, max_frames: int = 60 * 30) -> void:
	for i: int in max_frames:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			return


func test_test_mode_locks_building_and_reset_is_exact() -> void:
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	await _frames()
	var floating: String = _place(main, &"long_beam", Vector3(-6, 6, 4))  # nothing holds it up
	var grounded: String = _place(main, &"block", Vector3(-6, 0.5, 6))
	var before: SimulationSnapshot = SimulationSnapshot.capture(main.construction)
	var node: Node3D = main.construction.get_part_node(floating)
	runner.check(main.simulation.start_test(), "could not start a test from build mode")
	runner.check(main.game_state.mode == GameState.Mode.SIMULATE, "not in test mode")
	runner.check(not main.get_node(^"PlacementGhost").visible, "preview still shown during the test")
	runner.check(not node.visible and node.process_mode == Node.PROCESS_MODE_DISABLED, "real parts not hidden during the test")
	main.build_controller.perform(&"build_place")
	main.build_controller.perform(&"build_delete")
	runner.check(main.construction.part_count() == 2, "building was not locked during the test")
	var bodies: Array[RigidBody3D] = main.simulation.get_sim_bodies()
	runner.check(bodies.size() == 2, "expected 2 physics bodies, got %d" % bodies.size())
	var falling: RigidBody3D = bodies.filter(func(b: RigidBody3D) -> bool: return not b.freeze)[0] if bodies.any(func(b: RigidBody3D) -> bool: return not b.freeze) else null
	runner.check(falling != null, "the floating beam should be free to fall")
	runner.check(bodies.any(func(b: RigidBody3D) -> bool: return b.freeze), "the block on the ground should be anchored")
	await _frames(60)
	runner.check(falling != null and falling.global_position.y < 5.0, "the unsupported beam did not fall")
	runner.check(main.construction.get_part_transform(floating).is_equal_approx(Transform3D(Basis.IDENTITY, Vector3(-6, 6, 4))),
		"physics moved the real part")
	main.simulation.stop_test()
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.BUILD, "stopping did not return to build mode")
	runner.check(before.matches(main.construction), "reset did not restore the exact build")
	runner.check(main.construction.get_part_node(floating) == node and node.visible, "reset replaced or hid the real part")
	runner.check(main.get_node(^"SimBodies").get_child_count() == 0, "temporary bodies left behind")
	runner.check(main.construction.has_part(grounded), "a part was lost")
	main.free()


func test_bridge_challenge_success_and_failure_with_hints() -> void:
	var main: Main = await _main()
	main.simulation.start_test()
	runner.check(main.simulation.get_cart() != null, "no test cart spawned")
	await _run_until_finished(main)
	runner.check(main.evaluator.result == ChallengeEvaluator.Result.FELL, "no bridge should mean the cart falls (got %s)"
		% ChallengeEvaluator.Result.keys()[main.evaluator.result])
	var label: Label = main.build_hud.find_child("TestLabel", true, false)
	runner.check(label.text.contains("fell") and label.text.contains("Tip:"), "failure not explained with a hint: '%s'" % label.text)
	var first_hint: String = label.text
	main.simulation.stop_test()
	main.simulation.start_test()
	await _run_until_finished(main)
	runner.check(label.text != first_hint, "the next attempt should offer a different hint")
	main.simulation.stop_test()

	_bridge(main)
	runner.check(main.construction.graph.link_count() == 3, "the four panels should join into one piece")
	main.simulation.start_test()
	runner.check(main.simulation.get_sim_bodies().size() == 1 and main.simulation.get_sim_bodies()[0].freeze,
		"the bridge should be one anchored body")
	await _run_until_finished(main)
	runner.check(main.evaluator.result == ChallengeEvaluator.Result.SUCCESS, "cart did not cross the bridge (got %s)"
		% ChallengeEvaluator.Result.keys()[main.evaluator.result])
	runner.check(label.text.contains("made it across"), "success not shown: '%s'" % label.text)
	main.simulation.stop_test()
	runner.check(main.simulation.get_cart() == null and main.get_node(^"SimBodies").get_child_count() == 0, "cart not removed")
	main.free()


func test_repeated_runs_do_not_leak() -> void:
	var main: Main = await _main()
	_bridge(main)
	var nodes_before: int = runner.root.get_child_count()
	for run: int in 3:
		main.simulation.start_test()
		await _frames(20)
		main.simulation.stop_test()
		await _frames(2)
		runner.check(main.get_node(^"SimBodies").get_child_count() == 0, "run %d left bodies behind" % run)
		runner.check(main.construction.part_count() == 4 and main.construction.graph.link_count() == 3, "run %d changed the build" % run)
	runner.check(runner.root.get_child_count() == nodes_before, "extra nodes after repeated runs")
	main.free()


func test_pause_freezes_and_resume_continues() -> void:
	var main: Main = await _main()
	main.simulation.start_test()
	await _frames(30)
	var cart: TestCart = main.simulation.get_cart()
	main.simulation.set_paused(true)
	runner.check(main.game_state.mode == GameState.Mode.PAUSED, "not paused")
	var held: Vector3 = cart.global_position
	await _frames(30)
	runner.check(cart.global_position.distance_to(held) < 0.01, "the cart moved while paused")
	runner.check(main.evaluator.result == ChallengeEvaluator.Result.RUNNING, "the run ended while paused")
	runner.check(main.build_hud.get_button("PauseButton").text == "Resume", "pause button not updated")
	main.simulation.set_paused(false)
	await _frames(30)
	runner.check(cart.global_position.distance_to(held) > 0.3, "the cart did not continue after resume")
	main.simulation.set_slow_motion(true)
	runner.check(is_equal_approx(Engine.time_scale, SimulationController.SLOW_MOTION_SCALE), "slow motion not applied")
	main.simulation.stop_test()
	runner.check(is_equal_approx(Engine.time_scale, 1.0), "slow motion not reset on stop")
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "should return to the mode the test started from")
	main.free()


func test_player_cart_gets_wheel_hinges() -> void:
	var main: Main = await _main()
	_place(main, &"cart_chassis", Vector3(-4, 0.7, 4))
	for z: float in [-1.0, 1.0]:
		_place(main, &"wheel", Vector3(-2.85, 0.7, 4 + z))
		_place(main, &"wheel", Vector3(-5.15, 0.7, 4 + z))
	runner.check(main.construction.graph.link_count() == 4, "wheels not linked to the chassis")
	main.simulation.start_test()
	var joints: Array = main.get_node(^"SimBodies").get_children().filter(func(n: Node) -> bool: return n is HingeJoint3D)
	runner.check(joints.size() == 4, "expected 4 wheel hinges, got %d" % joints.size())
	runner.check(main.simulation.get_sim_bodies().all(func(b: RigidBody3D) -> bool: return not b.freeze), "a cart must not be anchored")
	await _frames(60)
	var chassis: RigidBody3D = main.simulation.get_sim_bodies().filter(func(b: RigidBody3D) -> bool: return b.mass >= 4.0)[0]
	runner.check(chassis.global_position.y > 0.4, "the cart sank or fell over (y=%f)" % chassis.global_position.y)
	main.simulation.stop_test()
	main.free()


func test_test_key_and_pause_button_inputs() -> void:
	var main: Main = await _main()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.pressed = true
	Input.parse_input_event(key)
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.SIMULATE, "T did not start a test")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_START
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.PAUSED, "Start did not pause the test")
	main.build_hud.get_button("StopTestButton").pressed.emit()
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "Stop test button failed")
	for event: InputEvent in [key, pad]:
		event.pressed = false
		Input.parse_input_event(event)
	await _frames()
	main.free()
