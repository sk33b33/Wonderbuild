class_name ChallengeEvaluator
extends Node
## Watches a test run and decides how it ended. Builds the challenge's goal
## flag and extra ground (props) in the world, and swaps them when another
## challenge is picked.
##
## What it watches depends on the objective: the test cart itself, or the
## player-built vehicles the cart pushes (delivery). A run succeeds when any
## watched body reaches the goal; it fails gently when all of them fell, all
## stopped, or the run took very long.

signal finished(result: Result, message: String, hint: String)
signal challenge_changed(definition: ChallengeDefinition)

enum Result { NONE, RUNNING, SUCCESS, FELL, STUCK, TOO_LONG }

const STALL_SPEED: float = 0.15

var challenge: ChallengeDefinition
var result: Result = Result.NONE
var message: String = ""

var _world_root: Node3D
var _props: Node3D
var _cart: TestCart
var _watched: Array[RigidBody3D] = []
## Said on the first tick when there is nothing to watch ("" = something to watch).
var _nothing_message: String = ""
var _goal: AABB
var _elapsed: float = 0.0
var _stalled_for: float = 0.0
var _hint_index: int = 0


func setup(definition: ChallengeDefinition, world_root: Node3D) -> void:
	_world_root = world_root
	set_physics_process(false)
	set_challenge(definition)


## Switches to another challenge: new goal flag and props. Not during a run.
func set_challenge(definition: ChallengeDefinition) -> void:
	if definition == null or result == Result.RUNNING:
		return
	if _props != null:
		_props.get_parent().remove_child(_props)
		_props.queue_free()
	challenge = definition
	_goal = definition.get_goal()
	_hint_index = 0
	result = Result.NONE
	message = ""
	_props = Node3D.new()
	_props.name = "ChallengeProps"
	_props.add_child(_make_goal_flag(definition))
	if definition.props_scene != null:
		_props.add_child(definition.props_scene.instantiate())
	_world_root.add_child(_props)
	challenge_changed.emit(definition)


## The node holding this challenge's flag and extra ground.
func get_props() -> Node3D:
	return _props


func get_objective_text() -> String:
	return "%s: %s" % [challenge.title, challenge.description] if challenge else ""


## Starts watching a run. vehicles are the player-built vehicle bodies of the test.
func begin(cart: TestCart, vehicles: Array[RigidBody3D] = []) -> void:
	_cart = cart
	_watched.clear()
	_nothing_message = ""
	if challenge.objective_type == &"delivery_reaches_goal":
		for body: RigidBody3D in vehicles:
			if not _goal.has_point(body.global_position):
				_watched.append(body)
		if vehicles.is_empty():
			_nothing_message = "There's nothing to deliver yet. Build a cart for the test cart to push: a chassis with wheels."
		elif _watched.is_empty():
			_nothing_message = "Your cart is already at the flag! Start it further away so the test cart can push it there."
	elif cart != null:
		_watched.append(cart)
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
	_watched.clear()
	if result == Result.RUNNING:
		result = Result.NONE


func _physics_process(delta: float) -> void:
	if _nothing_message != "":
		_finish(Result.STUCK, _nothing_message)
		return
	var alive: Array[RigidBody3D] = []
	for body: RigidBody3D in _watched:
		if is_instance_valid(body):
			alive.append(body)
	if alive.is_empty():
		return
	_elapsed += delta
	var all_fell: bool = true
	var any_moving: bool = false
	for body: RigidBody3D in alive:
		if _goal.has_point(body.global_position):
			_finish(Result.SUCCESS, challenge.success_message)
			return
		all_fell = all_fell and body.global_position.y < challenge.fail_below_height
		any_moving = any_moving or body.linear_velocity.length() > STALL_SPEED
	var delivery: bool = challenge.objective_type == &"delivery_reaches_goal"
	if all_fell:
		_finish(Result.FELL, "The delivery fell off. Try again!" if delivery else "The cart fell. Try again!")
	elif _elapsed > challenge.max_seconds:
		_finish(Result.TOO_LONG, "The delivery didn't reach the flag." if delivery else "The cart didn't reach the flag.")
	else:
		_stalled_for = 0.0 if any_moving or _elapsed < challenge.settle_seconds else _stalled_for + delta
		if _stalled_for >= challenge.stall_seconds:
			_finish(Result.STUCK, "The delivery stopped before the flag." if delivery else "The cart got stuck.")


func _finish(outcome: Result, text: String) -> void:
	result = outcome
	message = text
	set_physics_process(false)
	if _cart != null and is_instance_valid(_cart):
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
