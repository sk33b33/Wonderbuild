class_name BuildEffects
extends Node3D
## Small, friendly feedback for building (WB-033):
## - a placed or moved part "pops" (its meshes grow slightly and settle; the
##   physics body is never scaled), with a puff of dust at its base. A part that
##   snaps onto another gets a pale yellow puff instead.
## - a deleted part leaves a small puff where it was.
## - a challenge solved throws a burst of confetti over the goal flag.
## Everything is skipped with Reduced motion. Puffs come from a small pool of
## one-shot particle emitters that hide when done, so nothing draws while idle.
## Listens to signals only; gameplay code never calls this.

const POP_TIME: float = 0.24
const POP_FROM: float = 0.82
const POP_OVERSHOOT: float = 1.06
const PUFF_POOL: int = 4
const DUST_COLOR := Color(0.96, 0.92, 0.82)
const SNAP_COLOR := Color(1.0, 0.88, 0.45)
const CONFETTI_COLORS: Array[Color] = [Color(1.0, 0.80, 0.24), Color(0.96, 0.49, 0.40),
	Color(0.30, 0.52, 0.96), Color(0.36, 0.70, 0.34), Color(0.98, 0.62, 0.72)]

var reduced_motion: bool = false

var _build_controller: BuildController
var _construction: ConstructionService
var _evaluator: ChallengeEvaluator
var _puffs: Array[CPUParticles3D] = []
var _next_puff: int = 0
var _confetti: CPUParticles3D


func setup(build_controller: BuildController, construction: ConstructionService, evaluator: ChallengeEvaluator) -> void:
	_build_controller = build_controller
	_construction = construction
	_evaluator = evaluator
	for i: int in PUFF_POOL:
		var puff: CPUParticles3D = _make_puff()
		puff.name = "Puff%d" % i
		add_child(puff)
		_puffs.append(puff)
	_confetti = _make_confetti()
	add_child(_confetti)
	build_controller.acted.connect(_on_build_acted)
	evaluator.finished.connect(_on_test_finished)


## How many effects are drawing right now (for tests).
func active_count() -> int:
	var count: int = 0
	for emitter: CPUParticles3D in _puffs + [_confetti]:
		if emitter.visible:
			count += 1
	return count


func _on_build_acted(kind: StringName, instance_id: String) -> void:
	if reduced_motion:
		return
	match kind:
		&"placed", &"moved", &"snapped":
			var node: Node3D = _construction.get_part_node(instance_id)
			if node == null:
				return
			var meshes: Array[MeshInstance3D] = _visual_meshes(node)
			_pop(instance_id, node, meshes)
			_puff(_base_of(node, meshes), SNAP_COLOR if kind == &"snapped" else DUST_COLOR)
		&"deleted":
			_puff(_build_controller.last_deleted_position, DUST_COLOR)


func _on_test_finished(result: ChallengeEvaluator.Result, _text: String, _hint: String) -> void:
	if reduced_motion or result != ChallengeEvaluator.Result.SUCCESS:
		return
	var flag: Node3D = _evaluator.get_props().find_child("GoalFlag", true, false) if _evaluator.get_props() else null
	if flag == null:
		return
	_confetti.global_position = flag.global_position + Vector3(0, 3.2, 0)
	_fire(_confetti)


# --- Pop -----------------------------------------------------------------------

## The part's own meshes (not nested ones: scaling a mesh scales its children).
static func _visual_meshes(node: Node3D) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			meshes.append(child)
	return meshes


