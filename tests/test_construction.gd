extends RefCounted
## WB-007 to WB-009: snapping, rotation, place/move/remove, validation and connections.

const Fixture = preload("res://tests/build_fixture.gd")

var runner: Object


func _frames(count: int = 2) -> void:
	for i: int in count:
		await runner.physics_frame


func test_surface_snap_rests_on_ground_and_snaps_to_grid() -> void:
	var f := Fixture.new(runner)
	var snap := SnapSolver.new()
	var block: PartDefinition = f.definition(&"block")
	var result: PlacementResult = snap.solve(block, 0.0, Fixture.hit(Vector3(0.3, 0, 0.2)), f.construction)
	runner.check(result.is_valid(), "surface snap failed: %s" % result.message)
	# Edges snap to the nearest 0.5 m line: x edge -0.2 -> 0, z edge -0.3 -> -0.5.
	runner.check(result.transform.origin.is_equal_approx(Vector3(0.5, 0.5, 0.0)), "block at %s, expected (0.5, 0.5, 0)" % result.transform.origin)
	snap.grid_enabled = false
	result = snap.solve(block, 0.0, Fixture.hit(Vector3(0.3, 0, 0.2)), f.construction)
	runner.check(result.transform.origin.is_equal_approx(Vector3(0.3, 0.5, 0.2)), "grid off should not snap (%s)" % result.transform.origin)
	snap.grid_enabled = true
	snap.grid_cell = 1.0
	result = snap.solve(block, 0.0, Fixture.hit(Vector3(0.3, 0, 0.2)), f.construction)
	runner.check(result.transform.origin.is_equal_approx(Vector3(0.5, 0.5, 0.5)), "1 m grid put block at %s" % result.transform.origin)
	runner.check(snap.solve(block, 0.0, {}, f.construction).reason == PlacementResult.Reason.NO_SURFACE, "no hit should be NO_SURFACE")
	f.free_all()


func test_rotation_changes_footprint() -> void:
	var f := Fixture.new(runner)
	var snap := SnapSolver.new()
	var beam: PartDefinition = f.definition(&"beam")  # 2 x 0.5 x 0.5
	var straight: PlacementResult = snap.solve(beam, 0.0, Fixture.hit(Vector3(0.1, 0, 0.1)), f.construction)
	var turned: PlacementResult = snap.solve(beam, deg_to_rad(90.0), Fixture.hit(Vector3(0.1, 0, 0.1)), f.construction)
	runner.check(straight.transform.origin.is_equal_approx(Vector3(0.0, 0.25, 0.25)), "beam at %s" % straight.transform.origin)
	runner.check(turned.transform.origin.is_equal_approx(Vector3(0.25, 0.25, 0.0)), "turned beam at %s" % turned.transform.origin)
	var x_axis: Vector3 = turned.transform.basis.x
	runner.check(x_axis.is_equal_approx(Vector3(0, 0, -1)), "turned beam long axis %s" % x_axis)
	var tilted: PlacementResult = snap.solve(beam, deg_to_rad(15.0), Fixture.hit(Vector3(0, 0, 0)), f.construction)
	runner.check(is_equal_approx(rad_to_deg(tilted.transform.basis.get_euler().y), 15.0), "15 degree step not applied")
	f.free_all()


func test_place_move_remove_without_lost_references() -> void:
	var f := Fixture.new(runner)
	var id: String = f.construction.add_part(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	runner.check(id != "" and f.construction.has_part(id), "block not added")
	var node: Node3D = f.construction.get_part_node(id)
	runner.check(f.construction.find_part_id(node) == id, "collider does not map back to its id")
	runner.check(f.construction.move_part(id, Transform3D(Basis.IDENTITY, Vector3(3, 0.5, 0))), "move failed")
	runner.check(f.construction.get_part_node(id) == node, "move replaced the node")
	runner.check(node.global_position.is_equal_approx(Vector3(3, 0.5, 0)), "node not moved")
	var state: Dictionary = f.construction.capture_part_state(id)
	runner.check(f.construction.remove_part(id), "remove failed")
	runner.check(not f.construction.has_part(id) and f.construction.part_count() == 0, "part still present")
	runner.check(f.construction.restore_part_state(state) == id, "restore did not keep the id")
	runner.check(f.construction.get_part_transform(id).origin.is_equal_approx(Vector3(3, 0.5, 0)), "restore lost the transform")
	runner.check(f.construction.restore_part_state({"part_id": "block"}) == "", "malformed state was accepted")
	f.free_all()


func test_validation_reasons() -> void:
	var f := Fixture.new(runner)
	var block: PartDefinition = f.definition(&"block")
	var spot := Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))
	f.construction.add_part(&"block", spot)
	await _frames()
	runner.check(f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(2, 0.5, 0))).is_valid(),
		"a free spot on the ground was refused")
	var overlap: PlacementResult = f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(0.4, 0.5, 0)))
	runner.check(overlap.reason == PlacementResult.Reason.OVERLAP and overlap.message.contains("block"),
		"overlap not reported (%s: %s)" % [overlap.reason, overlap.message])
	var buried: PlacementResult = f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(5, 0, 0)))
	runner.check(buried.reason == PlacementResult.Reason.OVERLAP, "part inside the ground was allowed")
	var touching: PlacementResult = f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(1, 0.5, 0)))
	runner.check(touching.is_valid(), "touching faces counted as overlap: %s" % touching.message)
	var outside: PlacementResult = f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(30, 0.5, 0)))
	runner.check(outside.reason == PlacementResult.Reason.OUT_OF_BOUNDS, "outside the build area was allowed")
	runner.check(f.construction.validate_placement(null, spot).reason == PlacementResult.Reason.NO_DEFINITION, "null definition allowed")
	f.construction.max_parts = 1
	runner.check(f.construction.validate_placement(block, Transform3D(Basis.IDENTITY, Vector3(4, 0.5, 0))).reason
		== PlacementResult.Reason.PART_LIMIT, "part budget not enforced")
	runner.check(f.construction.validate_placement(block, spot, f.construction.get_part_ids()[0], false).is_valid(),
		"moving a part onto its own spot should be allowed")
	f.free_all()


