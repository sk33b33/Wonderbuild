class_name SaveService
extends Node
## Save slots and autosave under user:// (SYSTEM_SPECS/SAVE_LOAD.md).
##
## Writing is careful: the new file goes to "<slot>.tmp", is read back and
## checked, then the old file becomes "<slot>.bak" and the new one takes its
## place. A failed or damaged write never replaces the last good save, and a
## damaged main file falls back to its backup when loading.
## Autosave runs every AUTOSAVE_SECONDS while there are unsaved changes (not
## during a test run), when going from building back to exploring, and when the app is sent to the
## background or closed (important on Android).

signal saved(slot: String, ok: bool, message: String)
signal loaded(slot: String, ok: bool, message: String)

const SLOT_COUNT: int = 3
const AUTOSAVE_SLOT: String = "autosave"
const AUTOSAVE_SECONDS: float = 30.0

@export var save_directory: String = "user://saves"

var _construction: ConstructionService
var _game_state: GameState
var _undo_redo: UndoRedoService
var _dirty: bool = false
var _autosave_timer: Timer


func setup(construction: ConstructionService, game_state: GameState, undo_redo: UndoRedoService) -> void:
	_construction = construction
	_game_state = game_state
	_undo_redo = undo_redo
	for changed: Signal in [construction.part_added, construction.part_removed, construction.part_moved]:
		changed.connect(func(_id: String) -> void: _dirty = true)
	game_state.mode_changed.connect(_on_mode_changed)
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = AUTOSAVE_SECONDS
	_autosave_timer.timeout.connect(_on_autosave_timer)
	add_child(_autosave_timer)
	_autosave_timer.start()


static func slot_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for i: int in SLOT_COUNT:
		names.append("slot_%d" % (i + 1))
	return names


static func slot_label(slot: String) -> String:
	return "Autosave" if slot == AUTOSAVE_SLOT else "Slot %s" % slot.trim_prefix("slot_")


func slot_path(slot: String) -> String:
	return save_directory.path_join("%s.json" % slot)


func has_unsaved_changes() -> bool:
	return _dirty


## Writes the current build. Returns {ok, message}.
func save_to(slot: String, display_name: String = "") -> Dictionary:
	var path: String = slot_path(slot)
	var tmp: String = path + ".tmp"
	var outcome: Dictionary = _write_checked(tmp, BlueprintSerializer.to_json(_construction, display_name, slot))
	if not outcome["ok"]:
		DirAccess.remove_absolute(tmp)
		saved.emit(slot, false, outcome["message"])
		return outcome
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	var err: Error = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		# Put the previous save back where it was.
		if FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path):
			DirAccess.copy_absolute(path + ".bak", path)
		outcome = {"ok": false, "message": "Couldn't save (%s). Your last save is safe." % error_string(err)}
	else:
		outcome = {"ok": true, "message": "Saved to %s." % slot_label(slot)}
		_dirty = false  # every save holds the whole build
	saved.emit(slot, outcome["ok"], outcome["message"])
	return outcome


## Reads and checks a slot, falling back to its backup if the main file is damaged.
func read(slot: String) -> BlueprintSerializer.LoadResult:
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		var empty := BlueprintSerializer.LoadResult.new()
		empty.error = "%s is empty." % slot_label(slot)
		return empty
	var result: BlueprintSerializer.LoadResult = _read_file(path)
	if not result.ok and FileAccess.file_exists(path + ".bak"):
		var backup: BlueprintSerializer.LoadResult = _read_file(path + ".bak")
		if backup.ok:
			backup.warnings.insert(0, "The latest save was damaged, so the one before it was loaded.")
			return backup
	return result