func _pop(instance_id: String, node: Node3D, meshes: Array[MeshInstance3D]) -> void:
	if meshes.is_empty():
		return
	# Drawn on its own while it pops (PartBatcher would otherwise draw it at rest size).
	_construction.set_part_animating(instance_id, true)
	if node.has_meta(&"pop_tween"):
		var running: Variant = node.get_meta(&"pop_tween")
		if running is Tween and (running as Tween).is_valid():
			(running as Tween).kill()
	var rest: Array[Transform3D] = []
	for mesh: MeshInstance3D in meshes:
		# A pop already running: settle from where the meshes rest, not mid-pop.
		rest.append(mesh.get_meta(&"pop_rest", mesh.transform))
		mesh.set_meta(&"pop_rest", rest[-1])
	var apply := func(factor: float) -> void:
		for i: int in meshes.size():
			if is_instance_valid(meshes[i]):
				meshes[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * factor), Vector3.ZERO) * rest[i]
	var tween: Tween = node.create_tween()
	node.set_meta(&"pop_tween", tween)
	tween.tween_method(apply, POP_FROM, POP_OVERSHOOT, POP_TIME * 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(apply, POP_OVERSHOOT, 1.0, POP_TIME * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		for mesh: MeshInstance3D in meshes:
			if is_instance_valid(mesh):
				mesh.remove_meta(&"pop_rest")
		_construction.set_part_animating(instance_id, false))


## Bottom centre of the part's meshes, in world space.
static func _base_of(node: Node3D, meshes: Array[MeshInstance3D]) -> Vector3:
	if meshes.is_empty():
		return node.global_position
	var box: AABB = meshes[0].global_transform * meshes[0].get_aabb()
	for mesh: MeshInstance3D in meshes:
		box = box.merge(mesh.global_transform * mesh.get_aabb())
	return Vector3(box.get_center().x, box.position.y + 0.05, box.get_center().z)


# --- Particles -----------------------------------------------------------------

func _puff(at: Vector3, color: Color) -> void:
	var puff: CPUParticles3D = _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	puff.global_position = at
	puff.color = color
	_fire(puff)


func _fire(emitter: CPUParticles3D) -> void:
	emitter.visible = true
	emitter.restart()


func _make_emitter(amount: int, lifetime: float, radius: float) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.emitting = false
	emitter.visible = false
	emitter.local_coords = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	emitter.mesh = mesh
	emitter.finished.connect(func() -> void: emitter.visible = false)
	return emitter


func _make_puff() -> CPUParticles3D:
	var puff: CPUParticles3D = _make_emitter(12, 0.6, 0.15)
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	puff.emission_ring_axis = Vector3.UP
	puff.emission_ring_radius = 0.45
	puff.emission_ring_inner_radius = 0.3
	puff.emission_ring_height = 0.0
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.gravity = Vector3(0, -1.0, 0)
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 1.4
	puff.damping_min = 2.0
	puff.damping_max = 3.0
	puff.scale_amount_min = 0.8
	puff.scale_amount_max = 1.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.2))
	puff.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.0)])
	puff.color_ramp = fade
	return puff


func _make_confetti() -> CPUParticles3D:
	var confetti: CPUParticles3D = _make_emitter(70, 2.2, 0.06)
	confetti.name = "Confetti"
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	confetti.emission_sphere_radius = 0.5
	confetti.direction = Vector3.UP
	confetti.spread = 75.0
	confetti.gravity = Vector3(0, -4.0, 0)
	confetti.initial_velocity_min = 2.2
	confetti.initial_velocity_max = 4.0
	confetti.damping_min = 1.0
	confetti.damping_max = 1.5
	confetti.angular_velocity_min = -360.0
	confetti.angular_velocity_max = 360.0
	confetti.particle_flag_rotate_y = true
	# Each piece gets one of the toy colours (constant steps, no blends between them).
	var colors := Gradient.new()
	var offsets := PackedFloat32Array()
	for i: int in CONFETTI_COLORS.size():
		offsets.append(float(i) / CONFETTI_COLORS.size())
	colors.offsets = offsets
	colors.colors = PackedColorArray(CONFETTI_COLORS)
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	confetti.color_initial_ramp = colors
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	confetti.color_ramp = fade
	# Flat little squares rather than balls.
	var square := BoxMesh.new()
	square.size = Vector3(0.2, 0.02, 0.14)
	square.material = (confetti.mesh as SphereMesh).material
	confetti.mesh = square
	return confetti
