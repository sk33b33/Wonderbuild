class_name SaveMenu
extends ModalMenu
## Save/load menu: three slots plus the autosave. Opens from the Saves button
## or the game menu. Loading replaces the build as one undoable step.

var _save_service: SaveService
var _message: Label
var _rows: Dictionary = {}  # slot -> {label, load}


func setup(save_service: SaveService, game_state: GameState) -> void:
	_save_service = save_service
	setup_menu(game_state, "Saves")
	_build_ui()
	save_service.saved.connect(_on_result)
	save_service.loaded.connect(_on_result)


func _on_opening() -> void:
	_message.text = "Pick a slot. Loading can be undone."
	_refresh()


func _build_ui() -> void:
	_message = _make_label("")
	_message.name = "MessageLabel"
	_box.add_child(_message)
	for slot: String in SaveService.slot_names() + PackedStringArray([SaveService.AUTOSAVE_SLOT]):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_box.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(label)
		if slot != SaveService.AUTOSAVE_SLOT:
			row.add_child(_make_button("Save", "Save_%s" % slot, _save_service.save_to.bind(slot, "")))
		var load_button := _make_button("Load", "Load_%s" % slot, _load.bind(slot))
		row.add_child(load_button)
		_rows[slot] = {"label": label, "load": load_button}
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_box.add_child(close_button)


func _load(slot: String) -> void:
	var outcome: Dictionary = _save_service.load_into_build(slot)
	if outcome["ok"] and not (outcome["warnings"] as PackedStringArray).is_empty():
		_message.text = "%s %s" % [outcome["message"], (outcome["warnings"] as PackedStringArray)[0]]


func _on_result(_slot: String, _ok: bool, text: String) -> void:
	_message.text = text
	_refresh()


func _refresh() -> void:
	for slot: String in _rows:
		var summary: Dictionary = _save_service.get_slot_summary(slot)
		(_rows[slot]["label"] as Label).text = summary["text"]
		(_rows[slot]["load"] as Button).disabled = not summary["ok"]
