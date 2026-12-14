class_name SimulationController
extends Node
## Runs a test: Build/Explore -> Test (physics on) <-> Pause -> back (reset).
##
## The player's parts are never moved by physics. For a test, each group of
## structurally linked parts becomes one temporary RigidBody3D (copies of the
## parts' meshes and shapes); wheels become their own bodies on hinge joints.
## The real parts are hidden meanwhile. Stopping frees the temporary bodies,
## shows the real parts again and checks them against the snapshot, so reset
## always gives back the exact build.

signal test_started
signal test_stopped
signal paused_changed(paused: bool)
signal slow_motion_changed(enabled: bool)

const SLOW_MOTION_SCALE: float = 0.4
## Temporary bodies collide with the world, parts and the test cart.
const SIM_MASK: int = ConstructionService.BUILD_MASK | 8
const PART_FRICTION: float = 0.9

## Set from Settings → Reduced motion: no dust behind the cart.
var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		if _cart != null and is_instance_valid(_cart):
			_cart.dust_enabled = not value

var snapshot: SimulationSnapshot
var slow_motion: bool = false

var _game_state: GameState
var _construction: ConstructionService
var _evaluator: ChallengeEvaluator
var _sim_root: Node3D
var _cart_scene: PackedScene
var _return_mode: GameState.Mode = GameState.Mode.BUILD
var _bodies: Array[RigidBody3D] = []
## Test bodies of player-built vehicles (a group with wheels mounted on it, not the wheels).
var _vehicle_bodies: Array[RigidBody3D] = []
var _hidden_parts: Array[Node3D] = []
var _static_part_ids: Dictionary = {}  # instance id -> true, only while a test runs
var _cart: TestCart
var _part_material: PhysicsMaterial
var _stopping: bool = false


func setup(game_state: GameState, construction: ConstructionService, evaluator: ChallengeEvaluator,
		sim_root: Node3D, cart_scene: PackedScene) -> void:
	_game_state = game_state
	_construction = construction
	_evaluator = evaluator
	_sim_root = sim_root
	_cart_scene = cart_scene
	_part_material = PhysicsMaterial.new()
	_part_material.friction = PART_FRICTION
	game_state.mode_changed.connect(_on_mode_changed)


func is_testing() -> bool:
	return _game_state != null and _game_state.is_testing()


func is_paused() -> bool:
	return _game_state != null and _game_state.mode == GameState.Mode.PAUSED


func get_cart() -> TestCart:
	return _cart


## Player-built vehicles in the current test (chassis bodies, not their wheels).
func get_vehicle_bodies() -> Array[RigidBody3D]:
	return _vehicle_bodies


## What the camera and sounds follow during a test: the player's own cart in
## a delivery challenge, otherwise the test cart (or else the first player-built
## vehicle). Null outside a test.
func get_focus_body() -> RigidBody3D:
	var delivery: bool = _evaluator.challenge != null and _evaluator.challenge.objective_type == &"delivery_reaches_goal"
	var cart: RigidBody3D = _cart if _cart != null and is_instance_valid(_cart) else null
	if cart != null and not delivery:
		return cart
	for body: RigidBody3D in _vehicle_bodies:
		if is_instance_valid(body):
			return body
	return cart


## Temporary physics bodies of the current test (for tests and debugging).
func get_sim_bodies() -> Array[RigidBody3D]:
	return _bodies


func start_test() -> bool:
	if not _game_state.can_enter(GameState.Mode.SIMULATE):
		return false
	_return_mode = _game_state.mode
	# Change mode first so build tools finish any move and lock.
	_game_state.request_mode(GameState.Mode.SIMULATE)
	snapshot = SimulationSnapshot.capture(_construction)
	_build_physics()
	_spawn_cart()
	_evaluator.begin(_cart, _vehicle_bodies)
	test_started.emit()
	return true


## Ends the test and resets the build to how it was before it.
func stop_test() -> void:
	if not is_testing():
		return
	_stopping = true
	_end_test()
	_game_state.request_mode(_return_mode)
	_stopping = false
	test_stopped.emit()


func _end_test() -> void:
	set_slow_motion(false)
	_evaluator.end()
	_teardown_physics()
	var fixes: int = snapshot.restore(_construction)
	if fixes > 0:
		push_warning("Reset had to repair %d part(s) to match the pre-test snapshot." % fixes)
	_sim_root.process_mode = Node.PROCESS_MODE_INHERIT


