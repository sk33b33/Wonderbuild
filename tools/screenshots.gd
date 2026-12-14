extends SceneTree
## Takes the same set of screenshots every time, to compare look changes (WB-029).
## Needs a display (use xvfb-run on a server). SHOTDIR = output folder (default user://screenshots).
##   xvfb-run godot --path . --resolution 1280x720 -s res://tools/screenshots.gd
## NOSHADOW=1 turns sun shadows off before the first frame (needed with Mesa's
## software Vulkan driver, which breaks all lighting when shadows are on).

var _dir: String


func _initialize() -> void:
	_dir = OS.get_environment("SHOTDIR")
	if _dir == "":
		_dir = OS.get_user_data_dir().path_join("screenshots")
	DirAccess.make_dir_recursive_absolute(_dir)
	_go.call_deferred()


func _shot(file: String) -> void:
	for i: int in 4:
		await process_frame
	root.get_texture().get_image().save_png(_dir.path_join(file))
	print(_dir.path_join(file))


func _go() -> void:
	for path: String in ["user://shot_settings.cfg", "user://shot_progress.cfg"]:
		DirAccess.remove_absolute(path)
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.show_intro = false
	main.save_directory = "user://shot_saves"
	main.settings_path = "user://shot_settings.cfg"
	main.progress_path = "user://shot_progress.cfg"
	main.restore_autosave = false
	if OS.get_environment("NOSHADOW") == "1":
		(main.find_child("Sun", true, false) as DirectionalLight3D).shadow_enabled = false
	root.add_child(main)
	for i: int in 20:
		await physics_frame
	main.tutorial_service.skip()
	main.captions.hide()
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, -8)))
	main.undo_redo.place(&"pillar", Transform3D(Basis.IDENTITY, Vector3(-4, 1.0, -8)))
	main.undo_redo.place(&"ramp", Transform3D(Basis.IDENTITY, Vector3(6, 0.5, 2)))
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(4.5, 0.5, 2)))
	main.undo_redo.place(&"beam", Transform3D(Basis.IDENTITY, Vector3(4.5, 1.15, 2)))
	main.player.global_position = Vector3(0, 0.1, 2)
	for i: int in 20:
		await physics_frame
	await _shot("1_near.png")
	main.build_controller.perform(&"build_toggle")
	for i: int in 10:
		await physics_frame
	await _shot("2_build.png")
	main.build_controller.perform(&"build_toggle")
	main.simulation.start_test()
	for i: int in 90:
		await physics_frame
	await _shot("3_test.png")
	main.simulation.stop_test()
	main.player.global_position = Vector3(0, 6, 16)
	for i: int in 30:
		await physics_frame
	await _shot("4_island.png")
	main.game_menu.open()
	await _shot("5_menu.png")
	main.free()
	for path: String in ["user://shot_settings.cfg", "user://shot_progress.cfg"]:
		DirAccess.remove_absolute(path)
	quit()
