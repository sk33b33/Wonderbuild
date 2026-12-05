class_name BuildHud
extends Control
## Build-mode interface: part palette, status line, and buttons for every build
## action, sized for fingers. Buttons call BuildController directly and never
## take keyboard/controller focus, so pads keep using their own bindings.
## Built in code from the PartCatalog so new parts appear automatically.

const BUTTON_HEIGHT: float = 52.0
const MARGIN: float = 12.0
const READY_COLOR: Color = Color(0.85, 1.0, 0.85)
const BLOCKED_COLOR: Color = Color(1.0, 0.8, 0.6)

var _controller: BuildController
var _game_state: GameState
var _undo_redo: UndoRedoService
var _catalog: PartCatalog

var _explore_bar: Control
var _build_root: Control
var _status_label: Label
var _part_buttons: Dictionary = {}  # PartDefinition -> Button
var _tool_button: Button
var _grid_button: Button
var _step_button: Button
var _undo_button: Button
var _redo_button: Button
var _place_button: Button
var _selection_buttons: Array[Button] = []


func setup(controller: BuildController, game_state: GameState, undo_redo: UndoRedoService, catalog: PartCatalog) -> void:
	_controller = controller
	_game_state = game_state
	_undo_redo = undo_redo
	_catalog = catalog
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Theme.new()
	theme.default_font_size = 20
	_build_explore_bar()
	_build_build_ui()
	controller.status_changed.connect(_on_status_changed)
	controller.state_changed.connect(_refresh)
	controller.aim_changed.connect(func(_p: Vector2) -> void: queue_redraw())
	undo_redo.history_changed.connect(_refresh)
	game_state.mode_changed.connect(func(_a: GameState.Mode, _b: GameState.Mode) -> void: _refresh())
	_refresh()


## Buttons by name, for tests and tutorials (WB-017).
func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _build_explore_bar() -> void:
	_explore_bar = _make_button("Build", "BuildButton", func() -> void: _controller.perform(&"build_toggle"), 160.0)
	add_child(_explore_bar)
	_place(_explore_bar, Vector2(0.5, 1.0), Rect2(-80.0, -MARGIN - BUTTON_HEIGHT, 160.0, BUTTON_HEIGHT))


func _build_build_ui() -> void:
	_build_root = Control.new()
	_build_root.name = "BuildUI"
	_build_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_build_root)
	_build_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Top bar: status, then settings and history.
	var top := _make_box(HBoxContainer.new())
	_build_root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_KEEP_SIZE, int(MARGIN))
	var status_panel := PanelContainer.new()
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(status_panel)
	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.custom_minimum_size.y = BUTTON_HEIGHT
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_panel.add_child(_status_label)
	_tool_button = _make_button("", "ToolButton", _toggle_tool, 130.0)
	_undo_button = _make_button("Undo", "UndoButton", func() -> void: _controller.perform(&"build_undo"))
	_redo_button = _make_button("Redo", "RedoButton", func() -> void: _controller.perform(&"build_redo"))
	_grid_button = _make_button("", "GridButton", func() -> void: _controller.perform(&"build_snap_toggle"), 120.0)
	_step_button = _make_button("", "StepButton", _controller.cycle_rotation_step, 120.0)
	var done := _make_button("Done", "DoneButton", func() -> void: _controller.perform(&"build_toggle"))
	for button: Button in [_tool_button, _undo_button, _redo_button, _grid_button, _step_button, done]:
		top.add_child(button)

	# Left: part palette.
	var palette := _make_box(VBoxContainer.new())
	palette.name = "Palette"
	_build_root.add_child(palette)
	palette.position = Vector2(MARGIN, MARGIN * 2.0 + BUTTON_HEIGHT)
	for definition: PartDefinition in _catalog.definitions:
		var button := _make_button(definition.display_name, "Part_%s" % definition.part_id,
			_controller.select_definition.bind(definition), 160.0)
		button.toggle_mode = true
		palette.add_child(button)
		_part_buttons[definition] = button

	# Right: actions on the preview or the selected part.
	var actions := _make_box(VBoxContainer.new())
	actions.name = "Actions"
	_build_root.add_child(actions)
	_place(actions, Vector2(1.0, 0.0), Rect2(-MARGIN - 130.0, MARGIN * 2.0 + BUTTON_HEIGHT, 130.0, 0.0))
	_place_button = _make_button("Place", "PlaceButton", func() -> void: _controller.perform(&"build_place"), 130.0)
	var turn_left := _make_button("Turn left", "TurnLeftButton", func() -> void: _controller.perform(&"build_rotate_left"), 130.0)
	var turn_right := _make_button("Turn right", "TurnRightButton", func() -> void: _controller.perform(&"build_rotate_right"), 130.0)
	var move := _make_button("Move", "MoveButton", func() -> void: _controller.perform(&"build_move"), 130.0)
	var copy := _make_button("Copy", "CopyButton", func() -> void: _controller.perform(&"build_duplicate"), 130.0)
	var delete := _make_button("Delete", "DeleteButton", func() -> void: _controller.perform(&"build_delete"), 130.0)
	_selection_buttons = [move, copy, delete]
	for button: Button in [_place_button, turn_left, turn_right, move, copy, delete]:
		actions.add_child(button)