## Pausing takes the test bodies out of the physics space (they keep their
## velocities) instead of freezing them, which upsets the vehicle's wheels.
func set_paused(paused: bool) -> void:
	if not is_testing() or paused == is_paused():
		return
	_game_state.request_mode(GameState.Mode.PAUSED if paused else GameState.Mode.SIMULATE)
	_sim_root.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	_evaluator.set_running(not paused)
	paused_changed.emit(paused)


## Safety net (BUG-001): if anything leaves test mode without stop_test(),
## still remove the test copies and give the build back.
func _on_mode_changed(previous: GameState.Mode, current: GameState.Mode) -> void:
	var was_testing: bool = previous == GameState.Mode.SIMULATE or previous == GameState.Mode.PAUSED
	if was_testing and not _game_state.is_testing() and not _stopping:
		push_warning("Left a test without stopping it; resetting the build.")
		_end_test()
		test_stopped.emit()


func set_slow_motion(enabled: bool) -> void:
	if enabled == slow_motion or (enabled and not is_testing()):
		return
	slow_motion = enabled
	Engine.time_scale = SLOW_MOTION_SCALE if enabled else 1.0
	slow_motion_changed.emit(enabled)


func _unhandled_input(event: InputEvent) -> void:
	if _game_state == null:
		return
	if event.is_action_pressed(&"simulate_toggle"):
		if is_testing():
			stop_test()
		else:
			start_test()
	elif is_testing() and event.is_action_pressed(&"pause_menu"):
		set_paused(not is_paused())
	elif is_testing() and event.is_action_pressed(&"sim_slow_motion"):
		set_slow_motion(not slow_motion)
	else:
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if slow_motion:
		Engine.time_scale = 1.0


# --- Building and removing the temporary physics ------------------------------

## True while a test runs and this part belongs to an anchored (never moving)
## group: its picture is drawn by PartBatcher with the rest of the scenery
## instead of by a copy of its meshes (WB-038).
func is_part_static(instance_id: String) -> bool:
	return _static_part_ids.has(instance_id)


func _build_physics() -> void:
	var ids: PackedStringArray = _construction.get_part_ids()
	var group_of: Dictionary = _structural_groups(ids)
	var groups: Dictionary = {}  # group root id -> Array of part ids
	for id: String in ids:
		var root: String = group_of[id]
		if not groups.has(root):
			groups[root] = []
		(groups[root] as Array).append(id)
	var wheel_links: Array[Dictionary] = []
	for id: String in ids:
		for link: Dictionary in _construction.graph.links_of(id):
			if link["connector_type"] == ConnectorRules.WHEEL_MOUNT and link["from_id"] == id:
				wheel_links.append(link)
	var vehicle_groups: Dictionary = {}
	for link: Dictionary in wheel_links:
		vehicle_groups[group_of[link["from_id"]]] = true
		vehicle_groups[group_of[link["to_id"]]] = true

	var body_of_group: Dictionary = {}
	for root: String in groups:
		var members: Array = groups[root]
		var anchored: bool = not vehicle_groups.has(root) and not _group_is_vehicle(members) and _touches_world(members)
		var body: RigidBody3D = _make_group_body(members, anchored)
		if anchored:
			for member: String in members:
				_static_part_ids[member] = true
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = anchored
		body.set_meta(&"wb_anchored", anchored)
		body_of_group[root] = body
		if vehicle_groups.has(root) and not _only_wheels(members):
			_vehicle_bodies.append(body)

	for link: Dictionary in wheel_links:
		var a: RigidBody3D = body_of_group[group_of[link["from_id"]]]
		var b: RigidBody3D = body_of_group[group_of[link["to_id"]]]
		var wheel_id: String = link["from_id"] if _construction.get_definition(link["from_id"]).part_id == &"wheel" else link["to_id"]
		_add_hinge(a, b, _construction.get_part_transform(wheel_id))

	for id: String in ids:
		var node: Node3D = _construction.get_part_node(id)
		node.visible = false
		node.process_mode = Node.PROCESS_MODE_DISABLED  # leaves the physics space
		_hidden_parts.append(node)


func _teardown_physics() -> void:
	for child: Node in _sim_root.get_children():
		_sim_root.remove_child(child)
		child.queue_free()
	_bodies.clear()
	_vehicle_bodies.clear()
	_static_part_ids.clear()
	_cart = null
	for node: Node3D in _hidden_parts:
		if is_instance_valid(node):
			node.process_mode = Node.PROCESS_MODE_INHERIT
			node.visible = true
	_hidden_parts.clear()


