class_name SettingsMenu
extends ModalMenu
## Settings (WB-018): interface size, high contrast, reduced motion, camera,
## sound and control bindings. Everything works with touch, mouse and a
## controller (sliders move with left/right). Changes apply at once; sliders
## save when the menu closes, everything else saves straight away.

const LISTEN_SECONDS: float = 5.0

var _settings: SettingsService
var _message: Label
const TIME_NAMES: Dictionary = {"day": "Day", "golden": "Golden hour", "dusk": "Dusk"}

var _scale_button: Button
var _time_button: Button
var _toggles: Dictionary = {}  # key -> CheckButton
var _sliders: Dictionary = {}  # key -> HSlider
var _bind_buttons: Dictionary = {}  # "action|kind" -> Button
var _listen_action: StringName = &""
var _listen_kind: int = -1
var _listen_timer: Timer


func setup(game_state: GameState, settings: SettingsService) -> void:
	_settings = settings
	setup_menu(game_state, "Settings", 680.0, true)
	_listen_timer = Timer.new()
	_listen_timer.one_shot = true
	_listen_timer.wait_time = LISTEN_SECONDS
	_listen_timer.timeout.connect(func() -> void: _stop_listening("No change."))
	add_child(_listen_timer)
	_build_ui()
	settings.changed.connect(func(_key: StringName) -> void: _refresh())
	closed.connect(func() -> void:
		_stop_listening("")
		_settings.save_if_needed())


func is_listening() -> bool:
	return _listen_action != &""


func get_message() -> String:
	return _message.text


## Starts waiting for the next key/button for an action (also used by tests).
func listen_for(action: StringName, kind: InputRemap.Kind) -> void:
	_listen_action = action
	_listen_kind = kind
	_listen_timer.start()
	_message.text = ("Press a key or mouse button for %s (Esc to cancel)." if kind == InputRemap.Kind.KEYBOARD
		else "Press a controller button for %s (or wait to cancel).") % InputRemap.display_name(action)
	_refresh()


func _on_opening() -> void:
	_message.text = "Changes apply right away."
	_refresh()


func _build_ui() -> void:
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(close_button)
	_message = _make_label("")
	_message.name = "MessageLabel"
	_box.add_child(_message)

	_box.add_child(_make_label("Display", 24))
	_scale_button = _make_button("", "UiScaleButton", func() -> void: _settings.step_ui_scale(1))
	_box.add_child(_scale_button)
	_add_toggle(&"high_contrast", "High contrast")
	_add_toggle(&"reduced_motion", "Reduced motion")

	_box.add_child(_make_label("World", 24))
	_time_button = _make_button("", "TimeOfDayButton", func() -> void: _settings.step_time_of_day(1))
	_box.add_child(_time_button)
	_add_toggle(&"visitors", "Visitors come to see your builds")

	_box.add_child(_make_label("Camera", 24))
	_add_slider(&"look_sensitivity", "Look speed", 0.05)
	_add_toggle(&"invert_y", "Invert up/down")
	_add_toggle(&"mouse_orbit_toggle", "Mouse look: click to start/stop (no holding)")
	_add_slider(&"camera_distance", "Camera distance", 0.25)
	_add_toggle(&"follow_cart", "Camera follows the cart during tests")

	_box.add_child(_make_label("Sound", 24))
	_add_slider(&"volume_master", "Main volume", 0.05)
	_add_slider(&"volume_music", "Music", 0.05)
	_add_slider(&"volume_effects", "Effects", 0.05)
	_add_slider(&"volume_interface", "Interface sounds", 0.05)
	_add_toggle(&"captions", "Captions: show sounds as text")

	_box.add_child(_make_label("Controls", 24))
	_box.add_child(_make_label("Pick a binding, then press the new key or button. Menus always use the arrow keys / D-pad, Enter / A and Esc / B."))
	for action: StringName in InputRemap.action_names():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_box.add_child(row)
		var label := Label.new()
		label.text = InputRemap.display_name(action)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		for kind: InputRemap.Kind in [InputRemap.Kind.KEYBOARD, InputRemap.Kind.CONTROLLER]:
			var suffix: String = "key" if kind == InputRemap.Kind.KEYBOARD else "pad"
			var button := _make_button("", "Bind_%s_%s" % [action, suffix], listen_for.bind(action, kind))
			button.custom_minimum_size.x = 190.0
			button.clip_text = true
			row.add_child(button)
			_bind_buttons["%s|%d" % [action, kind]] = button
	_box.add_child(_make_button("Reset all settings", "ResetButton", func() -> void:
		_settings.reset_to_defaults()
		_message.text = "Everything is back to the defaults."))


