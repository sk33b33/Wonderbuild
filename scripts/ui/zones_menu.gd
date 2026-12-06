class_name ZonesMenu
extends ModalMenu
## Island themes (WB-023): every themed zone, whether it is added, and a
## Show/Hide button for added ones. Locked zones say, in words, which
## challenge adds them and that this is optional.

var _zones: ZoneService
var _challenges: ChallengeCatalog
var _list: VBoxContainer


func setup(game_state: GameState, zones: ZoneService, challenges: ChallengeCatalog) -> void:
	_zones = zones
	_challenges = challenges
	setup_menu(game_state, "Island themes", 620.0, true)
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(close_button)
	_box.add_child(_make_label("Decorations for your island. They are just for fun: every part and every challenge works without them."))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_box.add_child(_list)
	zones.zones_changed.connect(func() -> void:
		if is_open():
			_rebuild())


func _on_opening() -> void:
	_rebuild()


func _rebuild() -> void:
	var focused: String = ""
	var owner_focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner_focus != null and _list.is_ancestor_of(owner_focus):
		focused = owner_focus.name
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for zone: ZoneDefinition in _zones.catalog.zones:
		var row := VBoxContainer.new()
		row.name = "Row_%s" % zone.zone_id
		var unlocked: bool = _zones.is_unlocked(zone)
		row.add_child(_make_label(zone.title + ("" if unlocked else "  (not added yet)"), 22))
		row.add_child(_make_label(zone.description))
		if unlocked:
			var shown: bool = _zones.is_shown(zone)
			var toggle := _make_button("Showing: tap to hide" if shown else "Hidden: tap to show", "Toggle_%s" % zone.zone_id,
				_zones.set_shown.bind(zone.zone_id, not shown))
			toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			toggle.custom_minimum_size.x = 240.0
			row.add_child(toggle)
		else:
			var challenge: ChallengeDefinition = _challenges.get_challenge(zone.unlock_challenge_id)
			var title: String = challenge.title if challenge != null else String(zone.unlock_challenge_id)
			row.add_child(_make_label("Finish the challenge “%s” to add this. Optional, just for fun." % title))
		_list.add_child(row)
	if focused != "":
		var again: Control = _list.find_child(focused, true, false) as Control
		if again != null:
			again.grab_focus.call_deferred()
