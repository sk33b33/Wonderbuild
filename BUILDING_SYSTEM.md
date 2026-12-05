# Building System Specification

## Player-facing tools
- Place
- Select
- Move
- Rotate
- Scale (only for eligible decorative parts)
- Connect / disconnect
- Duplicate
- Delete
- Undo / redo
- Paint / material
- Group / blueprint capture

## Part families for first slice
1. cube block
2. short beam
3. long beam
4. floor panel
5. ramp
6. support pillar
7. wheel
8. motorized test-cart chassis (controlled prefab)

## Placement flow
1. Select part from palette.
2. Show translucent preview and footprint.
3. Snap to grid, surface, or compatible snap point.
4. Show green/yellow/red validity state with text/icon—not colour alone.
5. Confirm placement.
6. Register command for undo and stable GUID.
7. Update connection graph and challenge state.

## Snapping
- Grid snapping configurable: on/off and increments.
- Snap points typed by connector compatibility.
- Surface snapping must avoid placing inside blocking geometry.
- Rotation increments default to 15 degrees; advanced free rotation is optional.
- Controller uses a focusable radial/palette and coarse-to-fine placement.

## Connections
Connection types: structural, hinge, wheel axle, powered, decorative.
MVP only needs structural connections and fixed wheel mounts.
Invalid connections explain why and offer a corrective hint.

## Validation
- bounds overlap / collision
- allowed placement zone
- connector compatibility
- part budget
- unsupported or missing dependency
- challenge constraints

## Undo/redo
Use commands with before/after transforms and serialized part state. Undo should be reliable for place, delete, move, rotate, connect, paint, and group operations. Keep a bounded history and expose it in UI.

## Blueprints
Blueprint = schema version + list of part definitions + transforms + connection indices + optional metadata. Validate on load. MVP supports local save/load only; community sharing comes later.

## UX rules
- Never lose a build because a challenge fails.
- Keep reset simulation distinct from delete world.
- Provide a “return to last build snapshot” action.
- Make snapping optional.
- Provide clear confirmation for destructive multi-part actions.
