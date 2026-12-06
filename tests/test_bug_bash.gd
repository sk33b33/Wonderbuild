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


func test_bug_006_placing_inside_the_player_is_refused_with_a_reason() -> void:
	var main: Main = await _main()
	await _frames(10)
	var feet: Vector3 = main.player.global_position
	var block: PartDefinition = main.part_catalog.get_definition(&"block")
	var here: PlacementResult = main.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(feet.x, 0.5, feet.z)))
	runner.check(not here.is_valid() and here.message.contains("standing"), "placing inside the player should be refused with a reason: '%s'" % here.message)
	var beside: PlacementResult = main.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(feet.x + 2.0, 0.5, feet.z)))
	runner.check(beside.is_valid(), "a part next to the player should still fit: '%s'" % beside.message)
	main.free()


func test_bug_007_camera_follows_the_cart_and_the_player_waits() -> void:
	var main: Main = await _main()
	var start: Vector3 = main.player.global_position
	var model: Node3D = main.player.get_node(^"Model")
	var pivot: Node3D = main.player.get_node(^"CameraPivot")
	var home: Vector3 = pivot.position
	main.simulation.start_test()
	runner.check(main.player.is_watching() and not model.visible, "during a test the camera should watch the cart")
	Input.action_press(&"move_forward")
	await _frames(45)
	Input.action_release(&"move_forward")
	var cart: TestCart = main.simulation.get_cart()
	runner.check(pivot.global_position.distance_to(cart.global_position) < 2.5, "the camera should be near the cart (%s vs %s)" % [pivot.global_position, cart.global_position])
	var moved: Vector3 = main.player.global_position - start
	runner.check(Vector2(moved.x, moved.z).length() < 0.1, "the player shouldn't walk while watching (moved %s)" % moved)
	main.simulation.stop_test()
	runner.check(not main.player.is_watching() and model.visible and pivot.position.is_equal_approx(home), "stopping should bring the normal camera back")
	main.settings.set_value(&"follow_cart", false)
	main.simulation.start_test()
	runner.check(not main.player.is_watching(), "with follow turned off the old free camera stays")
	main.simulation.stop_test()
	runner.check(main.settings_menu.find_child("Toggle_follow_cart", true, false) != null, "the setting needs a toggle")
	main.free()


func test_bug_008_tutorial_goes_compact_on_a_crowded_screen() -> void:
	var size_before: Vector2i = runner.root.size
	runner.root.size = Vector2i(1280, 720)
	var main: Main = Helpers.spawn_main(runner, DIR, false, true)
	await _frames(5)
	main.build_controller.perform(&"build_toggle")
	await _frames(2)
	for scale: float in [1.0, 1.5]:
		main.settings.set_value(&"ui_scale", scale)
		await _frames(3)
		var area: Rect2 = main.build_hud.get_free_area()
		var box: Rect2 = (main.tutorial_panel.find_child("TutorialBox", true, false) as Control).get_rect()
		# Before the fix the box took about half the free height at 150%.
		runner.check(box.size.y <= area.size.y * 0.35,
			"at %d%% the tutorial takes %.0f of %.0f px of free height" % [scale * 100, box.size.y, area.size.y])
		runner.check(area.encloses(box.grow(-0.5)), "at %d%% the tutorial leaves the free area" % [scale * 100])
		if scale == 1.0:
			runner.check(not main.tutorial_panel.is_compact(), "at 100% the normal layout should fit")
	runner.check(main.tutorial_panel.is_compact(), "at 150% on 16:9 the tutorial should be compact")
	main.free()
	runner.root.content_scale_factor = 1.0
	runner.root.size = size_before
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)


func test_bug_009_preview_follows_every_frame_and_crosshair_stays_on_screen() -> void:
	var size_before: Vector2i = runner.root.size
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	await _frames(2)
	runner.check(main.build_controller.is_processing() and not main.build_controller.is_physics_processing(),
		"the preview should update every drawn frame, not on physics ticks")
	# The centred crosshair follows screen and interface size changes.
	for size: Vector2i in [Vector2i(2400, 1080), Vector2i(1280, 720)]:
		runner.root.size = size
		for scale: float in [1.0, 1.5]:
			main.settings.set_value(&"ui_scale", scale)
			await _frames(2)
			var visible: Vector2 = runner.root.get_visible_rect().size
			var aim: Vector2 = main.build_controller.get_aim_position()
			runner.check(aim.is_equal_approx(Vector2(visible.x * 0.5, visible.y * BuildController.CROSSHAIR_HEIGHT)),
				"crosshair not centred at %s / %d%%: %s in %s" % [size, scale * 100, aim, visible])
	# A tapped crosshair keeps its place relative to the screen.
	var visible: Vector2 = runner.root.get_visible_rect().size
	main.build_controller.aim_at_touch(visible * Vector2(0.75, 0.5))
	main.settings.set_value(&"ui_scale", 1.0)
	await _frames(2)
	var now: Vector2 = runner.root.get_visible_rect().size
	runner.check(main.build_controller.get_aim_position().is_equal_approx(now * Vector2(0.75, 0.5)),
		"a tapped crosshair should stay at the same place on screen after a resize")
	main.free()
	runner.root.content_scale_factor = 1.0
	runner.root.size = size_before
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)


func test_bug_009_connector_snap_doesnt_flicker_at_the_edge() -> void:
	var main: Main = await _main()
	var id: String = _place(main, &"block", Vector3(0, 0.5, 3))
	var up: Dictionary = {}
	for connector: Dictionary in main.construction.get_world_connectors(id):
		if (connector["normal"] as Vector3).dot(Vector3.UP) > 0.9:
			up = connector
	runner.check(not up.is_empty(), "a block should have a connector on top")
	var block: PartDefinition = main.part_catalog.get_definition(&"block")
	var collider: Object = main.construction.get_part_node(id)
	var hit_at := func(offset: float) -> Dictionary:
		return {"position": (up["position"] as Vector3) + Vector3(offset, 0, 0), "normal": Vector3.UP, "collider": collider}
	var solver := SnapSolver.new()
	runner.check(solver.solve(block, 0.0, hit_at.call(0.6), main.construction).snapped_to_connector, "close aim should snap")
	runner.check(solver.solve(block, 0.0, hit_at.call(0.85), main.construction).snapped_to_connector,
		"moving a little past the snap range should keep the snap (no flicker)")
	runner.check(not solver.solve(block, 0.0, hit_at.call(1.2), main.construction).snapped_to_connector, "moving well away lets go")
	runner.check(not solver.solve(block, 0.0, hit_at.call(0.85), main.construction).snapped_to_connector,
		"coming back from outside only snaps inside the normal range")
	main.free()
