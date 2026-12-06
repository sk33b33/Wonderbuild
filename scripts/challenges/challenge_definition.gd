class_name ChallengeDefinition
extends Resource
## Data for one challenge. Evaluation is generous on purpose: any build that
## gets the cart into the goal box counts, however it was built.
##
## Objective types:
## - cart_reaches_goal: the self-driving test cart must reach the goal.
## - delivery_reaches_goal: the test cart pushes something the player built
##   (a vehicle: chassis with wheels) and that must reach the goal.

const OBJECTIVES: Array[StringName] = [&"cart_reaches_goal", &"delivery_reaches_goal"]

@export var challenge_id: StringName
@export var title: String = ""
@export_multiline var description: String = ""
@export var objective_type: StringName = &"cart_reaches_goal"
## Said when the objective is met.
@export var success_message: String = "The cart made it to the flag!"
## Extra ground for this challenge (banks, platforms), added to the world while
## the challenge is picked. Static bodies on the world layer only.
@export var props_scene: PackedScene
@export_group("Cart")
@export var cart_start_position: Vector3 = Vector3.ZERO
## Direction the cart faces, in degrees around the vertical axis (0 = +Z).
@export var cart_start_yaw_degrees: float = 90.0
@export_group("Goal")
@export var goal_center: Vector3 = Vector3.ZERO
@export var goal_size: Vector3 = Vector3(4, 3, 4)
@export_group("Ending a run")
## The cart counts as fallen below this height.
@export var fail_below_height: float = 0.5
## Ignore stalls for this long after the start while the cart gets going.
@export var settle_seconds: float = 1.5
## Stopped (slower than 0.15 m/s) for this long counts as stuck.
@export var stall_seconds: float = 4.0
## A gentle upper bound so a run always ends; never shown as a timer.
@export var max_seconds: float = 45.0
@export_group("")
## Principles, not exact solutions; shown one at a time after attempts.
@export var hints: PackedStringArray = []
## Cosmetic or optional unlocks only (none in the MVP).
@export var reward_ids: Array[StringName] = []


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if challenge_id == &"":
		problems.append("A challenge has no id.")
	if not OBJECTIVES.has(objective_type):
		problems.append("%s: unknown objective '%s'." % [challenge_id, objective_type])
	if goal_size.x <= 0.0 or goal_size.y <= 0.0 or goal_size.z <= 0.0:
		problems.append("%s: goal size must be positive." % challenge_id)
	if hints.is_empty():
		problems.append("%s: needs at least one hint." % challenge_id)
	if get_goal().has_point(cart_start_position):
		problems.append("%s: the cart starts inside the goal." % challenge_id)
	return problems


func get_goal() -> AABB:
	return AABB(goal_center - goal_size * 0.5, goal_size)
