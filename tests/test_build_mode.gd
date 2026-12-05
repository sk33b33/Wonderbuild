extends RefCounted
## WB-006, WB-008, WB-011: the core build loop in the real main scene, driven
## the way players drive it: actions (keys/pad), HUD buttons and touch taps.

var runner: Object


func _spawn_main() -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	runner.root.add_child(main)
	return main


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _enter_build(main: Main) -> BuildController:
	await _frames(10)  # let the player land
	main.build_controller.perform(&"build_toggle")
	await _frames()
	return main.build_controller


func test_enter_and_leave_build_mode() -> void:
	var main: Main = _spawn_main()
	await _frames(5)
	var hud: BuildHud = main.build_hud
	runner.check(hud.get_button("BuildButton").visible, "Build button hidden in explore mode")
	runner.check(not hud.get_node(^"BuildUI").visible, "build UI visible in explore mode")
	hud.get_button("BuildButton").pressed.emit()
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.BUILD, "Build button did not enter build mode")
	runner.check(hud.get_node(^"BuildUI").visible and not hud.get_button("BuildButton").visible, "HUD did not switch")
	runner.check(main.get_node(^"PlacementGhost").visible, "no placement preview in build mode")
	runner.check(main.build_controller.get_status_text().begins_with("Can place: Block"),
		"status should say the block can be placed, got '%s'" % main.build_controller.get_status_text())
	hud.get_button("DoneButton").pressed.emit()
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "Done did not leave build mode")
	runner.check(not main.get_node(^"PlacementGhost").visible, "preview still visible after leaving build mode")
	main.free()


func test_real_input_events_toggle_build_mode() -> void:
	var main: Main = _spawn_main()
	await _frames(5)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_B
	key.pressed = true
	Input.parse_input_event(key)
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.BUILD, "B key did not enter build mode")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "controller Y did not leave build mode")
	key.pressed = false
	Input.parse_input_event(key)
	pad.pressed = false
	Input.parse_input_event(pad)
	await _frames()
	main.free()


func test_place_rotate_undo_redo_with_buttons() -> void:
	var main: Main = _spawn_main()
	var controller: BuildController = await _enter_build(main)
	var hud: BuildHud = main.build_hud
	hud.get_button("Part_beam").pressed.emit()
	runner.check(controller.current_definition.part_id == &"beam", "palette did not select the beam")
	runner.check(hud.get_button("Part_beam").text.begins_with(">"), "current part not marked with text")
	hud.get_button("TurnRightButton").pressed.emit()
	runner.check(is_equal_approx(controller.yaw_degrees, -165.0) or is_equal_approx(controller.yaw_degrees, 15.0),
		"turn right did not rotate by 15 degrees (%f)" % controller.yaw_degrees)
	hud.get_button("StepButton").pressed.emit()
	runner.check(is_equal_approx(controller.rotation_step_degrees, 45.0) and hud.get_button("StepButton").text == "Turn: 45°",
		"rotation step not cycled to 45")
	hud.get_button("GridButton").pressed.emit()
	runner.check(not controller.is_grid_enabled() and hud.get_button("GridButton").text == "Grid: Off", "grid toggle failed")
	hud.get_button("GridButton").pressed.emit()
	await _frames()
	hud.get_button("PlaceButton").pressed.emit()
	await _frames()
	runner.check(main.construction.part_count() == 1, "Place button did not place a part")
	var id: String = main.construction.get_part_ids()[0]
	runner.check(main.construction.get_definition(id).part_id == &"beam", "placed the wrong part")
	runner.check(is_equal_approx(rad_to_deg(main.construction.get_part_transform(id).basis.get_euler().y), 15.0),
		"placed part lost its rotation")
	runner.check(not hud.get_button("UndoButton").disabled, "Undo disabled after placing")
	hud.get_button("UndoButton").pressed.emit()
	runner.check(main.construction.part_count() == 0, "Undo button did not remove the part")
	hud.get_button("RedoButton").pressed.emit()
	runner.check(main.construction.has_part(id), "Redo button did not bring back the same part")
	main.free()


func test_invalid_placement_is_explained_in_text() -> void:
	var main: Main = _spawn_main()
	var controller: BuildController = await _enter_build(main)
	var camera: Camera3D = main.player.get_camera()
	# A panel on the ground where the crosshair points, placed directly.
	var spot: Vector3 = controller.get_preview().transform.origin
	main.construction.add_part(&"panel", Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.1, spot.z)))
	await _frames()
	# Aim at bare ground 1.3 m to the side: a 1 m block there pokes 0.2 m into the panel.
	controller.set_grid_enabled(false)
	controller.aim_at_touch(camera.unproject_position(Vector3(spot.x + 1.3, 0.0, spot.z)))
	await _frames()
	var preview: PlacementResult = controller.get_preview()
	runner.check(preview.reason == PlacementResult.Reason.OVERLAP, "expected an overlap, got %s at %s" % [preview.reason, preview.transform.origin])
	runner.check(controller.get_status_text() == "Can't place here: Overlaps the panel.",
		"invalid state not explained in text: '%s'" % controller.get_status_text())
	runner.check(not main.get_node(^"PlacementGhost").is_valid_preview(), "ghost shows valid for an invalid spot")
	controller.perform(&"build_place")
	runner.check(main.construction.part_count() == 1, "an invalid placement was placed")
	# With the grid on, the same aim snaps next to the panel instead.
	controller.set_grid_enabled(true)
	await _frames()
	runner.check(controller.get_preview().is_valid(), "grid snap should clear the overlap: %s" % controller.get_status_text())
	controller.aim_at_touch(Vector2(500, 2))  # the sky
	await _frames()
	runner.check(controller.get_status_text().contains("Aim at the ground"), "aiming at the sky not explained: '%s'" % controller.get_status_text())
	runner.check(not main.get_node(^"PlacementGhost").visible, "ghost shown with nothing to place on")
	main.free()


