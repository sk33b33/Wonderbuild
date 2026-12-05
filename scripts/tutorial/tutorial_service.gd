class_name TutorialService
extends Node
## Runs a TutorialDefinition (WB-017): shows one step at a time and moves on
## when the player does what the step asks, watched through the game's own
## signals. It never blocks anything: the player can hide it (pause), skip
## it or replay it any time from the menu. Finishing or skipping is
## remembered in the settings, so it only starts by itself the first time.

signal step_changed(index: int, step: TutorialStep)
signal visibility_changed(shown: bool)
signal ended(skipped: bool)

var definition: TutorialDefinition

var _settings: SettingsService
var _game_state: GameState
var _construction: ConstructionService
var _active: bool = false
var _hidden: bool = false
var _index: int = -1
var _links_at_step_start: int = 0


func setup(tutorial: TutorialDefinition, settings: SettingsService, game_state: GameState,
		construction: ConstructionService, undo_redo: UndoRedoService) -> void:
	definition = tutorial
	_settings = settings
	_game_state = game_state
	_construction = construction
	if tutorial != null:
		for problem: String in tutorial.validate():
			push_warning("Tutorial: %s" % problem)
	game_state.mode_changed.connect(_on_mode_changed)
	construction.part_added.connect(func(_id: String) -> void: _reached(&"part_placed"))
	construction.connections_changed.connect(_on_connections_changed)
	undo_redo.undone.connect(func() -> void: _reached(&"undone"))


func is_active() -> bool:
	return _active


## True while active and not hidden by the player.
func is_shown() -> bool:
	return _active and not _hidden


func is_hidden() -> bool:
	return _hidden


func get_step_index() -> int:
	return _index


func step_count() -> int:
	return definition.steps.size() if definition != null else 0


func current_step() -> TutorialStep:
	return definition.steps[_index] if _active and _index >= 0 and _index < step_count() else null


## Starts the tutorial from the first step if the player hasn't finished it.
func start_if_new() -> bool:
	if _settings.get_value(&"tutorial_done"):
		return false
	start()
	return true


## (Re)starts from the first step.
func start() -> void:
	if step_count() == 0:
		return
	_active = true
	_set_hidden(false)
	_go_to(0)


func skip() -> void:
	if not _active:
		return
	_finish(true)


## Ends the closing message (the last step has no goal).
func dismiss() -> void:
	if _active and current_step() != null and current_step().goal == &"":
		_finish(false)


## Hides the tips without losing the place (the tutorial "pause").
func set_hidden(hidden: bool) -> void:
	if _active:
		_set_hidden(hidden)


func _set_hidden(hidden: bool) -> void:
	if hidden == _hidden:
		return
	_hidden = hidden
	visibility_changed.emit(not hidden)


func _go_to(index: int) -> void:
	_index = index
	_links_at_step_start = _construction.graph.link_count()
	var step: TutorialStep = current_step()
	if step.goal == &"":
		# Reaching the closing message counts as finishing.
		_settings.set_value(&"tutorial_done", true)
	step_changed.emit(index, step)
	if _already_done(step.goal):
		_advance_from.call_deferred(index)


func _advance_from(index: int) -> void:
	if _active and _index == index and index + 1 < step_count():
		_go_to(index + 1)


func _already_done(goal: StringName) -> bool:
	match goal:
		&"entered_build":
			return _game_state.is_building()
	return false


func _reached(goal: StringName) -> void:
	if not _active or _hidden:
		return
	var step: TutorialStep = current_step()
	if step == null or step.goal != goal:
		return
	if _index + 1 < step_count():
		_go_to(_index + 1)
	else:
		_finish(false)


func _finish(skipped: bool) -> void:
	_active = false
	_index = -1
	_settings.set_value(&"tutorial_done", true)
	ended.emit(skipped)


func _on_connections_changed() -> void:
	if _construction.graph.link_count() > _links_at_step_start:
		_reached(&"parts_connected")


func _on_mode_changed(previous: GameState.Mode, current: GameState.Mode) -> void:
	var step_before: TutorialStep = current_step()
	if current == GameState.Mode.BUILD:
		_reached(&"entered_build")
	if current == GameState.Mode.SIMULATE and previous != GameState.Mode.PAUSED:
		_reached(&"test_started")
	var was_testing: bool = previous == GameState.Mode.SIMULATE or previous == GameState.Mode.PAUSED
	if was_testing and (current == GameState.Mode.BUILD or current == GameState.Mode.EXPLORE):
		_reached(&"test_stopped")
	# The closing message goes away once the player gets on with building.
	if step_before != null and step_before.goal == &"" and current_step() == step_before \
			and current != GameState.Mode.UI_FOCUS and previous != GameState.Mode.UI_FOCUS:
		dismiss()
