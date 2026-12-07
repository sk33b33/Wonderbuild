class_name ModalMenu
extends Control
## Base for full-screen menus (saves, game menu, settings, help). While open the
## game is in UI_FOCUS, so building and walking stop. Buttons take controller
## and keyboard focus (unlike HUD buttons); ui_cancel or pause_menu closes the
## menu and returns to the mode it was opened from. Built in code.

signal opened
signal closed

## Space kept round scrolled buttons for the focus ring (UiTheme draws it 7 px outside).
const FOCUS_ROOM: float = 10.0
const BUTTON_SIZE: Vector2 = Vector2(110, 56)

var _game_state: GameState
var _return_mode: GameState.Mode = GameState.Mode.EXPLORE
## Column the subclass fills with its content.
var _box: VBoxContainer
var _title_label: Label
## Menu to go back to when this one closes (set by open_from).
var _parent_menu: ModalMenu
var _scroll: ScrollContainer
var _scroll_width: float = 0.0
var _tall: bool = false
var _confirm_buttons: Array[Button] = []


func setup_menu(game_state: GameState, title: String, width: float = 620.0, scrolling: bool = false) -> void:
	_game_state = game_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # blocks clicks to the world while open
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.07, 0.15, 0.5)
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
	_title_label.theme_type_variation = &"MenuTitle"
	outer.add_child(_title_label)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.custom_minimum_size.x = width
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Every menu scrolls when it is taller than the screen (phones, big interface sizes).
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_width = width + 24.0 + FOCUS_ROOM * 2.0
	_tall = scrolling
	outer.add_child(_scroll)
	# Room round the buttons so the focus ring isn't cut off by the scroll area.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, int(FOCUS_ROOM))
	_scroll.add_child(pad)
	pad.add_child(_box)
	_box.minimum_size_changed.connect(_fit_to_screen)
	get_viewport().size_changed.connect(_fit_to_screen)
	_fit_to_screen()


## Tall menus (scrolling = true) get up to 420 px even if their content is
## short; every menu is capped at what fits on the screen under the title.
func _fit_to_screen() -> void:
	if _scroll == null or not is_inside_tree():
		return
	var screen: float = get_viewport().get_visible_rect().size.y
	var room: float = maxf(screen - _title_label.get_combined_minimum_size().y - 64.0, 120.0)
	var wanted: float = _box.get_combined_minimum_size().y + FOCUS_ROOM * 2.0
	if _tall:
		wanted = maxf(wanted, 420.0)
	_scroll.custom_minimum_size = Vector2(_scroll_width, minf(wanted, room))


## Two presses to do something that changes a lot (it can still be undone or
## is harmless, but shouldn't happen by accident). The first press asks.
func _make_confirm_button(text: String, confirm_text: String, button_name: String, on_confirmed: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.set_meta(&"wb_text", text)
	button.pressed.connect(func() -> void:
		if button.get_meta(&"wb_armed", false):
			_disarm(button)
			on_confirmed.call()
		else:
			button.set_meta(&"wb_armed", true)
			button.theme_type_variation = &"ConfirmArmed"
			button.text = confirm_text)
	_confirm_buttons.append(button)
	return button


func _disarm(button: Button) -> void:
	button.set_meta(&"wb_armed", false)
	button.theme_type_variation = &""
	button.text = button.get_meta(&"wb_text")


func is_open() -> bool:
	return visible


func open() -> bool:
	if visible or _game_state == null or not _game_state.can_enter(GameState.Mode.UI_FOCUS):
		return false
	_return_mode = _game_state.mode
	_game_state.request_mode(GameState.Mode.UI_FOCUS)
	for button: Button in _confirm_buttons:
		_disarm(button)
	_on_opening()
	visible = true
	_fit_to_screen()
	_scroll.scroll_vertical = 0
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
