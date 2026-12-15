extends RefCounted
## WB-036: logo slides that fade in and out, then the tap-to-start title.
## The game stays locked until the player enters.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main_with_intro() -> Main:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false, false, true)
	await _frames(4)
	return main


func test_intro_assets_exist_and_load() -> void:
	for slide: Dictionary in IntroScreen.SLIDES:
		runner.check(load(slide["path"]) is Texture2D, "slide image loads: %s" % slide["path"])
	runner.check(load(IntroScreen.TITLE_PATH) is Texture2D, "title image loads")
	runner.check(IntroScreen.SLIDES.size() == 3, "three logo slides")


func test_off_by_default_in_helpers_and_scene_has_no_intro() -> void:
	var main: Main = Helpers.spawn_main(runner)
	await _frames()
	runner.check(main.get_node_or_null(^"IntroLayer") == null, "tests and tools skip the intro")
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "play is not locked")
	main.queue_free()
	await _frames()


func test_intro_locks_play_until_entered() -> void:
	var main: Main = await _main_with_intro()
	var layer: CanvasLayer = main.get_node(^"IntroLayer")
	var intro: IntroScreen = layer.get_node(^"Intro")
	runner.check(layer.layer >= 100, "intro sits above all UI")
	runner.check(main.game_state.mode == GameState.Mode.UI_FOCUS, "player is locked during the intro")
	runner.check(not main.player.controls_enabled, "player controls are off")
	runner.check(not intro.is_on_title(), "starts on the first logo slide")
	main.queue_free()
	await _frames()


func test_advance_walks_through_slides_then_title_then_enters() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	var entered: Array = [false]
	var finished: Array = [false]
	intro.entered.connect(func() -> void: entered[0] = true)
	intro.finished.connect(func() -> void: finished[0] = true)
	for i: int in IntroScreen.SLIDES.size():
		runner.check(not intro.is_on_title(), "slide %d is a logo" % i)
		intro.advance()
	runner.check(intro.is_on_title(), "after the last slide the title shows")
	runner.check(not entered[0], "not entered yet")
	intro.advance()
	runner.check(entered[0] and intro.is_done(), "tap on the title enters the game")
	await runner.create_timer(0.9).timeout
	runner.check(finished[0], "fade-out finishes")
	runner.check(main.get_node_or_null(^"IntroLayer") == null, "intro layer is removed")
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "play is unlocked")
	runner.check(main.player.controls_enabled, "player controls are back")
	main.queue_free()
	await _frames()


func test_title_waits_for_the_player() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	for i: int in IntroScreen.SLIDES.size():
		intro.advance()
	await runner.create_timer(2.5).timeout
	runner.check(intro.is_on_title() and not intro.is_done(), "title stays until tapped; no timer")
	main.queue_free()
	await _frames()


func test_slides_advance_on_their_own() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	intro.reduced_motion = true
	# First slide: 0.7 + 1.5 + 0.6 seconds (the tween is already running at full speed).
	await runner.create_timer(3.1).timeout
	runner.check(not intro.is_on_title(), "still on a slide shortly after the first fade")
	main.queue_free()
	await _frames()


func test_a_single_tap_skips_only_one_slide() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	await runner.create_timer(0.4).timeout
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = Vector2(50, 50)
	Input.parse_input_event(touch)
	await _frames(2)
	var emulated := InputEventMouseButton.new()
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.pressed = true
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(emulated)
	await _frames(2)
	runner.check(intro._index == 1, "touch skipped one slide; its emulated click did not skip another (index %d)" % intro._index)
	main.queue_free()
	await _frames()


func test_prompt_names_the_input_method() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	main.input_prompts.set_device(InputPrompts.Device.TOUCH)
	runner.check(intro._prompt.text == "Tap to start", "touch wording: %s" % intro._prompt.text)
	main.input_prompts.set_device(InputPrompts.Device.CONTROLLER)
	runner.check(intro._prompt.text.contains("button"), "controller wording: %s" % intro._prompt.text)
	main.input_prompts.set_device(InputPrompts.Device.KEYBOARD)
	runner.check(intro._prompt.text.contains("key"), "keyboard wording: %s" % intro._prompt.text)
	main.queue_free()
	await _frames()


func test_tutorial_waits_for_the_intro() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, true, false, true)
	await _frames(4)
	runner.check(not main.tutorial_service.is_active(), "tutorial does not start behind the intro")
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	for i: int in IntroScreen.SLIDES.size() + 1:
		intro.advance()
	await runner.create_timer(0.9).timeout
	runner.check(main.tutorial_service.is_active(), "tutorial starts once the player has entered")
	main.queue_free()
	await _frames()


func test_studio_logo_is_small_and_centred_and_claude_slide_is_the_dark_splash() -> void:
	var main: Main = await _main_with_intro()
	var intro: IntroScreen = main.get_node(^"IntroLayer/Intro")
	await _frames(2)
	var studio: Dictionary = IntroScreen.SLIDES[0]
	var fraction: float = studio["width"]
	runner.check(fraction <= 0.3 and fraction > 0.0, "studio logo is small (%.2f of the width)" % fraction)
	runner.check(is_equal_approx(intro._picture.anchor_left + intro._picture.anchor_right, 1.0), "studio logo is centred")
	var claude: Dictionary = IntroScreen.SLIDES[2]
	runner.check(str(claude["path"]).ends_with("claude_logo.jpg"), "third slide is the new Claude splash")
	var image: Image = (load(claude["path"]) as Texture2D).get_image()
	runner.check(image.get_width() >= 1400 and image.get_height() >= 860, "image keeps its size (%dx%d)" % [image.get_width(), image.get_height()])
	# The watermark was in the top-left corner on a flat dark background; nothing bright may be left there.
	var brightest: float = 0.0
	for y: int in range(40, 125):
		for x: int in range(40, 125):
			brightest = maxf(brightest, image.get_pixel(x, y).get_luminance())
	runner.check(brightest < 0.15, "the watermark is gone from the top-left corner (brightest %.3f)" % brightest)
	var corner: Color = image.get_pixel(3, 3)
	runner.check(corner.is_equal_approx(claude["back"]) or absf(corner.r - float((claude["back"] as Color).r)) < 0.03, "slide colour matches the picture's edge")
	intro.advance()
	intro.advance()
	runner.check(intro._backdrop.visible, "a soft backdrop fills wide screens beside the Claude splash")
	main.queue_free()
	await _frames()


func test_app_icons_exist_and_are_wired() -> void:
	runner.check(ProjectSettings.get_setting("application/config/icon") == "res://icon.png", "project icon is the title-art icon")
	var icon: Texture2D = load("res://icon.png")
	runner.check(icon != null and icon.get_width() == 512 and icon.get_height() == 512, "icon.png is 512x512")
	var config := ConfigFile.new()
	runner.check(config.load("res://export_presets.cfg") == OK, "export presets load")
	var prefix: String = "preset.0.options"
	for key: String in ["launcher_icons/main_192x192", "launcher_icons/adaptive_foreground_432x432", "launcher_icons/adaptive_background_432x432"]:
		var path: String = str(config.get_value(prefix, key, ""))
		runner.check(path != "" and ResourceLoader.exists(path), "Android %s -> %s exists" % [key, path])
