class_name BuildHud
extends Control
## On-screen interface for every mode: a bottom bar (Build/Test/Saves, or
## Pause/Slow motion/Stop during a test), the build tools (part palette, status
## line, buttons for every build action) and the test status with hints.
## Buttons are sized for fingers. Buttons call BuildController directly and never
## take keyboard/controller focus, so pads keep using their own bindings.
## Built in code from the PartCatalog so new parts appear automatically.

## The free middle of the screen changed (after a resize or mode change).
signal layout_changed

const BUTTON_HEIGHT: float = 52.0
const PALETTE_WIDTH: float = 170.0
const ACTIONS_WIDTH: float = 130.0
## Narrowest the status line may get before it moves to its own row.
const STATUS_MIN_WIDTH: float = 300.0
const MARGIN: float = 12.0
const READY_COLOR: Color = Color(0.85, 1.0, 0.85)
const BLOCKED_COLOR: Color = Color(1.0, 0.8, 0.6)

var _controller: BuildController
var _game_state: GameState
var _undo_redo: UndoRedoService
var _catalog: PartCatalog
var _simulation: SimulationController
var _evaluator: ChallengeEvaluator
var _save_menu: SaveMenu
var _game_menu: GameMenu

var _bottom_bar: HBoxContainer
var _test_root: Control
var _test_label: Label
var _pause_button: Button
var _slow_button: Button
var _build_root: Control
var _status_label: Label
var _status_panel: PanelContainer
var _top_buttons: HBoxContainer
var _palette_scroll: ScrollContainer
var _palette: VBoxContainer
var _actions: VBoxContainer
var _actions_scroll: ScrollContainer
var _content_top: float = 0.0
var _part_buttons: Dictionary = {}  # PartDefinition -> Button
var _tool_button: Button
var _grid_button: Button
var _step_button: Button
var _undo_button: Button
var _redo_button: Button
var _place_button: Button
var _selection_buttons: Array[Button] = []


func setup(controller: BuildController, game_state: GameState, undo_redo: UndoRedoService, catalog: PartCatalog,
		simulation: SimulationController, evaluator: ChallengeEvaluator, save_menu: SaveMenu, game_menu: GameMenu) -> void:
	_controller = controller
	_game_state = game_state
	_undo_redo = undo_redo
	_catalog = catalog
	_simulation = simulation
	_evaluator = evaluator
	_save_menu = save_menu
	_game_menu = game_menu
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bottom_bar()
	_build_build_ui()
	_build_test_ui()
	controller.status_changed.connect(_on_status_changed)
	controller.state_changed.connect(_refresh)
	controller.aim_changed.connect(func(_p: Vector2) -> void: queue_redraw())
	undo_redo.history_changed.connect(_refresh)
	game_state.mode_changed.connect(func(_a: GameState.Mode, _b: GameState.Mode) -> void: _refresh())
	simulation.paused_changed.connect(func(_p: bool) -> void: _refresh())
	simulation.slow_motion_changed.connect(func(_s: bool) -> void: _refresh())
	simulation.test_started.connect(_on_test_started)
	evaluator.finished.connect(_on_test_finished)
	_layout()
	_refresh()


## Buttons by name, for tests and tutorials (WB-017).
func get_button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _build_bottom_bar() -> void:
	_bottom_bar = _make_box(HBoxContainer.new())
	_bottom_bar.name = "BottomBar"
	_bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_bottom_bar)
	_place(_bottom_bar, Vector2(0.5, 1.0), Rect2(-340.0, -MARGIN - BUTTON_HEIGHT, 680.0, BUTTON_HEIGHT))
	_bottom_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_button = _make_button("Pause", "PauseButton", func() -> void: _simulation.set_paused(not _simulation.is_paused()), 120.0)
	_slow_button = _make_button("", "SlowButton", func() -> void: _simulation.set_slow_motion(not _simulation.slow_motion), 170.0)
	for button: Button in [
		_make_button("Build", "BuildButton", func() -> void: _controller.perform(&"build_toggle"), 120.0),
		_make_button("Test", "TestButton", func() -> void: _simulation.start_test(), 120.0),
		_make_button("Saves", "SavesButton", func() -> void: _save_menu.open(), 120.0),
		_make_button("Menu", "GameMenuButton", func() -> void: _game_menu.open(), 120.0),
		_pause_button, _slow_button,
		_make_button("Stop test", "StopTestButton", func() -> void: _simulation.stop_test(), 140.0),
	]:
		_bottom_bar.add_child(button)


