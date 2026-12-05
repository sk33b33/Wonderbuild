extends RefCounted
## Shared helpers for tests that run the real main scene.

const TEST_SAVE_DIR: String = "user://test_saves"


## Main scene with saving pointed at a test folder and no autosave restore,
## so tests never touch (or depend on) the player's real saves.
static func spawn_main(tree: SceneTree, save_directory: String = TEST_SAVE_DIR, restore_autosave: bool = false) -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.save_directory = save_directory
	main.restore_autosave = restore_autosave
	tree.root.add_child(main)
	return main


static func clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
