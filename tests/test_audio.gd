extends RefCounted
## Audio pass: every cue exists and loads, game events play the right cue,
## the cart purr loops during a test only, and captions show sounds as text.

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


func _last(main: Main) -> StringName:
	return main.audio.history[-1] if not main.audio.history.is_empty() else &""


func test_sound_set_is_complete_and_loads() -> void:
	SettingsService.ensure_audio_buses()  # Main does this on start
	var sounds: SoundSet = load("res://resources/audio/sound_set.tres")
	runner.check(sounds.validate().is_empty(), "sound set problems: %s" % [sounds.validate()])
	for id: StringName in [&"ui_click", &"place", &"snap", &"remove", &"blocked", &"undo", &"redo", &"test_start",
			&"test_stop", &"success", &"try_again", &"unlock", &"visitor_cheer", &"cart_loop"]:
		var cue: SoundCue = sounds.get_cue(id)
		runner.check(cue != null and cue.stream is AudioStreamWAV, "cue %s missing or not a sound" % id)
		if cue != null and cue.stream != null:
			runner.check(cue.stream.get_length() > 0.03 and cue.stream.get_length() <= 1.5, "cue %s has an odd length" % id)
		runner.check(cue == null or AudioServer.get_bus_index(cue.bus) >= 0, "cue %s uses an unknown bus" % id)
		runner.check(cue == null or id == &"ui_click" or cue.caption.begins_with("["), "cue %s needs a caption" % id)
	var loop: AudioStreamWAV = sounds.get_cue(&"cart_loop").stream
	runner.check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, "the cart sound must loop")


func test_build_actions_play_their_sounds() -> void:
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	main.undo_redo.place(&"block", Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 4)))
	main.build_controller.acted.emit(&"placed", "")
	runner.check(_last(main) == &"place", "placing should knock (got %s)" % _last(main))
	main.build_controller.acted.emit(&"snapped", "")
	runner.check(_last(main) == &"snap", "joining should snap")
	main.build_controller.acted.emit(&"blocked", "")
	runner.check(_last(main) == &"blocked", "a refused placement should sound")
	main.undo_redo.undo()
	runner.check(_last(main) == &"undo", "undo should whoosh")
	main.undo_redo.redo()
	runner.check(_last(main) == &"redo", "redo should whoosh")
	main.build_hud.get_button("TestButton").pressed.emit()
	runner.check(main.audio.history.has(&"ui_click"), "HUD buttons should click")
	main.free()


func test_real_placement_reports_place_and_snap() -> void:
	var main: Main = await _main()
	var kinds: Array[StringName] = []
	main.build_controller.acted.connect(func(kind: StringName, _id: String) -> void: kinds.append(kind))
	main.build_controller.perform(&"build_toggle")
	main.player.global_position = Vector3(0, 0.1, 10)
	main.build_controller.select_definition(main.part_catalog.get_definition(&"block"))
	main.build_controller.aim_at_touch(main.get_viewport().get_visible_rect().size / 2.0)
	await _frames(3)
	var preview: PlacementResult = main.build_controller.get_preview()
	if preview != null and preview.is_valid():
		main.build_controller.perform(&"build_place")
		runner.check(kinds.size() == 1 and (kinds[0] == &"placed" or kinds[0] == &"snapped"), "placing reported %s" % [kinds])
	else:
		main.build_controller.perform(&"build_place")
		runner.check(kinds == [&"blocked"], "a refused place should report blocked, got %s" % [kinds])
	main.free()


func test_test_run_sounds_and_cart_loop() -> void:
	var main: Main = await _main()
	main.simulation.start_test()
	runner.check(_last(main) == &"test_start", "starting a test should sound")
	runner.check(main.audio.is_cart_sound_playing(), "the cart purr should play during a test")
	main.simulation.set_paused(true)
	runner.check(not main.audio.is_cart_sound_playing(), "pausing should pause the purr")
	main.simulation.set_paused(false)
	runner.check(main.audio.is_cart_sound_playing(), "resuming should resume the purr")
	for i: int in 60 * 30:
		await runner.physics_frame
		if main.evaluator.result != ChallengeEvaluator.Result.RUNNING:
			break
	runner.check(_last(main) == &"try_again", "a fall should play the gentle try-again tones (got %s)" % _last(main))
	runner.check(not main.audio.is_cart_sound_playing(), "the purr should stop when the run ends")
	main.simulation.stop_test()
	runner.check(_last(main) == &"test_stop", "reset should sound")
	main.free()


func test_captions_show_sounds_as_text_when_on() -> void:
	var main: Main = await _main()
	main.audio.play(&"snap")
	runner.check(main.captions.get_lines().is_empty(), "captions are off by default")
	main.settings.set_value(&"captions", true)
	main.audio.play(&"snap")
	main.audio.play(&"ui_click")
	runner.check(main.captions.get_lines() == PackedStringArray(["[parts joined: snap]"]),
		"caption missing or clicks captioned: %s" % [main.captions.get_lines()])
	for id: StringName in [&"place", &"undo", &"redo", &"success"]:
		main.audio.play(id)
	runner.check(main.captions.get_lines().size() == CaptionsPanel.MAX_LINES, "too many caption lines at once")
	runner.check(main.captions.get_lines()[-1].contains("success"), "newest caption should be last")
	var toggle: CheckButton = main.settings_menu.find_child("Toggle_captions", true, false)
	runner.check(toggle != null, "settings menu needs a captions toggle")
	await runner.create_timer(CaptionsPanel.SHOW_SECONDS + 0.3).timeout
	await runner.process_frame
	runner.check(main.captions.get_lines().is_empty(), "captions should fade away")
	main.free()
