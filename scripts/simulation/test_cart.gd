class_name TestCart
extends VehicleBody3D
## The challenge's test vehicle: drives itself forward at a gentle speed.
## Not built by the player; spawned for each test run and removed on reset.

@export var drive_force: float = 90.0
@export var max_speed: float = 3.0
@export var brake_force: float = 4.0

var driving: bool = false


func _physics_process(_delta: float) -> void:
	if driving and get_forward_speed() < max_speed:
		engine_force = drive_force
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 0.0 if driving else brake_force


## Speed along the cart's own forward axis (+Z), in m/s.
func get_forward_speed() -> float:
	return linear_velocity.dot(global_basis.z)
