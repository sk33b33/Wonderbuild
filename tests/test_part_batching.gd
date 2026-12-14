extends RefCounted
## WB-034: settled parts are drawn together (one MultiMesh per mesh and material)
## and nothing else changes: the pictures stay where the parts are, selected,
## moving and popping parts draw on their own, tests draw their own copies, and
## everything comes back after a test.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(10)
	return main


func _place(main: Main, part: StringName, at: Vector3) -> String:
	return main.undo_redo.place(part, Transform3D(Basis.IDENTITY, at))


static func _own_meshes(main: Main, id: String) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for found: Node in main.construction.get_part_node(id).find_children("*", "MeshInstance3D", true, false):
		meshes.append(found as MeshInstance3D)
	return meshes


func test_same_parts_share_groups_and_parts_stop_drawing_themselves() -> void:
	var main: Main = await _main()
	var ids: Array[String] = []
	for i: int in 12:
		ids.append(_place(main, &"block", Vector3(-8 + i * 1.5, 0.5, 8)))
	for i: int in 6:
		ids.append(_place(main, &"beam", Vector3(-8 + i * 2.5, 0.25, 11)))
	_place(main, &"wheel", Vector3(5, 0.5, 5))
	await _frames(2)
	# Blocks (1 mesh), beams (1 mesh), the wheel (tyre, hub and cap): five groups.
	runner.check(main.part_batcher.group_count() == 5, "expected 5 groups, got %d" % main.part_batcher.group_count())
	runner.check(main.part_batcher.batched_mesh_count() == 12 + 6 + 3, "all 21 meshes should be batched, got %d" % main.part_batcher.batched_mesh_count())
	for id: String in ids:
		runner.check(main.part_batcher.is_part_batched(id), "%s should be batched" % id)
		for mesh: MeshInstance3D in _own_meshes(main, id):
			runner.check(not mesh.visible, "a batched part must not also draw itself")
	main.free()


func test_batch_draws_each_part_where_it_is() -> void:
	var main: Main = await _main()
	var id: String = _place(main, &"beam", Vector3(3, 0.25, 9))
	var turned: String = main.undo_redo.place(&"ramp", Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-4, 0.5, 9)))
	var wheel: String = main.undo_redo.place(&"wheel", Transform3D(Basis(Vector3.UP, deg_to_rad(30.0)), Vector3(6, 0.5, 6)))
	await _frames(2)
	for part: String in [id, turned, wheel]:
		for mesh: MeshInstance3D in _own_meshes(main, part):
			runner.check(main.part_batcher.is_drawn_at(mesh.global_transform), "%s: the batch should draw it at its own position" % mesh.name)
	main.construction.move_part(id, Transform3D(Basis.IDENTITY, Vector3(1, 0.25, 12)))
	await _frames(2)
	runner.check(main.part_batcher.is_drawn_at(_own_meshes(main, id)[0].global_transform), "a moved part should be redrawn where it went")
	main.free()


func test_remove_and_undo_update_the_batch() -> void:
	var main: Main = await _main()
	var a: String = _place(main, &"block", Vector3(0, 0.5, 9))
	_place(main, &"block", Vector3(2, 0.5, 9))
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 2, "two blocks batched")
	main.undo_redo.remove(a)
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 1, "a deleted part leaves the batch")
	main.undo_redo.undo()
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 2, "undo brings it back")
	main.construction.clear_parts()
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 0 and main.part_batcher.group_count() == 0, "nothing left, nothing drawn")
	main.free()


func test_selected_moving_and_popping_parts_draw_on_their_own() -> void:
	var main: Main = await _main()
	var id: String = _place(main, &"block", Vector3(0, 0.5, 9))
	_place(main, &"block", Vector3(2, 0.5, 9))
	await _frames(2)
	var mesh: MeshInstance3D = _own_meshes(main, id)[0]
	main.construction.set_part_highlighted(id, true)
	await _frames(2)
	runner.check(mesh.visible and not main.part_batcher.is_part_batched(id), "a selected part draws itself so it can glow")
	runner.check(mesh.material_overlay != null, "and shows the highlight")
	main.construction.set_part_highlighted(id, false)
	await _frames(2)
	runner.check(not mesh.visible and main.part_batcher.is_part_batched(id), "deselected: back in the batch")
	main.construction.set_part_hidden(id, true)
	await _frames(2)
	runner.check(not main.part_batcher.is_part_batched(id) and not main.construction.get_part_node(id).visible,
		"a part being moved is not drawn at all")
	main.construction.set_part_hidden(id, false)
	await _frames(2)
	runner.check(main.part_batcher.is_part_batched(id), "dropped: batched again")
	main.build_controller.acted.emit(&"placed", id)
	await _frames(2)
	runner.check(mesh.visible and not main.part_batcher.is_part_batched(id), "a popping part draws itself so the pop shows")
	await runner.create_timer(BuildEffects.POP_TIME + 0.2).timeout
	runner.check(not mesh.visible and main.part_batcher.is_part_batched(id), "after the pop it joins the batch at its normal size")
	runner.check(main.part_batcher.is_drawn_at(mesh.global_transform), "at exactly its resting transform")
	main.free()