func _add_toggle(key: StringName, text: String) -> void:
	var toggle := CheckButton.new()
	toggle.name = "Toggle_%s" % key
	toggle.text = text
	toggle.custom_minimum_size.y = BUTTON_SIZE.y
	toggle.toggled.connect(func(on: bool) -> void: _settings.set_value(key, on))
	_box.add_child(toggle)
	_toggles[key] = toggle


func _add_slider(key: StringName, text: String, step: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	var label := Label.new()
	label.name = "Label_%s" % key
	label.custom_minimum_size.x = 260.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = "Slider_%s" % key
	var spec: Array = SettingsService.SPEC[key]
	slider.min_value = spec[1]
	slider.max_value = spec[2]
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(300, BUTTON_SIZE.y)
	slider.focus_mode = Control.FOCUS_ALL
	slider.value_changed.connect(func(value: float) -> void: _settings.set_value(key, value, false))
	row.add_child(slider)
	_sliders[key] = {"slider": slider, "label": label, "text": text}


func _input(event: InputEvent) -> void:
	if not visible or not is_listening() or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).device == InputEvent.DEVICE_ID_EMULATION:
		return  # touch screens don't rebind
	if event is InputEventKey and KEY_ESCAPE in [(event as InputEventKey).physical_keycode, (event as InputEventKey).keycode]:
		get_viewport().set_input_as_handled()
		_stop_listening("No change.")
		return
	var binding: InputEvent = InputRemap.binding_from(event)
	if binding == null or InputRemap.kind_of(binding) != _listen_kind:
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _listen_action
	var refusal: String = _settings.rebind(action, binding)
	_stop_listening(refusal if refusal != "" else "%s is now %s." % [InputRemap.display_name(action), InputRemap.describe(binding)])


func _stop_listening(message: String) -> void:
	if not is_listening():
		return
	var button: Button = _bind_buttons.get("%s|%d" % [_listen_action, _listen_kind])
	_listen_action = &""
	_listen_kind = -1
	_listen_timer.stop()
	if message != "":
		_message.text = message
	_refresh()
	if button != null and visible:
		button.grab_focus()


func _refresh() -> void:
	_time_button.text = "Time of day: %s" % TIME_NAMES.get(str(_settings.get_value(&"time_of_day")), "Day")
	_scale_button.text = "Interface size: %d%%" % roundi(float(_settings.get_value(&"ui_scale")) * 100.0)
	for key: StringName in _toggles:
		(_toggles[key] as CheckButton).set_pressed_no_signal(bool(_settings.get_value(key)))
	for key: StringName in _sliders:
		var entry: Dictionary = _sliders[key]
		var value: float = float(_settings.get_value(key))
		(entry["slider"] as HSlider).set_value_no_signal(value)
		var shown: String = "%d%%" % roundi(value * 100.0) if String(key).begins_with("volume") or key == &"look_sensitivity" \
			else "%.1f m" % value
		(entry["label"] as Label).text = "%s: %s" % [entry["text"], shown]
	for id: String in _bind_buttons:
		var parts: PackedStringArray = id.split("|")
		var action := StringName(parts[0])
		var kind: int = int(parts[1])
		var button: Button = _bind_buttons[id]
		var listening: bool = action == _listen_action and kind == _listen_kind
		var icon: String = "Key: " if kind == InputRemap.Kind.KEYBOARD else "Pad: "
		button.text = "Press…" if listening else icon + InputRemap.describe_action(action, kind)
