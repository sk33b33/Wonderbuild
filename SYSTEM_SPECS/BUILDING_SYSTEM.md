# Building System Specification

## Tools
Place, select, move, rotate, duplicate, delete, connect/disconnect, paint, group, blueprint capture.

## Placement flow
Select part → preview ghost → raycast target → snap solve → validate → confirm → create placed node → register undo command → update connection graph.

## Snapping
- Configurable grid on/off and cell size.
- Surface snap to valid surfaces.
- Connector snap based on typed connector compatibility.
- Default rotation increment 15 degrees; optional free rotate.
- Preview uses shape/collision validity and explanatory icon/text.
- Do not rely on green/red alone; provide symbols and text.

## Validation
Check allowed zone, collision/overlap, connector compatibility, part budget and definition availability. Invalid placement returns a reason enum/message.

## Connections
MVP fixed structural connections and wheel mount. Future connector types: hinge, axle, powered, decorative. Use stable IDs, not raw node paths, in saved data.

## Undo/redo
Command objects or action records capture old/new transform, created/deleted serialized state and connection changes. Bound history length. Undo is reliable for place, delete, move, rotate and connect.

## Blueprint schema
`schema_version`, `blueprint_id`, `display_name`, `parts[]` (instance_id, part_id, transform), `connections[]` (from_id, to_id, connector_type), optional metadata. Validate IDs, bounds, resource references and schema on load.