func test_tests_draw_their_own_copies_and_the_batch_returns() -> void:
	var main: Main = await _main()
	var ids: Array[String] = []
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		ids.append(_place(main, &"panel", Vector3(x, 4.0, 4)))
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 4, "panels batched before the test")
	main.simulation.start_test()
	await _frames(4)
	runner.check(main.part_batcher.batched_mesh_count() == 0, "parts that move leave the batch during a test")
	var copies: int = 0
	for body: RigidBody3D in main.simulation.get_sim_bodies():
		for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
			copies += 1
			runner.check((mesh as MeshInstance3D).visible, "a test copy must draw itself")
	runner.check(copies >= 4, "the test should have copies of the panels (%d)" % copies)
	main.simulation.stop_test()
	await _frames(3)
	runner.check(main.part_batcher.batched_mesh_count() == 4, "all panels batched again")
	for id: String in ids:
		for mesh: MeshInstance3D in _own_meshes(main, id):
			runner.check(not mesh.visible and main.part_batcher.is_drawn_at(mesh.global_transform), "%s is drawn where it was" % id)
	main.free()


func test_anchored_parts_stay_batched_during_a_test() -> void:
	var main: Main = await _main()
	var on_ground: Array[String] = []
	for x: float in [-3.0, -1.0, 1.0]:
		on_ground.append(_place(main, &"block", Vector3(x, 0.5, -8)))
	var floating: String = _place(main, &"panel", Vector3(5, 4.0, 4))
	await _frames(2)
	runner.check(main.part_batcher.batched_mesh_count() == 4, "all four batched before the test")
	main.simulation.start_test()
	await _frames(4)
	for id: String in on_ground:
		runner.check(main.simulation.is_part_static(id), "%s rests on the ground, so it is anchored" % id)
		runner.check(main.part_batcher.is_part_batched(id), "%s is still drawn by the batch during the test" % id)
		for mesh: MeshInstance3D in _own_meshes(main, id):
			runner.check(main.part_batcher.is_drawn_at(mesh.global_transform), "%s is drawn where it is" % id)
	runner.check(not main.simulation.is_part_static(floating) and not main.part_batcher.is_part_batched(floating),
		"a part that is free to move is not batched during the test")
	runner.check(main.part_batcher.batched_mesh_count() == 3, "only the anchored blocks are batched (%d)" % main.part_batcher.batched_mesh_count())
	var copies: int = 0
	for body: RigidBody3D in main.simulation.get_sim_bodies():
		var meshes: Array[Node] = body.find_children("*", "MeshInstance3D", true, false)
		if body.get_meta(&"wb_anchored", false):
			runner.check(meshes.is_empty(), "an anchored body keeps no mesh copies (%d)" % meshes.size())
		else:
			copies += meshes.size()
	runner.check(copies >= 1, "the free panel still draws its own copy")
	main.simulation.stop_test()
	await _frames(3)
	runner.check(main.part_batcher.batched_mesh_count() == 4, "everything is batched again after the test")
	runner.check(not main.simulation.is_part_static(on_ground[0]), "static marks are cleared")
	main.free()


func test_loading_a_big_build_is_one_batch_of_few_groups() -> void:
	var main: Main = await _main()
	var states: Array[Dictionary] = []
	var kinds: Array[StringName] = [&"block", &"beam", &"panel", &"pillar"]
	for i: int in 120:
		states.append({"instance_id": "t%03d" % i, "part_id": kinds[i % 4],
			"transform": Transform3D(Basis.IDENTITY, Vector3(-18 + (i % 20) * 1.8, 0.5 + floorf(i / 20.0) * 2.5, 16))})
	main.construction.replace_all(states)
	await _frames(2)
	runner.check(main.construction.part_count() == 120, "all 120 parts loaded")
	runner.check(main.part_batcher.batched_mesh_count() == 120, "all 120 batched")
	runner.check(main.part_batcher.group_count() == 4, "four kinds, four groups (%d)" % main.part_batcher.group_count())
	main.free()
