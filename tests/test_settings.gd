extends RefCounted
## WB-018: settings are checked, applied and saved; controls can be rebound
## (with conflicts refused); high contrast, interface size, camera options and
## reduced motion reach the game; the settings menu works with a controller.

const Helpers = preload("res://tests/test_helpers.gd")
const PATH: String = "user://test_settings_only.cfg"

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _service() -> SettingsService:
	var settings := SettingsService.new()
	settings.settings_path = PATH
	runner.root.add_child(settings)
	return settings


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	return key


func _click_right(pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = pressed
	Input.parse_input_event(click)


func test_values_are_checked_and_saved() -> void:
	DirAccess.remove_absolute(PATH)
	var settings: SettingsService = _service()
	settings.load_settings()
	runner.check(settings.get_value(&"ui_scale") == 1.0 and settings.get_value(&"high_contrast") == false, "wrong defaults")
	settings.set_value(&"look_sensitivity", 99.0)
	runner.check(settings.get_value(&"look_sensitivity") == 2.5, "sensitivity not clamped")
	settings.set_value(&"invert_y", "yes")
	runner.check(settings.get_value(&"invert_y") == false, "a string was accepted for a yes/no setting")
	settings.set_value(&"invert_y", true)
	settings.set_value(&"volume_music", 0.0)
	runner.check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),
		"music volume 0 should mute the Music bus")
	settings.free()

	var reloaded: SettingsService = _service()
	reloaded.load_settings()
	runner.check(reloaded.get_value(&"invert_y") == true and reloaded.get_value(&"look_sensitivity") == 2.5, "settings not saved")
	reloaded.reset_to_defaults()
	runner.check(reloaded.get_value(&"invert_y") == false and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),
		"reset didn't restore defaults")
	reloaded.free()
	DirAccess.remove_absolute(PATH)


func test_damaged_settings_fall_back_to_defaults() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[meta]\nversion=1\n[settings]\nui_scale=\"huge\"\nlook_sensitivity=-4\nreduced_motion=true\n[controls]\nbindings={\"jump\": [{\"type\": \"key\", \"code\": -5}], \"not_an_action\": []}\n")
	file.close()
	var settings: SettingsService = _service()
	var warnings: PackedStringArray = settings.load_settings()
	runner.check(settings.get_value(&"ui_scale") == 1.0, "bad interface size not replaced")
	runner.check(settings.get_value(&"look_sensitivity") == 0.25, "out-of-range sensitivity not clamped")
	runner.check(settings.get_value(&"reduced_motion") == true, "good values next to bad ones were lost")
	runner.check(warnings.size() >= 2, "damaged values should be reported (%s)" % warnings)
	runner.check(not InputRemap.events_of_kind(&"jump", InputRemap.Kind.KEYBOARD).is_empty(), "a damaged binding left Jump without a key")
	settings.free()

	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("garbage [[[ not a config")
	file.close()
	var broken: SettingsService = _service()
	runner.check(not broken.load_settings().is_empty() and broken.get_value(&"reduced_motion") == false, "unreadable file should give defaults")
	broken.free()
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[meta]\nversion=99\n[settings]\ninvert_y=true\n")
	file.close()
	var newer: SettingsService = _service()
	newer.load_settings()
	runner.check(newer.get_value(&"invert_y") == false, "settings from a newer version were used")
	newer.free()
	DirAccess.remove_absolute(PATH)
	InputRemap.reset_all()


