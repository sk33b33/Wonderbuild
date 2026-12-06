class_name ProgressService
extends Node
## What the player has done, kept on this device only (user://progress.cfg,
## ConfigFile, versioned): finished challenges and the challenge picked last.
## Progress only ever adds optional things (challenges marked done, themed
## decorations); nothing in Creative building depends on it.
## A damaged or newer file is ignored (fresh progress), never a crash.

signal challenge_completed(challenge_id: StringName, first_time: bool)

const VERSION: int = 1

@export var progress_path: String = "user://progress.cfg"

var current_challenge: StringName = &""
var _completed: Dictionary = {}  # challenge id -> true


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


## Forgets everything (Settings → reset progress, and tests).
func reset() -> void:
	_completed.clear()
	current_challenge = &""
	save()


func load_progress() -> PackedStringArray:
	var warnings: PackedStringArray = []
	_completed.clear()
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
	file.set_value("progress", "current_challenge", String(current_challenge))
	var dir: String = progress_path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = file.save(progress_path)
	if err != OK:
		push_warning("Progress couldn't be saved (%s)." % error_string(err))
	return err == OK
