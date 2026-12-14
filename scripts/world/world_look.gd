class_name WorldLook
extends Node3D
## Root script of the island scene: keeps its look the same everywhere (WB-029).
## - The OpenGL "Compatibility" renderer (used on phones without Vulkan) lights
##   scenes much brighter than the Mobile renderer, so it gets its own exposure.
## - Reduced motion stops the sea's ripples and the trees, flowers and goal flag
##   swaying (they share one decor material, WB-032), holds the clouds still and
##   hides the seagulls (WB-035).
## - Clouds and the seagulls' orbits turn slowly by themselves: nodes in this scene
##   with a `drift_seconds` meta each go once round the island in that many seconds.
##   One looping tween per node, so there is no per-frame script.

## How the island is lit at each time of day (WB-039). Every colour is a plain
## number so a preset is easy to tune; "day" is the scene's own look.
const TIMES: Dictionary = {
	"day": {
		"sun_color": Color(1.0, 0.95, 0.86), "sun_energy": 1.5, "sun_elevation": 51.0,
		"sky_top": Color(0.22, 0.48, 0.86), "sky_horizon": Color(0.72, 0.86, 0.96),
		"ground_horizon": Color(0.5, 0.74, 0.86), "ambient": Color(0.78, 0.84, 0.95), "ambient_energy": 0.65,
		"fog": Color(0.72, 0.84, 0.95), "sea_shallow": Color(0.30, 0.78, 0.80), "sea_deep": Color(0.12, 0.42, 0.72),
	},
	"golden": {
		"sun_color": Color(1.0, 0.74, 0.44), "sun_energy": 1.75, "sun_elevation": 17.0,
		"sky_top": Color(0.28, 0.44, 0.80), "sky_horizon": Color(1.0, 0.76, 0.52),
		"ground_horizon": Color(0.96, 0.68, 0.48), "ambient": Color(1.0, 0.86, 0.76), "ambient_energy": 0.85,
		"fog": Color(1.0, 0.78, 0.58), "sea_shallow": Color(0.46, 0.76, 0.70), "sea_deep": Color(0.16, 0.36, 0.64),
	},
	"dusk": {
		"sun_color": Color(1.0, 0.56, 0.42), "sun_energy": 1.3, "sun_elevation": 7.0,
		"sky_top": Color(0.17, 0.22, 0.52), "sky_horizon": Color(0.96, 0.52, 0.46),
		"ground_horizon": Color(0.70, 0.45, 0.50), "ambient": Color(0.74, 0.70, 0.92), "ambient_energy": 0.95,
		"fog": Color(0.86, 0.56, 0.58), "sea_shallow": Color(0.34, 0.56, 0.68), "sea_deep": Color(0.11, 0.22, 0.50),
	},
}

## Used instead of the scene's values on the Compatibility renderer, chosen by
## comparing screenshots of both renderers side by side.
const COMPAT_SUN_ENERGY: float = 0.8
const COMPAT_AMBIENT_ENERGY: float = 0.35
## The scene's own values, which the Compatibility numbers above replace.
const DAY_SUN_ENERGY: float = 1.5
const DAY_AMBIENT_ENERGY: float = 0.65

@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var sea: MeshInstance3D
## Shared by the island decorations, far islands, clouds and the goal flag.
@export var decor_material: ShaderMaterial

var _drift_tweens: Array[Tween] = []
var _reduced_motion: bool = false
var _time_of_day: String = "day"
var _compat_look: bool = false
var _own_environment: bool = false
var _sun_azimuth: Vector2 = Vector2.ZERO
var _sea_material: ShaderMaterial


func _ready() -> void:
	# Own copies, so changing the light never edits the scene's shared resources.
	_make_environment_ours()
	if is_compatibility_renderer():
		_use_compatibility_look()
	_sea_material = (sea.get_surface_override_material(0) as ShaderMaterial).duplicate()
	sea.set_surface_override_material(0, _sea_material)
	var forward: Vector3 = -sun.global_transform.basis.z
	_sun_azimuth = Vector2(forward.x, forward.z).normalized()
	_start_drifting()
	set_time_of_day(_time_of_day)


## Day, golden hour or dusk: sun, sky, fog and sea colours change together.
## Unknown names are ignored.
func set_time_of_day(time_name: String) -> void:
	if not TIMES.has(time_name):
		return
	_time_of_day = time_name
	if environment == null or _sea_material == null:
		return  # not in the scene yet; _ready applies it
	var look: Dictionary = TIMES[time_name]
	var compat: bool = _compat_look
	var env: Environment = environment.environment
	var sky_material := env.sky.sky_material as ProceduralSkyMaterial
	sky_material.sky_top_color = look["sky_top"]
	sky_material.sky_horizon_color = look["sky_horizon"]
	sky_material.ground_horizon_color = look["ground_horizon"]
	env.ambient_light_color = look["ambient"]
	env.ambient_light_energy = float(look["ambient_energy"]) * (COMPAT_AMBIENT_ENERGY / DAY_AMBIENT_ENERGY if compat else 1.0)
	env.fog_light_color = look["fog"]
	if compat:
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.adjustment_enabled = false
	sun.light_color = look["sun_color"]
	sun.light_energy = float(look["sun_energy"]) * (COMPAT_SUN_ENERGY / DAY_SUN_ENERGY if compat else 1.0)
	var elevation: float = deg_to_rad(float(look["sun_elevation"]))
	var shine := Vector3(_sun_azimuth.x * cos(elevation), -sin(elevation), _sun_azimuth.y * cos(elevation))
	sun.global_transform = Transform3D(Basis.looking_at(shine, Vector3.UP), sun.global_position)
	_sea_material.set_shader_parameter(&"shallow", look["sea_shallow"])
	_sea_material.set_shader_parameter(&"deep", look["sea_deep"])


func get_time_of_day() -> String:
	return _time_of_day


static func is_compatibility_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## True while the clouds and gulls are turning.
func is_drifting() -> bool:
	return not _drift_tweens.is_empty() and _drift_tweens[0].is_running()


func _start_drifting() -> void:
	for node: Node in find_children("*", "Node3D", true, false):
		if not node.has_meta(&"drift_seconds"):
			continue
		var tween: Tween = create_tween().set_loops()
		# One full turn from wherever the scene placed it (the gulls start at different angles).
		var start: float = (node as Node3D).rotation.y
		tween.tween_property(node, "rotation:y", start + TAU, float(node.get_meta(&"drift_seconds"))).from(start)
		_drift_tweens.append(tween)
		if _reduced_motion:
			tween.pause()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	for tween: Tween in _drift_tweens:
		if enabled:
			tween.pause()
		else:
			tween.play()
	var gulls: Node3D = find_child("Gulls", true, false) as Node3D
	if gulls != null:
		gulls.visible = not enabled
	var material := sea.get_surface_override_material(0) as ShaderMaterial
	material.set_shader_parameter(&"wave_speed", 0.0 if enabled else 1.0)
	if decor_material != null:
		decor_material.set_shader_parameter(&"sway", 0.0 if enabled else 1.0)


## The Compatibility renderer lights scenes much brighter than Mobile, so the
## light strengths and tonemap are replaced (set_time_of_day scales every time
## of day the same way).
func _use_compatibility_look() -> void:
	_make_environment_ours()
	_compat_look = true
	var env: Environment = environment.environment
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = false
	set_time_of_day(_time_of_day)


## Duplicate so the shared resources on disk (and the Mobile look) stay untouched.
func _make_environment_ours() -> void:
	if _own_environment:
		return
	environment.environment = environment.environment.duplicate(true)
	_own_environment = true
