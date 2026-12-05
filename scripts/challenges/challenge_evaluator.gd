class_name ChallengeEvaluator
extends Node
## Watches the test cart during a test run and decides how the run ended.
## Builds the goal flag in the world from the ChallengeDefinition.

signal finished(result: Result, message: String, hint: String)

enum Result { NONE, RUNNING, SUCCESS, FELL, STUCK, TOO_LONG }

const STALL_SPEED: float = 0.15

var challenge: ChallengeDefinition
var result: Result = Result.NONE
var message: String = ""

var _cart: TestCart
var _goal: AABB
var _elapsed: float = 0.0
var _stalled_for: float = 0.0
var _hint_index: int = 0


func setup(definition: ChallengeDefinition, world_root: Node3D) -> void:
	challenge = definition
	_goal = AABB(definition.goal_center - definition.goal_size * 0.5, definition.goal_size)
	world_root.add_child(_make_goal_flag(definition))
	set_physics_process(false)


func get_objective_text() -> String:
	return "%s: %s" % [challenge.title, challenge.description] if challenge else ""


func begin(cart: TestCart) -> void:
	_cart = cart
	_elapsed = 0.0
	_stalled_for = 0.0
	result = Result.RUNNING
	message = "Go, cart, go!"
	set_physics_process(true)


## Pauses or resumes the clock with the simulation.
func set_running(running: bool) -> void:
	set_physics_process(running and result == Result.RUNNING)


func end() -> void:
	set_physics_process(false)
	_cart = null
	if result == Result.RUNNING:
		result = Result.NONE


func _physics_process(delta: float) -> void:
	if _cart == null or not is_instance_valid(_cart):
		return
	_elapsed += delta
	var position: Vector3 = _cart.global_position
	if _goal.has_point(position):
		_finish(Result.SUCCESS, "The cart made it across!")
	elif position.y < challenge.fail_below_height:
		_finish(Result.FELL, "The cart fell. Try again!")
	elif _elapsed > challenge.max_seconds:
		_finish(Result.TOO_LONG, "The cart didn't reach the flag.")
	else:
		var moving: bool = _cart.linear_velocity.length() > STALL_SPEED
		_stalled_for = 0.0 if moving or _elapsed < challenge.settle_seconds else _stalled_for + delta
		if _stalled_for >= challenge.stall_seconds:
			_finish(Result.STUCK, "The cart got stuck.")


func _finish(outcome: Result, text: String) -> void:
	result = outcome
	message = text
	set_physics_process(false)
	_cart.driving = false
	var hint: String = ""
	if outcome != Result.SUCCESS and not challenge.hints.is_empty():
		hint = challenge.hints[_hint_index % challenge.hints.size()]
		_hint_index += 1
	finished.emit(outcome, text, hint)


static func _make_goal_flag(definition: ChallengeDefinition) -> Node3D:
	var flag := Node3D.new()
	flag.name = "GoalFlag"
	flag.position = Vector3(definition.goal_center.x, definition.goal_center.y - definition.goal_size.y * 0.5, definition.goal_center.z)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.05
	pole_mesh.bottom_radius = 0.05
	pole_mesh.height = 2.5
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 1.25, 0)
	flag.add_child(pole)
	var banner := MeshInstance3D.new()
	var banner_mesh := BoxMesh.new()
	banner_mesh.size = Vector3(0.05, 0.6, 0.9)
	var banner_material := StandardMaterial3D.new()
	banner_material.albedo_color = Color(1.0, 0.85, 0.2)
	banner_mesh.material = banner_material
	banner.mesh = banner_mesh
	banner.position = Vector3(0, 2.15, 0.45)
	flag.add_child(banner)
	var label := Label3D.new()
	label.text = "Goal"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.outline_size = 12
	label.position = Vector3(0, 2.9, 0)
	flag.add_child(label)
	return flag
