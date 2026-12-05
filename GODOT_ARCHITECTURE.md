# Godot 4 Architecture

## Technical baseline
- Godot 4.5.1 stable, Mobile renderer
- GDScript 2.0 with static typing where practical
- Android (touch, landscape) and Windows PC
- InputMap actions for keyboard/mouse/controller; touch controls press the same actions
- Scene composition; Resources for data definitions
- Single-player before multiplayer

## Scene and subsystem boundaries
### Main / World
Owns current world scene, player spawn, build area, and high-level transitions.

### Player
CharacterBody3D movement, camera, interaction ray, build-mode camera handoff.

### Construction
- `BuildController`: input orchestration and current tool.
- `ConstructionService`: validate/place/move/rotate/delete requests.
- `SnapSolver`: grid, surface and connector snapping.
- `ConnectionGraph`: typed links between placed part IDs.
- `BuildSelection`: selection and multi-selection.
- `UndoRedoService`: command history.
- `PartCatalog`: lookup definitions by stable resource ID.

### Simulation
- `SimulationController`: Build/Test/Pause state machine.
- `SimulationSnapshot`: capture restore-able build state.
- `ChallengeEvaluator`: goal conditions.
- `TestCart`: simple controlled vehicle.
- Reset restores pre-test state, never silently destroys player work.

### Persistence
- `BlueprintSerializer`: versioned JSON/resource serialization.
- `SaveService`: user:// save slots, atomic write strategy, validation.
- Missing part definitions resolve to a placeholder and report warnings.

### UI
- Build palette, contextual inspector, tool hints, challenge panel, save dialog, accessibility settings.
- UI communicates through signals and service APIs; avoid direct cross-scene node path dependencies.

## Suggested state machine
`Explore`, `Build`, `Simulate`, `Paused`, `UIFocus`.
Only one gameplay state is authoritative. Entering Simulate locks editing. Exit can restore snapshot or keep selected outcome after clear confirmation.

## Data
`PartDefinition extends Resource`:
- `part_id: StringName`
- display_name, category, icon
- PackedScene
- local snap points
- connector types
- mass / physics defaults
- allowed placement tags
- build cost (optional challenge-only)

`PlacedPart` runtime record:
- stable UUID/string ID
- part_id
- transform
- connection references
- optional settings dictionary

`ChallengeDefinition extends Resource`:
- stable challenge ID
- objective type
- goal parameters
- constraints
- hints
- reward IDs

## Performance guidance
- Avoid per-part `_process` loops.
- Static/decorative content can be batched/instanced later.
- Set an active physics part budget and test it.
- Use simple collision shapes.
- Profile representative builds early.
- Do not optimize without measured evidence.

## Multiplayer later
Keep construction requests/data serializable and IDs stable. If co-op is pursued, design server authority, permissions and conflict handling as a separate milestone rather than sprinkling networking into MVP.
