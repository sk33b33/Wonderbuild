class_name InputRemap
extends RefCounted
## Rebinding for the gameplay input actions (WB-018). Each action has a
## keyboard/mouse binding and a controller binding; changing one replaces the
## first event of that kind and keeps the others (so W still leaves the arrow
## keys alone). Menu actions (ui_*) are never rebindable, so menus always work.
## Bindings are stored as plain dictionaries of numbers, never as objects, so a
## settings file can't create anything but input events.

enum Kind { KEYBOARD, CONTROLLER }

## Rebindable actions in the order the Controls list shows them, with their names.
const ACTIONS: Array[Array] = [
	[&"move_forward", "Move forward"], [&"move_back", "Move back"],
	[&"move_left", "Move left"], [&"move_right", "Move right"],
	[&"look_left", "Look left"], [&"look_right", "Look right"],
	[&"look_up", "Look up"], [&"look_down", "Look down"],
	[&"camera_orbit", "Turn camera (mouse)"], [&"jump", "Jump"],
	[&"build_toggle", "Build mode"], [&"build_place", "Place"],
	[&"build_cancel", "Cancel / back"], [&"build_rotate_left", "Turn part left"],
	[&"build_rotate_right", "Turn part right"], [&"build_delete", "Delete"],
	[&"build_undo", "Undo"], [&"build_redo", "Redo"],
	[&"build_prev_part", "Previous part"], [&"build_next_part", "Next part"],
	[&"build_snap_toggle", "Grid on/off"], [&"build_tool_toggle", "Place / Select tool"],
	[&"build_move", "Move part"], [&"build_duplicate", "Copy part"],
	[&"simulate_toggle", "Start / stop test"], [&"pause_menu", "Pause / menu"],
	[&"sim_slow_motion", "Slow motion"],
]

## Friendlier names than OS.get_keycode_string gives for some keys.
const KEY_NAMES: Dictionary = {
	KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_ESCAPE: "Esc", KEY_DELETE: "Delete",
	KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'",
	KEY_MINUS: "-", KEY_EQUAL: "=", KEY_QUOTELEFT: "`", KEY_BACKSLASH: "\\",
}

## Defaults from project.godot, captured before any change.
static var _defaults: Dictionary = {}  # action -> Array[InputEvent]


static func action_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for entry: Array in ACTIONS:
		names.append(entry[0])
	return names


static func display_name(action: StringName) -> String:
	for entry: Array in ACTIONS:
		if entry[0] == action:
			return entry[1]
	return String(action)


static func capture_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action: StringName in action_names():
		var copies: Array[InputEvent] = []
		for event: InputEvent in InputMap.action_get_events(action):
			copies.append(event.duplicate())
		_defaults[action] = copies


static func reset_all() -> void:
	capture_defaults()
	for action: StringName in _defaults:
		InputMap.action_erase_events(action)
		for event: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, event.duplicate())


