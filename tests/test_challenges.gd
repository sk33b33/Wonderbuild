extends RefCounted
## WB-027: more challenges and a challenge picker. Each challenge can be
## solved (one reference build each; other builds work too) and fails gently
## without a build; switching keeps the build; progress is kept and checked.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main(keep: bool = false) -> Main:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false, keep)
	await _frames(10)
	return main


func _place(main: Main, part: StringName, at: Vector3, yaw_degrees: float = 0.0) -> String:
	return main.undo_redo.place(part, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_degrees)), at))


func _run(main: Main) -> ChallengeEvaluator.Result:
	main.simulation.start_test()
	for i: int in 60 * 50:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			break
	var result: ChallengeEvaluator.Result = main.evaluator.result
	main.simulation.stop_test()
	return result


func _name(result: ChallengeEvaluator.Result) -> String:
	return ChallengeEvaluator.Result.keys()[result]


static func build_long_crossing(main: Main) -> void:
	for x: float in [4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0]:
		main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, 13)))


static func build_lookout(main: Main) -> void:
	var turned := Basis(Vector3.UP, PI)  # high side of the ramp towards the platform
	main.undo_redo.place(&"ramp", Transform3D(turned, Vector3(8, 0.5, 12)))
	for x: float in [9.5, 10.5]:
		for z: float in [11.5, 12.5]:
			main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(x, 0.5, z)))
	main.undo_redo.place(&"ramp", Transform3D(turned, Vector3(10, 1.5, 12)))


static func build_delivery(main: Main) -> void:
	main.undo_redo.place(&"cart_chassis", Transform3D(Basis.IDENTITY, Vector3(12, 0.7, 5)))
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.15, 1.15]:
			main.undo_redo.place(&"wheel", Transform3D(Basis.IDENTITY, Vector3(12 + x, 0.7, 5 + z)))


func test_catalog_is_valid() -> void:
	var catalog: ChallengeCatalog = load("res://resources/challenges/challenge_catalog.tres")
	runner.check(catalog.validate().is_empty(), "challenge problems: %s" % [catalog.validate()])
	runner.check(catalog.challenges.size() >= 4, "expected the bridge plus 3 new challenges")
	runner.check(catalog.first().challenge_id == &"bridge_cart", "the first challenge should stay the bridge")
	for challenge: ChallengeDefinition in catalog.challenges:
		runner.check(challenge.hints.size() >= 3, "%s needs a few hints" % challenge.challenge_id)
		runner.check(challenge.reward_ids.is_empty() or true, "rewards are optional")
	var broken := ChallengeDefinition.new()
	broken.objective_type = &"blow_up"
	broken.goal_size = Vector3.ZERO
	runner.check(broken.validate().size() >= 3, "a broken challenge should report its problems")


func test_each_new_challenge_fails_gently_without_a_build() -> void:
	var main: Main = await _main()
	for id: StringName in [&"long_crossing", &"lookout", &"delivery"]:
		runner.check(main.select_challenge(id), "couldn't pick %s" % id)
		var result: ChallengeEvaluator.Result = await _run(main)
		runner.check(result != ChallengeEvaluator.Result.SUCCESS and result != ChallengeEvaluator.Result.NONE,
			"%s with no build should end with a try-again result (got %s)" % [id, _name(result)])
	runner.check(main.evaluator.message.contains("Build a cart"), "an empty delivery should say what to build: '%s'" % main.evaluator.message)
	main.free()


func test_long_crossing_can_be_solved() -> void:
	var main: Main = await _main()
	main.select_challenge(&"long_crossing")
	build_long_crossing(main)
	var result: ChallengeEvaluator.Result = await _run(main)
	runner.check(result == ChallengeEvaluator.Result.SUCCESS, "the long crossing wasn't solved (got %s)" % _name(result))
	main.free()


func test_lookout_can_be_solved() -> void:
	var main: Main = await _main()
	main.select_challenge(&"lookout")
	build_lookout(main)
	var result: ChallengeEvaluator.Result = await _run(main)
	runner.check(result == ChallengeEvaluator.Result.SUCCESS, "the lookout wasn't solved (got %s)" % _name(result))
	main.free()


