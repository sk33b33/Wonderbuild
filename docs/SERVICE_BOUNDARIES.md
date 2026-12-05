# Service Boundaries (WB-002)

## Decision: no autoloads in M0
There are no autoload singletons. `scenes/main/main.tscn` (script `scripts/core/main.gd`, class `Main`) is the
composition root: it instances the world, the player and the UI, and connects them with signals.
Services added in later tasks become **child nodes of Main** and are handed to the nodes that need them
(exported references or a setup call from `Main`), never looked up through global state or long node paths.

An autoload may be added later only for something that must survive scene changes, and the reason must be
recorded in `TASKS.md` when it is added. Settings (WB-018) did not need one: the game has a single main scene,
so `SettingsService` is a child of Main like the other services.

## Where each subsystem lives
| Subsystem (GODOT_ARCHITECTURE.md) | Scripts | Scenes / data | Lands in |
|---|---|---|---|
| Main / World | `scripts/core/` | `scenes/main/`, `scenes/world/` | WB-004 (done) |
| Player and camera | `scripts/player/` | `scenes/player/` | WB-004 (done) |
| Mode state (`GameState`: Explore, Build, Simulate, Paused, UI focus) | `scripts/core/` | node under Main | WB-006, WB-012 (done) |
| Touch/HUD/palette UI (`TouchControls`, `BuildHud`) | `scripts/ui/` | `scenes/ui/` | WB-004, WB-011 (done) |
| Construction (BuildController, ConstructionService, SnapSolver, ConnectionGraph, UndoRedoService, PartCatalog, PartDefinition, PlacementGhost; selection lives in BuildController) | `scripts/construction/` | `scenes/parts/`, `resources/parts/` | WB-005 to WB-011 (done) |
| Simulation (SimulationController, SimulationSnapshot, TestCart) | `scripts/simulation/` | `scenes/vehicles/`, `SimBodies` node under Main | WB-012 to WB-014 (done) |
| Challenges (ChallengeEvaluator, ChallengeDefinition) | `scripts/challenges/` | `resources/challenges/` | WB-014 (done) |
| Settings (SettingsService, InputRemap) | `scripts/core/` | `user://settings.cfg` at runtime | WB-018 (done) |
| Tutorial (TutorialService, TutorialStep, TutorialDefinition) | `scripts/tutorial/` | `resources/tutorial/` | WB-017 (done) |
| Menus and overlays (ModalMenu → SaveMenu, GameMenu, SettingsMenu, HelpMenu; TutorialPanel; InputPrompts; UiTheme) | `scripts/ui/` | nodes under Main/UI | WB-016 to WB-018 (done) |
| Persistence (BlueprintSerializer, SaveService, SaveMenu in `scripts/ui/`) | `scripts/persistence/` | `user://saves` only at runtime | WB-015, WB-016 (done) |

## Build loop data flow
Input (key, pad, HUD button, touch tap) → `BuildController.perform()` → `UndoRedoService` (records the command)
→ `ConstructionService` (validates, adds/moves/removes the part node, updates `ConnectionGraph`) → signals →
`BuildHud` refreshes. `BuildController` never edits parts directly, so every edit can be undone.

Physics layers: 1 `world`, 2 `parts`, 3 `player`, 4 `test_cart`. Build rays and overlap checks use world + parts only.
Parts are frozen `RigidBody3D`s and stay frozen.

## Test loop data flow
`SimulationController.start_test()` → `GameState` to Simulate (build tools lock) → `SimulationSnapshot.capture()` →
temporary bodies under `SimBodies` (one per structural group, hinges for wheels), real parts hidden →
`TestCart` spawned → `ChallengeEvaluator.begin()` → `finished(result, message, hint)` → `BuildHud`.
`stop_test()` frees everything under `SimBodies`, shows the real parts, `snapshot.restore()` checks them, and
returns to the previous mode. Saving goes through `SaveService` → `BlueprintSerializer`; loading replaces the
build through `UndoRedoService.replace_build()` so it can be undone.

## Settings and tutorial data flow
`SettingsService.load_settings()` at start → applies interface size, audio buses and bindings itself → emits
`changed(key)` → Main applies player options and rebuilds the shared `UiTheme`. Every screen uses that one Theme
object (Main hands it out), so high contrast switches everywhere at once.
`TutorialService` listens to `GameState`, `ConstructionService` and `UndoRedoService` signals; it never calls
into them. `TutorialPanel` asks `BuildHud.get_free_area()` where it may sit and `InputPrompts` how to name buttons.

## Rules
- A script talks to another subsystem through that subsystem's public methods and signals, not its child nodes.
- Gameplay reads **input actions** only (`Input.get_vector`, `is_action_*`), never raw keys or touches.
  Touch controls translate touches into the same actions, so keyboard, controller and touch stay equal.
- Data definitions are `Resource`s under `resources/`; runtime saves go to `user://` only.
- Naming follows `PROJECT_STRUCTURE.md` (snake_case files, `class_name` in PascalCase, past-tense signals).
- `addons/` holds reviewed plugins only (license and tradeoffs recorded first).

## Tests
Headless tests live in `tests/test_*.gd` and run with:
`godot --headless --path . -s res://tests/run_tests.gd` (exit code 0 = all passed).
Each test file extends `RefCounted`, gets `runner` set, and calls `runner.check(condition, message)`.