## Loads a slot into the build. When undoable, Undo returns to the build before loading.
func load_into_build(slot: String, undoable: bool = true) -> Dictionary:
	var result: BlueprintSerializer.LoadResult = read(slot)
	if not result.ok:
		loaded.emit(slot, false, result.error)
		return {"ok": false, "message": result.error, "warnings": result.warnings}
	if undoable:
		_undo_redo.replace_build(result.parts, "Load %s" % slot_label(slot))
	else:
		_construction.replace_all(result.parts)
		_undo_redo.clear_history()
	var warnings: PackedStringArray = result.warnings.duplicate()
	for id: String in _construction.get_part_ids():
		if _construction.get_definition(id).is_placeholder:
			warnings.append("Some parts are missing from this version and show as \"?\" boxes.")
			break
	if result.connections.size() != _construction.graph.link_count():
		warnings.append("%d connection(s) in the save didn't line up and were skipped." % absi(result.connections.size() - _construction.graph.link_count()))
	for warning: String in warnings:
		push_warning("%s: %s" % [slot_label(slot), warning])
	_dirty = false
	var message: String = "Loaded %s (%d parts).%s" % [slot_label(slot), result.parts.size(), " Undo to go back." if undoable else ""]
	loaded.emit(slot, true, message)
	return {"ok": true, "message": message, "warnings": warnings}


## Short description for the save menu: {exists, ok, part_count, saved_unix, text}.
func get_slot_summary(slot: String) -> Dictionary:
	var result: BlueprintSerializer.LoadResult = read(slot)
	if not result.ok:
		var exists: bool = FileAccess.file_exists(slot_path(slot)) or FileAccess.file_exists(slot_path(slot) + ".bak")
		return {"exists": exists, "ok": false, "part_count": 0, "saved_unix": 0,
			"text": "%s: %s" % [slot_label(slot), "can't be read" if exists else "empty"]}
	var when: String = Time.get_datetime_string_from_unix_time(result.saved_unix, true) if result.saved_unix > 0 else "unknown time"
	return {"exists": true, "ok": true, "part_count": result.parts.size(), "saved_unix": result.saved_unix,
		"text": "%s: %d parts, %s" % [slot_label(slot), result.parts.size(), when]}


## Saves to the autosave slot if anything changed. Returns true if it saved.
func autosave_if_needed() -> bool:
	if not _dirty:
		return false
	return save_to(AUTOSAVE_SLOT)["ok"]


func has_autosave() -> bool:
	return read(AUTOSAVE_SLOT).ok


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		# The real parts never move during a test, so saving now is always safe.
		if _construction != null:
			autosave_if_needed()


func _on_autosave_timer() -> void:
	if not _game_state.is_testing():
		autosave_if_needed()


func _on_mode_changed(previous: GameState.Mode, current: GameState.Mode) -> void:
	# Starting a test doesn't save: the snapshot protects the build, and the
	# test shouldn't wait on a file write.
	if previous == GameState.Mode.BUILD and current == GameState.Mode.EXPLORE:
		autosave_if_needed()


func _write_checked(path: String, text: String) -> Dictionary:
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(save_directory)
	if dir_error != OK:
		return {"ok": false, "message": "Couldn't create the save folder (%s)." % error_string(dir_error)}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "message": "Couldn't write the save (%s). Your last save is safe." % error_string(FileAccess.get_open_error())}
	file.store_string(text)
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return {"ok": false, "message": "Couldn't finish writing the save. Your last save is safe."}
	if not _read_file(path).ok:
		return {"ok": false, "message": "The save didn't check out after writing. Your last save is safe."}
	return {"ok": true, "message": ""}


static func _read_file(path: String) -> BlueprintSerializer.LoadResult:
	if not FileAccess.file_exists(path):
		var missing := BlueprintSerializer.LoadResult.new()
		missing.error = "The save file is missing."
		return missing
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		var unreadable := BlueprintSerializer.LoadResult.new()
		unreadable.error = "The save file can't be opened."
		return unreadable
	if file.get_length() > BlueprintSerializer.MAX_BYTES:
		var too_big := BlueprintSerializer.LoadResult.new()
		too_big.error = "This file is too big to be a WonderBuild save."
		return too_big
	return BlueprintSerializer.parse(file.get_as_text())
