extends RefCounted
## Shared helpers for tests that run the real main scene.

const TEST_SAVE_DIR: String = "user://test_saves"
const TEST_SETTINGS: String = "user://test_settings.cfg"
const TEST_PROGRESS: String = "user://test_progress.cfg"


## Main scene with saving pointed at a test folder and no autosave restore,
## so tests never touch (or depend on) the player's real saves.
## Settings start from the defaults (the test settings file is removed unless
## keep_settings) and the tutorial stays off unless start_tutorial.
static func spawn_main(tree: SceneTree, save_directory: String = TEST_SAVE_DIR, restore_autosave: bool = false,
		start_tutorial: bool = false, keep_settings: bool = false, show_intro: bool = false) -> Main:
	if not keep_settings and FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(TEST_SETTINGS)
	if not keep_settings and FileAccess.file_exists(TEST_PROGRESS):
		DirAccess.remove_absolute(TEST_PROGRESS)
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.save_directory = save_directory
	main.restore_autosave = restore_autosave
	main.settings_path = TEST_SETTINGS
	main.progress_path = TEST_PROGRESS
	main.start_tutorial = start_tutorial
	main.show_intro = show_intro
	tree.root.add_child(main)
	return main


static func clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
