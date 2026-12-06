class_name ZoneCatalog
extends Resource
## All themed zones, in menu order.

@export var zones: Array[ZoneDefinition] = []


func get_zone(zone_id: StringName) -> ZoneDefinition:
	for zone: ZoneDefinition in zones:
		if zone != null and zone.zone_id == zone_id:
			return zone
	return null


## challenges: to check that every unlock names a real challenge.
func validate(challenges: ChallengeCatalog = null) -> PackedStringArray:
	var problems: PackedStringArray = []
	var seen: Dictionary = {}
	for zone: ZoneDefinition in zones:
		if zone == null:
			problems.append("Empty zone slot.")
			continue
		if seen.has(zone.zone_id):
			problems.append("Duplicate zone id '%s'." % zone.zone_id)
		seen[zone.zone_id] = true
		problems.append_array(zone.validate())
		if challenges != null and zone.unlock_challenge_id != &"" and challenges.get_challenge(zone.unlock_challenge_id) == null:
			problems.append("%s: unlocked by unknown challenge '%s'." % [zone.zone_id, zone.unlock_challenge_id])
	return problems
