class_name ZoneService
extends Node
## Themed zones (WB-023). Shows the decorations of every zone that is added
## (from the start, or by finishing its challenge) unless the player hid it.
## Finishing a challenge for the first time can add a zone: then a notice
## says so, the unlock sound plays and any visitors cheer. Nothing here
## touches building: Creative never depends on zones.

signal zone_unlocked(zone: ZoneDefinition)
signal zones_changed

var catalog: ZoneCatalog

var _progress: ProgressService
var _root: Node3D
var _audio: AudioService
var _visitors: VisitorService
var _captions: CaptionsPanel
var _decor: Dictionary = {}  # zone id -> Node3D (only while shown)


func setup(zone_catalog: ZoneCatalog, progress: ProgressService, world_root: Node3D, audio: AudioService,
		visitors: VisitorService, captions: CaptionsPanel) -> void:
	catalog = zone_catalog
	_progress = progress
	_audio = audio
	_visitors = visitors
	_captions = captions
	_root = Node3D.new()
	_root.name = "ZoneDecor"
	world_root.add_child(_root)
	progress.challenge_completed.connect(_on_challenge_completed)
	progress.progress_reset.connect(refresh)
	refresh()


func is_unlocked(zone: ZoneDefinition) -> bool:
	return zone.unlock_challenge_id == &"" or _progress.is_completed(zone.unlock_challenge_id)


func is_shown(zone: ZoneDefinition) -> bool:
	return is_unlocked(zone) and not _progress.is_zone_hidden(zone.zone_id)


## Hides or shows an added zone's decorations (kept in progress).
func set_shown(zone_id: StringName, shown: bool) -> void:
	var zone: ZoneDefinition = catalog.get_zone(zone_id)
	if zone == null or not is_unlocked(zone):
		return
	_progress.set_zone_hidden(zone_id, not shown)
	refresh()


func get_decor(zone_id: StringName) -> Node3D:
	return _decor.get(zone_id) as Node3D


## Matches the decorations in the world to progress.
func refresh() -> void:
	for zone: ZoneDefinition in catalog.zones:
		var want: bool = is_shown(zone)
		var have: bool = _decor.has(zone.zone_id)
		if want and not have and zone.decor_scene != null:
			var decor: Node3D = zone.decor_scene.instantiate() as Node3D
			decor.name = "Decor_%s" % zone.zone_id
			_root.add_child(decor)
			_decor[zone.zone_id] = decor
		elif have and not want:
			var old: Node3D = _decor[zone.zone_id]
			_decor.erase(zone.zone_id)
			_root.remove_child(old)
			old.queue_free()
	zones_changed.emit()


func _on_challenge_completed(challenge_id: StringName, first_time: bool) -> void:
	if not first_time:
		return
	for zone: ZoneDefinition in catalog.zones:
		if zone.unlock_challenge_id == challenge_id:
			refresh()
			_captions.show_notice("New island theme: %s! (Menu → Island themes)" % zone.title)
			_audio.play(&"unlock")
			_visitors.cheer_all(_visitors.lines.unlock)
			zone_unlocked.emit(zone)
