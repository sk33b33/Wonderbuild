extends RefCounted
## WB-003: every core action exists and is reachable from keyboard/mouse and a controller.

var runner: Object

const KEYBOARD_AND_CONTROLLER: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"jump",
	&"build_toggle", &"build_place", &"build_cancel", &"build_rotate_left", &"build_rotate_right",
	&"build_delete", &"build_undo", &"build_redo", &"build_next_part", &"build_prev_part",
	&"build_snap_toggle", &"simulate_toggle", &"pause_menu", &"build_tool_toggle", &"build_duplicate",
]
## Keyboard shortcut only: on a controller, pressing place on the selected part
## picks it up to move; on touch, the Move button does it.
const KEYBOARD_ONLY: Array[StringName] = [&"build_move"]
## Camera look: controller right stick; mouse uses camera_orbit + motion, touch uses drag.
const CONTROLLER_ONLY: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down"]


func test_core_actions_have_keyboard_or_mouse_and_controller_bindings() -> void:
	for action: StringName in KEYBOARD_AND_CONTROLLER:
		runner.check(InputMap.has_action(action), "missing action %s" % action)
		if not InputMap.has_action(action):
			continue
		var has_pc: bool = false
		var has_pad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			has_pc = has_pc or event is InputEventKey or event is InputEventMouseButton
			has_pad = has_pad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		runner.check(has_pc, "%s has no keyboard/mouse binding" % action)
		runner.check(has_pad, "%s has no controller binding" % action)


func test_look_actions_use_right_stick() -> void:
	for action: StringName in CONTROLLER_ONLY:
		runner.check(InputMap.has_action(action), "missing action %s" % action)
		var events: Array[InputEvent] = InputMap.action_get_events(action) if InputMap.has_action(action) else []
		runner.check(events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion),
			"%s has no stick binding" % action)
	runner.check(InputMap.has_action(&"camera_orbit"), "missing action camera_orbit")
	for action: StringName in KEYBOARD_ONLY:
		runner.check(InputMap.has_action(action), "missing action %s" % action)


func test_bindings_listen_to_all_devices() -> void:
	for action: StringName in KEYBOARD_AND_CONTROLLER + CONTROLLER_ONLY:
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			runner.check(event.device == -1, "%s has a binding limited to device %d" % [action, event.device])


func test_ui_navigation_works_with_controller() -> void:
	# Menus use Godot's built-in ui_* actions; make sure they still have pad bindings.
	for action: StringName in [&"ui_accept", &"ui_cancel", &"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		runner.check(events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton or e is InputEventJoypadMotion),
			"%s has no controller binding" % action)
