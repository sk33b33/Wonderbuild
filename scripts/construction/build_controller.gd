class_name BuildController
extends Node
## Turns build input (actions from keyboard/mouse, controller, touch buttons)
## into requests to ConstructionService, always through UndoRedoService.
## Owns the current tool, part, rotation, grid setting, selection and preview.

signal status_changed(text: String, can_place: bool)
## Tool, part, rotation step, grid or selection changed.
signal state_changed
signal aim_changed(screen_position: Vector2)
## Something the player did that deserves feedback (sound, visitors):
## placed, snapped (placed and joined to another part), moved, deleted, blocked.
signal acted(kind: StringName, instance_id: String)

enum Tool { PLACE, SELECT }
enum AimSource { MOUSE, CENTER, TOUCH }

const RAY_LENGTH: float = 60.0
## Crosshair height as a fraction of the screen (0 = top).
const CROSSHAIR_HEIGHT: float = 0.4
const ROTATION_STEPS: Array[float] = [15.0, 45.0, 90.0]
const BUILD_ACTIONS: Array[StringName] = [
	&"build_place", &"build_cancel", &"build_rotate_left", &"build_rotate_right",
	&"build_delete", &"build_redo", &"build_undo", &"build_next_part", &"build_prev_part",
	&"build_snap_toggle", &"build_tool_toggle", &"build_move", &"build_duplicate",
]

var tool: Tool = Tool.PLACE
var current_definition: PartDefinition
var yaw_degrees: float = 0.0
var rotation_step_degrees: float = 15.0
var selected_id: String = ""
## Set while the selected part is picked up and following the aim.
var moving_id: String = ""
## Where the last deleted part stood (for the puff it leaves behind, WB-033).
var last_deleted_position: Vector3 = Vector3.ZERO

var _game_state: GameState
var _construction: ConstructionService
var _undo_redo: UndoRedoService
var _catalog: PartCatalog
var _ghost: PlacementGhost
var _camera: Camera3D
var _snap: SnapSolver = SnapSolver.new()
var _aim_position: Vector2 = Vector2.ZERO
var _aim_source: AimSource = AimSource.CENTER
var _preview: PlacementResult
var _status_text: String = ""
var _move_from: Transform3D
var _last_visible_size: Vector2 = Vector2.ZERO


func setup(game_state: GameState, construction: ConstructionService, undo_redo: UndoRedoService,
		catalog: PartCatalog, ghost: PlacementGhost, camera: Camera3D) -> void:
	_game_state = game_state
	_construction = construction
	_undo_redo = undo_redo
	_catalog = catalog
	_ghost = ghost
	_camera = camera
	if not catalog.definitions.is_empty():
		current_definition = catalog.definitions[0]
	game_state.mode_changed.connect(_on_mode_changed)
	construction.part_removed.connect(_on_part_removed)
	set_process(false)
	camera.get_viewport().size_changed.connect(_on_viewport_resized)


# --- Public API (HUD buttons and tests call these too) -----------------------

func is_grid_enabled() -> bool:
	return _snap.grid_enabled


func get_aim_position() -> Vector2:
	return _aim_position


func get_aim_source() -> AimSource:
	return _aim_source


func get_status_text() -> String:
	return _status_text


func get_preview() -> PlacementResult:
	return _preview


## Runs one build action by name, exactly as if its input was pressed.
func perform(action: StringName) -> void:
	if action == &"build_toggle":
		_toggle_build_mode()
		return
	if not _game_state.is_building():
		return
	match action:
		&"build_place": _confirm()
		&"build_cancel": _cancel()
		&"build_rotate_left": _rotate(-1.0)
		&"build_rotate_right": _rotate(1.0)
		&"build_delete": delete_selected()
		&"build_undo": _undo_redo.undo()
		&"build_redo": _undo_redo.redo()
		&"build_next_part": _cycle_part(1)
		&"build_prev_part": _cycle_part(-1)
		&"build_snap_toggle": set_grid_enabled(not _snap.grid_enabled)
		&"build_tool_toggle": set_tool(Tool.SELECT if tool == Tool.PLACE else Tool.PLACE)
		&"build_move": start_move()
		&"build_duplicate": duplicate_selected()


