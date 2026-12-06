extends RefCounted
## WB-019: edge cases from the vertical-slice bug bash (docs/BUG_LOG.md).
## Each test is something a player could do that isn't on the happy path.

const Helpers = preload("res://tests/test_helpers.gd")
const DIR: String = "user://test_bug_bash"

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(runner, DIR)
	await _frames(10)
	return main


func _place(main: Main, part: StringName, at: Vector3) -> String:
	return main.undo_redo.place(part, Transform3D(Basis.IDENTITY, at))


func _states(main: Main) -> Array:
	var states: Array = []
	for id: String in main.construction.get_part_ids():
		states.append([id, main.construction.get_part_transform(id)])
	return states


func _press(action_event: InputEvent) -> void:
	Input.parse_input_event(action_event)


func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = pressed
	return key


func test_empty_build_test_and_double_toggle() -> void:
	var main: Main = await _main()
	runner.check(main.simulation.start_test(), "can't test an empty build from exploring")
	runner.check(main.simulation.get_cart() != null, "no cart in an empty test")
	main.simulation.stop_test()
	main.simulation.stop_test()  # second stop must do nothing
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "didn't return to exploring")
	# Start and stop in the same frame.
	runner.check(main.simulation.start_test(), "second start failed")
	main.simulation.stop_test()
	await _frames()
	runner.check(main.get_node(^"SimBodies").get_child_count() == 0, "test bodies left after a same-frame start/stop")
	runner.check(not main.simulation.start_test() or main.simulation.is_testing(), "state confused after quick toggling")
	main.simulation.stop_test()
	main.free()


func test_build_actions_do_nothing_during_a_test() -> void:
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	var id: String = _place(main, &"block", Vector3(0, 0.5, 3))
	await _frames()
	var before: Array = _states(main)
	main.simulation.start_test()
	await _frames()
	for action: StringName in [&"build_place", &"build_delete", &"build_undo", &"build_redo", &"build_move",
			&"build_duplicate", &"build_rotate_left", &"build_tool_toggle"]:
		main.build_controller.perform(action)
	main.build_controller.perform(&"build_toggle")  # must not leave the test for build/explore
	runner.check(main.simulation.is_testing(), "build toggle broke out of a test")
	runner.check(not main.get_node(^"PlacementGhost").visible, "placement preview visible during a test")
	main.simulation.stop_test()
	await _frames()
	runner.check(_states(main) == before and main.construction.has_part(id), "build changed by actions during a test")
	runner.check(main.game_state.mode == GameState.Mode.BUILD, "should be back in build mode")
	main.free()


func test_starting_a_test_mid_move_keeps_the_part() -> void:
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	var id: String = _place(main, &"block", Vector3(0, 0.5, 3))
	await _frames()
	var start: Transform3D = main.construction.get_part_transform(id)
	main.build_controller.set_tool(BuildController.Tool.SELECT)
	main.build_controller._set_selected(id)
	main.build_controller.start_move()
	runner.check(main.build_controller.moving_id == id, "move didn't start")
	main.simulation.start_test()
	await _frames()
	main.simulation.stop_test()
	await _frames()
	runner.check(main.construction.has_part(id) and main.construction.get_part_transform(id).is_equal_approx(start),
		"the part being moved was lost or moved by starting a test")
	runner.check(main.construction.get_part_node(id).visible, "the part being moved stayed hidden")
	runner.check(main.build_controller.moving_id == "", "still moving after the test")
	main.free()


func test_app_pause_during_test_saves_the_real_build() -> void:
	var main: Main = await _main()
	_place(main, &"block", Vector3(0, 4.5, 3))  # floating: falls during the test
	await _frames()
	var before: Array = _states(main)
	main.simulation.start_test()
	await _frames(40)
	main.save_service.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var saved: BlueprintSerializer.LoadResult = main.save_service.read(SaveService.AUTOSAVE_SLOT)
	runner.check(saved.ok and saved.parts.size() == 1, "nothing autosaved when the app was paused mid-test")
	var t: Transform3D = saved.parts[0]["transform"]
	runner.check(t.is_equal_approx(before[0][1]), "autosave holds the falling test copy instead of the build (%s)" % t.origin)
	runner.check(not main.game_menu.open(), "the game menu shouldn't open over a running test")
	main.simulation.stop_test()
	main.free()
	Helpers.clear_dir(DIR)


func test_slow_motion_pause_and_quitting_mid_test_reset_time() -> void:
	var main: Main = await _main()
	main.simulation.start_test()
	main.simulation.set_slow_motion(true)
	main.simulation.set_paused(true)
	main.simulation.stop_test()
	runner.check(Engine.time_scale == 1.0 and not main.simulation.slow_motion, "slow motion left on after stopping")
	runner.check(main.get_node(^"SimBodies").process_mode == Node.PROCESS_MODE_INHERIT, "test area left paused")
	main.simulation.start_test()
	main.simulation.set_slow_motion(true)
	main.free()  # quitting in the middle of a slow-motion test
	runner.check(Engine.time_scale == 1.0, "quitting mid-test left the whole engine in slow motion")


