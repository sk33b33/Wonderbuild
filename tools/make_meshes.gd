extends SceneTree
## Writes WonderBuild's generated meshes and toy materials as resources, so
## nothing is built at run time and every colour lives in one table.
## Run from the repository root:
##   godot --headless --path . -s res://tools/make_meshes.gd
## Everything is made here from code, so there are no third-party assets.

const MESH_DIR := "res://resources/meshes/"
const MATERIAL_DIR := "res://resources/materials/"
const TOY_SHADER := "res://shaders/toy_plastic.gdshader"

## name: [shape, size, edge radius, segments]. Sizes match the collision shapes.
const MESHES := {
	# World (WB-029).
	"world_island": ["box", Vector3(40, 1.6, 40), 0.35, 3],
	"world_beach": ["box", Vector3(44, 1.0, 44), 0.5, 3],
	"world_bank": ["box", Vector3(12, 2, 10), 0.3, 3],
	"world_ramp": ["box", Vector3(4, 0.4, 8.25), 0.12, 2],
	# Parts and test cart (WB-030). Two steps per edge: up to 200 parts on a phone.
	"part_block": ["box", Vector3(1, 1, 1), 0.08, 2],
	"part_beam": ["box", Vector3(2, 0.5, 0.5), 0.06, 2],
	"part_long_beam": ["box", Vector3(4, 0.5, 0.5), 0.06, 2],
	"part_panel": ["box", Vector3(2, 0.2, 2), 0.05, 2],
	"part_pillar": ["box", Vector3(0.5, 2, 0.5), 0.06, 2],
	"part_cart_chassis": ["box", Vector3(2, 0.4, 3), 0.08, 2],
	"part_ramp": ["wedge", Vector3(2, 1, 2), 0.07, 2],
	"cart_body": ["box", Vector3(1, 0.35, 1.6), 0.08, 3],
	"cart_bumper": ["box", Vector3(0.6, 0.12, 0.2), 0.04, 2],
}

## name: [colour, wood (0–1), roughness]. Toy colours: clear, warm and a little
## soft, so shapes and kinds of part are easy to tell apart.
const MATERIALS := {
	"toy_block": [Color(0.98, 0.76, 0.25), 0.0, 0.42],
	"toy_beam": [Color(0.86, 0.61, 0.37), 1.0, 0.55],
	"toy_long_beam": [Color(0.74, 0.50, 0.30), 1.0, 0.55],
	"toy_panel": [Color(0.22, 0.68, 0.74), 0.0, 0.40],
	"toy_pillar": [Color(0.95, 0.91, 0.82), 0.0, 0.45],
	"toy_ramp": [Color(0.96, 0.49, 0.40), 0.0, 0.42],
	"toy_chassis": [Color(0.88, 0.29, 0.27), 0.0, 0.40],
	"toy_tyre": [Color(0.17, 0.18, 0.22), 0.0, 0.75],
	"toy_hub": [Color(0.99, 0.80, 0.26), 0.0, 0.35],
	"toy_missing": [Color(0.62, 0.62, 0.67), 0.0, 0.50],
	"toy_cart": [Color(0.30, 0.52, 0.96), 0.0, 0.38],
	"toy_trim": [Color(0.97, 0.96, 0.92), 0.0, 0.40],
	# Builder character.
	"toy_overalls": [Color(0.98, 0.56, 0.20), 0.0, 0.55],
	"toy_trousers": [Color(0.24, 0.33, 0.56), 0.0, 0.60],
	"toy_face": [Color(0.98, 0.93, 0.84), 0.0, 0.45],
	"toy_hardhat": [Color(1.00, 0.82, 0.16), 0.0, 0.30],
	"toy_eyes": [Color(0.10, 0.11, 0.16), 0.0, 0.20],
	"toy_boots": [Color(0.36, 0.25, 0.18), 0.0, 0.60],
}


## Extra look (WB-040), by material name. part_size matches the mesh it covers,
## hazard adds stripes along the bottom, lugs is the number of tread lugs.
const DETAIL := {
	"toy_block": {"part_size": Vector3(1, 1, 1), "hazard": 1.0},
	"toy_beam": {"part_size": Vector3(2, 0.5, 0.5)},
	"toy_long_beam": {"part_size": Vector3(4, 0.5, 0.5)},
	"toy_panel": {"part_size": Vector3(2, 0.2, 2)},
	"toy_pillar": {"part_size": Vector3(0.5, 2, 0.5)},
	"toy_ramp": {"part_size": Vector3(2, 1, 2)},
	"toy_chassis": {"part_size": Vector3(2, 0.4, 3)},
	"toy_tyre": {"lugs": 18.0},
}


func _initialize() -> void:
	for dir: String in [MESH_DIR, MATERIAL_DIR]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for mesh_name: String in MESHES:
		var spec: Array = MESHES[mesh_name]
		var mesh: ArrayMesh
		if spec[0] == "wedge":
			mesh = RoundedBox.build_wedge(spec[1], spec[2], spec[3])
		else:
			mesh = RoundedBox.build(spec[1], spec[2], spec[3])
		_save(mesh, MESH_DIR + mesh_name + ".res", "%d vertices" % mesh.surface_get_array_len(0))
	var shader: Shader = load(TOY_SHADER)
	for material_name: String in MATERIALS:
		var spec: Array = MATERIALS[material_name]
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter(&"albedo", spec[0])
		material.set_shader_parameter(&"wood", spec[1])
		material.set_shader_parameter(&"roughness", spec[2])
		var detail: Dictionary = DETAIL.get(material_name, {})
		for key: String in detail:
			material.set_shader_parameter(StringName(key), detail[key])
		_save(material, MATERIAL_DIR + material_name + ".tres", "")
	quit()


func _save(resource: Resource, path: String, note: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	print("%s %s %s" % [path, "saved" if err == OK else "FAILED %d" % err, note])
