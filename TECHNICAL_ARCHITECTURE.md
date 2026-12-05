# Technical Architecture (Unreal Engine 5)

## Principles
- Use Blueprint for rapid content iteration; C++ for reusable core systems, data models, and performance-sensitive logic.
- Prefer data-driven definitions over hard-coded part-specific logic.
- Keep simulation bounded and predictable.
- Separate editor/build interaction from live simulation.
- Use Unreal Enhanced Input, Gameplay Tags, Data Assets, SaveGame, and Chaos where appropriate.
- Do not build networking until the local single-player loop is stable.

## Core modules
### WonderBuildCore
Shared types, tags, interfaces, build-part definitions, validation, save schemas.

### WonderBuildBuild
Placement preview, snapping, connection graph, transform tools, undo/redo, selection, blueprint serialization.

### WonderBuildSimulation
Simulation state manager, test scenarios, physics settings, reset/replay capture, stress/goal evaluation.

### WonderBuildWorld
Player controller, camera modes, zones, NPC/visitor reactions, challenge triggers.

### WonderBuildUI
Build palette, radial menu, context panel, hints, accessibility settings, HUD.

### WonderBuildPersistence
Save slots, world snapshots, blueprint library, version migration.

## Main classes (suggested)
- `UWBPartDefinition` (PrimaryDataAsset): ID, category, mesh, icon, bounds, snap points, cost, tags, supported behaviors.
- `AWBPlacedPart`: runtime placed component/actor with stable GUID and definition reference.
- `UWBConstructionSubsystem`: placement requests, snapping, validation, connection graph, selection.
- `UWBUndoSubsystem`: command-based undo/redo stack.
- `UWBBlueprintSerializer`: versioned serialization to compact data structures.
- `UWBSimulationSubsystem`: enters/exits test mode, freezes build mode, manages reset and evaluation.
- `UWBChallengeDefinition`: DataAsset for objective, constraints, scoring, hints.
- `UWBSaveGame`: versioned player/world data.
- `UWBInputConfig`: Enhanced Input mapping profiles.

## Data flow
Input action → Build Tool → Construction Subsystem → Placement Validation → Part Spawn/Update → Connection Graph update → Undo command → Save serializer.

Test action → Simulation Subsystem → physics enablement / challenge evaluator → results panel → reset to saved pre-test snapshot.

## Build modes and state machine
`Explore`, `Build`, `Simulate`, `Pause`, `UIFocus`.
Only one authoritative mode at a time. Simulation must disable editing tools; returning to Build restores the exact construction snapshot.

## Persistence
- Save stable part GUID, definition ID, transform, attachment/connection data, optional component settings.
- Do not serialize transient physics state in the first release.
- Save version, world ID, timestamp, and schema version.
- Validate missing definitions and gracefully substitute placeholder parts.
- Use atomic save strategy / backup slot where practical.

## Performance
- Avoid one expensive tick per simple part.
- Use instancing for decorative static parts where interaction is not needed.
- Limit active physics bodies and use simulation budgets.
- Profile with target build early; establish part-count budgets.
- Keep collision complexity simple for build parts.

## Multiplayer (future)
Use server-authoritative construction commands, ownership/permissions, revision IDs, and conflict handling. Do not retrofit ad hoc replication into single-player classes; design stable command/data boundaries now.
