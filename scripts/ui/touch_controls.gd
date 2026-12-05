class_name TouchControls
extends Control
## On-screen controls for Android and other touchscreens.
##
## Left half of the screen: a floating joystick that presses the move_* input
## actions with analog strength, so gameplay code only ever reads actions.
## Right half: drag to orbit the camera (emitted as look_dragged).
## Bottom-right circle: the jump action.
## A quick tap without dragging (on either half) emits tapped, used to aim in build mode.
## Touches on buttons never reach this node: it listens in _unhandled_input,
## after the GUI has had its turn.
## Hidden and inactive on devices without a touchscreen unless force_enabled.

signal look_dragged(screen_delta: Vector2)
signal tapped(screen_position: Vector2)

## Shows and enables the controls even without a touchscreen (for testing).
@export var force_enabled: bool = false
@export var joystick_radius: float = 110.0
@export var jump_button_radius: float = 70.0
## Gap between the jump button and the bottom-right corner.
@export var jump_button_margin: float = 60.0
@export var base_color: Color = Color(1, 1, 1, 0.18)
@export var knob_color: Color = Color(1, 1, 1, 0.45)
@export var outline_color: Color = Color(0.1, 0.1, 0.15, 0.6)

const NO_FINGER: int = -1
## A touch that moves less than this (pixels) and lifts within TAP_MAX_MSEC is a tap.
const TAP_MAX_DISTANCE: float = 16.0
const TAP_MAX_MSEC: int = 350
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]

var _joystick_finger: int = NO_FINGER
var _joystick_origin: Vector2 = Vector2.ZERO
var _joystick_vector: Vector2 = Vector2.ZERO
var _look_finger: int = NO_FINGER
var _jump_finger: int = NO_FINGER
var _press_position: Dictionary = {}  # finger -> Vector2
var _press_time: Dictionary = {}  # finger -> msec


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var active: bool = is_active()
	visible = active
	set_process_unhandled_input(active)


func is_active() -> bool:
	return force_enabled or DisplayServer.is_touchscreen_available()


## Joystick deflection in the range of a unit circle (x right, y down/back).
func get_joystick_vector() -> Vector2:
	return _joystick_vector


func get_jump_button_center() -> Vector2:
	var offset: float = jump_button_margin + jump_button_radius
	return size - Vector2(offset, offset)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_finger_down(touch.index, touch.position)
		else:
			_on_finger_up(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_on_finger_moved(drag.index, drag.position, drag.screen_relative)


func _notification(what: int) -> void:
	# Release everything if the app is backgrounded mid-touch (Android).
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()


func _exit_tree() -> void:
	_release_all()


func _on_finger_down(finger: int, pos: Vector2) -> void:
	if pos.distance_to(get_jump_button_center()) <= jump_button_radius and _jump_finger == NO_FINGER:
		_jump_finger = finger
		Input.action_press(&"jump")
	elif pos.x < size.x * 0.5 and _joystick_finger == NO_FINGER:
		_joystick_finger = finger
		_joystick_origin = pos
		_set_joystick(Vector2.ZERO)
	elif pos.x >= size.x * 0.5 and _look_finger == NO_FINGER:
		_look_finger = finger
	else:
		return
	_press_position[finger] = pos
	_press_time[finger] = Time.get_ticks_msec()
	get_viewport().set_input_as_handled()
	queue_redraw()


func _on_finger_moved(finger: int, pos: Vector2, relative: Vector2) -> void:
	if finger == _joystick_finger:
		_set_joystick((pos - _joystick_origin) / joystick_radius)
	elif finger == _look_finger:
		look_dragged.emit(relative)
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()


func _on_finger_up(finger: int, pos: Vector2) -> void:
	if finger != _jump_finger and _press_position.has(finger) \
			and pos.distance_to(_press_position[finger]) <= TAP_MAX_DISTANCE \
			and Time.get_ticks_msec() - int(_press_time[finger]) <= TAP_MAX_MSEC:
		tapped.emit(pos)
	_press_position.erase(finger)
	_press_time.erase(finger)
	if finger == _jump_finger:
		_jump_finger = NO_FINGER
		Input.action_release(&"jump")
	elif finger == _joystick_finger:
		_joystick_finger = NO_FINGER
		_set_joystick(Vector2.ZERO)
	elif finger == _look_finger:
		_look_finger = NO_FINGER
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()


func _set_joystick(raw: Vector2) -> void:
	_joystick_vector = raw.limit_length(1.0)
	_press_axis(&"move_left", &"move_right", _joystick_vector.x)
	_press_axis(&"move_forward", &"move_back", _joystick_vector.y)


func _press_axis(negative: StringName, positive: StringName, value: float) -> void:
	if value < 0.0:
		Input.action_press(negative, -value)
		Input.action_release(positive)
	elif value > 0.0:
		Input.action_press(positive, value)
		Input.action_release(negative)
	else:
		Input.action_release(negative)
		Input.action_release(positive)


func _release_all() -> void:
	if _joystick_finger != NO_FINGER or _joystick_vector != Vector2.ZERO:
		for action: StringName in MOVE_ACTIONS:
			Input.action_release(action)
	if _jump_finger != NO_FINGER:
		Input.action_release(&"jump")
	_joystick_finger = NO_FINGER
	_joystick_vector = Vector2.ZERO
	_look_finger = NO_FINGER
	_jump_finger = NO_FINGER
	_press_position.clear()
	_press_time.clear()
	if is_inside_tree():
		queue_redraw()


func _draw() -> void:
	if _joystick_finger != NO_FINGER:
		draw_circle(_joystick_origin, joystick_radius, base_color)
		draw_arc(_joystick_origin, joystick_radius, 0.0, TAU, 48, outline_color, 3.0, true)
		draw_circle(_joystick_origin + _joystick_vector * joystick_radius, joystick_radius * 0.4, knob_color)
	else:
		# Hint where the joystick lives until the player touches the left side.
		var hint_center := Vector2(jump_button_margin + joystick_radius, size.y - jump_button_margin - joystick_radius)
		draw_arc(hint_center, joystick_radius, 0.0, TAU, 48, base_color, 3.0, true)

	var jump_center: Vector2 = get_jump_button_center()
	var jump_fill: Color = knob_color if _jump_finger != NO_FINGER else base_color
	draw_circle(jump_center, jump_button_radius, jump_fill)
	draw_arc(jump_center, jump_button_radius, 0.0, TAU, 48, outline_color, 3.0, true)
	# Label with text, not just colour or shape (accessibility rule).
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 28
	var text: String = "Jump"
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, jump_center + Vector2(-text_size.x * 0.5, text_size.y * 0.3), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.9))
