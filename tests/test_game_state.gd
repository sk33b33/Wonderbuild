extends RefCounted
## WB-012: only the allowed mode transitions happen, and each is announced.

var runner: Object


func test_transitions() -> void:
	var state := GameState.new()
	var seen: Array = []
	state.mode_changed.connect(func(a: GameState.Mode, b: GameState.Mode) -> void: seen.append([a, b]))
	runner.check(not state.request_mode(GameState.Mode.PAUSED), "explore -> paused should be refused")
	runner.check(state.request_mode(GameState.Mode.BUILD), "explore -> build refused")
	runner.check(state.request_mode(GameState.Mode.SIMULATE) and state.is_testing(), "build -> test refused")
	runner.check(not state.request_mode(GameState.Mode.UI_FOCUS), "menus must not open mid-test")
	runner.check(state.request_mode(GameState.Mode.PAUSED) and state.is_testing(), "test -> pause refused")
	runner.check(state.request_mode(GameState.Mode.SIMULATE), "pause -> test refused")
	runner.check(state.request_mode(GameState.Mode.BUILD) and not state.is_testing(), "test -> build refused")
	runner.check(state.request_mode(GameState.Mode.UI_FOCUS) and state.request_mode(GameState.Mode.BUILD), "menu round trip refused")
	runner.check(seen.size() == 7 and seen[0] == [GameState.Mode.EXPLORE, GameState.Mode.BUILD], "mode_changed not emitted per change: %s" % [seen])
	state.free()
