class_name PartDefinition
extends Resource
## Data for one buildable part. Parts are looked up by part_id, which must
## never change once players have saved builds that use it.

@export var part_id: StringName
@export var display_name: String = ""
@export var category: StringName = &"structure"
@export var icon: Texture2D
## Root must be a CollisionObject3D (frozen RigidBody3D) with one CollisionShape3D.
@export var scene: PackedScene
## Size of the part's bounding box in metres, centred on its origin.
@export var size: Vector3 = Vector3.ONE
@export var connectors: Array[PartConnector] = []
@export var mass: float = 1.0
@export var placement_tags: Array[StringName] = []
## Only used by challenges; Creative mode is free.
@export var build_cost: int = 0

## True for the stand-in used when a saved part_id is not in the catalog.
var is_placeholder: bool = false

const QUERY_SHRINK: float = 0.03

var _shape: Shape3D
var _shape_transform: Transform3D = Transform3D.IDENTITY
var _query_shape: Shape3D


## Lists what is wrong with this definition; empty when it is usable.
func get_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	if part_id == &"":
		problems.append("part_id is empty")
	if scene == null:
		problems.append("%s: no scene" % part_id)
	elif get_collision_shape() == null:
		problems.append("%s: scene has no CollisionShape3D" % part_id)
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		problems.append("%s: size must be positive" % part_id)
	return problems


func get_collision_shape() -> Shape3D:
	_cache_shape()
	return _shape


## Transform of the collision shape relative to the part origin.
func get_shape_transform() -> Transform3D:
	_cache_shape()
	return _shape_transform


## The collision shape shrunk slightly, so parts that only touch don't count as overlapping.
func get_query_shape() -> Shape3D:
	if _query_shape == null:
		var shape: Shape3D = get_collision_shape()
		if shape != null:
			_query_shape = _shrink(shape)
	return _query_shape


func _cache_shape() -> void:
	if _shape != null or scene == null:
		return
	var instance: Node = scene.instantiate()
	for node: Node in instance.find_children("*", "CollisionShape3D", true, false):
		var collision := node as CollisionShape3D
		_shape = collision.shape
		_shape_transform = collision.transform
		break
	instance.free()


static func _shrink(shape: Shape3D) -> Shape3D:
	if shape is BoxShape3D:
		var box := BoxShape3D.new()
		box.size = ((shape as BoxShape3D).size - Vector3.ONE * QUERY_SHRINK * 2.0).max(Vector3.ONE * 0.01)
		return box
	if shape is CylinderShape3D:
		var source := shape as CylinderShape3D
		var cylinder := CylinderShape3D.new()
		cylinder.radius = maxf(source.radius - QUERY_SHRINK, 0.01)
		cylinder.height = maxf(source.height - QUERY_SHRINK * 2.0, 0.01)
		return cylinder
	if shape is ConvexPolygonShape3D:
		var points: PackedVector3Array = (shape as ConvexPolygonShape3D).points
		var centre: Vector3 = Vector3.ZERO
		for p: Vector3 in points:
			centre += p
		centre /= maxf(points.size(), 1)
		var shrunk: PackedVector3Array = []
		for p: Vector3 in points:
			shrunk.append(p + (centre - p).normalized() * QUERY_SHRINK * 1.5)
		var convex := ConvexPolygonShape3D.new()
		convex.points = shrunk
		return convex
	return shape