static func kind_of(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return Kind.KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return Kind.CONTROLLER
	return -1


static func events_of_kind(action: StringName, kind: Kind) -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if kind_of(event) == kind:
			result.append(event)
	return result


## Turns a pressed event into a clean binding, or null if it can't be one.
static func binding_from(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code == KEY_NONE or code in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
			return null
		var clean := InputEventKey.new()
		clean.physical_keycode = code
		clean.ctrl_pressed = key.ctrl_pressed
		clean.shift_pressed = key.shift_pressed
		clean.alt_pressed = key.alt_pressed
		return clean
	if event is InputEventMouseButton:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (event as InputEventMouseButton).button_index
		return mouse
	if event is InputEventJoypadButton:
		var button := InputEventJoypadButton.new()
		button.button_index = (event as InputEventJoypadButton).button_index
		button.device = -1
		return button
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < 0.6:
			return null
		var axis := InputEventJoypadMotion.new()
		axis.axis = motion.axis
		axis.axis_value = signf(motion.axis_value)
		axis.device = -1
		return axis
	return null


## Another rebindable action already using this binding, or &"" if none.
static func conflict(action: StringName, binding: InputEvent) -> StringName:
	for other: StringName in action_names():
		if other == action:
			continue
		for event: InputEvent in InputMap.action_get_events(other):
			if _same(event, binding):
				return other
	return &""


## Replaces the first binding of the binding's kind. Returns "" or a reason it was refused.
static func rebind(action: StringName, binding: InputEvent) -> String:
	if not InputMap.has_action(action) or not action in action_names():
		return "That action can't be changed."
	var kind: int = kind_of(binding)
	if kind < 0:
		return "That input can't be used."
	var other: StringName = conflict(action, binding)
	if other != &"":
		return "%s is already used for %s." % [describe(binding), display_name(other)]
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	var replaced: bool = false
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		if not replaced and kind_of(event) == kind:
			InputMap.action_add_event(action, binding)
			replaced = true
		else:
			InputMap.action_add_event(action, event)
	if not replaced:
		InputMap.action_add_event(action, binding)
	return ""


## Bindings that differ from the defaults, for the settings file.
static func to_save_data() -> Dictionary:
	capture_defaults()
	var data: Dictionary = {}
	for action: StringName in action_names():
		var current: Array = InputMap.action_get_events(action).map(event_to_dict)
		var defaults: Array = (_defaults[action] as Array).map(event_to_dict)
		if current != defaults:
			data[String(action)] = current
	return data


## Applies saved bindings; skips anything unknown or malformed. Returns warnings.
static func apply_save_data(data: Dictionary) -> PackedStringArray:
	capture_defaults()
	var warnings: PackedStringArray = []
	for key: Variant in data:
		var action := StringName(str(key))
		if not action in action_names() or not data[key] is Array:
			warnings.append("Ignored saved controls for '%s'." % str(key))
			continue
		var events: Array[InputEvent] = []
		for entry: Variant in data[key]:
			var event: InputEvent = dict_to_event(entry)
			if event == null:
				warnings.append("Ignored a damaged control for %s." % display_name(action))
			else:
				events.append(event)
		if events.is_empty():
			continue  # never leave an action with no binding at all
		InputMap.action_erase_events(action)
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)
	return warnings


static func event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		return {"type": "key", "code": int(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode),
			"physical": key.physical_keycode != KEY_NONE, "ctrl": key.ctrl_pressed, "shift": key.shift_pressed, "alt": key.alt_pressed}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button": int((event as InputEventMouseButton).button_index)}
	if event is InputEventJoypadButton:
		return {"type": "pad_button", "button": int((event as InputEventJoypadButton).button_index)}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return {"type": "pad_axis", "axis": int(motion.axis), "sign": 1 if motion.axis_value >= 0.0 else -1}
	return {}


static func dict_to_event(data: Variant) -> InputEvent:
	if not data is Dictionary:
		return null
	var d: Dictionary = data
	match str(d.get("type", "")):
		"key":
			var code: int = int(d.get("code", 0))
			if code <= 0 or code > 0x7FFFFFF:
				return null
			var key := InputEventKey.new()
			if bool(d.get("physical", true)):
				key.physical_keycode = code as Key
			else:
				key.keycode = code as Key
			key.ctrl_pressed = bool(d.get("ctrl", false))
			key.shift_pressed = bool(d.get("shift", false))
			key.alt_pressed = bool(d.get("alt", false))
			return key
		"mouse":
			var button: int = int(d.get("button", 0))
			if button < 1 or button > 9:
				return null
			var mouse := InputEventMouseButton.new()
			mouse.button_index = button as MouseButton
			return mouse
		"pad_button":
			var index: int = int(d.get("button", -1))
			if index < 0 or index >= JOY_BUTTON_SDL_MAX:
				return null
			var pad := InputEventJoypadButton.new()
			pad.button_index = index as JoyButton
			pad.device = -1
			return pad
		"pad_axis":
			var axis: int = int(d.get("axis", -1))
			if axis < 0 or axis >= JOY_AXIS_SDL_MAX:
				return null
			var motion := InputEventJoypadMotion.new()
			motion.axis = axis as JoyAxis
			motion.axis_value = 1.0 if int(d.get("sign", 1)) >= 0 else -1.0
			motion.device = -1
			return motion
	return null


## Short readable name for a binding, e.g. "Ctrl+Z", "Right mouse", "Pad A", "Left stick up".
static func describe(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if key.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
		var text: String = KEY_NAMES.get(code, OS.get_keycode_string(code))
		if key.shift_pressed:
			text = "Shift+" + text
		if key.ctrl_pressed:
			text = "Ctrl+" + text
		if key.alt_pressed:
			text = "Alt+" + text
		return text
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "Left mouse"
			MOUSE_BUTTON_RIGHT: return "Right mouse"
			MOUSE_BUTTON_MIDDLE: return "Middle mouse"
		return "Mouse %d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		var names: Dictionary = {
			JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
			JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3",
			JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
			JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
			JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
		}
		var index: JoyButton = (event as InputEventJoypadButton).button_index
		return names.get(index, "Button %d" % index)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var positive: bool = motion.axis_value >= 0.0
		match motion.axis:
			JOY_AXIS_LEFT_X: return "Left stick " + ("right" if positive else "left")
			JOY_AXIS_LEFT_Y: return "Left stick " + ("down" if positive else "up")
			JOY_AXIS_RIGHT_X: return "Right stick " + ("right" if positive else "left")
			JOY_AXIS_RIGHT_Y: return "Right stick " + ("down" if positive else "up")
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
		return "Axis %d" % motion.axis
	return "?"


## All bindings of one kind as text, e.g. "W, Up".
static func describe_action(action: StringName, kind: Kind) -> String:
	var parts: PackedStringArray = []
	for event: InputEvent in events_of_kind(action, kind):
		parts.append(describe(event))
	return ", ".join(parts) if not parts.is_empty() else "—"


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a.get_class() != b.get_class():
		return false
	return event_to_dict(a) == event_to_dict(b)
