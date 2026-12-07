extends SceneTree
## Minimal headless test runner (no addon needed).
## Run: godot --headless --path . -s res://tests/run_tests.gd
## Loads every tests/test_*.gd, calls each method whose name starts with
## "test_" (awaiting it, so tests may wait for frames), and exits with code 1
## if any check failed. To run only some files, set TEST_ONLY to part of their
## names (e.g. TEST_ONLY=world_look); the full suite is the default.

const TEST_DIR: String = "res://tests"

var _failures: int = 0
var _checks: int = 0
var _current: String = ""


func _initialize() -> void:
	_run_all.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  FAIL [%s] %s" % [_current, message])


func _run_all() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(TEST_DIR)
	files.sort()
	var test_count: int = 0
	var only: String = OS.get_environment("TEST_ONLY")
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if only != "" and not file.contains(only):
			continue
		var script: GDScript = load(TEST_DIR.path_join(file))
		if script == null or not script.can_instantiate():
			# A test file that doesn't parse is a failure, not a hang.
			_current = file.get_basename()
			check(false, "could not load %s (see the script error above)" % file)
			continue
		var suite: Object = script.new()
		suite.set("runner", self)
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			_current = "%s::%s" % [file.get_basename(), method_name]
			var failures_before: int = _failures
			await suite.call(method_name)
			test_count += 1
			print("%s %s" % ["PASS" if _failures == failures_before else "FAIL", _current])
		if suite is Node:
			(suite as Node).free()
	print("\n%d tests, %d checks, %d failed checks" % [test_count, _checks, _failures])
	# Let the audio server let go of sounds stopped by the last test.
	await create_timer(0.25).timeout
	quit(1 if _failures > 0 or test_count == 0 else 0)
