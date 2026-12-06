class_name ChallengeMenu
extends ModalMenu
## Lists every challenge with what it asks and whether it's done; any challenge
## can be picked at any time (nothing is locked). Picking one keeps the
## player's build: challenges only change the flag and the extra ground.

## Emitted with the picked challenge's id; Main switches to it.
signal challenge_picked(challenge_id: StringName)

var _catalog: ChallengeCatalog
var _progress: ProgressService
var _evaluator: ChallengeEvaluator
var _list: VBoxContainer


func setup(game_state: GameState, catalog: ChallengeCatalog, progress: ProgressService, evaluator: ChallengeEvaluator) -> void:
	_catalog = catalog
	_progress = progress
	_evaluator = evaluator
	setup_menu(game_state, "Challenges", 640.0, true)
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(close_button)
	_box.add_child(_make_label("Pick any challenge. Your build stays as it is, and every challenge has many ways to solve it."))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_box.add_child(_list)
	var reset := _make_confirm_button("Start over: clear all Done marks", "Press again: clear Done marks and added themes",
		"ResetProgressButton", func() -> void:
			_progress.reset()
			_on_opening())
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(reset)
	_box.add_child(_make_label("Starting over keeps your build and settings. Themes come back as you finish challenges again."))


func _on_opening() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for challenge: ChallengeDefinition in _catalog.challenges:
		var current: bool = _evaluator.challenge == challenge
		var done: bool = _progress.is_completed(challenge.challenge_id)
		var row := VBoxContainer.new()
		row.name = "Row_%s" % challenge.challenge_id
		var status: String = ("  ✓ Done" if done else "") + ("  (playing now)" if current else "")
		row.add_child(_make_label(challenge.title + status, 22))
		row.add_child(_make_label(challenge.description))
		var pick := _make_button("Playing" if current else "Play this", "Pick_%s" % challenge.challenge_id,
			_pick.bind(challenge.challenge_id))
		pick.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pick.custom_minimum_size.x = 160.0
		row.add_child(pick)
		_list.add_child(row)


func _pick(challenge_id: StringName) -> void:
	_parent_menu = null  # straight back to playing, not to the game menu
	close()
	challenge_picked.emit(challenge_id)