func test_rebinding_and_conflicts() -> void:
	InputRemap.capture_defaults()
	runner.check(InputRemap.rebind(&"jump", InputRemap.binding_from(_key(KEY_J))) == "", "couldn't bind Jump to J")
	runner.check(InputRemap.describe_action(&"jump", InputRemap.Kind.KEYBOARD) == "J", "Jump shows %s" % InputRemap.describe_action(&"jump", InputRemap.Kind.KEYBOARD))
	runner.check(not InputRemap.events_of_kind(&"jump", InputRemap.Kind.CONTROLLER).is_empty(), "rebinding the key removed the pad button")
	var j := _key(KEY_J)
	runner.check(InputMap.event_is_action(j, &"jump"), "J doesn't trigger Jump")
	var refusal: String = InputRemap.rebind(&"jump", InputRemap.binding_from(_key(KEY_B)))
	runner.check(refusal.contains("Build mode"), "conflict with Build mode not refused: '%s'" % refusal)
	var forward: String = InputRemap.describe_action(&"move_forward", InputRemap.Kind.KEYBOARD)
	runner.check(InputRemap.rebind(&"move_forward", InputRemap.binding_from(_key(KEY_I))) == "", "couldn't rebind forward")
	runner.check(InputRemap.describe_action(&"move_forward", InputRemap.Kind.KEYBOARD).begins_with("I,"), "second forward key should stay (was %s, now %s)" % [forward, InputRemap.describe_action(&"move_forward", InputRemap.Kind.KEYBOARD)])
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_TRIGGER_LEFT
	stick.axis_value = 0.9
	runner.check(InputRemap.rebind(&"sim_slow_motion", InputRemap.binding_from(stick)) != "", "LT is the tool toggle, should conflict")
	var data: Dictionary = InputRemap.to_save_data()
	runner.check(data.has("jump") and data.has("move_forward") and not data.has("build_place"), "save data should hold only changes: %s" % [data.keys()])
	InputRemap.reset_all()
	runner.check(InputRemap.describe_action(&"jump", InputRemap.Kind.KEYBOARD) == "Space", "reset didn't restore Space")
	runner.check(InputRemap.apply_save_data(data).is_empty() and InputMap.event_is_action(j, &"jump"), "saved bindings didn't load")
	runner.check(InputRemap.dict_to_event({"type": "pad_axis", "axis": 999}) == null and InputRemap.dict_to_event("x") == null,
		"bad binding data should be refused")
	InputRemap.reset_all()


func test_settings_reach_the_game() -> void:
	var main: Main = Helpers.spawn_main(runner)
	await _frames()
	main.settings.set_value(&"high_contrast", true)
	# Only the high-contrast style outlines label text (the toy style styles buttons too).
	runner.check(main.ui_theme.get_constant(&"outline_size", &"Label") > 0 and main.build_hud.theme == main.ui_theme,
		"high contrast didn't reach the shared theme")
	main.settings.set_value(&"ui_scale", 1.3)
	runner.check(is_equal_approx(main.get_tree().root.content_scale_factor, 1.3), "interface size not applied")
	main.settings.set_value(&"look_sensitivity", 2.0)
	main.settings.set_value(&"camera_distance", 7.0)
	main.settings.set_value(&"reduced_motion", true)
	main.settings.set_value(&"mouse_orbit_toggle", true)
	runner.check(main.player.look_sensitivity_scale == 2.0 and is_equal_approx(main.player.get_camera_distance(), 7.0), "camera settings not applied")
	runner.check(main.player.reduced_motion and main.player.mouse_orbit_toggle, "reduced motion / toggle look not applied")
	_click_right(true)
	await _frames(2)
	_click_right(false)
	await _frames(2)
	runner.check(main.player.is_orbiting_with_mouse(), "toggle look should stay on after letting go")
	_click_right(true)
	await _frames(2)
	_click_right(false)
	await _frames(2)
	runner.check(not main.player.is_orbiting_with_mouse(), "second click should stop toggle look")
	main.settings.set_value(&"high_contrast", false)
	runner.check(main.ui_theme.get_constant(&"outline_size", &"Label") == 0, "high contrast didn't turn off")
	main.free()
	runner.root.content_scale_factor = 1.0


