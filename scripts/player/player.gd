class_name Player
extends CharacterBody3D
## Third-person player: walks relative to the camera, jumps, and orbits the
## camera with the mouse (hold right button), a controller's right stick, or
## touch drag (fed in through add_look_input). It reads input actions only, so
## keyboard, controller and the on-screen touch controls all move it the same way.

signal respawned

@export_group("Movement")
@export var move_speed: float = 5.0
@export var acceleration: float = 30.0
@export var jump_velocity: float = 4.5
@export var turn_speed: float = 12.0
## Falling below this height puts the player back at the spawn point.
@export var respawn_height: float = -20.0

@export_group("Camera")
@export var mouse_sensitivity: float = 0.003
## Radians per second at full right-stick deflection.
@export var stick_look_speed: float = 2.5
@export var touch_look_sensitivity: float = 0.006
@export var invert_y: bool = false
@export_range(-89.0, 0.0) var min_pitch_degrees: float = -60.0
@export_range(0.0, 89.0) var max_pitch_degrees: float = 20.0

@export_group("Settings")
## Multiplies mouse, stick and touch look speed (Settings: camera sensitivity).
@export_range(0.25, 2.5) var look_sensitivity_scale: float = 1.0
## Mouse look: press once to start/stop instead of holding the button.
@export var mouse_orbit_toggle: bool = false
## Turn the character instantly instead of smoothly (Settings: reduced motion).
@export var reduced_motion: bool = false

@onready var _model: Node3D = $Model
@onready var _body_rig: Node3D = $Model/Body
@onready var _legs: Array[Node3D] = [$Model/LegLeft, $Model/LegRight]
@onready var _arms: Array[Node3D] = [$Model/Body/ArmLeft, $Model/Body/ArmRight]

## Walk cycle (WB-030): limbs swing up to ±0.6 rad, the body bobs 5 cm.
const STRIDES_PER_METRE: float = 0.7
const LIMB_SWING: float = 0.6
const BODY_BOB: float = 0.05
var _stride: float = 0.0
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

## Off while a menu has focus, so menu navigation doesn't also walk the player.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		if not value and _orbiting_with_mouse:
			_set_mouse_orbit(false)

## How quickly the camera catches up with what it is watching (per second).
const WATCH_FOLLOW_SPEED: float = 6.0
## The camera looks at this point above the watched body.
const WATCH_OFFSET: Vector3 = Vector3(0, 0.6, 0)

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _watch_target: Node3D
var _pivot_home: Vector3
var _spawn_transform: Transform3D
var _orbiting_with_mouse: bool = false


func _ready() -> void:
	_spawn_transform = global_transform
	_pivot_home = _camera_pivot.position
	# Keep the camera arm from colliding with the player's own capsule.
	_spring_arm.add_excluded_object(get_rid())
	_camera.make_current()


func get_camera() -> Camera3D:
	return _camera


func get_camera_yaw() -> float:
	return _camera_pivot.rotation.y


func set_camera_distance(distance: float) -> void:
	_spring_arm.spring_length = distance


func get_camera_distance() -> float:
	return _spring_arm.spring_length


## Watch mode for tests (BUG-007): the camera follows target (the cart) and
## can still be turned, the character stands still and is hidden so the cart
## never drives through it. Null goes back to the normal camera.
func watch(target: Node3D) -> void:
	_watch_target = target
	var watching: bool = target != null
	_camera_pivot.top_level = watching
	_model.visible = not watching
	if watching:
		_camera_pivot.global_position = target.global_position + WATCH_OFFSET
	else:
		_camera_pivot.position = _pivot_home


func is_watching() -> bool:
	return _watch_target != null


func is_orbiting_with_mouse() -> bool:
	return _orbiting_with_mouse


## Rotates the camera by a screen-space drag in pixels (used by touch controls).
func add_look_input(screen_delta: Vector2) -> void:
	if not controls_enabled:
		return
	_rotate_camera(screen_delta * touch_look_sensitivity * look_sensitivity_scale)


## Sets where respawn() puts the player (Main calls this with the world's spawn).
func set_spawn(spawn: Transform3D) -> void:
	_spawn_transform = spawn
	global_transform = spawn
	velocity = Vector3.ZERO


func respawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	respawned.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event.is_action_pressed("camera_orbit"):
		_set_mouse_orbit(not _orbiting_with_mouse if mouse_orbit_toggle else true)
	elif event.is_action_released("camera_orbit"):
		if not mouse_orbit_toggle:
			_set_mouse_orbit(false)
	elif event is InputEventMouseMotion and _orbiting_with_mouse:
		_rotate_camera((event as InputEventMouseMotion).screen_relative * mouse_sensitivity * look_sensitivity_scale)


func _notification(what: int) -> void:
	# Never leave the cursor captured if the window loses focus mid-orbit.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _orbiting_with_mouse:
		_set_mouse_orbit(false)


func _physics_process(delta: float) -> void:
	if controls_enabled:
		_apply_stick_look(delta)
	var watching: bool = _watch_target != null
	if watching and is_instance_valid(_watch_target):
		var goal: Vector3 = _watch_target.global_position + WATCH_OFFSET
		_camera_pivot.global_position = _camera_pivot.global_position.lerp(goal, clampf(WATCH_FOLLOW_SPEED * delta, 0.0, 1.0))
	var can_move: bool = controls_enabled and not watching

	if is_on_floor():
		if can_move and Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
	else:
		velocity.y -= _gravity * delta

	var input_dir: Vector2 = Vector2.ZERO
	if can_move:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = Basis(Vector3.UP, get_camera_yaw()) * Vector3(input_dir.x, 0.0, input_dir.y)
	var target: Vector3 = direction * move_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

	if direction.length_squared() > 0.0001:
		var facing: float = atan2(-direction.x, -direction.z)
		var weight: float = 1.0 if reduced_motion else clampf(turn_speed * delta, 0.0, 1.0)
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, weight)

	move_and_slide()
	_animate_walk(delta)

	if global_position.y < respawn_height:
		respawn()


## Swings legs and arms and bobs the body while walking (WB-030). Stands still
## in the air, when stopped, and with reduced motion on.
func _animate_walk(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var amount: float = 0.0
	if is_on_floor() and not reduced_motion:
		amount = clampf(speed / move_speed, 0.0, 1.0)
	_stride = fmod(_stride + delta * speed * STRIDES_PER_METRE * TAU, TAU)
	var swing: float = sin(_stride) * LIMB_SWING * amount
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing
	_arms[0].rotation.x = -swing * 0.8
	_arms[1].rotation.x = swing * 0.8
	_body_rig.position.y = absf(sin(_stride)) * BODY_BOB * amount


func _apply_stick_look(delta: float) -> void:
	var look: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look != Vector2.ZERO:
		_rotate_camera(look * stick_look_speed * look_sensitivity_scale * delta)


## x turns the camera left/right, y tilts it up/down (both in radians).
func _rotate_camera(amount: Vector2) -> void:
	var pitch_sign: float = 1.0 if invert_y else -1.0
	_camera_pivot.rotation.y = wrapf(_camera_pivot.rotation.y - amount.x, -PI, PI)
	_camera_pivot.rotation.x = clampf(
		_camera_pivot.rotation.x + amount.y * pitch_sign,
		deg_to_rad(min_pitch_degrees),
		deg_to_rad(max_pitch_degrees)
	)


func _set_mouse_orbit(active: bool) -> void:
	_orbiting_with_mouse = active
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE
