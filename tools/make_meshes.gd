extends SceneTree
## Writes WonderBuild's generated meshes as resources, so nothing is built at run time.
## Run from the repository root:
##   godot --headless --path . -s res://tools/make_meshes.gd
## Everything is made here from code, so there are no third-party assets.

const OUT := "res://resources/meshes/"

## name: [size, edge radius, segments]
const MESHES := {
	# World (WB-029). Sizes match the collision boxes in world_test_island.tscn.
	"world_island": [Vector3(40, 1.6, 40), 0.35, 3],
	"world_beach": [Vector3(44, 1.0, 44), 0.5, 3],
	"world_bank": [Vector3(12, 2, 10), 0.3, 3],
	"world_ramp": [Vector3(4, 0.4, 8.25), 0.12, 2],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for mesh_name: String in MESHES:
		var spec: Array = MESHES[mesh_name]
		var mesh: ArrayMesh = RoundedBox.build(spec[0], spec[1], spec[2])
		var path: String = OUT + mesh_name + ".res"
		var err: Error = ResourceSaver.save(mesh, path)
		print("%s %s (%d vertices)" % [path, "saved" if err == OK else "FAILED %d" % err,
			mesh.surface_get_array_len(0)])
	quit()