func test_select_move_copy_delete_with_controller_actions() -> void:
	var main: Main = _spawn_main()
	var controller: BuildController = await _enter_build(main)
	var c: ConstructionService = main.construction
	controller.perform(&"build_place")
	await _frames()
	var id: String = c.get_part_ids()[0]
	var node: Node3D = c.get_part_node(id)
	var start: Transform3D = c.get_part_transform(id)
	var aim_at_part: Vector2 = controller.get_aim_position()

	controller.perform(&"build_tool_toggle")  # LT / Tab
	await _frames()
	runner.check(controller.tool == BuildController.Tool.SELECT, "tool toggle failed")
	controller.perform(&"build_place")  # select what the crosshair points at
	runner.check(controller.selected_id == id, "aiming and pressing place did not select the part")
	runner.check(not main.build_hud.get_button("DeleteButton").disabled, "Delete disabled with a selection")

	controller.perform(&"build_place")  # pressing place on the selected part picks it up
	runner.check(controller.moving_id == id and not node.visible, "part not picked up for moving")
	controller.aim_at_touch(controller.get_aim_position() + Vector2(220, 0))
	await _frames()
	controller.perform(&"build_place")
	await _frames()
	runner.check(controller.moving_id == "" and node.visible, "move did not finish")
	runner.check(c.get_part_node(id) == node, "move replaced the part node (lost reference)")
	runner.check(not c.get_part_transform(id).origin.is_equal_approx(start.origin), "part did not move")
	main.undo_redo.undo()
	runner.check(c.get_part_transform(id).origin.is_equal_approx(start.origin), "undo did not return the moved part")

	controller.perform(&"build_rotate_left")
	await _frames()
	runner.check(not is_zero_approx(c.get_part_transform(id).basis.get_euler().y), "rotating the selected part did nothing")

	controller.perform(&"build_duplicate")
	runner.check(controller.tool == BuildController.Tool.PLACE and controller.current_definition == c.get_definition(id),
		"copy did not switch to placing the same part")
	runner.check(is_equal_approx(controller.yaw_degrees, rad_to_deg(c.get_part_transform(id).basis.get_euler().y)),
		"copy did not keep the rotation")

	controller.perform(&"build_tool_toggle")
	await _frames()
	controller.aim_at_touch(aim_at_part)  # in Select, aiming by touch also selects
	runner.check(controller.selected_id == id, "could not select the part again")
	controller.perform(&"build_delete")
	runner.check(not c.has_part(id) and controller.selected_id == "", "delete failed")
	main.undo_redo.undo()
	runner.check(c.has_part(id), "undo did not restore the deleted part")
	main.free()


func test_touch_tap_aims_and_selects() -> void:
	var main: Main = _spawn_main()
	var controller: BuildController = await _enter_build(main)
	var centre: Vector2 = controller.get_aim_position()
	main.touch_controls.tapped.emit(centre + Vector2(150, 40))
	await _frames()
	runner.check(controller.get_aim_source() == BuildController.AimSource.TOUCH, "tap did not move the aim")
	main.build_hud.get_button("PlaceButton").pressed.emit()
	await _frames()
	runner.check(main.construction.part_count() == 1, "tap + Place did not place a part")
	var id: String = main.construction.get_part_ids()[0]
	main.build_hud.get_button("ToolButton").pressed.emit()
	main.touch_controls.tapped.emit(centre + Vector2(150, 40))
	await _frames()
	runner.check(controller.selected_id == id, "tapping a part in Select did not select it")
	main.build_hud.get_button("DeleteButton").pressed.emit()
	runner.check(main.construction.part_count() == 0, "Delete button failed")
	main.free()


func test_leaving_build_mode_clears_selection_and_keeps_parts() -> void:
	var main: Main = _spawn_main()
	var controller: BuildController = await _enter_build(main)
	controller.perform(&"build_place")
	await _frames()
	controller.set_tool(BuildController.Tool.SELECT)
	controller.perform(&"build_place")
	runner.check(controller.selected_id != "", "nothing selected")
	controller.perform(&"build_move")
	controller.perform(&"build_cancel")  # cancels the move
	runner.check(controller.moving_id == "" and controller.selected_id != "", "cancel should end the move but keep the selection")
	controller.perform(&"build_cancel")  # clears the selection
	runner.check(controller.selected_id == "", "second cancel should clear the selection")
	controller.perform(&"build_cancel")  # leaves build mode
	await _frames()
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "third cancel should leave build mode")
	runner.check(main.construction.part_count() == 1, "leaving build mode lost the build")
	main.free()
