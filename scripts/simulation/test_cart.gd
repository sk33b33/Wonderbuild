class_name TestCart
extends VehicleBody3D
## The challenge's test vehicle: drives itself forward at a gentle speed.
## Not built by the player; spawned for each test run and removed on reset.

@export var drive_force: float = 90.0
@export var max_speed: float = 3.0
@export var brake_force: float = 4.0

## Dust kicked up by the rear wheels while it drives (WB-035). Off with Reduced motion.
var dust_enabled: bool = true:
	set(value):
		dust_enabled = value
		if not value:
			_set_dust(false)

const DUST_MIN_SPEED: float = 0.8
const DUST_COLOR := Color(0.95, 0.9, 0.78, 0.7)

var driving: bool = false

var _dust: Array[CPUParticles3D] = []
var _dust_on: bool = false


func _ready() -> void:
	# Rear wheels are the ones behind the middle (the cart drives towards +Z).
	for wheel: VehicleWheel3D in find_children("*", "VehicleWheel3D", false, false):
		if wheel.position.z < 0.0:
			var puff: CPUParticles3D = _make_dust()
			puff.position = wheel.position + Vector3(0, -0.2, -0.3)
			add_child(puff)
			_dust.append(puff)


func _physics_process(_delta: float) -> void:
	_update_dust()
	if driving and get_forward_speed() < max_speed:
		engine_force = drive_force
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 0.0 if driving else brake_force


## Speed along the cart's own forward axis (+Z), in m/s.
func get_forward_speed() -> float:
	return linear_velocity.dot(global_basis.z)


## Dust only while moving along the ground; a wheel in the air (after a jump or a
## fall) kicks up nothing.
func _update_dust() -> void:
	var on: bool = dust_enabled and driving and absf(get_forward_speed()) > DUST_MIN_SPEED
	if on:
		on = false
		for wheel: VehicleWheel3D in find_children("*", "VehicleWheel3D", false, false):
			on = on or wheel.is_in_contact()
	_set_dust(on)


func _set_dust(on: bool) -> void:
	if on == _dust_on:
		return
	_dust_on = on
	for puff: CPUParticles3D in _dust:
		puff.emitting = on


func is_dust_on() -> bool:
	return _dust_on


func _make_dust() -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.name = "Dust"
	puff.amount = 8
	puff.lifetime = 0.7
	puff.emitting = false
	puff.local_coords = false
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.direction = Vector3(0, 1, -1)
	puff.spread = 35.0
	puff.gravity = Vector3(0, 0.2, 0)
	puff.initial_velocity_min = 0.4
	puff.initial_velocity_max = 0.9
	puff.damping_min = 1.0
	puff.damping_max = 2.0
	puff.scale_amount_min = 0.7
	puff.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(0.4, 1.0))
	grow.add_point(Vector2(1.0, 0.2))
	puff.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([DUST_COLOR, Color(DUST_COLOR, 0.0)])
	puff.color_ramp = fade
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	puff.mesh = mesh
	return puff
