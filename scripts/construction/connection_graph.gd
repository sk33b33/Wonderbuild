class_name ConnectionGraph
extends RefCounted
## Typed links between placed parts, by stable instance id (never node paths).
## Each link: {from_id, from_connector, to_id, to_connector, connector_type}.

var _links: Array[Dictionary] = []


func add_link(from_id: String, from_connector: int, to_id: String, to_connector: int, connector_type: StringName) -> void:
	_links.append({
		"from_id": from_id, "from_connector": from_connector,
		"to_id": to_id, "to_connector": to_connector,
		"connector_type": connector_type,
	})


## Removes every link touching the part and returns them.
func remove_links_of(instance_id: String) -> Array[Dictionary]:
	var removed: Array[Dictionary] = []
	var kept: Array[Dictionary] = []
	for link: Dictionary in _links:
		if link["from_id"] == instance_id or link["to_id"] == instance_id:
			removed.append(link)
		else:
			kept.append(link)
	_links = kept
	return removed


func links_of(instance_id: String) -> Array[Dictionary]:
	return _links.filter(func(link: Dictionary) -> bool:
		return link["from_id"] == instance_id or link["to_id"] == instance_id)


func neighbors_of(instance_id: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for link: Dictionary in links_of(instance_id):
		var other: String = link["to_id"] if link["from_id"] == instance_id else link["from_id"]
		if not result.has(other):
			result.append(other)
	return result


func are_connected(a: String, b: String) -> bool:
	return neighbors_of(a).has(b)


func link_count() -> int:
	return _links.size()


## Copy of all links, for saving (WB-015).
func to_array() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for link: Dictionary in _links:
		copy.append(link.duplicate())
	return copy


func clear() -> void:
	_links.clear()
