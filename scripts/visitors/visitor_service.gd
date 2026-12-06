class_name VisitorService
extends Node
## Visitors (WB-022): a few toy-like people stroll in to look at the player's
## build, say something kind, cheer after tests and wander off again.
## Lightweight on purpose: at most max_visitors (3) at once, no physics bodies,
## one Timer for arrivals and nothing running when nobody is visiting.
## Feedback only: visitors never judge, block, or change anything.
## Settings → World → "Visitors come to see your builds" turns them off.

signal visitor_arrived(visitor: Visitor)

const COLORS: Array[Color] = [Color(0.95, 0.45, 0.4), Color(0.4, 0.62, 0.95), Color(0.98, 0.8, 0.3),
	Color(0.55, 0.8, 0.45), Color(0.75, 0.5, 0.9)]
## Visitors arrive from and leave to points this far from the island centre.
const EDGE_DISTANCE: float = 18.0

@export var visitor_scene: PackedScene
@export var lines: VisitorLines
@export var max_visitors: int = 3
## Seconds between arrivals while someone could come.
@export var arrival_seconds: float = 20.0

var _construction: ConstructionService
var _simulation: SimulationController
var _settings: SettingsService
var _audio: AudioService
var _root: Node3D
var _timer: Timer
var _rng := RandomNumberGenerator.new()


func setup(scene: PackedScene, visitor_lines: VisitorLines, construction: ConstructionService,
		simulation: SimulationController, evaluator: ChallengeEvaluator, settings: SettingsService,
		audio: AudioService, root: Node3D) -> void:
	visitor_scene = scene
	lines = visitor_lines
	_construction = construction
	_simulation = simulation
	_settings = settings
	_audio = audio
	_root = root
	_rng.randomize()
	_timer = Timer.new()
	_timer.name = "ArrivalTimer"
	_timer.wait_time = arrival_seconds
	_timer.timeout.connect(_on_timer)
	add_child(_timer)
	evaluator.finished.connect(_on_test_finished)
	settings.changed.connect(_on_setting_changed)
	_on_setting_changed(&"visitors")


func is_enabled() -> bool:
	return _settings.get_value(&"visitors")


func get_visitors() -> Array[Visitor]:
	var list: Array[Visitor] = []
	for child: Node in _root.get_children():
		if child is Visitor and not child.is_queued_for_deletion():
			list.append(child as Visitor)
	return list


## Brings a visitor now if one may come (enabled, room under the cap, something
## built to look at). from: where they appear (default: a random island edge).
func spawn_now(from: Vector3 = Vector3.INF) -> Visitor:
	if not is_enabled() or get_visitors().size() >= max_visitors or _construction.part_count() == 0:
		return null
	var look_at: Vector3 = _point_of_interest()
	var start: Vector3 = from if from != Vector3.INF else _edge_point()
	var away: Vector3 = Vector3(start.x - look_at.x, 0.0, start.z - look_at.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var spot: Vector3 = look_at + away * _rng.randf_range(2.5, 3.5) + away.cross(Vector3.UP) * _rng.randf_range(-1.5, 1.5)
	spot.y = 0.0
	var visitor: Visitor = visitor_scene.instantiate() as Visitor
	visitor.name = "Visitor_%d" % _rng.randi()
	visitor.reduced_motion = _settings.get_value(&"reduced_motion")
	_root.add_child(visitor)
	visitor.global_position = Vector3(start.x, 0.0, start.z)
	visitor.begin(spot, look_at, _edge_point(), COLORS[_rng.randi() % COLORS.size()])
	visitor.say(_pick(_arrival_lines()))
	visitor_arrived.emit(visitor)
	return visitor


## Everyone present cheers (unlocks, successes). Plays the cheer sound once.
func cheer_all(pool: PackedStringArray) -> void:
	var visitors: Array[Visitor] = get_visitors()
	for visitor: Visitor in visitors:
		visitor.react(_pick(pool))
	if not visitors.is_empty():
		_audio.play(&"visitor_cheer")


func remove_all() -> void:
	for visitor: Visitor in get_visitors():
		_root.remove_child(visitor)
		visitor.queue_free()


func _on_timer() -> void:
	spawn_now()


func _on_setting_changed(key: StringName) -> void:
	if key == &"visitors":
		if is_enabled():
			if _timer.is_stopped():
				_timer.start()
		else:
			_timer.stop()
			remove_all()
	elif key == &"reduced_motion":
		for visitor: Visitor in get_visitors():
			visitor.reduced_motion = _settings.get_value(&"reduced_motion")


func _on_test_finished(result: ChallengeEvaluator.Result, _text: String, _hint: String) -> void:
	var success: bool = result == ChallengeEvaluator.Result.SUCCESS
	cheer_all(lines.test_success if success else lines.test_try_again)
	if success:
		spawn_now()  # good news travels


## What the visitor talks about first, chosen from the build.
func _arrival_lines() -> PackedStringArray:
	var has_vehicle: bool = false
	for id: String in _construction.get_part_ids():
		if _construction.get_definition(id).category == &"vehicle":
			has_vehicle = true
			break
	if has_vehicle and _rng.randf() < 0.6:
		return lines.arrive_vehicle
	if _construction.part_count() >= 30 and _rng.randf() < 0.6:
		return lines.arrive_big_build
	if _construction.graph.link_count() >= 3 and _rng.randf() < 0.5:
		return lines.arrive_connected
	return lines.arrive_generic


## A random part of the build (or, during a test, what the camera follows).
func _point_of_interest() -> Vector3:
	var focus: RigidBody3D = _simulation.get_focus_body()
	if focus != null:
		return focus.global_position
	var ids: PackedStringArray = _construction.get_part_ids()
	return _construction.get_part_transform(ids[_rng.randi() % ids.size()]).origin


func _edge_point() -> Vector3:
	var angle: float = _rng.randf() * TAU
	return Vector3(cos(angle) * EDGE_DISTANCE, 0.0, sin(angle) * EDGE_DISTANCE)


func _pick(pool: PackedStringArray) -> String:
	return pool[_rng.randi() % pool.size()] if not pool.is_empty() else ""
