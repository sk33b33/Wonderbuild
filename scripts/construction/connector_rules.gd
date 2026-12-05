class_name ConnectorRules
extends RefCounted
## Which connector types fit together, and friendly explanations when they don't.

const STRUCTURAL: StringName = &"structural"
const WHEEL_MOUNT: StringName = &"wheel_mount"


static func are_compatible(a: StringName, b: StringName) -> bool:
	return a == b


static func explain_mismatch(new_type: StringName, target_type: StringName) -> String:
	if new_type == WHEEL_MOUNT:
		return "Wheels attach to the wheel mounts on a cart chassis."
	if target_type == WHEEL_MOUNT:
		return "Wheel mounts only hold wheels."
	return "These connectors don't fit together."
