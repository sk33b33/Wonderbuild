class_name UiTheme
extends RefCounted
## The one Theme every WonderBuild screen uses. Main creates it and hands it to
## each UI root; switching high contrast rebuilds it in place, so every
## screen updates at once (WB-018).
##
## Look (WB-031): deep navy panels with white text, cream "toy key" buttons with
## navy text and a darker bottom edge that flattens when pressed, hard-hat
## yellow for the selected or pressed button and for menu titles. Everything
## is drawn with StyleBoxFlat and the engine's own font (made bolder), so there
## are no new assets.

const FONT_SIZE: int = 20
const FOCUS_COLOR: Color = Color(1.0, 0.85, 0.2)

const INK: Color = Color(0.13, 0.17, 0.29)
const TEXT: Color = Color(0.97, 0.97, 1.0)
const CARD: Color = Color(0.99, 0.97, 0.92)
const CARD_HOVER: Color = Color(1.0, 0.93, 0.76)
const CARD_EDGE: Color = Color(0.78, 0.71, 0.58)
const ACCENT: Color = Color(1.0, 0.80, 0.24)
const ACCENT_EDGE: Color = Color(0.82, 0.56, 0.08)
const WARN: Color = Color(1.0, 0.62, 0.52)
const WARN_EDGE: Color = Color(0.80, 0.36, 0.28)
const PANEL: Color = Color(0.11, 0.16, 0.29, 0.92)
const PANEL_EDGE: Color = Color(0.32, 0.42, 0.66, 0.9)

const TOGGLE_ON: Texture2D = preload("res://assets/icons/toggle_on.png")
const TOGGLE_OFF: Texture2D = preload("res://assets/icons/toggle_off.png")
const TOGGLE_ON_DISABLED: Texture2D = preload("res://assets/icons/toggle_on_disabled.png")
const TOGGLE_OFF_DISABLED: Texture2D = preload("res://assets/icons/toggle_off_disabled.png")

const RADIUS: int = 12
const EDGE: int = 4


static func apply(theme: Theme, high_contrast: bool) -> void:
	theme.clear()
	theme.default_font_size = FONT_SIZE
	# Controller focus is always easy to see: a thick yellow ring with a small gap,
	# so it stands out from a yellow (selected) button too.
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = FOCUS_COLOR
	focus.set_corner_radius_all(RADIUS + 6)
	focus.set_expand_margin_all(7)
	for type: StringName in [&"Button", &"CheckButton", &"HSlider"]:
		theme.set_stylebox(&"focus", type, focus)
	# Part icons in the palette stay small whatever size the picture is.
	theme.set_constant(&"icon_max_width", &"Button", 34)
	if high_contrast:
		_apply_high_contrast(theme)
	else:
		_apply_toy_style(theme)


static func _apply_toy_style(theme: Theme) -> void:
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	theme.set_font(&"font", &"Button", bold)
	theme.set_font(&"font", &"CheckButton", bold)

	theme.set_color(&"font_color", &"Label", TEXT)
	var panel: StyleBoxFlat = _box(PANEL, PANEL_EDGE, 2, RADIUS + 4)
	panel.shadow_color = Color(0, 0, 0, 0.22)
	panel.shadow_size = 6
	panel.shadow_offset = Vector2(0, 3)
	panel.set_content_margin_all(10)
	theme.set_stylebox(&"panel", &"PanelContainer", panel)
	theme.set_stylebox(&"panel", &"Panel", panel)
	# Tip boxes over the game (the tutorial) use tighter padding to leave room for the game.
	theme.set_type_variation(&"TipPanel", &"PanelContainer")
	var tip: StyleBoxFlat = panel.duplicate()
	_tighten(tip)
	theme.set_stylebox(&"panel", &"TipPanel", tip)

	_set_key_styles(theme, &"Button", CARD, CARD_HOVER, CARD_EDGE, ACCENT, ACCENT_EDGE)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(state, &"Button", INK)
	theme.set_color(&"font_disabled_color", &"Button", Color(INK, 0.45))
	theme.set_color(&"icon_normal_color", &"Button", Color.WHITE)
	theme.set_color(&"icon_disabled_color", &"Button", Color(1, 1, 1, 0.45))

	# A two-press button that has been pressed once turns coral until confirmed.
	theme.set_type_variation(&"ConfirmArmed", &"Button")
	_set_key_styles(theme, &"ConfirmArmed", WARN, WARN, WARN_EDGE, WARN, WARN_EDGE)

	# Menu titles: big and yellow.
	theme.set_type_variation(&"MenuTitle", &"Label")
	theme.set_color(&"font_color", &"MenuTitle", ACCENT)
	theme.set_font(&"font", &"MenuTitle", bold)

	# Switches sit on the navy panel: no card behind them, white text, a soft
	# highlight on hover.
	var clear := StyleBoxEmpty.new()
	clear.set_content_margin_all(8)
	var hover: StyleBoxFlat = _box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, RADIUS)
	for state: StringName in [&"normal", &"pressed", &"disabled"]:
		theme.set_stylebox(state, &"CheckButton", clear)
	theme.set_stylebox(&"hover", &"CheckButton", hover)
	theme.set_stylebox(&"hover_pressed", &"CheckButton", hover)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(state, &"CheckButton", TEXT)
	# The engine's switch icons are made for grey panels and vanish on navy.
	theme.set_icon(&"checked", &"CheckButton", TOGGLE_ON)
	theme.set_icon(&"unchecked", &"CheckButton", TOGGLE_OFF)
	theme.set_icon(&"checked_disabled", &"CheckButton", TOGGLE_ON_DISABLED)
	theme.set_icon(&"unchecked_disabled", &"CheckButton", TOGGLE_OFF_DISABLED)

	# Sliders: a cream track that fills yellow.
	var track: StyleBoxFlat = _box(Color(CARD, 0.35), Color(0, 0, 0, 0), 0, 6)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var filled: StyleBoxFlat = _box(ACCENT, Color(0, 0, 0, 0), 0, 6)
	filled.content_margin_top = 4
	filled.content_margin_bottom = 4
	theme.set_stylebox(&"slider", &"HSlider", track)
	theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)


