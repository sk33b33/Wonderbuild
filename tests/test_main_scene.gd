extends RefCounted
## WB-004: the main scene launches cleanly, the player moves, looks and respawns.

var runner: Object


func _spawn_main() -> Main:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	runner.check(path == "res://scenes/main/main.tscn", "main scene is %s" % path)
	var packed: PackedScene = load(path)
	runner.check(packed != null, "main scene failed to load")
	var main: Main = packed.instantiate() as Main
	runner.root.add_child(main)
	return main


func _physics_frames(count: int) -> void:
	for i: int in count:
		await runner.physics_frame


func test_main_scene_composition() -> void:
	var main: Main = _spawn_main()
	await runner.process_frame
	runner.check(main.player != null, "no Player")
	runner.check(main.player.get_camera().current, "player camera is not current")
	var spawn: Marker3D = main.get_node(^"World/PlayerSpawn")
	# Compare on the ground plane: physics may already have let the player settle a little.
	var offset: Vector3 = main.player.global_position - spawn.global_position
	runner.check(Vector2(offset.x, offset.z).length() < 0.01 and absf(offset.y) < 0.2,
		"player did not start at PlayerSpawn (offset %s)" % offset)
	runner.check(not main.touch_controls.visible, "touch controls visible without a touchscreen")
	var pitch: float = rad_to_deg(main.player.get_node(^"CameraPivot").rotation.x)
	runner.check(is_equal_approx(snappedf(pitch, 0.1), -20.0), "camera pitch is %f, expected -20" % pitch)
	var ramp: Node3D = main.get_node(^"World/WestRamp")
	runner.check(ramp.rotation.x > 0.0, "ramp should tilt up towards the west bank")
	main.free()


func test_player_lands_and_walks_forward() -> void:
	var main: Main = _spawn_main()
	var player: Player = main.player
	await _physics_frames(30)
	runner.check(player.is_on_floor(), "player not on the ground after spawning")
	var start: Vector3 = player.global_position
	Input.action_press(&"move_forward")
	await _physics_frames(30)
	Input.action_release(&"move_forward")
	var moved: Vector3 = player.global_position - start
	# Camera yaw 0 means forward is -Z.
	runner.check(moved.z < -1.0, "player did not walk forward (moved %s)" % moved)
	runner.check(absf(moved.y) < 0.1, "player left the ground while walking (moved %s)" % moved)
	main.free()


func test_stick_and_touch_look_rotate_camera() -> void:
	var main: Main = _spawn_main()
	var player: Player = main.player
	await runner.process_frame
	var yaw_before: float = player.get_camera_yaw()
	Input.action_press(&"look_right")
	await _physics_frames(10)
	Input.action_release(&"look_right")
	runner.check(player.get_camera_yaw() < yaw_before, "right stick did not turn the camera right")
	var yaw_mid: float = player.get_camera_yaw()
	main.touch_controls.look_dragged.emit(Vector2(-100, 0))
	runner.check(player.get_camera_yaw() > yaw_mid, "touch drag did not turn the camera")
	main.free()


func test_falling_off_respawns_player() -> void:
	var main: Main = _spawn_main()
	var player: Player = main.player
	await runner.process_frame
	var spawn: Vector3 = player.global_position
	player.global_position = Vector3(0, -25, 0)
	await _physics_frames(2)
	runner.check(player.global_position.distance_to(spawn) < 0.5, "player was not respawned")
	main.free()


func test_player_can_walk_up_ramp_onto_west_bank() -> void:
	var main: Main = _spawn_main()
	var player: Player = main.player
	player.set_spawn(Transform3D(Basis.IDENTITY, Vector3(-9, 0.1, 7)))
	await _physics_frames(10)
	Input.action_press(&"move_forward")
	await _physics_frames(240)
	Input.action_release(&"move_forward")
	runner.check(player.global_position.y > 1.9, "player did not reach the bank top (y=%f)" % player.global_position.y)
	runner.check(player.global_position.z < -4.0, "player did not get onto the bank (z=%f)" % player.global_position.z)
	main.free()
