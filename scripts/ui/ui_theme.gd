class_name UiTheme
extends RefCounted
## The one Theme every WonderBuild screen uses. Main creates it and hands it to
## each UI root; switching high contrast rebuilds it in place, so every
## screen updates at once (WB-018).

const FONT_SIZE: int = 20
const FOCUS_COLOR: Color = Color(1.0, 0.85, 0.2)


static func apply(theme: Theme, high_contrast: bool) -> void:
	theme.clear()
	theme.default_font_size = FONT_SIZE
	# Controller focus is always easy to see: a thick yellow outline.
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = FOCUS_COLOR
	focus.set_corner_radius_all(6)
	focus.set_expand_margin_all(2)
	for type: StringName in [&"Button", &"CheckButton", &"HSlider"]:
		theme.set_stylebox(&"focus", type, focus)
	if not high_contrast:
		return

	var text := Color.WHITE
	theme.set_color(&"font_color", &"Label", text)
	theme.set_color(&"font_outline_color", &"Label", Color.BLACK)
	theme.set_constant(&"outline_size", &"Label", 4)
	theme.set_stylebox(&"panel", &"PanelContainer", _box(Color(0.02, 0.02, 0.05, 0.94), Color.WHITE, 2))
	theme.set_stylebox(&"panel", &"Panel", _box(Color(0.02, 0.02, 0.05, 0.94), Color.WHITE, 2))
	for type: StringName in [&"Button", &"CheckButton"]:
		theme.set_stylebox(&"normal", type, _box(Color(0.05, 0.05, 0.1), Color.WHITE, 2))
		theme.set_stylebox(&"hover", type, _box(Color(0.15, 0.15, 0.3), Color.WHITE, 3))
		theme.set_stylebox(&"pressed", type, _box(Color(0.1, 0.3, 0.6), Color.WHITE, 3))
		theme.set_stylebox(&"hover_pressed", type, _box(Color(0.1, 0.3, 0.6), Color.WHITE, 3))
		theme.set_stylebox(&"disabled", type, _box(Color(0.12, 0.12, 0.12), Color(0.5, 0.5, 0.5), 2))
		for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			theme.set_color(state, type, text)
		theme.set_color(&"font_disabled_color", type, Color(0.65, 0.65, 0.65))


static func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(8)
	return box
