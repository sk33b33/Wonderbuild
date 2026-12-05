extends RefCounted
## WB-015, WB-016: versioned blueprints, safe save slots, autosave and recovery.

const Helpers = preload("res://tests/test_helpers.gd")
const Fixture = preload("res://tests/build_fixture.gd")
const DIR: String = "user://test_saves_persistence"

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _part(id: String, part_id: String, origin: Array = [0, 0.5, 0], basis: Array = [1, 0, 0, 0, 1, 0, 0, 0, 1]) -> Dictionary:
	return {"instance_id": id, "part_id": part_id, "transform": basis + origin}


func test_blueprint_round_trip() -> void:
	var f := Fixture.new(runner)
	f.construction.add_part(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), "a")
	f.construction.add_part(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)), "b")
	f.construction.add_part(&"beam", Transform3D(Basis(Vector3.UP, deg_to_rad(45.0)), Vector3(4, 0.25, 2)), "c")
	var text: String = BlueprintSerializer.to_json(f.construction, "Tower")
	var data: Dictionary = JSON.parse_string(text)
	runner.check(int(data["schema_version"]) == BlueprintSerializer.SCHEMA_VERSION, "no schema version in the file")
	runner.check((data["connections"] as Array).size() == 1, "connections not saved")
	var result: BlueprintSerializer.LoadResult = BlueprintSerializer.parse(text)
	runner.check(result.ok and result.warnings.is_empty(), "round trip failed: %s %s" % [result.error, result.warnings])
	runner.check(result.display_name == "Tower" and result.parts.size() == 3 and result.connections.size() == 1, "content lost")
	var before: Dictionary = {}
	for id: String in f.construction.get_part_ids():
		before[id] = f.construction.get_part_transform(id)
	f.construction.replace_all(result.parts)
	for id: String in before:
		runner.check(f.construction.get_part_transform(id).is_equal_approx(before[id]), "%s transform changed in the round trip" % id)
	runner.check(f.construction.graph.are_connected("a", "b"), "connection not rebuilt after loading")
	f.free_all()


func test_bad_data_is_rejected_or_skipped() -> void:
	runner.check(not BlueprintSerializer.parse("not json {").ok, "garbage accepted")
	runner.check(not BlueprintSerializer.parse("[1, 2]").ok, "a JSON array accepted as a blueprint")
	runner.check(BlueprintSerializer.parse('{"parts": []}').error.contains("version"), "missing version accepted")
	runner.check(BlueprintSerializer.parse('{"schema_version": 99, "parts": []}').error.contains("newer"), "future version not explained")
	runner.check(not BlueprintSerializer.parse('{"schema_version": 1}').ok, "missing parts list accepted")
	runner.check(not BlueprintSerializer.parse("x".repeat(BlueprintSerializer.MAX_BYTES + 1)).ok, "oversized file accepted")
	var data: Dictionary = {"schema_version": 1, "parts": [
		_part("ok", "block"),
		_part("ok", "block", [3, 0.5, 0]),  # duplicate id
		_part("far", "block", [5000, 0, 0]),
		_part("scaled", "block", [0, 0.5, 4], [2, 0, 0, 0, 1, 0, 0, 0, 1]),
		{"instance_id": "short", "part_id": "block", "transform": [1, 2, 3]},
		"not a part",
		_part("ghost", "gear_v9", [6, 0.5, 0]),
	], "connections": [{"from_id": "ok", "to_id": "nobody", "connector_type": "structural"}]}
	var result: BlueprintSerializer.LoadResult = BlueprintSerializer.parse(JSON.stringify(data))
	runner.check(result.ok, "one bad part should not fail the whole load")
	runner.check(result.parts.size() == 2, "expected the good part and the unknown-id part, got %d" % result.parts.size())
	runner.check(result.warnings.size() == 6, "expected 6 warnings, got %s" % [result.warnings])
	var f := Fixture.new(runner)
	f.construction.replace_all(result.parts)
	runner.check(f.construction.get_definition("ghost").is_placeholder, "unknown part id should load as a placeholder")
	f.free_all()


