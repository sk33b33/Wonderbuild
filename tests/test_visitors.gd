extends RefCounted
## WB-022: visitors come to look at builds, say kind things, cheer after
## tests, leave again, never exceed the cap and can be turned off.

const Helpers = preload("res://tests/test_helpers.gd")
## Words a visitor must never say (non-punitive, all-ages).
const UNKIND: PackedStringArray = ["bad", "ugly", "fail", "stupid", "wrong", "terrible", "boring", "lose", "loser"]

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(10)
	return main


func test_lines_are_kind_and_present() -> void:
	var lines: VisitorLines = load("res://resources/visitors/visitor_lines.tres")
	for list: PackedStringArray in [lines.arrive_generic, lines.arrive_vehicle, lines.arrive_big_build,
			lines.arrive_connected, lines.test_success, lines.test_try_again, lines.unlock]:
		runner.check(list.size() >= 2, "every kind of moment needs a couple of lines")
	for line: String in lines.all_lines():
		runner.check(line.length() <= 32, "line too long for a bubble: '%s'" % line)
		for word: String in UNKIND:
			runner.check(not (" %s " % line.to_lower().replace("!", " ").replace("?", " ").replace(",", " ")).contains(" %s " % word),
				"unkind word '%s' in '%s'" % [word, line])


func test_nobody_comes_to_an_empty_island_and_the_cap_holds() -> void:
	var main: Main = await _main()
	runner.check(main.visitors.spawn_now() == null, "nobody visits an empty island")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	for i: int in main.visitors.max_visitors:
		runner.check(main.visitors.spawn_now() != null, "visitor %d should come" % i)
	runner.check(main.visitors.spawn_now() == null, "no more than %d visitors at once" % main.visitors.max_visitors)
	runner.check(main.visitors.get_visitors().size() == 3, "expected 3 visitors")
	for visitor: Visitor in main.visitors.get_visitors():
		runner.check(visitor.get_bubble_text() != "", "visitors say something when they arrive")
		runner.check(visitor.find_children("*", "CollisionObject3D", true, false).is_empty(), "visitors must not have physics bodies")
	main.free()


func test_visitor_walks_up_watches_and_leaves() -> void:
	var main: Main = await _main()
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	var visitor: Visitor = main.visitors.spawn_now(Vector3(4, 0, 2))
	visitor.walk_speed = 6.0
	visitor.watch_seconds = 0.5
	var states: Array[Visitor.State] = []
	var gone: Array[bool] = [false]
	visitor.left.connect(func() -> void: gone[0] = true)
	for i: int in 60 * 15:
		await runner.physics_frame
		if gone[0]:
			break
		if states.is_empty() or states[-1] != visitor.state:
			states.append(visitor.state)
	runner.check(states.has(Visitor.State.WATCHING), "the visitor should stop to watch (states %s)" % [states])
	runner.check(states[-1] == Visitor.State.LEAVING and gone[0], "the visitor should leave and be removed (states %s)" % [states])
	await _frames(2)
	runner.check(main.visitors.get_visitors().is_empty(), "a visitor who left is gone")
	main.free()


func test_visitors_cheer_after_tests_and_success_brings_another() -> void:
	var main: Main = await _main()
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, -8)))
	var first: Visitor = main.visitors.spawn_now()
	main.visitors.lines = main.visitors.lines.duplicate()  # don't change the shared resource
	main.visitors.lines.test_success = PackedStringArray(["Hooray!"])
	main.simulation.start_test()
	for i: int in 60 * 30:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			break
	runner.check(main.evaluator.result == ChallengeEvaluator.Result.SUCCESS, "bridge should succeed")
	runner.check(first.state == Visitor.State.REACTING and first.get_bubble_text() == "Hooray!", "visitors should cheer a success")
	runner.check(main.audio.history.has(&"visitor_cheer"), "the cheer should be heard (and captioned)")
	runner.check(main.visitors.get_visitors().size() == 2, "good news should bring another visitor")
	main.simulation.stop_test()
	main.free()


func test_turning_visitors_off_removes_them_and_stops_arrivals() -> void:
	var main: Main = await _main()
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	main.visitors.spawn_now()
	var toggle: CheckButton = main.settings_menu.find_child("Toggle_visitors", true, false)
	runner.check(toggle != null, "settings need a visitors toggle")
	main.settings.set_value(&"visitors", false)
	await _frames(2)
	runner.check(main.visitors.get_visitors().is_empty(), "turning visitors off should send them home")
	runner.check(main.visitors.spawn_now() == null, "and keep them away")
	runner.check((main.visitors.get_node(^"ArrivalTimer") as Timer).is_stopped(), "no timer while off")
	main.settings.set_value(&"visitors", true)
	runner.check(not (main.visitors.get_node(^"ArrivalTimer") as Timer).is_stopped(), "timer back when on")
	main.free()


func test_reduced_motion_means_no_hopping() -> void:
	var main: Main = await _main()
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 2)))
	main.settings.set_value(&"reduced_motion", true)
	var visitor: Visitor = main.visitors.spawn_now()
	visitor.react("Yay!")
	var highest: float = 0.0
	for i: int in 30:
		await runner.physics_frame
		highest = maxf(highest, (visitor.get_node(^"Body") as Node3D).position.y)
	runner.check(highest == 0.0, "with reduced motion visitors don't hop (rose %.2f)" % highest)
	main.settings.set_value(&"reduced_motion", false)
	visitor.react("Yay!")
	for i: int in 30:
		await runner.physics_frame
		highest = maxf(highest, (visitor.get_node(^"Body") as Node3D).position.y)
	runner.check(highest > 0.05, "normally they hop when they cheer")
	main.free()
