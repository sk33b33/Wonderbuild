extends RefCounted
## WB-017: the first-build tutorial teaches place, snap, undo, test and reset;
## it can be hidden (paused), skipped and replayed, and it names the right
## buttons for keyboard, controller and touch.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func test_definition_covers_the_basics() -> void:
	var tutorial: TutorialDefinition = load("res://resources/tutorial/tutorial_first_build.tres")
	runner.check(tutorial != null and tutorial.validate().is_empty(), "tutorial resource has problems: %s" % (tutorial.validate() if tutorial else "missing"))
	var goals: Array[StringName] = []
	for step: TutorialStep in tutorial.steps:
		goals.append(step.goal)
		runner.check(step.text != "" and step.touch_text != "", "step %s needs keyboard/controller and touch text" % step.step_id)
	for needed: StringName in [&"part_placed", &"parts_connected", &"undone", &"test_started", &"test_stopped"]:
		runner.check(needed in goals, "tutorial doesn't teach %s" % needed)


func test_prompts_follow_the_input_method() -> void:
	var main: Main = Helpers.spawn_main(runner)
	await _frames()
	var prompts: InputPrompts = main.input_prompts
	prompts.set_device(InputPrompts.Device.KEYBOARD)
	runner.check(prompts.fill("Press {build_toggle}.") == "Press B.", "keyboard prompt: %s" % prompts.fill("Press {build_toggle}."))
	prompts.set_device(InputPrompts.Device.CONTROLLER)
	runner.check(prompts.fill("Press {build_toggle}.") == "Press Y.", "controller prompt: %s" % prompts.fill("Press {build_toggle}."))
	prompts.set_device(InputPrompts.Device.TOUCH)
	runner.check(prompts.name_of(&"build_toggle") == "the Build button", "touch prompt: %s" % prompts.name_of(&"build_toggle"))
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_UP
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames(1)
	pad.pressed = false
	Input.parse_input_event(pad)
	runner.check(prompts.device == InputPrompts.Device.CONTROLLER, "pressing a pad button didn't switch prompts to the controller")
	main.free()


func test_walkthrough_teaches_place_snap_undo_test_reset() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, true)
	await _frames(10)
	var tutorial: TutorialService = main.tutorial_service
	var panel: TutorialPanel = main.tutorial_panel
	main.input_prompts.set_device(InputPrompts.Device.KEYBOARD)
	runner.check(tutorial.is_active() and tutorial.get_step_index() == 0, "tutorial didn't start on a first launch")
	runner.check(panel.get_node(^"TutorialBox").visible, "tutorial panel not shown")
	runner.check(panel.get_text().contains("Press B"), "first step should name the B key: %s" % panel.get_text())
	main.input_prompts.set_device(InputPrompts.Device.TOUCH)
	runner.check(panel.get_text().contains("Tap Build"), "touch wording not used: %s" % panel.get_text())

	main.build_controller.perform(&"build_toggle")
	await _frames()
	runner.check(tutorial.current_step().step_id == &"place", "entering build didn't move on (at %s)" % tutorial.current_step().step_id)
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 3)))
	await _frames()
	runner.check(tutorial.current_step().step_id == &"snap", "placing didn't move on")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(3, 0.5, 3)))
	await _frames()
	runner.check(tutorial.current_step().step_id == &"snap", "a part that doesn't connect shouldn't finish the snap step")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 3)))
	await _frames()
	runner.check(tutorial.current_step().step_id == &"undo", "connecting parts didn't move on")
	main.build_controller.perform(&"build_undo")
	await _frames()
	runner.check(tutorial.current_step().step_id == &"test", "undo didn't move on")
	main.simulation.start_test()
	await _frames()
	runner.check(tutorial.current_step().step_id == &"reset", "starting a test didn't move on")
	main.simulation.set_paused(true)
	main.simulation.set_paused(false)
	runner.check(tutorial.current_step().step_id == &"reset", "pausing shouldn't count as a new test")
	main.simulation.stop_test()
	await _frames()
	runner.check(tutorial.current_step().step_id == &"done", "stopping the test didn't move on")
	runner.check(main.settings.get_value(&"tutorial_done"), "reaching the end wasn't remembered")
	runner.check(panel.get_button("CloseTutorialButton").visible, "closing message has no Close button")
	main.build_controller.perform(&"build_toggle")  # back to exploring
	await _frames()
	runner.check(not tutorial.is_active() and not panel.get_node(^"TutorialBox").visible, "closing message didn't go away")
	main.free()

	var again: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, true, true)
	await _frames()
	runner.check(not again.tutorial_service.is_active(), "finished tutorial started again by itself")
	again.free()


func test_hide_skip_and_replay() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, true)
	await _frames(10)
	var tutorial: TutorialService = main.tutorial_service
	var panel: TutorialPanel = main.tutorial_panel
	panel.get_button("HideTipsButton").pressed.emit()
	runner.check(tutorial.is_active() and not panel.get_node(^"TutorialBox").visible, "Hide tips didn't hide the panel")
	runner.check(panel.get_button("ShowTipsButton").visible, "no way to show the tips again")
	main.build_controller.perform(&"build_toggle")
	await _frames()
	runner.check(tutorial.get_step_index() == 0, "a hidden (paused) tutorial shouldn't move on")
	panel.get_button("ShowTipsButton").pressed.emit()
	runner.check(panel.get_node(^"TutorialBox").visible, "Show tips didn't bring the panel back")
	panel.get_button("SkipTutorialButton").pressed.emit()
	runner.check(not tutorial.is_active() and not panel.get_node(^"TutorialBox").visible, "Skip didn't end the tutorial")
	runner.check(main.settings.get_value(&"tutorial_done"), "skipping wasn't remembered")
	# Replay from the game menu, with a controller.
	main.build_controller.perform(&"build_toggle")
	await _frames()
	runner.check(main.game_menu.open(), "game menu didn't open")
	runner.check(not main.game_menu.get_button("SkipTutorialMenuButton").visible, "Skip shown with no tutorial running")
	main.game_menu.get_button("ReplayTutorialButton").pressed.emit()
	await _frames()
	runner.check(tutorial.is_active() and tutorial.get_step_index() == 0, "Replay didn't restart the tutorial")
	runner.check(not main.game_menu.is_open() and main.game_state.mode == GameState.Mode.EXPLORE, "menu should close for the replay")
	main.game_menu.open()
	runner.check(main.game_menu.get_button("TipsButton").visible and main.game_menu.get_button("SkipTutorialMenuButton").visible,
		"controller players need Hide/Skip in the menu")
	main.game_menu.get_button("SkipTutorialMenuButton").pressed.emit()
	runner.check(not tutorial.is_active(), "Skip in the menu didn't end the tutorial")
	main.game_menu.close()
	main.free()
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)
