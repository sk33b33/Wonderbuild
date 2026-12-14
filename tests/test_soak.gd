extends RefCounted
## WB-019: seeded random play session ("monkey test"). Mixes build actions,
## tests, pausing, menus, saving, loading and settings, and checks after every
## step that the game is in a sane state. STEPS is kept small for the suite;
## tests/soak.gd runs the same thing for longer.

const Helpers = preload("res://tests/test_helpers.gd")
const DIR: String = "user://test_soak"
const STEPS: int = 400

const BUILD_ACTIONS: Array[StringName] = [&"build_place", &"build_cancel", &"build_rotate_left",
	&"build_rotate_right", &"build_delete", &"build_undo", &"build_redo", &"build_next_part",
	&"build_prev_part", &"build_snap_toggle", &"build_tool_toggle", &"build_move", &"build_duplicate"]

var runner: Object


static func problems(main: Main) -> PackedStringArray:
	var found: PackedStringArray = []
	var state: GameState = main.game_state
	var testing: bool = state.is_testing()
	var bodies: int = main.get_node(^"SimBodies").get_child_count()
	if not testing and bodies > 0:
		found.append("%d test bodies outside a test" % bodies)
	for id: String in main.construction.get_part_ids():
		var node: Node3D = main.construction.get_part_node(id)
		if node == null:
			found.append("part %s has no node" % id)
		elif not testing and not node.visible and id != main.build_controller.moving_id:
			found.append("part %s hidden outside a test" % id)
		elif not testing and node.process_mode == Node.PROCESS_MODE_DISABLED:
			found.append("part %s left out of physics" % id)
	if not testing and Engine.time_scale != 1.0:
		found.append("slow motion outside a test")
	var menus_open: int = 0
	for menu: ModalMenu in [main.save_menu, main.game_menu, main.settings_menu, main.help_menu, main.challenge_menu]:
		if menu.is_open():
			menus_open += 1
	if menus_open > 1:
		found.append("%d menus open at once" % menus_open)
	if (menus_open == 1) != (state.mode == GameState.Mode.UI_FOCUS):
		found.append("menu open = %d but mode is %s" % [menus_open, GameState.Mode.keys()[state.mode]])
	if main.player.controls_enabled == (state.mode == GameState.Mode.UI_FOCUS):
		found.append("player controls wrong for mode %s" % GameState.Mode.keys()[state.mode])
	if main.player.is_watching() and not testing:
		found.append("camera still watching the cart outside a test")
	if main.get_node(^"World").find_children("ChallengeProps", "", true, false).size() != 1:
		found.append("challenge ground missing or doubled")
	var selected: String = main.build_controller.selected_id
	if selected != "" and not main.construction.has_part(selected):
		found.append("selection points at a removed part")
	if main.construction.part_count() > main.construction.max_parts:
		found.append("over the part budget")
	return found


## One random player action. Returns its name for the log.
static func random_step(main: Main, rng: RandomNumberGenerator) -> String:
	var roll: int = rng.randi_range(0, 99)
	if roll < 45:
		var action: StringName = BUILD_ACTIONS[rng.randi_range(0, BUILD_ACTIONS.size() - 1)]
		if rng.randf() < 0.5:
			main.build_controller.aim_at_touch(Vector2(rng.randf_range(200, 1000), rng.randf_range(200, 600)))
		main.build_controller.perform(action)
		return String(action)
	if roll < 55:
		main.build_controller.perform(&"build_toggle")
		return "build_toggle"
	if roll < 63:
		if main.simulation.is_testing():
			main.simulation.stop_test()
			return "stop_test"
		main.simulation.start_test()
		return "start_test"
	if roll < 68:
		main.simulation.set_paused(not main.simulation.is_paused())
		return "pause"
	if roll < 71:
		main.simulation.set_slow_motion(not main.simulation.slow_motion)
		return "slow_motion"
	if roll < 79:
		var menus: Array[ModalMenu] = [main.save_menu, main.game_menu, main.settings_menu, main.help_menu, main.challenge_menu]
		for menu: ModalMenu in menus:
			if menu.is_open():
				menu.close()
				return "close_menu"
		menus[rng.randi_range(0, menus.size() - 1)].open()
		return "open_menu"
	if roll < 85:
		var slot: String = ["slot_1", "slot_2", SaveService.AUTOSAVE_SLOT][rng.randi_range(0, 2)]
		if rng.randf() < 0.5 and slot != SaveService.AUTOSAVE_SLOT:
			main.save_service.save_to(slot)
			return "save " + slot
		if not main.simulation.is_testing():
			main.save_service.load_into_build(slot)
			return "load " + slot
		return "load skipped"
	if roll < 90:
		var keys: Array = SettingsService.SPEC.keys()
		var key: StringName = keys[rng.randi_range(0, keys.size() - 1)]
		var spec: Array = SettingsService.SPEC[key]
		var value: Variant
		if spec[0] is bool:
			value = rng.randf() < 0.5
		elif spec[0] is String:
			value = SettingsService.TIMES_OF_DAY[rng.randi_range(0, SettingsService.TIMES_OF_DAY.size() - 1)]
		else:
			value = rng.randf_range(spec[1], spec[2])
		main.settings.set_value(key, value, false)
		return "setting " + String(key)
	if roll < 92:
		main.save_service.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		return "app paused"
	if roll < 94:
		var challenges: Array[ChallengeDefinition] = main.challenge_catalog.challenges
		var picked: StringName = challenges[rng.randi_range(0, challenges.size() - 1)].challenge_id
		main.select_challenge(picked)
		return "challenge " + String(picked)
	if main.game_state.is_testing():
		return "place skipped"  # players can't edit during a test
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY,
		Vector3(rng.randf_range(-8, 8), rng.randf_range(0.5, 4.0), rng.randf_range(-2, 6))))
	return "place block"


static func run(tree: SceneTree, main: Main, seed_value: int, steps: int, check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var history: PackedStringArray = []
	for step: int in steps:
		history.append(random_step(main, rng))
		for i: int in rng.randi_range(1, 4):
			await tree.physics_frame
		var found: PackedStringArray = problems(main)
		if not found.is_empty():
			check.call(false, "seed %d step %d after [%s]: %s" % [seed_value, step, ", ".join(history.slice(-6)), "; ".join(found)])
			return
	check.call(true, "")


func test_random_session_stays_sane() -> void:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(runner, DIR, false, true)
	for i: int in 10:
		await runner.physics_frame
	await run(runner, main, 20261206, STEPS, runner.check)
	if main.simulation.is_testing():
		main.simulation.stop_test()
	main.free()
	runner.root.content_scale_factor = 1.0
	InputRemap.reset_all()
	Helpers.clear_dir(DIR)
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)
