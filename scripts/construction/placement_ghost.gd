class_name PlacementGhost
extends Node3D
## See-through preview of the part about to be placed or moved. It has no
## collision. Valid/invalid is shown by colour here and by text in the HUD.

var _definition: PartDefinition
var _valid: bool = true
var _valid_material: StandardMaterial3D = _make_material(Color(0.45, 0.8, 1.0, 0.5))
var _invalid_material: StandardMaterial3D = _make_material(Color(1.0, 0.45, 0.3, 0.5))


func _ready() -> void:
	visible = false


func show_part(definition: PartDefinition, at: Transform3D, valid: bool) -> void:
	if definition != _definition:
		_rebuild(definition)
		_apply_material(valid)
	elif valid != _valid:
		_apply_material(valid)
	global_transform = at
	visible = true


func hide_part() -> void:
	visible = false


func is_valid_preview() -> bool:
	return _valid


func _rebuild(definition: PartDefinition) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.free()
	_definition = definition
	if definition == null or definition.scene == null:
		return
	var instance: Node = definition.scene.instantiate()
	for node: Node in [instance] + instance.find_children("*", "", true, false):
		if node is CollisionObject3D:
			(node as CollisionObject3D).collision_layer = 0
			(node as CollisionObject3D).collision_mask = 0
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(instance)


func _apply_material(valid: bool) -> void:
	_valid = valid
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = _valid_material if valid else _invalid_material


static func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
