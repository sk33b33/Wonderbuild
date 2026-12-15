class_name IntroScreen
extends Control
## Start-up sequence: a few logo slides that fade in and out, then the
## WonderBuild title picture with a "tap to start" prompt. Any tap, click,
## key or button skips the current slide. Pure tweens; no per-frame work.

signal entered
signal finished

const SLIDES: Array[Dictionary] = [
	{"path": "res://assets/intro/studio_logo.jpg", "back": Color(0, 0, 0), "soft_edges": false, "width": 0.24},
	{"path": "res://assets/intro/godot_logo.jpg", "back": Color(0.263, 0.271, 0.463), "soft_edges": true},
	{"path": "res://assets/intro/claude_logo.jpg", "back": Color(0.035, 0.055, 0.067), "soft_edges": true},
]
const TITLE_PATH: String = "res://assets/intro/title_wonderbuild.jpg"
const BACKDROP_SHADER: Shader = preload("res://shaders/intro_backdrop.gdshader")

const FADE_IN: float = 0.7
const HOLD: float = 1.5
const FADE_OUT: float = 0.6
const TITLE_FADE_IN: float = 0.9
const ENTER_FADE: float = 0.5
## Ignores presses this soon after a slide starts, so one tap never skips two.
const DEBOUNCE: float = 0.25

var reduced_motion: bool = false
var input_prompts: InputPrompts

var _index: int = -1
var _on_title: bool = false
var _done: bool = false
var _ready_for_input_at: int = 0
var _tween: Tween
var _pulse_tween: Tween

var _back: ColorRect
var _backdrop: TextureRect
var _picture: TextureRect
var _prompt_panel: PanelContainer
var _prompt: Label
var _version: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_back = ColorRect.new()
	_back.color = Color.BLACK
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)

	_backdrop = TextureRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = false
	add_child(_backdrop)

	_picture = TextureRect.new()
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.modulate.a = 0.0
	add_child(_picture)

	_prompt_panel = PanelContainer.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(UiTheme.PANEL.r, UiTheme.PANEL.g, UiTheme.PANEL.b, 0.94)
	plate.border_color = UiTheme.ACCENT_EDGE
	plate.set_border_width_all(UiTheme.EDGE)
	plate.set_corner_radius_all(UiTheme.RADIUS * 2)
	plate.content_margin_left = 36.0
	plate.content_margin_right = 36.0
	plate.content_margin_top = 14.0
	plate.content_margin_bottom = 16.0
	_prompt_panel.add_theme_stylebox_override(&"panel", plate)
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.modulate.a = 0.0
	_prompt_panel.visible = false
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override(&"font_size", 34)
	_prompt.add_theme_color_override(&"font_color", UiTheme.ACCENT)
	_prompt_panel.add_child(_prompt)
	add_child(_prompt_panel)

	_version = Label.new()
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_version.modulate = Color(1, 1, 1, 0.0)
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_version.visible = false
	add_child(_version)

	if input_prompts:
		input_prompts.device_changed.connect(func(_d: InputPrompts.Device) -> void: _refresh_prompt())
	_refresh_prompt()
	_show_slide(0)


func is_on_title() -> bool:
	return _on_title


func is_done() -> bool:
	return _done


## Skips the current slide, or enters the game when the title is showing.
func advance() -> void:
	if _done:
		return
	if _on_title:
		_enter()
	elif _index + 1 < SLIDES.size():
		_show_slide(_index + 1)
	else:
		_show_title()


func _input(event: InputEvent) -> void:
	if _done or not _is_press(event):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() < _ready_for_input_at:
		return
	advance()


func _is_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		# A touch also sends an emulated click; the touch event already counted.
		return click.pressed and click.device != InputEvent.DEVICE_ID_EMULATION
	if event is InputEventKey:
		var key: InputEventKey = event
		return key.pressed and not key.echo
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return false


func _scale() -> float:
	return 0.5 if reduced_motion else 1.0


func _show_slide(index: int) -> void:
	_index = index
	_kill_tween()
	var slide: Dictionary = SLIDES[index]
	_back.color = slide["back"]
	var art: Texture2D = load(slide["path"])
	# Logos on a flat colour just sit on that colour; a picture with its own
	# gradient (the Godot slide) gets a soft copy behind it so its edges blend.
	if slide["soft_edges"]:
		_set_backdrop(art, 1.0)
		_backdrop.modulate.a = 1.0
	else:
		_backdrop.visible = false
	_picture.texture = art
	_picture.modulate.a = 0.0
	_fit_picture(slide.get("width", 1.0))
	_ready_for_input_at = Time.get_ticks_msec() + int(DEBOUNCE * 1000.0)
	_tween = create_tween()
	_tween.tween_property(_picture, "modulate:a", 1.0, FADE_IN * _scale())
	_tween.tween_interval(HOLD)
	_tween.tween_property(_picture, "modulate:a", 0.0, FADE_OUT * _scale())
	_tween.tween_callback(advance)


func _show_title() -> void:
	_on_title = true
	_kill_tween()
	var art: Texture2D = load(TITLE_PATH)
	_back.color = Color.BLACK
	_set_backdrop(art, 0.55)
	_backdrop.modulate.a = 0.0
	_picture.texture = art
	_picture.modulate.a = 0.0
	_fit_picture(1.0)
	_prompt_panel.visible = true
	_version.visible = true
	_ready_for_input_at = Time.get_ticks_msec() + int(DEBOUNCE * 1000.0)
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_picture, "modulate:a", 1.0, TITLE_FADE_IN * _scale())
	_tween.tween_property(_backdrop, "modulate:a", 1.0, TITLE_FADE_IN * _scale())
	_tween.chain().tween_property(_prompt_panel, "modulate:a", 1.0, 0.4 * _scale())
	_tween.parallel().tween_property(_version, "modulate:a", 0.7, 0.4 * _scale())
	_tween.chain().tween_callback(_start_pulse)


## Shows the picture whole, centred, within this fraction of the screen width.
func _fit_picture(width_fraction: float) -> void:
	_picture.anchor_left = 0.5 - width_fraction * 0.5
	_picture.anchor_right = 0.5 + width_fraction * 0.5
	_picture.offset_left = 0.0
	_picture.offset_right = 0.0


## The picture is always shown whole; this soft copy fills the rest of a wider
## or taller screen so no flat bars show beside it.
func _set_backdrop(art: Texture2D, dim: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = BACKDROP_SHADER
	material.set_shader_parameter(&"art", art)
	material.set_shader_parameter(&"dim", dim)
	_backdrop.material = material
	_backdrop.texture = art
	_backdrop.visible = true


func _start_pulse() -> void:
	if reduced_motion:
		return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_prompt_panel, "modulate:a", 0.55, 0.9).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_prompt_panel, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)


func _enter() -> void:
	_done = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_tween()
	entered.emit()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, ENTER_FADE * _scale())
	_tween.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _kill_tween() -> void:
	if _tween:
		_tween.kill()
	if _pulse_tween:
		_pulse_tween.kill()
		_pulse_tween = null


func _refresh_prompt() -> void:
	if _prompt == null:
		return
	var device: InputPrompts.Device = input_prompts.device if input_prompts else InputPrompts.Device.KEYBOARD
	match device:
		InputPrompts.Device.TOUCH:
			_prompt.text = "Tap to start"
		InputPrompts.Device.CONTROLLER:
			_prompt.text = "Press any button to start"
		_:
			_prompt.text = "Click or press any key to start"
