extends SceneTree
## Longer random play sessions than the suite runs (WB-019).
## Run: godot --headless --path . -s res://tests/soak.gd -- [seeds] [steps]

const Soak = preload("res://tests/test_soak.gd")
const Helpers = preload("res://tests/test_helpers.gd")

var _failed: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var seeds: int = int(args[0]) if args.size() > 0 else 5
	var steps: int = int(args[1]) if args.size() > 1 else 2000
	for s: int in seeds:
		Helpers.clear_dir(Soak.DIR)
		var main: Main = Helpers.spawn_main(self, Soak.DIR, false, true)
		for i: int in 10:
			await physics_frame
		var started: int = Time.get_ticks_msec()
		await Soak.run(self, main, 1000 + s, steps, _report)
		print("seed %d: %d steps in %.1f s" % [1000 + s, steps, (Time.get_ticks_msec() - started) / 1000.0])
		if main.simulation.is_testing():
			main.simulation.stop_test()
		main.free()
		root.content_scale_factor = 1.0
		InputRemap.reset_all()
	Helpers.clear_dir(Soak.DIR)
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)
	print("soak: %d failed seed(s)" % _failed)
	quit(1 if _failed > 0 else 0)


func _report(ok: bool, message: String) -> void:
	if not ok:
		_failed += 1
		printerr("SOAK FAIL " + message)
