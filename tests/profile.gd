extends SceneTree
## WB-020: CPU-side profile of representative builds. Measures physics frame
## time (Godot's own TIME_PHYSICS_PROCESS monitor: scripts + physics step)
## while building and while testing, plus how long the one-off operations
## take (starting a test, reset, save, load).
## Run: godot --headless --path . -s res://tests/profile.gd
## Headless has no GPU work, so this says nothing about rendering cost: check
## that on a phone with the Mobile renderer (docs/PERFORMANCE.md).

const Helpers = preload("res://tests/test_helpers.gd")
const DIR: String = "user://profile_saves"
const SAMPLE_FRAMES: int = 240
const WARMUP_FRAMES: int = 60

var _rows: PackedStringArray = []
var _render_rows: PackedStringArray = []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	print("WonderBuild CPU profile, Godot %s, %s, %d CPU threads" % [Engine.get_version_info()["string"],
		OS.get_name(), OS.get_processor_count()])
	print("physics ticks per second: %d" % Engine.physics_ticks_per_second)
	for count: int in [0, 50, 100, 200]:
		await _scenario("connected", count)
	for count: int in [50, 100, 200]:
		await _scenario("loose", count)
	await _scenario("bridge", 4)
	print("\nPhysics frame time in ms as median / 95th percentile (budget at 60 ticks/s: 16.7 ms for everything).")
	print("| Build | Parts | Test bodies | Active / pairs in test | Build mode | Test | Start test (ms) | Stop + reset (ms) | Save (ms) | Load (ms) |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for row: String in _rows:
		print(row)
	if not _render_rows.is_empty():
		print("\nRendering in build mode (%s renderer; counts, not GPU time):" % RenderingServer.get_current_rendering_method())
		print("| Build | Parts | Draw calls | Objects | Primitives |")
		print("|---|---|---|---|---|")
		for row: String in _render_rows:
			print(row)
	Helpers.clear_dir(DIR)
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)
	quit()


## connected: towers of stacked blocks (few test bodies, many links).
## loose: blocks spread in the air with gaps (one test body each, all falling and piling up).
## bridge: the challenge solution.
func _scenario(kind: String, count: int) -> void:
	Helpers.clear_dir(DIR)
	var main: Main = Helpers.spawn_main(self, DIR)
	main.construction.max_parts = maxi(count, main.construction.max_parts)
	for i: int in 10:
		await physics_frame
	match kind:
		"connected":
			for i: int in count:
				var tower: int = i / 10
				main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY,
					Vector3(-9.5 + float(tower % 20), 0.5 + float(i % 10), 10.0 + float(tower / 20) * 2.0)))
		"loose":
			for i: int in count:
				main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY,
					Vector3(-9.0 + float(i % 10) * 2.0, 2.5 + float(i / 50) * 2.0, 2.0 + float((i / 10) % 5) * 2.0)))
		"bridge":
			for x: float in [-3.0, -1.0, 1.0, 3.0]:
				main.undo_redo.place(&"panel", Transform3D(Basis.IDENTITY, Vector3(x, 2.1, -8)))
	main.build_controller.perform(&"build_toggle")
	var build_time: Vector2 = await _sample(SAMPLE_FRAMES)
	if DisplayServer.get_name() != "headless":
		for i: int in 3:
			await process_frame
		_render_rows.append("| %s | %d | %d | %d | %d |" % [kind, main.construction.part_count(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	main.build_controller.perform(&"build_toggle")

	var started: int = Time.get_ticks_usec()
	main.simulation.start_test()
	var start_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var bodies: int = main.simulation.get_sim_bodies().size()
	var test_time: Vector2 = await _sample(SAMPLE_FRAMES)
	var active: int = int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var pairs: int = int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS))
	started = Time.get_ticks_usec()
	main.simulation.stop_test()
	var stop_ms: float = (Time.get_ticks_usec() - started) / 1000.0

	started = Time.get_ticks_usec()
	main.save_service.save_to("slot_1")
	var save_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	main.save_service.load_into_build("slot_1")
	var load_ms: float = (Time.get_ticks_usec() - started) / 1000.0

	_rows.append("| %s | %d | %d | %d / %d | %.2f / %.2f | %.2f / %.2f | %.1f | %.1f | %.1f | %.1f |" % [kind, main.construction.part_count(),
		bodies, active, pairs, build_time.x, build_time.y, test_time.x, test_time.y, start_ms, stop_ms, save_ms, load_ms])
	print("done: %s %d" % [kind, count])
	main.free()
	for i: int in 3:
		await process_frame


## Median and 95th-percentile physics frame time (ms), after a warm-up.
func _sample(frames: int) -> Vector2:
	for i: int in WARMUP_FRAMES:
		await physics_frame
	var times: PackedFloat64Array = []
	for i: int in frames:
		await physics_frame
		times.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	times.sort()
	return Vector2(times[times.size() / 2], times[int(times.size() * 0.95)])
