class_name CaptionsPanel
extends Control
## Shows sound captions ("[snap]", "[success: cheerful chime]") at the bottom of
## the free screen area when Settings → Captions is on, so nothing is told by
## sound alone. Up to MAX_LINES at once; each fades after SHOW_SECONDS.
## Also shows other short notices (unlocks) through show_notice().

const MAX_LINES: int = 3
const SHOW_SECONDS: float = 2.5

var _settings: SettingsService
var _hud: BuildHud
var _game_state: GameState
var _box: VBoxContainer
## Label -> seconds left.
var _lines: Dictionary = {}


func setup(audio: AudioService, settings: SettingsService, hud: BuildHud, game_state: GameState) -> void:
	_settings = settings
	_hud = hud
	_game_state = game_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = VBoxContainer.new()
	_box.name = "Lines"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	audio.cue_played.connect(_on_cue_played)
	hud.layout_changed.connect(_layout)
	game_state.mode_changed.connect(func(_a: GameState.Mode, _b: GameState.Mode) -> void: _layout())
	set_process(false)
	_layout()


## Caption lines on screen now, oldest first.
func get_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for child: Node in _box.get_children():
		if not child.is_queued_for_deletion():
			lines.append(((child as PanelContainer).get_child(0) as Label).text)
	return lines


func _on_cue_played(_cue_id: StringName, caption: String) -> void:
	if _settings.get_value(&"captions"):
		show_notice(caption)


## Adds a line (always shown, whatever the captions setting).
func show_notice(text: String) -> void:
	if text == "":
		return
	while _box.get_child_count() >= MAX_LINES:
		var oldest: Node = _box.get_child(0)
		_lines.erase(oldest)
		_box.remove_child(oldest)
		oldest.queue_free()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	_box.add_child(panel)
	_lines[panel] = SHOW_SECONDS
	set_process(true)
	_layout()


func _process(delta: float) -> void:
	for panel: Node in _lines.keys():
		_lines[panel] -= delta
		if _lines[panel] <= 0.0:
			_lines.erase(panel)
			_box.remove_child(panel)
			panel.queue_free()
	if _lines.is_empty():
		set_process(false)
	_layout()


func _layout() -> void:
	if _hud == null:
		return
	var area: Rect2 = _hud.get_free_area()
	var height: float = _box.get_combined_minimum_size().y
	_box.position = Vector2(area.position.x, area.end.y - height)
	_box.size = Vector2(area.size.x, height)