func _build_test_ui() -> void:
	_test_root = Control.new()
	_test_root.name = "TestUI"
	_test_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_test_root)
	_test_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_test_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_KEEP_SIZE, int(MARGIN))
	_test_label = Label.new()
	_test_label.name = "TestLabel"
	_test_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_test_label.custom_minimum_size.y = BUTTON_HEIGHT
	_test_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_test_label)


func _on_test_started() -> void:
	_test_label.text = "Testing. %s" % _evaluator.get_objective_text()
	_test_label.remove_theme_color_override("font_color")


func _on_test_finished(result: ChallengeEvaluator.Result, text: String, hint: String) -> void:
	var success: bool = result == ChallengeEvaluator.Result.SUCCESS
	_test_label.text = text + ("  Tip: %s" % hint if hint != "" else "") + "  Stop the test to keep building."
	_test_label.add_theme_color_override("font_color", READY_COLOR if success else BLOCKED_COLOR)


func _build_build_ui() -> void:
	_build_root = Control.new()
	_build_root.name = "BuildUI"
	_build_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_build_root)
	_build_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Top: status line, then the tool/history/settings buttons (laid out in _layout()).
	_status_panel = PanelContainer.new()
	_status_panel.name = "StatusPanel"
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_root.add_child(_status_panel)
	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# No minimum height: the panel is sized to the button row in _layout, so the
	# panel's own padding doesn't make the top row taller than the buttons.
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.clip_text = true
	_status_panel.add_child(_status_label)
	var top := _make_box(HBoxContainer.new())
	top.name = "TopButtons"
	_top_buttons = top
	_build_root.add_child(top)
	_tool_button = _make_button("", "ToolButton", _toggle_tool, 130.0)
	_undo_button = _make_button("Undo", "UndoButton", func() -> void: _controller.perform(&"build_undo"))
	_redo_button = _make_button("Redo", "RedoButton", func() -> void: _controller.perform(&"build_redo"))
	_grid_button = _make_button("", "GridButton", func() -> void: _controller.perform(&"build_snap_toggle"), 120.0)
	_step_button = _make_button("", "StepButton", _controller.cycle_rotation_step, 120.0)
	var done := _make_button("Done", "DoneButton", func() -> void: _controller.perform(&"build_toggle"))
	for button: Button in [_tool_button, _undo_button, _redo_button, _grid_button, _step_button, done]:
		top.add_child(button)

	# Left: part palette. It scrolls (drag, wheel) when the screen is too short.
	_palette_scroll = ScrollContainer.new()
	_palette_scroll.name = "PaletteScroll"
	_palette_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_build_root.add_child(_palette_scroll)
	var palette := _make_box(VBoxContainer.new())
	palette.name = "Palette"
	_palette = palette
	_palette_scroll.add_child(palette)
	for definition: PartDefinition in _catalog.definitions:
		var button := _make_button(definition.display_name, "Part_%s" % definition.part_id,
			_controller.select_definition.bind(definition), PALETTE_WIDTH)
		button.toggle_mode = true
		# A picture of the part in its colour beside the name (WB-031).
		button.icon = definition.icon
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		palette.add_child(button)
		_part_buttons[definition] = button

	# Right: actions on the preview or the selected part.
	_actions_scroll = ScrollContainer.new()
	_actions_scroll.name = "ActionsScroll"
	_actions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_build_root.add_child(_actions_scroll)
	var actions := _make_box(VBoxContainer.new())
	actions.name = "Actions"
	_actions = actions
	_actions_scroll.add_child(actions)
	_place_button = _make_button("Place", "PlaceButton", func() -> void: _controller.perform(&"build_place"), 130.0)
	var turn_left := _make_button("Turn left", "TurnLeftButton", func() -> void: _controller.perform(&"build_rotate_left"), 130.0)
	var turn_right := _make_button("Turn right", "TurnRightButton", func() -> void: _controller.perform(&"build_rotate_right"), 130.0)
	var move := _make_button("Move", "MoveButton", func() -> void: _controller.perform(&"build_move"), 130.0)
	var copy := _make_button("Copy", "CopyButton", func() -> void: _controller.perform(&"build_duplicate"), 130.0)
	var delete := _make_button("Delete", "DeleteButton", func() -> void: _controller.perform(&"build_delete"), 130.0)
	_selection_buttons = [move, copy, delete]
	for button: Button in [_place_button, turn_left, turn_right, move, copy, delete]:
		actions.add_child(button)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _build_root != null:
		_layout()


