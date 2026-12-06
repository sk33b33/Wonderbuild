class_name ProgressService
extends Node
## What the player has done, kept on this device only (user://progress.cfg,
## ConfigFile, versioned): finished challenges, the challenge picked last and
## which themed-zone decorations the player hid.
## Progress only ever adds optional things (challenges marked done, themed
## decorations); nothing in Creative building depends on it.
## A damaged or newer file is ignored (fresh progress), never a crash.

signal challenge_completed(challenge_id: StringName, first_time: bool)
## Everything was forgotten (Challenges → Start over).
signal progress_reset

const VERSION: int = 1

@export var progress_path: String = "user://progress.cfg"

var current_challenge: StringName = &""
var _completed: Dictionary = {}  # challenge id -> true
var _hidden_zones: Dictionary = {}  # zone id -> true (decorations the player hid)


func is_completed(challenge_id: StringName) -> bool:
	return _completed.has(challenge_id)


func completed_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _completed:
		ids.append(id)
	return ids


func mark_completed(challenge_id: StringName) -> void:
	var first_time: bool = not _completed.has(challenge_id)
	_completed[challenge_id] = true
	if first_time:
		save()
	challenge_completed.emit(challenge_id, first_time)


func set_current_challenge(challenge_id: StringName) -> void:
	if challenge_id != current_challenge:
		current_challenge = challenge_id
		save()


func is_zone_hidden(zone_id: StringName) -> bool:
	return _hidden_zones.has(zone_id)


func set_zone_hidden(zone_id: StringName, hidden: bool) -> void:
	if hidden == _hidden_zones.has(zone_id):
		return
	if hidden:
		_hidden_zones[zone_id] = true
	else:
		_hidden_zones.erase(zone_id)
	save()


## Forgets finished challenges and hidden themes (Challenges → Start over).
## Keeps the challenge being played. Builds and settings are not touched.
func reset() -> void:
	_completed.clear()
	_hidden_zones.clear()
	save()
	progress_reset.emit()


func load_progress() -> PackedStringArray:
	var warnings: PackedStringArray = []
	_completed.clear()
	_hidden_zones.clear()
	current_challenge = &""
	if not FileAccess.file_exists(progress_path):
		return warnings
	var file := ConfigFile.new()
	var err: Error = file.load(progress_path)
	var version: Variant = file.get_value("meta", "version", 0) if err == OK else 0
	if err != OK or not file.has_section("meta") or not version is int or version > VERSION:
		warnings.append("Progress couldn't be read, so it starts fresh. Your builds are not affected.")
	else:
		var done: Variant = file.get_value("progress", "completed", [])
		if done is Array:
			for id: Variant in done:
				if id is String or id is StringName:
					_completed[StringName(id)] = true
		var hidden: Variant = file.get_value("progress", "hidden_zones", [])
		if hidden is Array:
			for id: Variant in hidden:
				if id is String or id is StringName:
					_hidden_zones[StringName(id)] = true
		var current: Variant = file.get_value("progress", "current_challenge", "")
		if current is String or current is StringName:
			current_challenge = StringName(current)
	for warning: String in warnings:
		push_warning(warning)
	return warnings


func save() -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	var done: Array[String] = []
	for id: StringName in _completed:
		done.append(String(id))
	file.set_value("progress", "completed", done)
	var hidden: Array[String] = []
	for id: StringName in _hidden_zones:
		hidden.append(String(id))
	file.set_value("progress", "hidden_zones", hidden)
	file.set_value("progress", "current_challenge", String(current_challenge))
	var dir: String = progress_path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = file.save(progress_path)
	if err != OK:
		push_warning("Progress couldn't be saved (%s)." % error_string(err))
	return err == OK
