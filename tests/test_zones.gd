extends RefCounted
## WB-023: themed zones are optional unlocks; Creative stays unrestricted.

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


func test_catalog_is_valid_and_matches_the_design_themes() -> void:
	var zones: ZoneCatalog = load("res://resources/zones/zone_catalog.tres")
	var challenges: ChallengeCatalog = load("res://resources/challenges/challenge_catalog.tres")
	runner.check(zones.validate(challenges).is_empty(), "zone problems: %s" % [zones.validate(challenges)])
	var titles: PackedStringArray = []
	for zone: ZoneDefinition in zones.zones:
		titles.append(zone.title)
	for theme: String in ["Meadowworks", "Geargarden", "Waterway", "SkyFoundry", "Festival Park"]:
		runner.check(titles.has(theme), "GAME_DESIGN theme %s missing" % theme)
	runner.check(zones.get_zone(&"meadowworks").unlock_challenge_id == &"", "one zone should be there from the start")


func test_a_new_player_has_everything_creative() -> void:
	var main: Main = await _main()
	runner.check(main.progress.completed_ids().is_empty(), "fresh progress expected")
	runner.check(main.zones.get_decor(&"meadowworks") != null, "the starting theme is shown")
	runner.check(main.zones.get_decor(&"waterway") == null, "locked themes aren't shown yet")
	# Every part is in the palette and can be placed with no progress at all.
	main.build_controller.perform(&"build_toggle")
	runner.check(main.part_catalog.definitions.size() == 8, "all 8 starter parts")
	for definition: PartDefinition in main.part_catalog.definitions:
		runner.check(main.build_hud.get_button("Part_%s" % definition.part_id) != null, "%s missing from the palette" % definition.part_id)
		var at := Transform3D(Basis.IDENTITY, Vector3(-14, definition.size.y * 0.5 + 0.01, 14))
		var result: PlacementResult = main.construction.validate_placement(definition, at)
		runner.check(result.is_valid(), "%s should be placeable without any progress: %s" % [definition.part_id, result.message])
	# Every challenge can be picked.
	for challenge: ChallengeDefinition in main.challenge_catalog.challenges:
		runner.check(main.select_challenge(challenge.challenge_id), "%s should be open to everyone" % challenge.challenge_id)
	main.free()


func test_decorations_never_block_building() -> void:
	var main: Main = await _main()
	main.progress.mark_completed(&"delivery")  # adds Geargarden by the east shore
	var decor: Node3D = main.zones.get_decor(&"geargarden")
	runner.check(decor != null, "Geargarden should show once its challenge is done")
	runner.check(decor.find_children("*", "CollisionObject3D", true, false).is_empty(), "decorations must have no collision")
	var post: Node3D = decor.find_child("GearPost", true, false)
	var block: PartDefinition = main.part_catalog.get_definition(&"block")
	var at := Transform3D(Basis.IDENTITY, Vector3(post.global_position.x, 0.5, post.global_position.z))
	runner.check(main.construction.validate_placement(block, at).is_valid(), "a part fits right where a decoration stands")
	main.free()


func test_finishing_a_challenge_adds_its_theme_with_a_notice() -> void:
	var main: Main = await _main()
	var unlocked: Array[StringName] = []
	main.zones.zone_unlocked.connect(func(zone: ZoneDefinition) -> void: unlocked.append(zone.zone_id))
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	var visitor: Visitor = main.visitors.spawn_now()
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, -8)))
	main.simulation.start_test()
	for i: int in 60 * 30:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			break
	runner.check(main.evaluator.result == ChallengeEvaluator.Result.SUCCESS, "the bridge should succeed")
	runner.check(unlocked == [&"waterway"], "the bridge should add Waterway (got %s)" % [unlocked])
	runner.check(main.zones.get_decor(&"waterway") != null, "Waterway decorations should appear")
	runner.check(main.audio.history.has(&"unlock"), "the unlock sound should play")
	var notice: bool = false
	for line: String in main.captions.get_lines():
		notice = notice or line.contains("Waterway")
	runner.check(notice, "a notice should say what was added, even with captions off: %s" % [main.captions.get_lines()])
	runner.check(main.visitors.lines.unlock.has(visitor.get_bubble_text()) or main.visitors.lines.test_success.has(visitor.get_bubble_text()),
		"visitors should be happy about it: '%s'" % visitor.get_bubble_text())
	main.simulation.stop_test()
	# A second success adds nothing new and says nothing more.
	unlocked.clear()
	main.simulation.start_test()
	for i: int in 60 * 30:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			break
	runner.check(unlocked.is_empty(), "repeat successes don't unlock again")
	main.simulation.stop_test()
	main.free()


func test_themes_menu_hides_and_shows_and_remembers() -> void:
	var main: Main = await _main()
	main.progress.mark_completed(&"bridge_cart")
	main.game_menu.open()
	main.game_menu.get_button("ThemesButton").pressed.emit()
	runner.check(main.zones_menu.is_open(), "Island themes should open from the menu")
	runner.check(main.zones_menu.get_button("Toggle_waterway") != null, "added themes get a show/hide button")
	runner.check(main.zones_menu.get_button("Toggle_festival_park") == null, "locked themes don't")
	var locked_text: String = ""
	for label: Node in main.zones_menu.find_child("Row_festival_park", true, false).find_children("*", "Label", true, false):
		locked_text += (label as Label).text
	runner.check(locked_text.contains("The long crossing") and locked_text.contains("Optional"), "locked themes say how, in words: '%s'" % locked_text)
	main.zones_menu.get_button("Toggle_waterway").pressed.emit()
	await _frames(1)
	runner.check(main.zones.get_decor(&"waterway") == null, "hiding should remove the decorations")
	runner.check(main.zones_menu.get_button("Toggle_waterway").text.begins_with("Hidden"), "the button should say it's hidden")
	main.zones_menu.close()
	main.free()
	await _frames(2)
	var again: Main = await _main(true)
	runner.check(again.zones.get_decor(&"waterway") == null and again.zones.is_unlocked(again.zone_catalog.get_zone(&"waterway")),
		"hidden stays hidden after a restart, and still added")
	again.zones.set_shown(&"waterway", true)
	runner.check(again.zones.get_decor(&"waterway") != null, "showing brings it back")
	again.zones.set_shown(&"geargarden", true)
	runner.check(again.zones.get_decor(&"geargarden") == null, "a locked theme can't be forced on")
	again.free()
