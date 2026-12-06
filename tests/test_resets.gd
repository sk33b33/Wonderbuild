extends RefCounted
## Owner report: "There's no reset button for the stage or tutorial".
## Every menu fits on a phone screen (Restart tutorial was off screen), Clear
## island removes everything as one undoable step after asking, Start over
## clears challenge progress after asking, and Restart tutorial works.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main(tutorial: bool = false) -> Main:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, tutorial)
	await _frames(10)
	return main


func test_every_menu_fits_on_a_phone_screen() -> void:
	var size_before: Vector2i = runner.root.size
	var main: Main = await _main(true)
	runner.root.size = Vector2i(2400, 1080)
	for scale: float in [1.0, 1.5]:
		main.settings.set_value(&"ui_scale", scale)
		await _frames(2)
		var screen := Rect2(Vector2.ZERO, runner.root.get_visible_rect().size)
		for menu: ModalMenu in [main.game_menu, main.save_menu, main.settings_menu, main.help_menu, main.challenge_menu, main.zones_menu]:
			menu.open()
			await _frames(2)
			var scroll: ScrollContainer = menu.find_child("Scroll", true, false)
			runner.check(screen.encloses(scroll.get_global_rect().grow(-0.5)),
				"%s at %d%% runs off screen: %s in %s" % [menu.name, scale * 100, scroll.get_global_rect(), screen])
			menu.close()
		# The last buttons of the game menu can be reached by scrolling to them.
		main.game_menu.open()
		var last: Button = main.game_menu.get_button("SkipTutorialMenuButton")
		last.grab_focus()
		await _frames(3)
		runner.check(screen.encloses(last.get_global_rect().grow(-0.5)), "at %d%% Skip tutorial can't be scrolled into view" % [scale * 100])
		main.game_menu.close()
	main.free()
	runner.root.content_scale_factor = 1.0
	runner.root.size = size_before


func test_clear_island_asks_first_and_can_be_undone() -> void:
	var main: Main = await _main()
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, -8)))
	main.player.global_position = Vector3(6, 0.1, 6)
	main.game_menu.open()
	runner.check(main.game_menu.is_open(), "the game menu opens")
	var button: Button = main.game_menu.get_button("ClearIslandButton")
	button.pressed.emit()
	runner.check(main.construction.part_count() == 4 and main.game_menu.is_open(), "the first press only asks")
	runner.check(button.text.contains("again"), "the button should say to press again: '%s'" % button.text)
	main.game_menu.close()
	main.game_menu.open()
	runner.check(button.text == "Clear island", "reopening the menu forgets the half-press")
	button.pressed.emit()
	button.pressed.emit()
	await _frames(2)
	runner.check(main.construction.part_count() == 0, "the second press clears the island")
	runner.check(not main.game_menu.is_open(), "the menu closes")
	runner.check(main.player.global_position.distance_to(Vector3(0, 0.1, 8)) < 0.5, "the player goes back to the start")
	runner.check(main.captions.get_lines().size() > 0 and main.captions.get_lines()[-1].contains("Undo"), "a notice says how to undo it")
	main.undo_redo.undo()
	runner.check(main.construction.part_count() == 4 and main.construction.graph.link_count() == 3, "undo brings the whole build back")
	# Clearing while a test runs stops the test first.
	main.simulation.start_test()
	await _frames(2)
	main.clear_island()
	await _frames(2)
	runner.check(not main.simulation.is_testing(), "clearing stops a running test")
	runner.check(main.construction.part_count() == 0, "and clears the island")
	main.undo_redo.undo()
	runner.check(main.construction.part_count() == 4, "and undo still brings it back")
	main.free()


func test_start_over_clears_progress_after_asking() -> void:
	var main: Main = await _main()
	main.progress.mark_completed(&"bridge_cart")
	main.select_challenge(&"lookout")
	runner.check(main.zones.get_decor(&"waterway") != null, "Waterway added by the bridge")
	main.challenge_menu.open()
	var button: Button = main.challenge_menu.get_button("ResetProgressButton")
	button.pressed.emit()
	runner.check(main.progress.is_completed(&"bridge_cart"), "the first press only asks")
	button.pressed.emit()
	runner.check(main.progress.completed_ids().is_empty(), "the second press clears the Done marks")
	runner.check(main.zones.get_decor(&"waterway") == null, "themes added by challenges go again")
	runner.check(main.zones.get_decor(&"meadowworks") != null, "the starting theme stays")
	runner.check(main.evaluator.challenge.challenge_id == &"lookout", "the challenge being played stays")
	main.challenge_menu.close()
	main.free()


func test_restart_tutorial_from_the_menu() -> void:
	var main: Main = await _main()
	main.tutorial_service.skip()
	runner.check(not main.tutorial_service.is_active(), "skipped")
	main.game_menu.open()
	var button: Button = main.game_menu.get_button("ReplayTutorialButton")
	runner.check(button.text == "Restart tutorial", "the button should say Restart tutorial")
	button.pressed.emit()
	runner.check(main.tutorial_service.is_active() and main.tutorial_service.get_step_index() == 0, "the tutorial starts again from step 1")
	runner.check(not main.game_menu.is_open(), "and the menu gets out of the way")
	main.free()
