class_name SettingsService
extends Node
## Player settings (WB-018): interface size, high contrast, reduced motion,
## camera, sound volumes, control bindings and tutorial progress. Stored in
## user://settings.cfg (ConfigFile, versioned). Every value is checked on
## load: wrong types fall back to the default and numbers are clamped, so a
## damaged file can't break the game. Saved right after each change.
##
## This node applies the engine-wide parts itself (interface size, audio buses,
## input bindings). Main applies the rest (player camera, UI theme) on `changed`.

signal changed(key: StringName)

const VERSION: int = 1
const UI_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.15, 1.3, 1.5]
const AUDIO_BUSES: Array[String] = ["Music", "Effects", "Interface"]
## Lighting of the island (WB-039); the look of each is in WorldLook.
const TIMES_OF_DAY: Array[String] = ["day", "golden", "dusk"]

## key -> [default, min, max] for numbers, [default] for bools/strings.
const SPEC: Dictionary = {
	&"ui_scale": [1.0, 0.8, 1.5],
	&"high_contrast": [false],
	&"reduced_motion": [false],
	&"time_of_day": ["day"],
	&"look_sensitivity": [1.0, 0.25, 2.5],
	&"invert_y": [false],
	&"mouse_orbit_toggle": [false],
	&"camera_distance": [5.0, 3.0, 8.0],
	&"follow_cart": [true],
	&"volume_master": [1.0, 0.0, 1.0],
	&"volume_music": [0.8, 0.0, 1.0],
	&"volume_effects": [1.0, 0.0, 1.0],
	&"volume_interface": [1.0, 0.0, 1.0],
	&"captions": [false],
	&"visitors": [true],
	&"tutorial_done": [false],
}

@export var settings_path: String = "user://settings.cfg"

var _values: Dictionary = {}
var _unsaved: bool = false


func _init() -> void:
	for key: StringName in SPEC:
		_values[key] = SPEC[key][0]


func get_value(key: StringName) -> Variant:
	return _values.get(key)


## Sets, clamps, applies and saves one setting. Unknown keys are ignored.
func set_value(key: StringName, value: Variant, save_now: bool = true) -> void:
	if not SPEC.has(key):
		push_warning("Unknown setting '%s'." % key)
		return
	var clean: Variant = _clean(key, value)
	if clean == _values[key]:
		return
	_values[key] = clean
	_apply_engine(key)
	changed.emit(key)
	if save_now:
		save()
	else:
		_unsaved = true


## Saves if a change was made with save_now = false (e.g. while dragging a slider).
func save_if_needed() -> void:
	if _unsaved:
		save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_if_needed()


func reset_to_defaults() -> void:
	for key: StringName in SPEC:
		if key != &"tutorial_done":  # resetting settings doesn't replay the tutorial
			set_value(key, SPEC[key][0], false)
	InputRemap.reset_all()
	changed.emit(&"bindings")
	save()


## Next interface size up or down from the list (wraps around).
func step_ui_scale(direction: int = 1) -> void:
	var index: int = 0
	for i: int in UI_SCALES.size():
		if is_equal_approx(UI_SCALES[i], float(_values[&"ui_scale"])):
			index = i
	set_value(&"ui_scale", UI_SCALES[wrapi(index + direction, 0, UI_SCALES.size())])


## Day, golden hour, dusk, round again.
func step_time_of_day(direction: int = 1) -> void:
	var index: int = maxi(TIMES_OF_DAY.find(str(_values[&"time_of_day"])), 0)
	set_value(&"time_of_day", TIMES_OF_DAY[wrapi(index + direction, 0, TIMES_OF_DAY.size())])


## Rebinds an action and saves. Returns "" or why it was refused.
func rebind(action: StringName, binding: InputEvent) -> String:
	var refusal: String = InputRemap.rebind(action, binding)
	if refusal == "":
		changed.emit(&"bindings")
		save()
	return refusal


func load_settings() -> PackedStringArray:
	InputRemap.capture_defaults()
	var warnings: PackedStringArray = []
	var file := ConfigFile.new()
	if not FileAccess.file_exists(settings_path):
		_apply_all()
		return warnings
	var err: Error = file.load(settings_path)
	if err != OK or not file.has_section("meta"):
		warnings.append("Settings couldn't be read (%s), so the defaults are used." % (error_string(err) if err != OK else "damaged file"))
	else:
		var version: Variant = file.get_value("meta", "version", 0)
		if not version is int or version > VERSION:
			warnings.append("Settings are from a newer version, so the defaults are used.")
		else:
			for key: StringName in SPEC:
				if file.has_section_key("settings", String(key)):
					var raw: Variant = file.get_value("settings", String(key))
					var clean: Variant = _clean(key, raw)
					if typeof(raw) != typeof(SPEC[key][0]) and not (raw is int and SPEC[key][0] is float):
						warnings.append("Setting '%s' was damaged and is back to its default." % key)
					_values[key] = clean
			var bindings: Variant = file.get_value("controls", "bindings", {})
			if bindings is Dictionary:
				warnings.append_array(InputRemap.apply_save_data(bindings))
			else:
				warnings.append("Saved controls were damaged and are back to the defaults.")
	for warning: String in warnings:
		push_warning(warning)
	_apply_all()
	return warnings


func save() -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	for key: StringName in SPEC:
		file.set_value("settings", String(key), _values[key])
	file.set_value("controls", "bindings", InputRemap.to_save_data())
	var dir: String = settings_path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = file.save(settings_path)
	_unsaved = err != OK
	if err != OK:
		push_warning("Settings couldn't be saved (%s)." % error_string(err))
	return err == OK


func _clean(key: StringName, value: Variant) -> Variant:
	var spec: Array = SPEC[key]
	var default: Variant = spec[0]
	if default is bool:
		return value if value is bool else default
	if default is String:
		return value if value is String and TIMES_OF_DAY.has(value) else default
	if default is float:
		if not (value is float or value is int) or is_nan(float(value)):
			return default
		return clampf(float(value), spec[1], spec[2])
	return default


func _apply_all() -> void:
	for key: StringName in SPEC:
		_apply_engine(key)
		changed.emit(key)
	changed.emit(&"bindings")


func _apply_engine(key: StringName) -> void:
	match key:
		&"ui_scale":
			if is_inside_tree():
				get_tree().root.content_scale_factor = float(_values[key])
		&"volume_master":
			_set_bus_volume("Master", float(_values[key]))
		&"volume_music":
			_set_bus_volume("Music", float(_values[key]))
		&"volume_effects":
			_set_bus_volume("Effects", float(_values[key]))
		&"volume_interface":
			_set_bus_volume("Interface", float(_values[key]))


## Creates the Music/Effects/Interface buses (sending to Master) if missing.
static func ensure_audio_buses() -> void:
	for bus_name: String in AUDIO_BUSES:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")


static func _set_bus_volume(bus_name: String, linear: float) -> void:
	ensure_audio_buses()
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))
