class_name ZoneDefinition
extends Resource
## A themed zone of the island (WB-023): decorations along one edge in the
## style of a GAME_DESIGN theme. Purely optional and cosmetic: decorations
## have no collision, never block building, and no part, tool or challenge
## ever depends on a zone (Creative stays unrestricted).

@export var zone_id: StringName
@export var title: String = ""
@export_multiline var description: String = ""
## Finishing this challenge adds the zone. Empty = there from the start.
@export var unlock_challenge_id: StringName = &""
## Meshes only (no physics bodies), shadows off to stay cheap.
@export var decor_scene: PackedScene


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if zone_id == &"":
		problems.append("A zone has no id.")
	if decor_scene == null:
		problems.append("%s: no decorations." % zone_id)
	else:
		var decor: Node = decor_scene.instantiate()
		if not decor.find_children("*", "CollisionObject3D", true, false).is_empty():
			problems.append("%s: decorations must not have collision." % zone_id)
		decor.free()
	return problems
