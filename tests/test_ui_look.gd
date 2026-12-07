extends RefCounted
## WB-031: one warm, rounded interface style; readable switches; part icons;
## focus ring never cut off; high contrast still replaces it all.

const Helpers = preload("res://tests/test_helpers.gd")

var runner: Object


func _frames(count: int = 3) -> void:
	for i: int in count:
		await runner.physics_frame
	await runner.process_frame


func _main() -> Main:
	var main: Main = Helpers.spawn_main(runner, Helpers.TEST_SAVE_DIR, false, false)
	await _frames(10)
	return main


static func _luminance(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a) + 0.05
	var lb: float = _luminance(b) + 0.05
	return maxf(la, lb) / minf(la, lb)


func test_toy_style_is_readable() -> void:
	var theme := Theme.new()
	UiTheme.apply(theme, false)
	var normal := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	var pressed := theme.get_stylebox(&"pressed", &"Button") as StyleBoxFlat
	var panel := theme.get_stylebox(&"panel", &"PanelContainer") as StyleBoxFlat
	runner.check(normal != null and pressed != null and panel != null, "buttons and panels are styled")
	runner.check(normal.border_width_bottom > pressed.border_width_bottom, "pressed keys sit lower")
	# WCAG AA for text is 4.5:1.
	var ink: Color = theme.get_color(&"font_color", &"Button")
	for fill: Color in [normal.bg_color, pressed.bg_color, (theme.get_stylebox(&"hover", &"Button") as StyleBoxFlat).bg_color]:
		runner.check(_contrast(ink, fill) >= 4.5, "button text contrast %.1f:1 on %s" % [_contrast(ink, fill), fill])
	var text: Color = theme.get_color(&"font_color", &"Label")
	runner.check(_contrast(text, Color(panel.bg_color, 1.0)) >= 4.5, "panel text contrast %.1f:1" % _contrast(text, Color(panel.bg_color, 1.0)))
	for icon: StringName in [&"checked", &"unchecked", &"checked_disabled", &"unchecked_disabled"]:
		runner.check(theme.get_icon(icon, &"CheckButton") != null and theme.has_icon(icon, &"CheckButton"), "switch icon %s" % icon)
	runner.check(theme.get_stylebox(&"normal", &"ConfirmArmed") != normal, "an armed button looks different")


func test_high_contrast_still_replaces_the_style() -> void:
	var theme := Theme.new()
	UiTheme.apply(theme, true)
	var normal := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	runner.check(normal.bg_color.v < 0.15 and normal.border_color == Color.WHITE, "high contrast: dark buttons with white borders")
	runner.check(theme.get_color(&"font_color", &"Button") == Color.WHITE, "high contrast: white text")
	var armed := theme.get_stylebox(&"normal", &"ConfirmArmed") as StyleBoxFlat
	runner.check(armed.border_width_left > normal.border_width_left, "high contrast: armed shown by a thicker border, not colour alone")


func test_every_part_has_a_palette_picture() -> void:
	var main: Main = await _main()
	main.build_controller.perform(&"build_toggle")
	await _frames(2)
	for definition: PartDefinition in main.part_catalog.definitions:
		runner.check(definition.icon != null, "%s has an icon" % definition.part_id)
		var button: Button = main.build_hud.get_button("Part_%s" % definition.part_id)
		runner.check(button != null and button.icon == definition.icon, "%s palette button shows it" % definition.part_id)
	main.free()


func test_confirm_button_turns_coral_and_back() -> void:
	var main: Main = await _main()
	main.game_menu.open()
	var button: Button = main.game_menu.get_button("ClearIslandButton")
	button.pressed.emit()
	runner.check(button.theme_type_variation == &"ConfirmArmed", "armed after one press")
	main.game_menu.close()
	main.game_menu.open()
	runner.check(button.theme_type_variation == &"", "back to normal when the menu opens again")
	main.game_menu.close()
	main.free()


func test_focus_ring_is_not_cut_off() -> void:
	var main: Main = await _main()
	main.game_menu.open()
	await _frames(2)
	var first: Button = main.game_menu.get_button("ResumeButton")
	if first == null:
		first = main.game_menu.find_children("*", "Button", true, false)[0]
	var focus := main.ui_theme.get_stylebox(&"focus", &"Button") as StyleBoxFlat
	var ring: Rect2 = first.get_global_rect().grow(focus.expand_margin_left)
	var scroll: ScrollContainer = main.game_menu.find_child("Scroll", true, false)
	runner.check(scroll.get_global_rect().encloses(ring), "the top button's focus ring %s fits in %s" % [ring, scroll.get_global_rect()])
	main.game_menu.close()
	main.build_controller.perform(&"build_toggle")
	await _frames(3)
	var palette: ScrollContainer = main.build_hud.find_child("PaletteScroll", true, false)
	runner.check(not palette.clip_contents, "the palette doesn't clip the ring while everything fits")
	main.free()