func select_definition(definition: PartDefinition) -> void:
	if definition == null:
		return
	_end_move(false)
	current_definition = definition
	set_tool(Tool.PLACE)


func set_tool(next: Tool) -> void:
	_end_move(false)
	if next == Tool.PLACE:
		_set_selected("")
	tool = next
	_refresh_preview()
	state_changed.emit()


func set_grid_enabled(enabled: bool) -> void:
	_snap.grid_enabled = enabled
	_refresh_preview()
	state_changed.emit()


func set_grid_cell(cell: float) -> void:
	_snap.grid_cell = maxf(cell, 0.05)
	_refresh_preview()
	state_changed.emit()


func set_rotation_step(degrees: float) -> void:
	rotation_step_degrees = clampf(degrees, 1.0, 180.0)
	state_changed.emit()


func cycle_rotation_step() -> void:
	var index: int = ROTATION_STEPS.find(rotation_step_degrees)
	set_rotation_step(ROTATION_STEPS[(index + 1) % ROTATION_STEPS.size()])


## Aims at a touch point. In the Select tool a tap also selects.
func aim_at_touch(screen_position: Vector2) -> void:
	if not _game_state.is_building():
		return
	_set_aim(screen_position, AimSource.TOUCH)
	if tool == Tool.SELECT and moving_id == "":
		_confirm()
	else:
		_refresh_preview()


func start_move() -> void:
	if selected_id == "" or moving_id != "":
		return
	moving_id = selected_id
	_move_from = _construction.get_part_transform(moving_id)
	yaw_degrees = rad_to_deg(_move_from.basis.get_euler().y)
	_construction.set_part_hidden(moving_id, true)
	_refresh_preview()
	state_changed.emit()


## Switches to placing copies of the selected part, with its rotation.
func duplicate_selected() -> void:
	if selected_id == "":
		return
	var definition: PartDefinition = _construction.get_definition(selected_id)
	if definition == null or definition.is_placeholder:
		_set_status("Missing parts can't be copied.", false)
		return
	var yaw: float = rad_to_deg(_construction.get_part_transform(selected_id).basis.get_euler().y)
	select_definition(definition)
	yaw_degrees = yaw
	_refresh_preview()


func delete_selected() -> void:
	if selected_id == "":
		return
	var id: String = selected_id
	last_deleted_position = _construction.get_part_transform(id).origin
	_end_move(false)
	_set_selected("")
	_undo_redo.remove(id)
	_set_status("Deleted. Undo brings it back.", true)
	acted.emit(&"deleted", id)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _game_state != null and _game_state.is_building() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
				and event.device != InputEvent.DEVICE_ID_EMULATION:
			_set_aim((event as InputEventMouseMotion).position, AimSource.MOUSE)
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if _aim_source != AimSource.CENTER and _game_state != null and _game_state.is_building() \
				and (event is InputEventJoypadButton or absf((event as InputEventJoypadMotion).axis_value) > 0.5):
			_set_aim(_screen_center(), AimSource.CENTER)
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return  # Touch taps arrive through aim_at_touch instead.
	if _game_state == null:
		return
	if event.is_action_pressed(&"build_toggle"):
		perform(&"build_toggle")
		get_viewport().set_input_as_handled()
		return
	if not _game_state.is_building():
		return
	for action: StringName in BUILD_ACTIONS:
		# Exact match so Ctrl+Shift+Z is redo only, not undo too.
		if event.is_action_pressed(action, false, true):
			if event is InputEventMouseButton:
				_set_aim((event as InputEventMouseButton).position, AimSource.MOUSE)
			perform(action)
			get_viewport().set_input_as_handled()
			return


