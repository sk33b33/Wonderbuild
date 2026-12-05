class_name UndoRedoService
extends Node
## Command history for build edits, using Godot's UndoRedo. Every edit the
## player makes goes through here so it can be undone and redone.

signal history_changed
signal undone
signal redone

@export var max_steps: int = 100

var _construction: ConstructionService
var _history: UndoRedo = UndoRedo.new()


func setup(construction: ConstructionService) -> void:
	_construction = construction
	_history.max_steps = max_steps
	_history.version_changed.connect(func() -> void: history_changed.emit())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_history):
		_history.free()


## Places a new part and returns its instance id.
func place(part_id: StringName, at: Transform3D, action_name: String = "Place part") -> String:
	var state: Dictionary = {"instance_id": _construction.new_instance_id(), "part_id": part_id, "transform": at}
	_history.create_action(action_name)
	_history.add_do_method(_construction.restore_part_state.bind(state))
	_history.add_undo_method(_construction.remove_part.bind(state["instance_id"]))
	_history.commit_action()
	return state["instance_id"]


func remove(instance_id: String) -> bool:
	var state: Dictionary = _construction.capture_part_state(instance_id)
	if state.is_empty():
		return false
	_history.create_action("Delete part")
	_history.add_do_method(_construction.remove_part.bind(instance_id))
	_history.add_undo_method(_construction.restore_part_state.bind(state))
	_history.commit_action()
	return true


## Covers moving and rotating.
func move(instance_id: String, from: Transform3D, to: Transform3D, action_name: String = "Move part") -> bool:
	if not _construction.has_part(instance_id):
		return false
	_history.create_action(action_name)
	_history.add_do_method(_construction.move_part.bind(instance_id, to))
	_history.add_undo_method(_construction.move_part.bind(instance_id, from))
	_history.commit_action()
	return true


## Swaps the whole build for another (loading a save), as one undoable step.
func replace_build(new_states: Array[Dictionary], action_name: String = "Load build") -> void:
	var old_states: Array[Dictionary] = []
	for id: String in _construction.get_part_ids():
		old_states.append(_construction.capture_part_state(id))
	_history.create_action(action_name)
	_history.add_do_method(_construction.replace_all.bind(new_states))
	_history.add_undo_method(_construction.replace_all.bind(old_states))
	_history.commit_action()


func undo() -> bool:
	var ok: bool = _history.undo()
	if ok:
		undone.emit()
	return ok


func redo() -> bool:
	var ok: bool = _history.redo()
	if ok:
		redone.emit()
	return ok


func can_undo() -> bool:
	return _history.has_undo()


func can_redo() -> bool:
	return _history.has_redo()


func clear_history() -> void:
	_history.clear_history()
