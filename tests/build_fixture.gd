extends RefCounted
## Shared test world for construction tests: flat ground at y=0 (40x40 m),
## a ConstructionService and an UndoRedoService. Call free_all() at the end.

var root: Node3D
var construction: ConstructionService
var undo_redo: UndoRedoService
var catalog: PartCatalog


func _init(tree: SceneTree) -> void:
	catalog = load("res://resources/parts/starter_catalog.tres")
	root = Node3D.new()
	tree.root.add_child(root)
	var ground := StaticBody3D.new()
	ground.collision_layer = ConstructionService.WORLD_LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position = Vector3(0, -0.5, 0)
	root.add_child(ground)
	var parts := Node3D.new()
	root.add_child(parts)
	construction = ConstructionService.new()
	root.add_child(construction)
	construction.setup(catalog, parts)
	undo_redo = UndoRedoService.new()
	root.add_child(undo_redo)
	undo_redo.setup(construction)


func definition(id: StringName) -> PartDefinition:
	return catalog.get_definition(id)


## A fake ray hit, as intersect_ray would return it.
static func hit(position: Vector3, normal: Vector3 = Vector3.UP, collider: Object = null) -> Dictionary:
	return {"position": position, "normal": normal, "collider": collider}


func free_all() -> void:
	root.free()