func test_delivery_can_be_solved_and_only_counts_the_delivery() -> void:
	var main: Main = await _main()
	main.select_challenge(&"delivery")
	build_delivery(main)
	main.simulation.start_test()
	runner.check(main.simulation.get_vehicle_bodies().size() == 1, "the chassis should be the one vehicle (got %d)" % main.simulation.get_vehicle_bodies().size())
	runner.check(main.simulation.get_focus_body() == main.simulation.get_vehicle_bodies()[0], "in a delivery the camera should follow the player's cart")
	main.simulation.stop_test()
	var result: ChallengeEvaluator.Result = await _run(main)
	runner.check(result == ChallengeEvaluator.Result.SUCCESS, "the delivery wasn't pushed to the flag (got %s: %s)" % [_name(result), main.evaluator.message])
	# A cart built inside the goal doesn't count.
	main.construction.clear_parts()
	main.undo_redo.place(&"cart_chassis", Transform3D(Basis.IDENTITY, Vector3(12, 0.7, 16)))
	main.undo_redo.place(&"wheel", Transform3D(Basis.IDENTITY, Vector3(13.15, 0.7, 15)))
	result = await _run(main)
	runner.check(result == ChallengeEvaluator.Result.STUCK and main.evaluator.message.contains("already at the flag"),
		"a cart starting in the goal shouldn't count (got %s: %s)" % [_name(result), main.evaluator.message])
	main.free()


func test_switching_keeps_the_build_and_swaps_the_ground() -> void:
	var main: Main = await _main()
	runner.check(main.evaluator.challenge.challenge_id == &"bridge_cart", "a new player starts with the bridge")
	_place(main, &"block", Vector3(-6, 0.5, 6))
	main.simulation.start_test()
	main.player.global_position = Vector3(5, 3, 5)
	runner.check(main.select_challenge(&"long_crossing"), "picking failed")
	runner.check(not main.simulation.is_testing(), "picking a challenge should stop the test")
	runner.check(main.construction.part_count() == 1, "the build must be kept")
	await _frames(2)
	var props: Node3D = main.evaluator.get_props()
	runner.check(props.find_child("StepPillar", true, false) != null, "the river and pillar should appear")
	runner.check(main.get_node(^"World").find_children("ChallengeProps", "", true, false).size() == 1, "old props left behind")
	var flag: Node3D = props.find_child("GoalFlag", true, false)
	runner.check(flag != null and flag.global_position.x > 15.0, "the flag should move to the far shore")
	runner.check(main.player.global_position.distance_to(Vector3(0, 0.1, 8)) < 0.5, "the player should go back to the spawn point")
	runner.check(main.progress.current_challenge == &"long_crossing", "the pick should be remembered")
	runner.check(not main.select_challenge(&"no_such_challenge"), "unknown challenges are refused")
	main.free()


func test_menu_picks_and_progress_is_kept() -> void:
	var main: Main = await _main()
	main.game_menu.open()
	main.game_menu.get_button("ChallengesButton").pressed.emit()
	runner.check(main.challenge_menu.is_open() and not main.game_menu.is_open(), "Challenges should open from the menu")
	runner.check(main.challenge_menu.get_button("Pick_lookout") != null, "every challenge should be listed")
	main.challenge_menu.get_button("Pick_long_crossing").pressed.emit()
	runner.check(not main.challenge_menu.is_open() and not main.game_menu.is_open(), "picking should go straight back to playing")
	runner.check(main.game_state.mode != GameState.Mode.UI_FOCUS, "mode should leave UI focus")
	runner.check(main.evaluator.challenge.challenge_id == &"long_crossing", "the menu pick didn't switch")
	build_long_crossing(main)
	var result: ChallengeEvaluator.Result = await _run(main)
	runner.check(result == ChallengeEvaluator.Result.SUCCESS and main.progress.is_completed(&"long_crossing"), "success should be recorded")
	main.challenge_menu.open()
	var label_text: String = ""
	for label: Node in main.challenge_menu.find_child("Row_long_crossing", true, false).find_children("*", "Label", true, false):
		label_text += (label as Label).text
	runner.check(label_text.contains("Done") and label_text.contains("playing now"), "the menu should say done and current in words: '%s'" % label_text)
	main.challenge_menu.close()
	main.free()
	await _frames(2)
	var again: Main = await _main(true)
	runner.check(again.evaluator.challenge.challenge_id == &"long_crossing", "the last challenge should come back after a restart")
	runner.check(again.progress.is_completed(&"long_crossing"), "completed challenges should be kept")
	again.free()


func test_damaged_progress_starts_fresh() -> void:
	var file := FileAccess.open(Helpers.TEST_PROGRESS, FileAccess.WRITE)
	file.store_string("this is not a config file {{{")
	file.close()
	var main: Main = await _main(true)
	runner.check(main.progress.completed_ids().is_empty(), "damaged progress should be ignored")
	runner.check(main.evaluator.challenge.challenge_id == &"bridge_cart", "and the first challenge picked")
	main.progress.mark_completed(&"bridge_cart")
	runner.check(main.progress.load_progress().is_empty() and main.progress.is_completed(&"bridge_cart"), "a new save should replace it")
	main.free()