func test_loading_with_a_selection_and_testing_after() -> void:
	var main: Main = await _main()
	var a: String = _place(main, &"block", Vector3(0, 0.5, 3))
	await _frames()
	main.save_service.save_to("slot_1")
	_place(main, &"beam", Vector3(2, 0.25, 3))
	main.build_controller.perform(&"build_toggle")
	main.build_controller.set_tool(BuildController.Tool.SELECT)
	main.build_controller._set_selected(a)
	main.save_service.load_into_build("slot_1")
	await _frames()
	runner.check(main.construction.part_count() == 1, "load didn't replace the build")
	var selected: String = main.build_controller.selected_id
	runner.check(selected == "" or main.construction.has_part(selected), "selection points at a part that no longer exists")
	main.build_controller.perform(&"build_delete")
	main.build_controller.perform(&"build_move")
	main.build_controller.perform(&"build_duplicate")
	main.build_controller.perform(&"build_undo")  # undo the load
	await _frames()
	runner.check(main.construction.part_count() == 2, "undoing the load didn't bring the build back (%d parts)" % main.construction.part_count())
	var before: Array = _states(main)
	main.simulation.start_test()
	await _frames(20)
	main.simulation.stop_test()
	runner.check(_states(main) == before, "test after load + undo didn't reset exactly")
	main.free()
	Helpers.clear_dir(DIR)


func test_damaged_autosave_on_start_is_survivable() -> void:
	Helpers.clear_dir(DIR)
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open(DIR.path_join("autosave.json"), FileAccess.WRITE)
	file.store_string("{\"schema_version\": 1, \"parts\": [ {\"part_id\": broken")
	file.close()
	var main: Main = Helpers.spawn_main(runner, DIR, true)
	await _frames(5)
	runner.check(main.construction.part_count() == 0 and main.game_state.mode == GameState.Mode.EXPLORE, "damaged autosave broke start-up")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 3)))
	runner.check(main.save_service.autosave_if_needed(), "couldn't autosave over a damaged autosave")
	runner.check(main.save_service.read(SaveService.AUTOSAVE_SLOT).ok, "new autosave unreadable")
	main.free()
	Helpers.clear_dir(DIR)


func test_part_on_top_of_the_player_doesnt_trap_them() -> void:
	var main: Main = await _main()
	var feet: Vector3 = main.player.global_position
	main.build_controller.perform(&"build_toggle")
	_place(main, &"block", Vector3(feet.x, 0.5, feet.z))
	await _frames(20)
	var p: Vector3 = main.player.global_position
	var inside: bool = absf(p.x - feet.x) < 0.5 + 0.3 and absf(p.z - feet.z) < 0.5 + 0.3 and p.y < 1.0
	runner.check(not inside, "a part placed on the player leaves them stuck inside it (player at %s)" % p)
	main.free()


func test_rebound_test_key_works_and_old_key_doesnt() -> void:
	var main: Main = await _main()
	runner.check(main.settings.rebind(&"simulate_toggle", InputRemap.binding_from(_key(KEY_U))) == "", "couldn't rebind Test to U")
	_press(_key(KEY_T))
	await _frames(2)
	_press(_key(KEY_T, false))
	runner.check(not main.simulation.is_testing(), "old T key still starts a test")
	_press(_key(KEY_U))
	await _frames(2)
	_press(_key(KEY_U, false))
	await _frames(2)
	runner.check(main.simulation.is_testing(), "new U key doesn't start a test")
	main.simulation.stop_test()
	main.free()
	InputRemap.reset_all()
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)


func test_part_budget_is_explained_and_a_full_build_tests_cleanly() -> void:
	var main: Main = await _main()
	var budget: int = main.construction.max_parts
	var placed: int = 0
	for i: int in budget:
		var x: float = -9.5 + float(i % 20)
		var z: float = 10.0 + float(i / 20)
		if _place(main, &"block", Vector3(x, 0.5, z)) != "":
			placed += 1
	await _frames()
	runner.check(main.construction.part_count() == budget, "couldn't place %d parts (got %d)" % [budget, main.construction.part_count()])
	var check: PlacementResult = main.construction.validate_placement(main.part_catalog.get_definition(&"block"),
		Transform3D(Basis.IDENTITY, Vector3(0, 0.5, -2)))
	runner.check(check.reason == PlacementResult.Reason.PART_LIMIT and check.message.contains("full"),
		"over-budget placement not explained: '%s'" % check.message)
	var before: Array = _states(main)
	main.simulation.start_test()
	await _frames(30)
	main.simulation.stop_test()
	await _frames()
	runner.check(_states(main) == before, "reset not exact with a full build")
	runner.check(main.get_node(^"SimBodies").get_child_count() == 0, "test bodies leaked with a full build")
	main.free()


func test_leaving_test_mode_any_other_way_still_resets() -> void:
	var main: Main = await _main()
	_place(main, &"block", Vector3(0, 4.5, 3))
	await _frames()
	var before: Array = _states(main)
	main.simulation.start_test()
	await _frames(30)
	main.game_state.request_mode(GameState.Mode.EXPLORE)  # not through stop_test()
	await _frames()
	runner.check(main.get_node(^"SimBodies").get_child_count() == 0, "test copies left behind")
	runner.check(_states(main) == before and main.construction.get_part_node(main.construction.get_part_ids()[0]).visible,
		"build not given back when the test was left another way")
	main.free()


func test_build_key_does_nothing_behind_a_menu() -> void:
	var main: Main = await _main()
	main.game_menu.open()
	main.build_controller.perform(&"build_toggle")
	runner.check(main.game_state.mode == GameState.Mode.UI_FOCUS, "build toggle changed mode behind the menu")
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	y.pressed = true
	_press(y)
	await _frames(2)
	var t := _key(KEY_T)
	_press(t)
	await _frames(2)
	runner.check(main.game_menu.is_open() and main.game_state.mode == GameState.Mode.UI_FOCUS and not main.simulation.is_testing(),
		"pad Y or T acted behind the open menu")
	main.game_menu.close()
	main.free()