## The part of the screen not covered by HUD panels in the current mode, for
## other overlays such as the tutorial.
func get_free_area() -> Rect2:
	var top: float = MARGIN
	var left: float = MARGIN
	var right: float = size.x - MARGIN
	if _game_state != null and _game_state.is_building():
		top = _content_top
		left = _palette_scroll.position.x + _palette_scroll.size.x + MARGIN
		right = _actions_scroll.position.x - MARGIN
	elif _game_state != null and _game_state.is_testing():
		top = MARGIN * 2.0 + BUTTON_HEIGHT
	var bottom: float = size.y - MARGIN * 2.0 - BUTTON_HEIGHT
	return Rect2(left, top, maxf(right - left, 0.0), maxf(bottom - top, 0.0))


## Places the build panels for the current screen size (and interface size):
## the status line moves to its own row when the screen is narrow, and the
## palette scrolls when it is short.
func _layout() -> void:
	var buttons_size: Vector2 = _top_buttons.get_combined_minimum_size()
	var status_height: float = maxf(_status_panel.get_combined_minimum_size().y, buttons_size.y)
	var status_room: float = size.x - buttons_size.x - MARGIN * 3.0
	_top_buttons.position = Vector2(size.x - MARGIN - buttons_size.x, MARGIN)
	_top_buttons.size = buttons_size
	if status_room >= STATUS_MIN_WIDTH:
		_status_panel.position = Vector2(MARGIN, MARGIN)
		_status_panel.size = Vector2(status_room, status_height)
		_content_top = MARGIN * 2.0 + status_height
	else:
		_status_panel.position = Vector2(MARGIN, MARGIN * 2.0 + buttons_size.y)
		_status_panel.size = Vector2(size.x - MARGIN * 2.0, status_height)
		_content_top = MARGIN * 3.0 + buttons_size.y + status_height
	var room: float = size.y - _content_top - MARGIN
	_fit_column(_palette_scroll, _palette, MARGIN, room)
	_fit_column(_actions_scroll, _actions, size.x - MARGIN - _actions.get_combined_minimum_size().x, room)
	layout_changed.emit()


## A column of buttons as tall as its content, or as tall as there is room for (then it scrolls).
func _fit_column(scroll: ScrollContainer, column: Control, x: float, room: float) -> void:
	var content: Vector2 = column.get_combined_minimum_size()
	var scrolls: bool = content.y > room
	var bar: float = scroll.get_v_scroll_bar().get_combined_minimum_size().x if scrolls else 0.0
	scroll.position = Vector2(x - bar if x > size.x / 2.0 else x, _content_top)
	scroll.size = Vector2(content.x + bar, minf(content.y, room))
	# Unclipped while everything fits, so the focus ring round the edge buttons shows.
	scroll.clip_contents = scrolls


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
	var testing: bool = _game_state.is_testing()
	var exploring: bool = _game_state.mode == GameState.Mode.EXPLORE
	_bottom_bar.visible = _game_state.mode != GameState.Mode.UI_FOCUS
	get_button("BuildButton").visible = exploring
	get_button("TestButton").visible = exploring or building
	get_button("SavesButton").visible = exploring or building
	get_button("GameMenuButton").visible = exploring or building
	for button: Button in [_pause_button, _slow_button, get_button("StopTestButton")]:
		button.visible = testing
	_pause_button.text = "Resume" if _simulation.is_paused() else "Pause"
	_slow_button.text = "Slow motion: On" if _simulation.slow_motion else "Slow motion: Off"
	var layout_mode_changed: bool = _test_root.visible != testing or _build_root.visible != building
	_test_root.visible = testing
	_build_root.visible = building
	if layout_mode_changed:
		layout_changed.emit()
	if not building:
		queue_redraw()
		return
	_layout()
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
