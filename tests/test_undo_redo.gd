extends RefCounted
## WB-010: place, move, rotate and delete undo and redo correctly, links included.

const Fixture = preload("res://tests/build_fixture.gd")

var runner: Object


func test_place_move_rotate_delete_round_trip() -> void:
	var f := Fixture.new(runner)
	var c: ConstructionService = f.construction
	var u: UndoRedoService = f.undo_redo
	runner.check(not u.can_undo(), "history should start empty")
	var base: String = u.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	var top: String = u.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)))
	runner.check(c.part_count() == 2 and c.graph.are_connected(base, top), "placing did not build a linked stack")

	var moved_to := Transform3D(Basis.IDENTITY, Vector3(4, 0.5, 0))
	u.move(top, c.get_part_transform(top), moved_to)
	runner.check(c.get_part_transform(top).origin.is_equal_approx(moved_to.origin) and not c.graph.are_connected(base, top), "move not applied")
	var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(45.0)), moved_to.origin)
	u.move(top, moved_to, turned, "Rotate part")
	runner.check(is_equal_approx(rad_to_deg(c.get_part_transform(top).basis.get_euler().y), 45.0), "rotate not applied")
	u.remove(base)
	runner.check(not c.has_part(base), "delete not applied")

	runner.check(u.undo() and c.has_part(base), "undo delete did not bring the part back")
	runner.check(u.undo() and is_zero_approx(c.get_part_transform(top).basis.get_euler().y), "undo rotate failed")
	runner.check(u.undo() and c.get_part_transform(top).origin.is_equal_approx(Vector3(0, 1.5, 0)), "undo move failed")
	runner.check(c.graph.are_connected(base, top), "undoing the move did not restore the link")
	runner.check(u.undo() and not c.has_part(top) and c.part_count() == 1, "undo place failed")

	runner.check(u.redo() and c.has_part(top) and c.graph.are_connected(base, top), "redo place failed")
	u.redo()
	u.redo()
	runner.check(is_equal_approx(rad_to_deg(c.get_part_transform(top).basis.get_euler().y), 45.0), "redo move+rotate failed")
	runner.check(u.redo() and not c.has_part(base), "redo delete failed")
	runner.check(not u.can_redo(), "redo history should be used up")
	f.free_all()


func test_new_edit_clears_redo_and_history_is_bounded() -> void:
	var f := Fixture.new(runner)
	var u: UndoRedoService = f.undo_redo
	u.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	u.undo()
	runner.check(u.can_redo(), "nothing to redo after undo")
	u.place(&"beam", Transform3D(Basis.IDENTITY, Vector3(3, 0.25, 0)))
	runner.check(not u.can_redo(), "a new edit should clear redo")
	var bounded := UndoRedoService.new()
	bounded.max_steps = 3
	f.root.add_child(bounded)
	bounded.setup(f.construction)
	for i: int in 5:
		bounded.place(&"block", Transform3D(Basis.IDENTITY, Vector3(-8 + i * 2, 0.5, 6)))
	var undone: int = 0
	while bounded.undo():
		undone += 1
	runner.check(undone == 3, "history kept %d steps, expected 3" % undone)
	f.free_all()
