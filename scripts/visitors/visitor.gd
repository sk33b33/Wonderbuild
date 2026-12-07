class_name Visitor
extends Node3D
## A small toy-like visitor (WB-022). Purely visual: no physics body, so it
## never blocks building or tests. Explicit state machine:
## ARRIVING (walk to a spot near the thing it came to see) -> WATCHING
## (face it, say something kind) -> LEAVING (walk to the island edge) -> freed.
## REACTING interrupts any state for a moment (cheer after a test) and then
## carries on where it was. Moves along the ground and over parts using one
## downward ray per physics frame.

signal left

enum State { ARRIVING, WATCHING, REACTING, LEAVING }

const RAY_MASK: int = ConstructionService.BUILD_MASK
const BUBBLE_SECONDS: float = 3.5
const TOY_SHADER: Shader = preload("res://shaders/toy_plastic.gdshader")

@export var walk_speed: float = 1.6
@export var watch_seconds: float = 7.0
@export var react_seconds: float = 2.0

var state: State = State.ARRIVING
var reduced_motion: bool = false

var _target: Vector3
var _look_at: Vector3
var _exit: Vector3
var _timer: float = 0.0
var _resume: State = State.ARRIVING
var _bubble_timer: float = 0.0
var _hop: float = 0.0

@onready var _body: Node3D = $Body
@onready var _bubble: Label3D = $Bubble


## Sends the visitor to stand at `spot`, looking at `look_at`, leaving by `exit`.
func begin(spot: Vector3, look_at_point: Vector3, exit: Vector3, color: Color) -> void:
	_target = spot
	_look_at = look_at_point
	_exit = exit
	# Toy material like the builder's (WB-030); top and woolly hat share the colour.
	var material := ShaderMaterial.new()
	material.shader = TOY_SHADER
	material.set_shader_parameter(&"albedo", color)
	material.set_shader_parameter(&"roughness", 0.6)
	($Body/Torso as MeshInstance3D).material_override = material
	($Body/Hat as MeshInstance3D).material_override = material
	_bubble.visible = false
	state = State.ARRIVING


func say(text: String) -> void:
	_bubble.text = text
	_bubble.visible = text != ""
	_bubble_timer = BUBBLE_SECONDS


func get_bubble_text() -> String:
	return _bubble.text if _bubble.visible else ""


## A short happy (or encouraging) moment: says the line and, unless reduced
## motion is on, hops. Then carries on.
func react(text: String) -> void:
	if state == State.LEAVING:
		say(text)
		return
	if state != State.REACTING:
		_resume = state
	state = State.REACTING
	_timer = react_seconds
	_hop = 0.0
	say(text)


func leave() -> void:
	state = State.LEAVING


func _physics_process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			_bubble.visible = false
	match state:
		State.ARRIVING:
			if _walk_to(_target, delta):
				state = State.WATCHING
				_timer = watch_seconds
				_face(_look_at)
		State.WATCHING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.LEAVING
		State.REACTING:
			_timer -= delta
			if not reduced_motion:
				_hop += delta * 9.0
				_body.position.y = absf(sin(_hop)) * 0.25
			if _timer <= 0.0:
				_body.position.y = 0.0
				state = _resume
				if state == State.WATCHING:
					_timer = maxf(_timer, 2.0)
		State.LEAVING:
			if _walk_to(_exit, delta):
				left.emit()
				queue_free()


## Walks along the ground towards point; true when there.
func _walk_to(point: Vector3, delta: float) -> bool:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length() < 0.15:
		return true
	var step: Vector3 = flat.normalized() * minf(walk_speed * delta, flat.length())
	var next: Vector3 = global_position + step
	next.y = lerpf(global_position.y, _ground_height(next), clampf(10.0 * delta, 0.0, 1.0))
	global_position = next
	_face(point)
	return false


func _face(point: Vector3) -> void:
	var direction := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if direction.length() > 0.01:
		rotation.y = atan2(direction.x, direction.z)


func _ground_height(at: Vector3) -> float:
	if not is_inside_tree():
		return at.y
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 3.0, at.z), Vector3(at.x, at.y - 6.0, at.z), RAY_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else at.y
