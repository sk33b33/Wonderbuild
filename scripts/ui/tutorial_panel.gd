class_name TutorialPanel
extends Control
## Shows the current tutorial step near the top of the screen, worded for the
## input method in use (touch, keyboard/mouse or controller). Hide tips and
## Skip work by touch and mouse here; controller players use the game menu.
## Buttons never take focus, like the rest of the HUD.

const MAX_WIDTH: float = 620.0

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


func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TutorialBox"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	_counter = Label.new()
	_counter.name = "CounterLabel"
	_counter.add_theme_font_size_override("font_size", 16)
	box.add_child(_counter)
	_text = Label.new()
	_text.name = "StepLabel"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_text)
	var row := HBoxContainer.new()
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


func _layout() -> void:
	var area: Rect2 = _hud.get_free_area()
	var width: float = minf(MAX_WIDTH, area.size.x)
	_text.custom_minimum_size.x = maxf(width - 24.0, 0.0)
	_panel.reset_size()
	_panel.position = Vector2(area.get_center().x - width / 2.0, area.position.y)
	_panel.size = Vector2(width, 0.0)
	_show_button.position = Vector2(area.get_center().x - 70.0, area.position.y)
	_show_button.size = Vector2(140.0, 48.0)


func _refresh() -> void:
	var step: TutorialStep = _service.current_step()
	var menu_open: bool = _game_state.mode == GameState.Mode.UI_FOCUS
	_panel.visible = _service.is_shown() and step != null and not menu_open
	_show_button.visible = _service.is_active() and _service.is_hidden() and not menu_open
	if step == null:
		return
	var touch: bool = _prompts.device == InputPrompts.Device.TOUCH and step.touch_text != ""
	_text.text = _prompts.fill(step.touch_text if touch else step.text)
	_panel.reset_size.call_deferred()  # shrink to the new text
	_counter.text = "%s · step %d of %d" % [_service.definition.title, _service.get_step_index() + 1, _service.step_count()]
	var closing: bool = step.goal == &""
	_hide_button.visible = not closing
	_skip_button.visible = not closing
	_close_button.visible = closing
