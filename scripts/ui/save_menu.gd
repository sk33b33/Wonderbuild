class_name SaveMenu
extends Control
## Save/load menu: three slots plus the autosave. Opens with the Saves button
## or pause_menu (P / Start) outside a test; closes with Close, ui_cancel or
## pause_menu. While open the game is in UI_FOCUS, so building and walking
## stop, and buttons take controller focus (unlike the HUD buttons).

signal closed

var _save_service: SaveService
var _game_state: GameState
var _return_mode: GameState.Mode = GameState.Mode.EXPLORE
var _message: Label
var _rows: Dictionary = {}  # slot -> {label, load}
var _first_button: Button


func setup(save_service: SaveService, game_state: GameState) -> void:
	_save_service = save_service
	_game_state = game_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # blocks clicks to the world while open
	theme = Theme.new()
	theme.default_font_size = 22
	visible = false
	_build_ui()
	save_service.saved.connect(_on_result)
	save_service.loaded.connect(_on_result)


func is_open() -> bool:
	return visible


func open() -> bool:
	if visible or not _game_state.can_enter(GameState.Mode.UI_FOCUS):
		return false
	_return_mode = _game_state.mode
	_game_state.request_mode(GameState.Mode.UI_FOCUS)
	_message.text = "Pick a slot. Loading can be undone."
	_refresh()
	visible = true
	_first_button.grab_focus()
	return true


func close() -> void:
	if not visible:
		return
	visible = false
	_game_state.request_mode(_return_mode)
	closed.emit()


func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _unhandled_input(event: InputEvent) -> void:
	if _game_state == null:
		return
	if visible:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause_menu"):
			close()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause_menu") and not _game_state.is_testing():
		if open():
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(620, 0)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Saves"
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	_message = Label.new()
	_message.name = "MessageLabel"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_message)
	for slot: String in SaveService.slot_names() + PackedStringArray([SaveService.AUTOSAVE_SLOT]):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(label)
		if slot != SaveService.AUTOSAVE_SLOT:
			var save := _make_button("Save", "Save_%s" % slot, _save_service.save_to.bind(slot, ""))
			row.add_child(save)
			if _first_button == null:
				_first_button = save
		var load_button := _make_button("Load", "Load_%s" % slot, _load.bind(slot))
		row.add_child(load_button)
		_rows[slot] = {"label": label, "load": load_button}
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(close_button)


func _make_button(text: String, button_name: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = Vector2(110, 56)
	button.pressed.connect(func() -> void: on_pressed.call())
	return button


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