## Union-find over structural links: id -> id of its group's root.
func _structural_groups(ids: PackedStringArray) -> Dictionary:
	var parent: Dictionary = {}
	for id: String in ids:
		parent[id] = id
	var find := func(start: String) -> String:
		var current: String = start
		while parent[current] != current:
			current = parent[current]
		return current
	for id: String in ids:
		for link: Dictionary in _construction.graph.links_of(id):
			if link["connector_type"] == ConnectorRules.STRUCTURAL:
				var a: String = find.call(link["from_id"])
				var b: String = find.call(link["to_id"])
				if a != b:
					parent[a] = b
	var result: Dictionary = {}
	for id: String in ids:
		result[id] = find.call(id)
	return result


## `anchored` groups never move, so they only get collision copies; their
## pictures stay with PartBatcher.
func _make_group_body(members: Array, anchored: bool = false) -> RigidBody3D:
	var centre := Vector3.ZERO
	var mass: float = 0.0
	for id: String in members:
		centre += _construction.get_part_transform(id).origin
		mass += maxf(_construction.get_definition(id).mass, 0.1)
	centre /= members.size()
	var body := RigidBody3D.new()
	body.name = "SimBody_%s" % members[0]
	body.collision_layer = ConstructionService.PARTS_LAYER
	body.collision_mask = SIM_MASK
	body.mass = mass
	body.physics_material_override = _part_material
	body.continuous_cd = true
	_sim_root.add_child(body)
	body.global_transform = Transform3D(Basis.IDENTITY, centre)
	var to_body: Transform3D = body.global_transform.affine_inverse()
	for id: String in members:
		var part: Node3D = _construction.get_part_node(id)
		var relative: Transform3D = to_body * part.global_transform
		for child: Node in part.get_children():
			if child is Node3D:
				var copy: Node3D = (child as Node3D).duplicate()
				copy.transform = relative * (child as Node3D).transform
				body.add_child(copy)
				if anchored:
					_drop_meshes(copy)
				else:
					_show_meshes(copy)
	_bodies.append(body)
	return body


static func _drop_meshes(root: Node) -> void:
	var doomed: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		doomed.append(root)
	for mesh: Node in doomed:
		mesh.get_parent().remove_child(mesh)
		mesh.queue_free()


## The originals' meshes are switched off while PartBatcher draws them together
## (WB-034); the test's copies must draw themselves.
static func _show_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).visible = true
	for mesh: Node in root.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visible = true


func _only_wheels(members: Array) -> bool:
	for id: String in members:
		if _construction.get_definition(id).part_id != &"wheel":
			return false
	return true


func _group_is_vehicle(members: Array) -> bool:
	for id: String in members:
		if _construction.get_definition(id).category == &"vehicle":
			return true
	return false


## True if any part rests on or touches the world (ground, banks).
func _touches_world(members: Array) -> bool:
	var space: PhysicsDirectSpaceState3D = _sim_root.get_world_3d().direct_space_state
	for id: String in members:
		var definition: PartDefinition = _construction.get_definition(id)
		var shape: Shape3D = definition.get_collision_shape()
		if shape == null:
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform = _construction.get_part_transform(id).translated(Vector3.DOWN * 0.05) * definition.get_shape_transform()
		query.collision_mask = ConstructionService.WORLD_LAYER
		if not space.intersect_shape(query, 1).is_empty():
			return true
	return false


func _add_hinge(a: RigidBody3D, b: RigidBody3D, wheel: Transform3D) -> void:
	if a == b:
		return
	var axle: Vector3 = wheel.basis.x.normalized()
	var joint := HingeJoint3D.new()
	_sim_root.add_child(joint)
	# A hinge turns around its local Z axis, so point Z along the axle.
	joint.global_transform = Transform3D(Basis.looking_at(axle, Vector3.UP if absf(axle.y) < 0.9 else Vector3.FORWARD), wheel.origin)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)


func _spawn_cart() -> void:
	if _cart_scene == null or _evaluator.challenge == null:
		return
	_cart = _cart_scene.instantiate() as TestCart
	_cart.dust_enabled = not reduced_motion
	_sim_root.add_child(_cart)
	var definition: ChallengeDefinition = _evaluator.challenge
	_cart.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(definition.cart_start_yaw_degrees)), definition.cart_start_position)
	_cart.driving = true
