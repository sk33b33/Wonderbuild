extends RefCounted
## WB-005: the starter catalog loads 8 parts by stable id; unknown ids are handled.

var runner: Object

const EXPECTED: Array[StringName] = [&"block", &"beam", &"long_beam", &"panel", &"ramp", &"pillar", &"wheel", &"cart_chassis"]


func _catalog() -> PartCatalog:
	return load("res://resources/parts/starter_catalog.tres") as PartCatalog


func test_eight_parts_load_by_stable_id() -> void:
	var catalog: PartCatalog = _catalog()
	runner.check(catalog != null, "starter catalog failed to load")
	runner.check(catalog.definitions.size() == 8, "expected 8 parts, got %d" % catalog.definitions.size())
	for id: StringName in EXPECTED:
		var definition: PartDefinition = catalog.get_definition(id)
		runner.check(definition != null, "no definition for %s" % id)
		if definition == null:
			continue
		runner.check(definition.part_id == id, "%s has part_id %s" % [id, definition.part_id])
		runner.check(definition.display_name != "", "%s has no display name" % id)
		runner.check(not definition.connectors.is_empty(), "%s has no connectors" % id)
		runner.check(definition.get_collision_shape() != null, "%s has no collision shape" % id)
		runner.check(definition.get_query_shape() != null, "%s has no query shape" % id)
		var node: Node = definition.scene.instantiate()
		runner.check(node is RigidBody3D and (node as RigidBody3D).freeze, "%s root is not a frozen RigidBody3D" % id)
		runner.check(node is CollisionObject3D and (node as CollisionObject3D).collision_layer == ConstructionService.PARTS_LAYER,
			"%s is not on the parts physics layer" % id)
		node.free()
	runner.check(catalog.validate().is_empty(), "catalog problems: %s" % [catalog.validate()])


func test_unknown_id_is_handled_gracefully() -> void:
	var catalog: PartCatalog = _catalog()
	runner.check(catalog.get_definition(&"rocket_launcher") == null, "unknown id returned a definition")
	runner.check(not catalog.has_definition(&"rocket_launcher"), "has_definition true for unknown id")
	var placeholder: PartDefinition = catalog.get_or_placeholder(&"old_gear")
	runner.check(placeholder != null and placeholder.is_placeholder, "no placeholder for unknown id")
	runner.check(placeholder.part_id == &"old_gear", "placeholder lost the original id")
	runner.check(placeholder.scene != null and placeholder.get_collision_shape() != null, "placeholder has no scene/shape")
	runner.check(catalog.get_or_placeholder(&"old_gear") == placeholder, "placeholder not reused")


func test_validate_reports_duplicates_and_broken_definitions() -> void:
	var catalog := PartCatalog.new()
	var broken := PartDefinition.new()
	broken.part_id = &"block"
	catalog.definitions = [_catalog().get_definition(&"block"), broken]
	var problems: PackedStringArray = catalog.validate()
	runner.check(problems.size() >= 2, "expected duplicate id and missing scene problems, got %s" % [problems])
