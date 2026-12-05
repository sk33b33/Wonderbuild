class_name InputPrompts
extends Node
## Knows which input method the player used last (touch, keyboard/mouse or
## controller) so tutorials and help name the right buttons, and turns action
## names into text using the current (possibly remapped) bindings.

signal device_changed(device: Device)

enum Device { KEYBOARD, CONTROLLER, TOUCH }

## What to call each action on the touch screen.
const TOUCH_NAMES: Dictionary = {
	&"build_toggle": "the Build button", &"build_place": "Place", &"build_cancel": "Done",
	&"build_rotate_left": "Turn left", &"build_rotate_right": "Turn right", &"build_delete": "Delete",
	&"build_undo": "Undo", &"build_redo": "Redo", &"build_snap_toggle": "the Grid button",
	&"build_tool_toggle": "the Tool button", &"build_move": "Move", &"build_duplicate": "Copy",
	&"simulate_toggle": "Test", &"pause_menu": "the Menu button", &"sim_slow_motion": "Slow motion",
	&"jump": "Jump", &"build_next_part": "a part in the list", &"build_prev_part": "a part in the list",
}

var device: Device = Device.KEYBOARD


func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		device = Device.TOUCH
	elif not Input.get_connected_joypads().is_empty():
		device = Device.CONTROLLER


func _input(event: InputEvent) -> void:
	var next: Device = device
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		next = Device.TOUCH
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		next = Device.CONTROLLER
	elif event is InputEventKey or (event is InputEventMouseButton and not event.is_echo()):
		# Touch screens also send emulated mouse clicks; those don't count.
		if event is InputEventMouseButton and device == Device.TOUCH and (event as InputEventMouseButton).device == InputEvent.DEVICE_ID_EMULATION:
			return
		next = Device.KEYBOARD
	set_device(next)


func set_device(next: Device) -> void:
	if next == device:
		return
	device = next
	device_changed.emit(next)


## How to trigger an action with the current device, e.g. "B", "Pad Y", "the Build button".
func name_of(action: StringName) -> String:
	match device:
		Device.TOUCH:
			return TOUCH_NAMES.get(action, InputRemap.display_name(action))
		Device.CONTROLLER:
			var pad: Array[InputEvent] = InputRemap.events_of_kind(action, InputRemap.Kind.CONTROLLER)
			if not pad.is_empty():
				return InputRemap.describe(pad[0])
	var keys: Array[InputEvent] = InputRemap.events_of_kind(action, InputRemap.Kind.KEYBOARD)
	return InputRemap.describe(keys[0]) if not keys.is_empty() else InputRemap.display_name(action)


## Replaces {action_name} tokens with the current binding names.
func fill(text: String) -> String:
	var result: String = text
	var start: int = result.find("{")
	while start >= 0:
		var end: int = result.find("}", start)
		if end < 0:
			break
		var action := StringName(result.substr(start + 1, end - start - 1))
		var replacement: String = name_of(action) if InputMap.has_action(action) else "?"
		result = result.substr(0, start) + replacement + result.substr(end + 1)
		start = result.find("{", start + replacement.length())
	return result