func test_connector_snap_and_structural_links() -> void:
	var f := Fixture.new(runner)
	var snap := SnapSolver.new()
	var a: String = f.construction.add_part(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	await _frames()
	# Aim at the top face of block A, a little off-centre.
	var result: PlacementResult = snap.solve(f.definition(&"block"), 0.0,
		Fixture.hit(Vector3(0.2, 1.0, -0.1), Vector3.UP, f.construction.get_part_node(a)), f.construction)
	runner.check(result.is_valid() and result.snapped_to_connector, "did not snap to the top connector")
	runner.check(result.transform.origin.is_equal_approx(Vector3(0, 1.5, 0)), "stacked block at %s" % result.transform.origin)
	var b: String = f.construction.add_part(&"block", result.transform)
	runner.check(f.construction.graph.are_connected(a, b), "stacked blocks are not linked")
	var link: Dictionary = f.construction.graph.links_of(b)[0]
	runner.check(link["connector_type"] == ConnectorRules.STRUCTURAL, "link type %s" % link["connector_type"])
	# A beam attached to A's side by its end.
	result = snap.solve(f.definition(&"beam"), 0.0,
		Fixture.hit(Vector3(0.5, 0.5, 0.0), Vector3.RIGHT, f.construction.get_part_node(a)), f.construction)
	runner.check(result.transform.origin.is_equal_approx(Vector3(1.5, 0.5, 0)), "side beam at %s" % result.transform.origin)
	var beam: String = f.construction.add_part(&"beam", result.transform)
	runner.check(f.construction.graph.are_connected(a, beam), "side beam not linked")
	# Links follow moves and removals.
	f.construction.move_part(b, Transform3D(Basis.IDENTITY, Vector3(-5, 0.5, 0)))
	runner.check(not f.construction.graph.are_connected(a, b), "link survived moving the block away")
	f.construction.move_part(b, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)))
	runner.check(f.construction.graph.are_connected(a, b), "link not restored after moving back")
	f.construction.remove_part(a)
	runner.check(f.construction.graph.link_count() == 0, "links left after removing the shared block")
	f.free_all()


func test_wheels_fit_wheel_mounts_only() -> void:
	var f := Fixture.new(runner)
	var snap := SnapSolver.new()
	var block: String = f.construction.add_part(&"block", Transform3D(Basis.IDENTITY, Vector3(-5, 0.5, 0)))
	var cart: String = f.construction.add_part(&"cart_chassis", Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0)))
	await _frames()
	var wheel: PartDefinition = f.definition(&"wheel")
	var on_block: PlacementResult = snap.solve(wheel, 0.0,
		Fixture.hit(Vector3(-4.5, 0.5, 0), Vector3.RIGHT, f.construction.get_part_node(block)), f.construction)
	runner.check(on_block.reason == PlacementResult.Reason.INCOMPATIBLE_CONNECTOR, "wheel on a block was not refused")
	runner.check(on_block.message.contains("wheel mounts"), "no explanation: '%s'" % on_block.message)
	var on_cart: PlacementResult = snap.solve(wheel, 0.0,
		Fixture.hit(Vector3(1.0, 0.7, 0.9), Vector3.RIGHT, f.construction.get_part_node(cart)), f.construction)
	runner.check(on_cart.is_valid(), "wheel on a wheel mount refused: %s" % on_cart.message)
	runner.check(on_cart.transform.origin.is_equal_approx(Vector3(1.15, 0.7, 1.0)), "wheel at %s" % on_cart.transform.origin)
	runner.check(f.construction.validate_placement(wheel, on_cart.transform).is_valid(), "mounted wheel overlaps the cart")
	var wheel_id: String = f.construction.add_part(&"wheel", on_cart.transform)
	var links: Array[Dictionary] = f.construction.graph.links_of(wheel_id)
	runner.check(links.size() == 1 and links[0]["connector_type"] == ConnectorRules.WHEEL_MOUNT, "wheel not linked by its mount")
	var block_on_mount: PlacementResult = snap.solve(f.definition(&"block"), 0.0,
		Fixture.hit(Vector3(-1.0, 0.7, -0.9), Vector3.LEFT, f.construction.get_part_node(cart)), f.construction)
	runner.check(block_on_mount.reason == PlacementResult.Reason.INCOMPATIBLE_CONNECTOR
		and block_on_mount.message.contains("only hold wheels"), "block on a wheel mount: '%s'" % block_on_mount.message)
	f.free_all()


func test_missing_part_id_restores_as_placeholder() -> void:
	var f := Fixture.new(runner)
	var id: String = f.construction.restore_part_state(
		{"instance_id": "old1", "part_id": "gear_v0", "transform": Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))})
	runner.check(id == "old1", "placeholder part not created")
	runner.check(f.construction.get_definition(id).is_placeholder, "unknown id did not get a placeholder")
	runner.check(f.construction.capture_part_state(id)["part_id"] == &"gear_v0", "placeholder lost the saved id")
	runner.check(f.construction.validate_placement(f.construction.get_definition(id), Transform3D.IDENTITY).reason
		== PlacementResult.Reason.NO_DEFINITION, "placeholders should not be placeable as new parts")
	f.free_all()