func test_save_slots_and_safe_writes() -> void:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(runner, DIR)
	await _frames(5)
	var saves: SaveService = main.save_service
	runner.check(not saves.read("slot_1").ok and saves.read("slot_1").error == "Slot 1 is empty.", "missing slot not reported as empty")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 2)))
	runner.check(saves.save_to("slot_1")["ok"], "save failed")
	runner.check(not FileAccess.file_exists(saves.slot_path("slot_1") + ".tmp"), "temp file left behind")
	var first_save: String = FileAccess.get_file_as_string(saves.slot_path("slot_1"))
	main.undo_redo.place(&"pillar", Transform3D(Basis.IDENTITY, Vector3(3, 1, 2)))
	saves.save_to("slot_1")
	runner.check(FileAccess.get_file_as_string(saves.slot_path("slot_1") + ".bak") == first_save, "previous save not kept as backup")

	# A failed write must leave the last good save alone.
	var good: String = FileAccess.get_file_as_string(saves.slot_path("slot_1"))
	DirAccess.make_dir_recursive_absolute(saves.slot_path("slot_1") + ".tmp")  # blocks the temp file
	main.undo_redo.place(&"beam", Transform3D(Basis.IDENTITY, Vector3(-3, 0.25, 2)))
	var failed: Dictionary = saves.save_to("slot_1")
	runner.check(not failed["ok"] and (failed["message"] as String).contains("last save is safe"), "failed write not reported: %s" % failed)
	runner.check(FileAccess.get_file_as_string(saves.slot_path("slot_1")) == good, "a failed write damaged the last good save")
	DirAccess.remove_absolute(saves.slot_path("slot_1") + ".tmp")

	# Loading replaces the build as one undoable step.
	var parts_now: int = main.construction.part_count()
	var loaded: Dictionary = saves.load_into_build("slot_1")
	runner.check(loaded["ok"] and main.construction.part_count() == 3, "load did not restore the saved build: %s" % loaded)
	main.undo_redo.undo()
	runner.check(main.construction.part_count() == parts_now, "undo did not return to the build before loading")

	# A damaged main file falls back to the backup; damage both and nothing changes.
	_write(saves.slot_path("slot_1"), "{ broken")
	var fallback: BlueprintSerializer.LoadResult = saves.read("slot_1")
	runner.check(fallback.ok and fallback.warnings[0].contains("damaged"), "backup not used for a damaged save")
	_write(saves.slot_path("slot_1") + ".bak", "also broken")
	var count_before: int = main.construction.part_count()
	var refused: Dictionary = saves.load_into_build("slot_1")
	runner.check(not refused["ok"] and main.construction.part_count() == count_before, "a damaged save changed the build")
	runner.check(saves.get_slot_summary("slot_1")["text"] == "Slot 1: can't be read", "summary: %s" % saves.get_slot_summary("slot_1"))
	main.free()
	Helpers.clear_dir(DIR)


func test_autosave_and_startup_restore() -> void:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(runner, DIR)
	await _frames(5)
	var saves: SaveService = main.save_service
	runner.check(not saves.autosave_if_needed(), "autosaved with no changes")
	main.build_controller.perform(&"build_toggle")
	main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(2, 0.1, 2)))
	runner.check(saves.has_unsaved_changes(), "edit not noticed")
	main.simulation.start_test()
	saves._on_autosave_timer()
	runner.check(not saves.has_autosave(), "autosaved in the middle of a test")
	main.simulation.stop_test()
	main.build_controller.perform(&"build_toggle")  # leaving build mode
	runner.check(saves.has_autosave() and not saves.has_unsaved_changes(), "leaving build mode did not autosave")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(-2, 0.5, 2)))
	saves.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	runner.check(saves.read(SaveService.AUTOSAVE_SLOT).parts.size() == 2, "sending the app to the background did not autosave")
	main.free()
	var restored: Main = Helpers.spawn_main(runner, DIR, true)
	await _frames(2)
	runner.check(restored.construction.part_count() == 2, "the last build was not restored on start")
	runner.check(not restored.undo_redo.can_undo(), "start-up restore should not be undoable")
	restored.free()
	Helpers.clear_dir(DIR)


func test_save_menu_with_controller_focus() -> void:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(runner, DIR)
	await _frames(5)
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_START
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames()
	var game_menu: GameMenu = main.game_menu
	runner.check(game_menu.is_open() and main.game_state.mode == GameState.Mode.UI_FOCUS, "Start did not open the game menu")
	runner.check(not main.player.controls_enabled, "player still controllable with the menu open")
	runner.check(game_menu.get_button("ResumeButton").has_focus(), "Resume has no controller focus")
	game_menu.get_button("SavesMenuButton").pressed.emit()
	await _frames()
	var menu: SaveMenu = main.save_menu
	runner.check(menu.is_open() and not game_menu.is_open(), "Saves did not open the save menu")
	runner.check(menu.get_button("Save_slot_1").has_focus(), "first menu button has no controller focus")
	runner.check(menu.get_button("Load_slot_1").disabled, "Load enabled for an empty slot")
	menu.get_button("Save_slot_1").pressed.emit()
	runner.check(FileAccess.file_exists(main.save_service.slot_path("slot_1")), "Save button did not save")
	runner.check(not menu.get_button("Load_slot_1").disabled, "Load still disabled after saving")
	runner.check((menu.find_child("MessageLabel", true, false) as Label).text == "Saved to Slot 1.", "no save confirmation")
	pad.pressed = false
	Input.parse_input_event(pad)
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	Input.parse_input_event(back)
	await _frames()
	runner.check(not menu.is_open() and game_menu.is_open(), "B in the save menu should go back to the game menu")
	back.pressed = false
	Input.parse_input_event(back)
	await _frames()
	back.pressed = true
	Input.parse_input_event(back)
	await _frames()
	runner.check(not game_menu.is_open() and main.game_state.mode == GameState.Mode.EXPLORE and main.player.controls_enabled,
		"B did not close the menus and give control back")
	back.pressed = false
	Input.parse_input_event(back)
	await _frames()
	main.free()
	Helpers.clear_dir(DIR)
