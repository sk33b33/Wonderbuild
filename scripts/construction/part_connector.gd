class_name PartConnector
extends Resource
## A point on a part where another part can attach, in the part's local space.

@export var position: Vector3 = Vector3.ZERO
## Outward direction of the attachment face.
@export var normal: Vector3 = Vector3.UP
## See ConnectorRules for the known types.
@export var connector_type: StringName = &"structural"
