class_name ModalMenu
extends Control
## Base for full-screen menus (saves, game menu, settings, help). While open the
## game is in UI_FOCUS, so building and walking stop. Buttons take controller
## and keyboard focus (unlike HUD buttons); ui_cancel or pause_menu closes the
## menu and returns to the mode it was opened from. Built in code.

signal opened
signal closed

const BUTTON_SIZE: Vector2 = Vector2(110, 56)

var _game_state: GameState
var _return_mode: GameState.Mode = GameState.Mode.EXPLORE
## Column the subclass fills with its content.
var _box: VBoxContainer
var _title_label: Label
## Menu to go back to when this one closes (set by open_from).
var _parent_menu: ModalMenu


func setup_menu(game_state: GameState, title: String, width: float = 620.0, scrolling: bool = false) -> void:
	_game_state = game_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # blocks clicks to the world while open
	visible = false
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
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	panel.add_child(outer)
	_title_label = Label.new()
	_title_label.text = title
	_title_label.add_theme_font_size_override("font_size", 30)
	outer.add_child(_title_label)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.custom_minimum_size.x = width
	if scrolling:
		var scroll := ScrollContainer.new()
		scroll.name = "Scroll"
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(width + 24.0, 420.0)
		outer.add_child(scroll)
		_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(_box)
	else:
		outer.add_child(_box)


func is_open() -> bool:
	return visible


func open() -> bool:
	if visible or _game_state == null or not _game_state.can_enter(GameState.Mode.UI_FOCUS):
		return false
	_return_mode = _game_state.mode
	_game_state.request_mode(GameState.Mode.UI_FOCUS)
	_on_opening()
	visible = true
	var first: Control = _first_focus()
	if first != null:
		first.grab_focus()
	opened.emit()
	return true


## Opens this menu in place of another; closing this one goes back to it.
func open_from(parent: ModalMenu) -> bool:
	if parent != null and parent.is_open():
		parent.close()
	if not open():
		return false
	_parent_menu = parent
	return true


func close() -> void:
	if not visible:
		return
	visible = false
	_game_state.request_mode(_return_mode)
	closed.emit()
	var parent: ModalMenu = _parent_menu
	_parent_menu = null
	if parent != null:
		parent.open()


## The mode the menu returns to when closed.
func get_return_mode() -> GameState.Mode:
	return _return_mode


func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause_menu"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		# Nothing behind an open menu reacts to buttons (BUG-002).
		get_viewport().set_input_as_handled()


## Called just before the menu shows; refresh content here.
func _on_opening() -> void:
	pass


## The control that gets focus when the menu opens.
func _first_focus() -> Control:
	for node: Node in _box.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.is_visible_in_tree() and not button.disabled:
			return button
	return null


func _make_button(text: String, button_name: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.pressed.connect(func() -> void: on_pressed.call())
	return button


func _make_label(text: String, font_size: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	return label