## Cream key with a darker bottom edge; pressed keys are yellow and sit lower
## (the edge moves to the top, so the text drops by a few pixels).
static func _set_key_styles(theme: Theme, type: StringName, fill: Color, hover: Color, edge: Color,
		pressed_fill: Color, pressed_edge: Color) -> void:
	theme.set_stylebox(&"normal", type, _key(fill, edge, false))
	theme.set_stylebox(&"hover", type, _key(hover, edge, false))
	theme.set_stylebox(&"pressed", type, _key(pressed_fill, pressed_edge, true))
	theme.set_stylebox(&"hover_pressed", type, _key(pressed_fill.lightened(0.1), pressed_edge, true))
	var disabled: StyleBoxFlat = _key(Color(fill, 0.55), Color(edge, 0.55), false)
	theme.set_stylebox(&"disabled", type, disabled)


static func _key(fill: Color, edge: Color, down: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_corner_radius_all(RADIUS)
	# Slim vertical padding: buttons already have a minimum height, and the
	# HUD must leave room for the game on a short phone screen.
	box.set_content_margin_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	if down:
		box.border_width_top = EDGE / 2
		box.border_width_bottom = EDGE / 2
	else:
		box.border_width_bottom = EDGE
	return box


static func _apply_high_contrast(theme: Theme) -> void:
	var text := Color.WHITE
	theme.set_color(&"font_color", &"Label", text)
	theme.set_color(&"font_outline_color", &"Label", Color.BLACK)
	theme.set_constant(&"outline_size", &"Label", 4)
	theme.set_stylebox(&"panel", &"PanelContainer", _box(Color(0.02, 0.02, 0.05, 0.94), Color.WHITE, 2))
	theme.set_stylebox(&"panel", &"Panel", _box(Color(0.02, 0.02, 0.05, 0.94), Color.WHITE, 2))
	theme.set_type_variation(&"TipPanel", &"PanelContainer")
	var tip: StyleBoxFlat = _box(Color(0.02, 0.02, 0.05, 0.94), Color.WHITE, 2)
	_tighten(tip)
	theme.set_stylebox(&"panel", &"TipPanel", tip)
	for type: StringName in [&"Button", &"CheckButton"]:
		theme.set_stylebox(&"normal", type, _box(Color(0.05, 0.05, 0.1), Color.WHITE, 2))
		theme.set_stylebox(&"hover", type, _box(Color(0.15, 0.15, 0.3), Color.WHITE, 3))
		theme.set_stylebox(&"pressed", type, _box(Color(0.1, 0.3, 0.6), Color.WHITE, 3))
		theme.set_stylebox(&"hover_pressed", type, _box(Color(0.1, 0.3, 0.6), Color.WHITE, 3))
		theme.set_stylebox(&"disabled", type, _box(Color(0.12, 0.12, 0.12), Color(0.5, 0.5, 0.5), 2))
		for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			theme.set_color(state, type, text)
		theme.set_color(&"font_disabled_color", type, Color(0.65, 0.65, 0.65))
	# An armed two-press button is shown with a thick border, not by colour alone.
	theme.set_type_variation(&"ConfirmArmed", &"Button")
	theme.set_stylebox(&"normal", &"ConfirmArmed", _box(Color(0.35, 0.05, 0.05), Color.WHITE, 5))
	theme.set_stylebox(&"hover", &"ConfirmArmed", _box(Color(0.45, 0.08, 0.08), Color.WHITE, 5))
	theme.set_type_variation(&"MenuTitle", &"Label")


static func _tighten(box: StyleBox) -> void:
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 4
	box.content_margin_bottom = 4


static func _box(fill: Color, border: Color, width: int, radius: int = 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(8)
	return box