## Every drawn frame, not every physics tick: on phones that draw at 90/120 Hz
## (or unevenly at 60) a physics-tick preview lagged behind the camera and
## juddered while turning it.
func _process(_delta: float) -> void:
	_refresh_preview()


# --- Internals ------------------------------------------------------------------

func _toggle_build_mode() -> void:
	if _game_state.is_testing() or _game_state.mode == GameState.Mode.UI_FOCUS:
		return  # only stopping the test leaves a test (BUG-001); menus close first (BUG-002)
	if _game_state.is_building():
		_game_state.request_mode(GameState.Mode.EXPLORE)
	else:
		_game_state.request_mode(GameState.Mode.BUILD)


func _on_mode_changed(_previous: GameState.Mode, current: GameState.Mode) -> void:
	var building: bool = current == GameState.Mode.BUILD
	set_process(building)
	if building:
		_last_visible_size = get_viewport().get_visible_rect().size
		_set_aim(_screen_center() if _aim_source != AimSource.MOUSE else _aim_position, _aim_source)
		_refresh_preview()
	else:
		_end_move(false)
		_set_selected("")
		_ghost.hide_part()
		_set_status("", true)
	state_changed.emit()


func _on_part_removed(instance_id: String) -> void:
	if instance_id == moving_id:
		moving_id = ""
		_refresh_preview()
	if instance_id == selected_id:
		selected_id = ""
		state_changed.emit()


func _confirm() -> void:
	if moving_id != "":
		_refresh_preview()
		if _preview != null and _preview.is_valid():
			var id: String = moving_id
			var to: Transform3D = _preview.transform
			_end_move(false)
			_undo_redo.move(id, _move_from, to)
			_set_status("Moved.", true)
			acted.emit(&"moved", id)
		else:
			acted.emit(&"blocked", "")
		return
	if tool == Tool.PLACE:
		_refresh_preview()
		if _preview != null and _preview.is_valid():
			var id: String = _undo_redo.place(current_definition.part_id, _preview.transform, "Place %s" % current_definition.display_name)
			_refresh_preview()
			if id != "":
				acted.emit(&"snapped" if not _construction.graph.links_of(id).is_empty() else &"placed", id)
		else:
			acted.emit(&"blocked", "")
		return
	# Select tool: pick the part under the aim; picking it again starts a move.
	var hit_id: String = _construction.find_part_id(_raycast().get("collider"))
	if hit_id == "":
		_set_selected("")
	elif hit_id == selected_id:
		start_move()
	else:
		_set_selected(hit_id)


func _cancel() -> void:
	if moving_id != "":
		_end_move(true)
		_set_status("Move cancelled.", true)
	elif selected_id != "":
		_set_selected("")
	else:
		_game_state.request_mode(GameState.Mode.EXPLORE)


func _rotate(direction: float) -> void:
	if tool == Tool.PLACE or moving_id != "":
		yaw_degrees = wrapf(yaw_degrees + direction * rotation_step_degrees, -180.0, 180.0)
		_refresh_preview()
		return
	if selected_id == "":
		return
	# Rotate the selected part where it stands.
	var from: Transform3D = _construction.get_part_transform(selected_id)
	var to := Transform3D(Basis(Vector3.UP, deg_to_rad(direction * rotation_step_degrees)) * from.basis, from.origin)
	var check: PlacementResult = _construction.validate_placement(_construction.get_definition(selected_id), to, selected_id, false)
	if check.is_valid():
		_undo_redo.move(selected_id, from, to, "Rotate part")
		_set_status(_selection_hint(), true)
	else:
		_set_status("Can't turn it here: %s" % check.message, false)


func _cycle_part(step: int) -> void:
	var definitions: Array[PartDefinition] = _catalog.definitions
	if definitions.is_empty():
		return
	var index: int = maxi(definitions.find(current_definition), 0)
	select_definition(definitions[wrapi(index + step, 0, definitions.size())])


