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

## Used instead of the scene's values on the Compatibility renderer, chosen by
## comparing screenshots of both renderers side by side.
const COMPAT_SUN_ENERGY: float = 0.8
const COMPAT_AMBIENT_ENERGY: float = 0.35

@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var sea: MeshInstance3D
## Shared by the island decorations, far islands, clouds and the goal flag.
@export var decor_material: ShaderMaterial

var _drift_tweens: Array[Tween] = []
var _reduced_motion: bool = false


func _ready() -> void:
	if is_compatibility_renderer():
		_use_compatibility_look()
	_start_drifting()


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


func _use_compatibility_look() -> void:
	# Duplicate so the shared resource on disk (and the Mobile look) is untouched.
	var env: Environment = environment.environment.duplicate()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = false
	env.ambient_light_energy = COMPAT_AMBIENT_ENERGY
	environment.environment = env
	sun.light_energy = COMPAT_SUN_ENERGY
