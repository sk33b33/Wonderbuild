class_name BlueprintSerializer
extends RefCounted
## Converts a build to and from versioned JSON (SYSTEM_SPECS/SAVE_LOAD.md).
## Loading never trusts the file: size, JSON shape, schema version, ids,
## transforms and part ids are all checked, and problems become warnings or a
## clear error instead of a crash.
##
## Schema v1:
## { "schema_version": 1, "blueprint_id": "...", "display_name": "...",
##   "saved_unix": 1733400000, "game_version": "...",
##   "parts": [ { "instance_id": "...", "part_id": "block",
##                "transform": [bx.x, bx.y, bx.z, by.x, by.y, by.z, bz.x, bz.y, bz.z, ox, oy, oz] } ],
##   "connections": [ { "from_id", "from_connector", "to_id", "to_connector", "connector_type" } ] }

const SCHEMA_VERSION: int = 1
const MAX_BYTES: int = 1_000_000
const MAX_PARTS: int = 2000
## Saved positions further than this from the island are rejected as broken.
const MAX_COORDINATE: float = 1000.0


class LoadResult:
	extends RefCounted
	var ok: bool = false
	var error: String = ""
	var warnings: PackedStringArray = []
	var display_name: String = ""
	var blueprint_id: String = ""
	var saved_unix: int = 0
	## Ready for ConstructionService.restore_part_state().
	var parts: Array[Dictionary] = []
	var connections: Array[Dictionary] = []


static func to_dict(construction: ConstructionService, display_name: String = "", blueprint_id: String = "") -> Dictionary:
	var parts: Array = []
	for id: String in construction.get_part_ids():
		var state: Dictionary = construction.capture_part_state(id)
		parts.append({
			"instance_id": id,
			"part_id": String(state["part_id"]),
			"transform": transform_to_array(state["transform"]),
		})
	var connections: Array = []
	for link: Dictionary in construction.graph.to_array():
		link["connector_type"] = String(link["connector_type"])
		connections.append(link)
	return {
		"schema_version": SCHEMA_VERSION,
		"blueprint_id": blueprint_id if blueprint_id != "" else "bp%08x" % randi(),
		"display_name": display_name,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"game_version": str(ProjectSettings.get_setting("application/config/version", "dev")),
		"parts": parts,
		"connections": connections,
	}


static func to_json(construction: ConstructionService, display_name: String = "", blueprint_id: String = "") -> String:
	return JSON.stringify(to_dict(construction, display_name, blueprint_id), "\t")


static func parse(text: String) -> LoadResult:
	var result := LoadResult.new()
	if text.length() > MAX_BYTES:
		result.error = "This file is too big to be a WonderBuild save."
		return result
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		result.error = "This save is damaged and can't be read."
		return result
	var data: Dictionary = json.data
	var version: Variant = data.get("schema_version")
	if not (version is float or version is int) or int(version) != float(version) or int(version) < 1:
		result.error = "This save has no valid version number."
		return result
	if int(version) > SCHEMA_VERSION:
		result.error = "This save was made by a newer version of WonderBuild."
		return result
	data = migrate(data, int(version))
	var parts: Variant = data.get("parts")
	if not (parts is Array):
		result.error = "This save has no parts list."
		return result
	if (parts as Array).size() > MAX_PARTS:
		result.error = "This save has too many parts (%d)." % (parts as Array).size()
		return result
	result.display_name = str(data.get("display_name", ""))
	result.blueprint_id = str(data.get("blueprint_id", ""))
	result.saved_unix = int(data.get("saved_unix", 0)) if (data.get("saved_unix") is float or data.get("saved_unix") is int) else 0

	var seen: Dictionary = {}
	for index: int in (parts as Array).size():
		var entry: Variant = parts[index]
		var problem: String = _check_part(entry, seen)
		if problem != "":
			result.warnings.append("Part %d skipped: %s" % [index + 1, problem])
			continue
		var id: String = entry["instance_id"]
		seen[id] = true
		result.parts.append({
			"instance_id": id,
			"part_id": StringName(entry["part_id"]),
			"transform": array_to_transform(entry["transform"]),
		})
	var connections: Variant = data.get("connections", [])
	if connections is Array:
		for link: Variant in connections:
			if link is Dictionary and seen.has(str(link.get("from_id"))) and seen.has(str(link.get("to_id"))):
				result.connections.append(link)
			else:
				result.warnings.append("A connection to a missing part was dropped.")
	result.ok = true
	return result


## Upgrades older schema versions step by step. Add a branch per new version,
## e.g. `if version < 2: data = _v1_to_v2(data)`, and bump SCHEMA_VERSION.
static func migrate(data: Dictionary, version: int) -> Dictionary:
	if version == SCHEMA_VERSION:
		return data
	return data


static func transform_to_array(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]


static func array_to_transform(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8])),
		Vector3(a[9], a[10], a[11]))


static func _check_part(entry: Variant, seen: Dictionary) -> String:
	if not (entry is Dictionary):
		return "not a part record"
	var id: Variant = entry.get("instance_id")
	if not (id is String) or (id as String).is_empty() or (id as String).length() > 64:
		return "bad instance id"
	if seen.has(id):
		return "duplicate instance id %s" % id
	var part_id: Variant = entry.get("part_id")
	if not (part_id is String) or (part_id as String).is_empty() or (part_id as String).length() > 64:
		return "bad part id"
	var values: Variant = entry.get("transform")
	if not (values is Array) or (values as Array).size() != 12:
		return "bad transform"
	for value: Variant in values:
		if not (value is float or value is int) or is_nan(float(value)) or is_inf(float(value)):
			return "bad transform number"
	var t: Transform3D = array_to_transform(values)
	if absf(t.origin.x) > MAX_COORDINATE or absf(t.origin.y) > MAX_COORDINATE or absf(t.origin.z) > MAX_COORDINATE:
		return "position out of range"
	# Parts are only ever rotated, never scaled or skewed.
	if not t.basis.get_scale().is_equal_approx(Vector3.ONE) or not is_equal_approx(t.basis.determinant(), 1.0):
		return "scaled or mirrored transform"
	return ""