## Anchors a control to one point of the screen and offsets it from there.
static func _place(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func _make_box(box: BoxContainer) -> BoxContainer:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	return box


func _make_button(text: String, button_name: String, on_pressed: Callable, min_width: float = 100.0) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(min_width, BUTTON_HEIGHT)
	button.pressed.connect(on_pressed)
	return button


func _toggle_tool() -> void:
	_controller.perform(&"build_tool_toggle")


func _on_status_changed(text: String, can_place: bool) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", READY_COLOR if can_place else BLOCKED_COLOR)


func _refresh() -> void:
	var building: bool = _game_state.is_building()
	_explore_bar.visible = _game_state.mode == GameState.Mode.EXPLORE
	_build_root.visible = building
	if not building:
		queue_redraw()
		return
	var selecting: bool = _controller.tool == BuildController.Tool.SELECT
	_tool_button.text = "Tool: Select" if selecting else "Tool: Place"
	_grid_button.text = "Grid: On" if _controller.is_grid_enabled() else "Grid: Off"
	_step_button.text = "Turn: %d°" % int(_controller.rotation_step_degrees)
	_undo_button.disabled = not _undo_redo.can_undo()
	_redo_button.disabled = not _undo_redo.can_redo()
	var has_selection: bool = _controller.selected_id != ""
	for button: Button in _selection_buttons:
		button.disabled = not has_selection or _controller.moving_id != ""
	_place_button.text = "Drop" if _controller.moving_id != "" else "Place"
	_place_button.disabled = selecting and _controller.moving_id == ""
	for definition: PartDefinition in _part_buttons:
		var button: Button = _part_buttons[definition]
		var current: bool = definition == _controller.current_definition and not selecting
		button.set_pressed_no_signal(current)
		# Text marker too, so the current part isn't shown by colour alone.
		button.text = ("> %s" if current else "%s") % definition.display_name
	queue_redraw()


func _draw() -> void:
	# Crosshair where controller/touch aim points (the mouse has its own cursor).
	if _controller == null or not _game_state.is_building() \
			or _controller.get_aim_source() == BuildController.AimSource.MOUSE:
		return
	var p: Vector2 = _controller.get_aim_position()
	for pass_index: int in 2:
		var color: Color = Color(0, 0, 0, 0.6) if pass_index == 0 else Color.WHITE
		var width: float = 5.0 if pass_index == 0 else 2.0
		draw_line(p - Vector2(14, 0), p + Vector2(14, 0), color, width)
		draw_line(p - Vector2(0, 14), p + Vector2(0, 14), color, width)