## The part never moves while it is picked up (only the ghost does), so
## ending a move just shows it again; _confirm then commits the new transform.
func _end_move(_cancelled: bool) -> void:
	if moving_id == "":
		return
	_construction.set_part_hidden(moving_id, false)
	moving_id = ""
	state_changed.emit()


func _set_selected(instance_id: String) -> void:
	if selected_id == instance_id:
		return
	if selected_id != "":
		_construction.set_part_highlighted(selected_id, false)
	selected_id = instance_id
	if selected_id != "":
		_construction.set_part_highlighted(selected_id, true)
		_set_status(_selection_hint(), true)
	else:
		_refresh_preview()
	state_changed.emit()


func _selection_hint() -> String:
	var definition: PartDefinition = _construction.get_definition(selected_id)
	var part_name: String = definition.display_name if definition else "part"
	var links: int = _construction.graph.links_of(selected_id).size()
	return "Selected: %s (%d connection%s). Move, turn, copy or delete it." % [part_name, links, "" if links == 1 else "s"]


func _refresh_preview() -> void:
	if _game_state == null or not _game_state.is_building():
		return
	var showing: bool = moving_id != "" or tool == Tool.PLACE
	if not showing:
		_ghost.hide_part()
		_preview = null
		if selected_id == "":
			_set_status("Select tool: pick a part to edit it.", true)
		return
	var definition: PartDefinition = _construction.get_definition(moving_id) if moving_id != "" else current_definition
	if definition == null:
		return
	var yaw: float = deg_to_rad(yaw_degrees)
	_preview = _snap.solve(definition, yaw, _raycast(), _construction)
	if _preview.is_valid():
		_preview = _construction.validate_placement(definition, _preview.transform, moving_id, moving_id == "")
	if _preview.reason == PlacementResult.Reason.NO_SURFACE:
		_ghost.hide_part()
	else:
		_ghost.show_part(definition, _preview.transform, _preview.is_valid())
	var verb: String = "Move" if moving_id != "" else "Place"
	if _preview.is_valid():
		_set_status("Can %s: %s%s" % [verb.to_lower(), definition.display_name,
			" (connects)" if _preview.snapped_to_connector else ""], true)
	else:
		_set_status("Can't %s here: %s" % [verb.to_lower(), _preview.message], false)


func _raycast() -> Dictionary:
	if _camera == null or not _camera.is_inside_tree():
		return {}
	var origin: Vector3 = _camera.project_ray_origin(_aim_position)
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + _camera.project_ray_normal(_aim_position) * RAY_LENGTH, ConstructionService.BUILD_MASK)
	if moving_id != "":
		var body := _construction.get_part_node(moving_id) as CollisionObject3D
		if body:
			query.exclude = [body.get_rid()]
	return _camera.get_world_3d().direct_space_state.intersect_ray(query)


func _set_aim(screen_position: Vector2, source: AimSource) -> void:
	_aim_source = source
	if screen_position != _aim_position:
		_aim_position = screen_position
		aim_changed.emit(screen_position)


## Keeps the crosshair on screen when the screen or interface size changes:
## the centred one stays centred, a tapped one keeps its place relative to the screen.
func _on_viewport_resized() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	if _aim_source == AimSource.CENTER:
		_set_aim(_screen_center(), AimSource.CENTER)
	elif _aim_source == AimSource.TOUCH and _last_visible_size.x > 0.0 and _last_visible_size.y > 0.0:
		_set_aim(_aim_position / _last_visible_size * size, AimSource.TOUCH)
	_last_visible_size = size


## Where the controller crosshair sits: centred, but above the middle so the
## aim lands ahead of the player instead of behind their back.
func _screen_center() -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(size.x * 0.5, size.y * CROSSHAIR_HEIGHT)


func _set_status(text: String, ok: bool) -> void:
	if text != _status_text:
		_status_text = text
		status_changed.emit(text, ok)
