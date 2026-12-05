class_name PlacementResult
extends RefCounted
## Outcome of solving or validating a placement, with a player-facing reason.

enum Reason { OK, NO_SURFACE, NO_DEFINITION, OUT_OF_BOUNDS, OVERLAP, INCOMPATIBLE_CONNECTOR, PART_LIMIT }

var reason: Reason = Reason.OK
var transform: Transform3D = Transform3D.IDENTITY
var message: String = ""
## True when the part was aligned to another part's connector.
var snapped_to_connector: bool = false


static func ok(at: Transform3D, connector_snap: bool = false) -> PlacementResult:
	var result := PlacementResult.new()
	result.transform = at
	result.snapped_to_connector = connector_snap
	return result


static func fail(why: Reason, text: String, at: Transform3D = Transform3D.IDENTITY) -> PlacementResult:
	var result := PlacementResult.new()
	result.reason = why
	result.message = text
	result.transform = at
	return result


func is_valid() -> bool:
	return reason == Reason.OK