func test_settings_menu_with_controller_and_rebinding() -> void:
	var main: Main = Helpers.spawn_main(runner)
	await _frames(5)
	main.game_menu.open()
	main.game_menu.get_button("SettingsButton").pressed.emit()
	await _frames()
	var menu: SettingsMenu = main.settings_menu
	runner.check(menu.is_open() and main.game_state.mode == GameState.Mode.UI_FOCUS, "settings didn't open")
	runner.check(menu.get_button("CloseButton").has_focus(), "settings has no controller focus")
	var toggle := menu.find_child("Toggle_invert_y", true, false) as CheckButton
	toggle.button_pressed = true
	runner.check(main.settings.get_value(&"invert_y") and main.player.invert_y, "invert toggle didn't apply")
	menu.get_button("UiScaleButton").pressed.emit()
	runner.check(menu.get_button("UiScaleButton").text == "Interface size: 115%", "size button shows %s" % menu.get_button("UiScaleButton").text)
	var slider := menu.find_child("Slider_volume_master", true, false) as HSlider
	slider.value = 0.5
	runner.check(is_equal_approx(main.settings.get_value(&"volume_master"), 0.5), "volume slider didn't apply")

	menu.get_button("Bind_jump_key").pressed.emit()
	runner.check(menu.is_listening() and menu.get_button("Bind_jump_key").text == "Press…", "not waiting for a key")
	Input.parse_input_event(_key(KEY_ESCAPE))
	await _frames(1)
	runner.check(not menu.is_listening() and menu.is_open(), "Esc should cancel listening and keep the menu open")
	menu.listen_for(&"jump", InputRemap.Kind.KEYBOARD)
	Input.parse_input_event(_key(KEY_K))
	await _frames(1)
	runner.check(InputRemap.describe_action(&"jump", InputRemap.Kind.KEYBOARD) == "K" and menu.get_message().contains("Jump is now K"),
		"rebinding through the menu failed: %s" % menu.get_message())
	menu.listen_for(&"build_undo", InputRemap.Kind.CONTROLLER)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y  # already Build mode
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames(1)
	runner.check(menu.get_message().contains("already used for Build mode"), "pad conflict not explained: %s" % menu.get_message())
	menu.close()
	await _frames()
	runner.check(main.game_menu.is_open(), "closing settings should go back to the menu")
	main.game_menu.close()
	runner.check(main.game_state.mode == GameState.Mode.EXPLORE, "didn't return to exploring")
	main.free()
	runner.root.content_scale_factor = 1.0
	InputRemap.reset_all()

	var again: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false, true)
	await _frames()
	runner.check(again.settings.get_value(&"invert_y") and is_equal_approx(again.settings.get_value(&"volume_master"), 0.5),
		"settings didn't survive a restart")
	runner.check(InputRemap.describe_action(&"jump", InputRemap.Kind.KEYBOARD) == "K", "binding didn't survive a restart")
	again.help_menu.open()
	runner.check((again.help_menu.find_child("ControlsList", true, false) as Label).text.contains("Jump: K"), "help doesn't show the new binding")
	runner.check((again.help_menu.find_child("LicenceText", true, false) as Label).text.contains("Permission is hereby granted"),
		"Godot's MIT licence notice is missing from the help screen")
	again.help_menu.close()
	again.free()
	runner.root.content_scale_factor = 1.0
	InputRemap.reset_all()
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)


func test_large_interface_still_fits() -> void:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, true)
	await _frames(5)
	main.build_controller.perform(&"build_toggle")
	for scale: float in [1.0, 1.3, 1.5]:
		main.settings.set_value(&"ui_scale", scale)
		await _frames(2)
		var hud: BuildHud = main.build_hud
		var screen := Rect2(Vector2.ZERO, hud.size)
		var palette: Rect2 = (hud.find_child("PaletteScroll", true, false) as Control).get_rect()
		var actions: Rect2 = (hud.find_child("ActionsScroll", true, false) as Control).get_rect()
		var status: Rect2 = (hud.find_child("StatusPanel", true, false) as Control).get_rect()
		var tutorial: Rect2 = (main.tutorial_panel.find_child("TutorialBox", true, false) as Control).get_global_rect()
		for rect: Rect2 in [palette, actions, status]:
			runner.check(screen.encloses(rect.grow(-0.5)), "at %d%% a HUD panel is off screen: %s in %s" % [scale * 100, rect, screen])
		runner.check(not palette.intersects(actions) and not status.intersects(palette), "at %d%% HUD panels overlap" % [scale * 100])
		runner.check(not tutorial.intersects(palette) and not tutorial.intersects(actions),
			"at %d%% the tutorial covers the build buttons (%s / %s / %s)" % [scale * 100, tutorial, palette, actions])
	main.free()
	runner.root.content_scale_factor = 1.0
	DirAccess.remove_absolute(Helpers.TEST_SETTINGS)
