class_name PartCatalog
extends Resource
## The set of parts the player can build with, looked up by stable part_id.

const PLACEHOLDER_SCENE: PackedScene = preload("res://scenes/parts/part_missing.tscn")

@export var definitions: Array[PartDefinition] = []

var _by_id: Dictionary = {}
var _placeholders: Dictionary = {}


func has_definition(part_id: StringName) -> bool:
	return _index().has(part_id)


## Returns null if the id is unknown.
func get_definition(part_id: StringName) -> PartDefinition:
	return _index().get(part_id) as PartDefinition


## Returns the definition, or a "missing part" stand-in that keeps the original
## id (so saved data is not lost) and warns.
func get_or_placeholder(part_id: StringName) -> PartDefinition:
	var definition: PartDefinition = get_definition(part_id)
	if definition != null:
		return definition
	if not _placeholders.has(part_id):
		push_warning("Unknown part id '%s'; using a placeholder." % part_id)
		var placeholder := PartDefinition.new()
		placeholder.part_id = part_id
		placeholder.display_name = "Missing part (%s)" % part_id
		placeholder.category = &"missing"
		placeholder.scene = PLACEHOLDER_SCENE
		placeholder.size = Vector3.ONE
		placeholder.is_placeholder = true
		_placeholders[part_id] = placeholder
	return _placeholders[part_id]


func index_of(definition: PartDefinition) -> int:
	return definitions.find(definition)


## Lists problems such as duplicate ids; empty when the catalog is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var seen: Dictionary = {}
	for definition: PartDefinition in definitions:
		if definition == null:
			problems.append("catalog has an empty slot")
			continue
		problems.append_array(definition.get_problems())
		if seen.has(definition.part_id):
			problems.append("duplicate part_id %s" % definition.part_id)
		seen[definition.part_id] = true
	return problems


func _index() -> Dictionary:
	if _by_id.size() != definitions.size():
		_by_id.clear()
		for definition: PartDefinition in definitions:
			if definition != null and not _by_id.has(definition.part_id):
				_by_id[definition.part_id] = definition
	return _by_id
