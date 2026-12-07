class_name TutorialPanel
extends Control
## Shows the current tutorial step near the top of the screen, worded for the
## input method in use (touch, keyboard/mouse or controller). Hide tips and
## Skip work by touch and mouse here; controller players use the game menu.
## Buttons never take focus, like the rest of the HUD.

const MAX_WIDTH: float = 620.0
## Above this share of the free screen height the box goes compact (BUG-008).
const MAX_HEIGHT_SHARE: float = 0.3
const COMPACT_FONT_SIZE: int = 15

var _service: TutorialService
var _prompts: InputPrompts
var _hud: BuildHud
var _game_state: GameState
var _panel: PanelContainer
var _counter: Label
var _text: Label
var _hide_button: Button
var _skip_button: Button
var _close_button: Button
var _show_button: Button
var _row: HBoxContainer
var _mini_hide_button: Button
var _mini_close_button: Button
var _compact: bool = false


## Sits at the top of the screen area the HUD leaves free, and hides while a menu is open.
func setup(service: TutorialService, prompts: InputPrompts, hud: BuildHud, game_state: GameState) -> void:
	_service = service
	_prompts = prompts
	_hud = hud
	_game_state = game_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	service.step_changed.connect(func(_i: int, _s: TutorialStep) -> void: _refresh())
	service.visibility_changed.connect(func(_shown: bool) -> void: _refresh())
	service.ended.connect(func(_skipped: bool) -> void: _refresh())
	prompts.device_changed.connect(func(_d: InputPrompts.Device) -> void: _refresh())
	game_state.mode_changed.connect(func(_a: GameState.Mode, _b: GameState.Mode) -> void: _refresh())
	hud.layout_changed.connect(_layout)
	_layout()
	_refresh()


func get_text() -> String:
	return _text.text


## True when the box uses its small layout because the screen is crowded.
func is_compact() -> bool:
	return _compact


func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TutorialBox"
	_panel.theme_type_variation = &"TipPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_counter = Label.new()
	_counter.name = "CounterLabel"
	_counter.add_theme_font_size_override("font_size", 16)
	box.add_child(_counter)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 8)
	box.add_child(body)
	_text = Label.new()
	_text.name = "StepLabel"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_text)
	# Compact layout: one small button beside the text instead of a button row.
	_mini_hide_button = _make_button("Hide", "MiniHideButton", func() -> void: _service.set_hidden(true))
	_mini_close_button = _make_button("OK", "MiniCloseButton", _service.dismiss)
	for button: Button in [_mini_hide_button, _mini_close_button]:
		button.custom_minimum_size = Vector2(72, 40)
		button.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.visible = false
		body.add_child(button)
	_row = HBoxContainer.new()
	var row: HBoxContainer = _row
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_hide_button = _make_button("Hide tips", "HideTipsButton", func() -> void: _service.set_hidden(true))
	_skip_button = _make_button("Skip tutorial", "SkipTutorialButton", _service.skip)
	_close_button = _make_button("Close", "CloseTutorialButton", _service.dismiss)
	for button: Button in [_hide_button, _skip_button, _close_button]:
		row.add_child(button)
	_show_button = _make_button("Show tips", "ShowTipsButton", func() -> void: _service.set_hidden(false))
	add_child(_show_button)


func _make_button(text: String, button_name: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(120, 48)
	button.pressed.connect(func() -> void: on_pressed.call())
	return button


## Top of the free area. If the box would take more than MAX_HEIGHT_SHARE of
## the free height (big interface on a short screen), it goes compact: no step
## counter, smaller text, one small Hide (or OK) button beside the text, and
## as wide as the free area allows. Skip is then in the game menu.
func _layout() -> void:
	var area: Rect2 = _hud.get_free_area()
	_set_compact(false)
	var width: float = minf(MAX_WIDTH, area.size.x)
	_fit(width)
	if _panel.get_combined_minimum_size().y > area.size.y * MAX_HEIGHT_SHARE:
		_set_compact(true)
		width = area.size.x
		_fit(width)
	_panel.position = Vector2(area.get_center().x - width / 2.0, area.position.y)
	_panel.size = Vector2(width, 0.0)
	_show_button.position = Vector2(area.get_center().x - 70.0, area.position.y)
	_show_button.size = Vector2(140.0, 48.0)


func _fit(width: float) -> void:
	var beside: float = _mini_hide_button.get_combined_minimum_size().x + 8.0 if _compact else 0.0
	var padding: float = _panel.get_theme_stylebox(&"panel").get_minimum_size().x
	_text.custom_minimum_size.x = maxf(width - padding - beside, 0.0)
	_panel.reset_size()


func _set_compact(compact: bool) -> void:
	_compact = compact
	_counter.visible = not compact
	_row.visible = not compact
	if compact:
		_text.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
		_text.add_theme_constant_override("line_spacing", 0)
	else:
		_text.remove_theme_font_size_override("font_size")
		_text.remove_theme_constant_override("line_spacing")
	_show_buttons_for_step()


func _show_buttons_for_step() -> void:
	var step: TutorialStep = _service.current_step() if _service else null
	var closing: bool = step != null and step.goal == &""
	_hide_button.visible = not closing
	_skip_button.visible = not closing
	_close_button.visible = closing
	_mini_hide_button.visible = _compact and not closing
	_mini_close_button.visible = _compact and closing


func _refresh() -> void:
	var step: TutorialStep = _service.current_step()
	var menu_open: bool = _game_state.mode == GameState.Mode.UI_FOCUS
	_panel.visible = _service.is_shown() and step != null and not menu_open
	_show_button.visible = _service.is_active() and _service.is_hidden() and not menu_open
	if step == null:
		return
	var touch: bool = _prompts.device == InputPrompts.Device.TOUCH and step.touch_text != ""
	_text.text = _prompts.fill(step.touch_text if touch else step.text)
	_layout.call_deferred()  # fit the new text
	_counter.text = "%s · step %d of %d" % [_service.definition.title, _service.get_step_index() + 1, _service.step_count()]
	_show_buttons_for_step()
