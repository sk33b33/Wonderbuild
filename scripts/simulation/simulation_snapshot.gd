class_name SimulationSnapshot
extends RefCounted
## The build as it was when a test started, so reset can put it back exactly.

var part_states: Array[Dictionary] = []
var link_count: int = 0


static func capture(construction: ConstructionService) -> SimulationSnapshot:
	var snapshot := SimulationSnapshot.new()
	for id: String in construction.get_part_ids():
		snapshot.part_states.append(construction.capture_part_state(id))
	snapshot.link_count = construction.graph.link_count()
	return snapshot


## Makes the build match the snapshot. Returns how many parts had to be fixed
## (0 when the test left the build untouched, which is the normal case).
func restore(construction: ConstructionService) -> int:
	var fixes: int = 0
	var wanted: Dictionary = {}
	for state: Dictionary in part_states:
		wanted[state["instance_id"]] = state
	for id: String in construction.get_part_ids():
		if not wanted.has(id):
			construction.remove_part(id)
			fixes += 1
	for id: String in wanted:
		var state: Dictionary = wanted[id]
		if not construction.has_part(id):
			construction.restore_part_state(state)
			fixes += 1
		elif not construction.get_part_transform(id).is_equal_approx(state["transform"]):
			construction.move_part(id, state["transform"])
			fixes += 1
	return fixes


## True when the build is exactly as captured.
func matches(construction: ConstructionService) -> bool:
	if construction.part_count() != part_states.size() or construction.graph.link_count() != link_count:
		return false
	for state: Dictionary in part_states:
		var id: String = state["instance_id"]
		if not construction.has_part(id) or not construction.get_part_transform(id).is_equal_approx(state["transform"]):
			return false
	return true
