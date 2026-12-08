class_name WorldLook
extends Node3D
## Root script of the island scene: keeps its look the same everywhere (WB-029).
## - The OpenGL "Compatibility" renderer (used on phones without Vulkan) lights
##   scenes much brighter than the Mobile renderer, so it gets its own exposure.
## - Reduced motion stops the sea's ripples and the trees, flowers and goal flag
##   swaying (they share one decor material, WB-032).

## Used instead of the scene's values on the Compatibility renderer, chosen by
## comparing screenshots of both renderers side by side.
const COMPAT_SUN_ENERGY: float = 0.8
const COMPAT_AMBIENT_ENERGY: float = 0.35

@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var sea: MeshInstance3D
## Shared by the island decorations, far islands, clouds and the goal flag.
@export var decor_material: ShaderMaterial


func _ready() -> void:
	if is_compatibility_renderer():
		_use_compatibility_look()


static func is_compatibility_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func set_reduced_motion(enabled: bool) -> void:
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
