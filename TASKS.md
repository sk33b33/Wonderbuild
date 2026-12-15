# WonderBuild Task Manager

Claude Code must work task-by-task in dependency order. Do not mark a task complete unless its acceptance criteria are verified. Update Status, Evidence, and `PROGRESS.md`.

Statuses: `TODO` | `IN_PROGRESS` | `BLOCKED` | `DONE`
Priority: `P0` critical, `P1` important, `P2` later.

## Milestones
- **M0 Foundation:** WB-001 to WB-004
- **M1 Build loop:** WB-005 to WB-011
- **M2 Test and persist:** WB-012 to WB-016
- **M3 Vertical slice polish:** WB-017 to WB-021
- **M4 Expansion (deferred):** WB-022 to WB-028
- **M5 Look and feel:** WB-029 to WB-040 (owner, 2026-12-07: "going forward let's get the game looking better"; 2026-12-08 and 2026-12-14: "Improve graphics and detail"). Blueprint sharing and co-op are on hold until the owner asks for them.

| ID | Pri | Status | Depends | Task | Acceptance criteria |
|---|---|---|---|---|---|
| WB-001 | P0 | DONE | — | Audit repo and establish Godot project baseline | Engine version, repo status, launch/build validation documented; no existing work overwritten |
| WB-002 | P0 | DONE | WB-001 | Set project folders, autoload/service boundaries, naming | Structure matches PROJECT_STRUCTURE; no unnecessary global singleton |
| WB-003 | P0 | DONE | WB-001 | Configure InputMap for KB/mouse/controller (+ touch for Android) | Actions exist; controller can navigate core controls; touch can move, look and jump |
| WB-004 | P0 | DONE | WB-002, WB-003 | Create main scene, test island, player and camera | Player moves/look; clean scene launch |
| WB-005 | P0 | DONE | WB-004 | Create PartDefinition Resource and starter catalog | 8 definitions load by stable ID; missing ID handled gracefully |
| WB-006 | P0 | DONE | WB-005 | Implement build mode state and placement preview | Ghost follows ray; valid/invalid state readable |
| WB-007 | P0 | DONE | WB-006 | Implement grid/surface snap and rotate | Snap toggles and rotation increment configurable |
| WB-008 | P0 | DONE | WB-006 | Implement place/select/move/delete/duplicate | Each tool works without scene reload or lost references |
| WB-009 | P0 | DONE | WB-008 | Implement connection graph and validation | Fixed structural links persist; invalid connector explained |
| WB-010 | P1 | DONE | WB-008 | Implement command-based undo/redo | Place/move/rotate/delete undo and redo correctly |
| WB-011 | P0 | DONE | WB-007, WB-008, WB-009 | Build palette and contextual UI | Mouse and controller can complete core build loop |
| WB-012 | P0 | DONE | WB-009 | Implement Build/Test/Pause state machine | Editing locked in Test; explicit state transitions |
| WB-013 | P0 | DONE | WB-012 | Implement snapshot/reset and physics activation | Test failure/reset restores exact pre-test build |
| WB-014 | P1 | DONE | WB-013 | Implement test cart and bridge objective | Cart reaches goal trigger and challenge reports result |
| WB-015 | P0 | DONE | WB-008, WB-009 | Implement versioned blueprint serializer | Save/load transforms and connections; invalid data handled |
| WB-016 | P1 | DONE | WB-015 | Implement local save slots and autosave | Save to user://; recover from missing/corrupt slot gracefully |
| WB-017 | P1 | DONE | WB-011 | Implement first-time tutorial and help hints | Tutorial can skip/replay; teaches place, snap, undo, test, reset |
| WB-018 | P1 | DONE | WB-011 | Accessibility and settings | UI scale, remapping, camera/audio options and reduced motion |
| WB-019 | P1 | DONE | WB-014, WB-016, WB-017 | Vertical-slice QA and bug bash | All critical paths repeatable; issues logged and prioritized |
| WB-020 | P1 | DONE | WB-019 | Performance profiling and budget | Profile representative scene; part/physics budget documented |
| WB-021 | P1 | DONE | WB-019, WB-020 | Package playable vertical slice | Clean launch instructions, known issues, build artifact process |
| WB-022 | P2 | DONE | WB-021 | Add NPC visitor reactions | Lightweight capped visitor behavior and feedback |
| WB-023 | P2 | DONE | WB-022 | Add themed zone progression | Optional unlocks; Creative remains unrestricted |
| WB-024 | P2 | DONE | WB-021 | Explore invite-only co-op design | Separate proposal, abuse controls, replication architecture; no implementation yet |
| WB-025 | P2 | DONE | WB-021 | Curated blueprint sharing design | Privacy, moderation, reporting and content controls specified |
| WB-026 | P1 | DONE | WB-021 | Sound effects and captions | Original sounds for build, undo, test, results and UI; volumes per bus; captions show every meaningful sound as text |
| WB-027 | P1 | DONE | WB-014 | More challenges and a challenge picker | 2+ new challenges with several solutions each; pick any challenge any time; progress kept |
| WB-028 | P2 | DONE | WB-019 | Fix open bug-bash items BUG-006 to BUG-008 | Each fixed with a regression test or closed with a reason |
| WB-029 | P1 | DONE | WB-021 | Look pass 1: lighting, sky, sea and island | Colours read true on the Mobile renderer (no grey veil); soft-edged island with beach and sea; same look on the Compatibility fallback; nothing new costs more than a few draw calls; reduced motion stills the sea |
| WB-030 | P1 | DONE | WB-029 | Look pass 2: toy parts, test cart and builder character | Parts have soft edges and toy materials and stay readable (shape and colour) in build and test; a builder character instead of a capsule; collision and snapping unchanged |
| WB-031 | P1 | DONE | WB-029 | Look pass 3: interface style | One warm, rounded style for HUD and menus; solid readable menus; high contrast and focus outline kept; fits phone screens at 100–150% |
| WB-032 | P1 | DONE | WB-029 | Look pass 4: world detail | Trees, bushes, rocks, flowers and grass round the island, islands and clouds on the horizon, a proper goal flag; never on building or challenge ground or in visitors' way; still under 500 draw calls at 200 parts; Reduced motion stills the sway |
| WB-033 | P1 | DONE | WB-030 | Look pass 5: building feedback | Placed parts pop with a dust puff (yellow when they snap), deleting leaves a puff, success throws confetti; physics bodies never scaled; nothing draws while idle; all skipped with Reduced motion |
| WB-034 | P1 | DONE | WB-032 | Draw-call headroom: batch settled parts | Placed parts of one kind drawn with one MultiMesh per mesh and material in build mode; looks identical; selected, moving and popping parts, tests and saves unchanged; draw calls at 200 parts well under 300 |
| WB-035 | P1 | DONE | WB-032 | Look pass 6: life and detail | Drifting clouds, circling seagulls, sea glints, grass patches and speckle, dust behind the test cart; all still with Reduced motion; no per-frame scripts; draw calls stay under 120 at 200 parts |
| WB-036 | P1 | DONE | WB-031 | Start-up logo slides and tap-to-start title | Studio, Godot and Claude logo slides fade in and out, then the WonderBuild title picture waits for a tap, click, key or button; play is locked until then and the tutorial starts after; Reduced motion shortens fades and stops the prompt pulse; tests and tools skip it with `show_intro = false` |
| WB-037 | P1 | DONE | WB-036 | App icon from the title art; intro polish | Godot project icon and Android launcher icons (legacy and adaptive) made from the title picture; studio logo slide very small and centred; Claude slide pure white with no gradient |
| WB-038 | P1 | DONE | WB-034 | Batch anchored parts during tests | Parts of anchored (never moving) groups keep drawing through `PartBatcher` while a test runs and their bodies get collision only; moving parts still draw as copies; everything returns after the test |
| WB-039 | P1 | DONE | WB-029 | Time of day: golden hour and dusk | Settings -> World cycles Day / Golden hour / Dusk; sun, sky, fog, ambient and sea colours change together; saved, reset with "Reset all settings"; scene resources are never edited; dusk stays bright enough to build |
| WB-040 | P1 | DONE | WB-030 | Part and cart detail | Bolt heads, panel lines, hazard stripes on blocks and tyre lugs and spokes, all in the toy shader (no extra geometry or draw calls) |

## Task completion format
For each task append:
- date
- task ID
- files changed
- acceptance evidence
- commands run and results
- blockers / follow-up

## Completion log

### 2026-12-05 — WB-001 Audit repo and establish Godot project baseline
- **Files changed:** `project.godot` (new, from `project.godot.template`, which is kept), `.gitignore` (new: `.godot/`, `/android/`), `.gitattributes` (new: LF line endings), `TASKS.md`, `PROGRESS.md`.
- **Repo audit:** git branch `ccr-75c2eed3-78k536`, clean before this task. Contents were the kit only: docs, `SYSTEM_SPECS/`, `prompts/`, `.claude/` agents and skills, and `project.godot.template`. No Godot project, scenes, scripts or assets existed, so nothing was overwritten.
- **Engine baseline:** Godot **4.7.2-stable** (official build `4.7.2.stable.official.ed1daf0bf`, latest stable tag at the time). No Godot was installed in the dev container; the official Linux x86_64 build was downloaded and its SHA-512 matched the release's `SHA512-SUMS.txt`. GDScript 2.0, Forward+ renderer (from the template).
- **Acceptance evidence / commands run:**
  - `godot --version`: `4.7.2.stable.official.ed1daf0bf`
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings in output (project scan and import succeed).
  - `godot --headless --path . --quit-after 5`: exit 1, `Can't run project: no main scene defined in the project.` This is expected until WB-004 adds the main scene; from then on this is the launch check.
- **Validation commands for later tasks:**
  - Project parse/import: `godot --headless --path . --editor --quit` (must exit 0 with no `ERROR`/`SCRIPT ERROR` lines).
  - Launch smoke test (from WB-004): `godot --headless --path . --quit-after 120`.
  - Tests: none configured yet; choose a framework (e.g. plain GDScript test scenes run headless, or a reviewed addon such as GUT/gdUnit4, which needs license review per CLAUDE.md) during WB-002/WB-005.
- **Update (same day):** the project was re-pinned to **Godot 4.5.1-stable** (the version the owner uses) with Android as a target; see the WB-002 to WB-004 entry. The 4.7.2 results above are superseded.
- **Blockers / follow-up:**
  - Windows is the target platform but validation here runs on Linux headless; rendering, input-device and Windows export checks need a Windows machine with Godot 4.7.2.
  - Use Godot 4.7.x locally so the project file and imports stay consistent. Opening the project in the editor will add `config/features=PackedStringArray("4.7", ...)` to `project.godot`; commit that change.

### 2026-12-05 — M0 Foundation: WB-002, WB-003, WB-004 (Godot 4.5.1, Android)
- **Platform change requested by owner:** Godot **4.5.1-stable** (official build `4.5.1.stable.official.f62fdbde1`, SHA-512 verified) and Android as a target alongside Windows. `project.godot` now has `config/features=("4.5", "Mobile")`, the Mobile renderer, ETC2/ASTC texture import (needed for Android export), sensor-landscape orientation and `canvas_items`/`expand` stretch. `CLAUDE.md`, `README.md`, `GODOT_ARCHITECTURE.md` and `SYSTEM_SPECS/UX_ACCESSIBILITY.md` updated to match.
- **WB-002 files:** folder tree from `PROJECT_STRUCTURE.md` (`.gitkeep` in empty folders), `docs/SERVICE_BOUNDARIES.md`, `scripts/core/main.gd`. No autoloads: `Main` is the composition root and wires scenes with signals.
- **WB-003 files:** `project.godot` InputMap (23 actions incl. build/simulate actions for later tasks; `ui_accept`/`ui_cancel` gain controller A/B, which Godot 4.5.1 does not bind by default), `docs/CONTROLS.md`, `scripts/ui/touch_controls.gd`, `scenes/ui/touch_controls.tscn` (left-half floating joystick, right-half drag to look, labelled Jump button; shown only on touchscreens; releases inputs when the app is backgrounded).
- **WB-004 files:** `scenes/main/main.tscn`, `scenes/world/world_test_island.tscn` (ground, two raised banks with a 6 m gap for the bridge challenge, a ramp, water, sky, sun, `PlayerSpawn`), `scenes/player/player.tscn` + `scripts/player/player.gd` (camera-relative walking, jump, spring-arm third-person camera, mouse/stick/touch look, respawn if fallen off).
- **Tests added:** `tests/run_tests.gd` (headless runner, no addon), `tests/test_input_map.gd`, `tests/test_main_scene.gd`, `tests/test_touch_controls.gd`.
- **Commands run and results (Godot 4.5.1, Linux headless):**
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/run_tests.gd`: exit 0, 12 tests, 151 checks, 0 failed. Covers: every core action bound for keyboard/mouse and controller on all devices; menus navigable by controller; main scene loads with camera current and player at spawn; player lands, walks forward, climbs the ramp onto the bank; stick and touch look turn the camera; falling respawns; joystick gives analog move strength; jump button; inputs released on app focus loss.
  - `godot --headless --path . --quit-after 120`: exit 0, no errors or warnings (clean launch).
  - Screenshot under Xvfb with the OpenGL Compatibility fallback (no Vulkan here): layout, player, ramp, banks/gap and touch controls render; colours looked washed out in that software renderer, so lighting was toned down (ACES tonemap, less sky ambient). The Mobile renderer look is not verified.
- **Not verified (needs owner's devices):** running on an Android phone (needs Android export templates, SDK and a debug keystore; export preset deferred to WB-021 packaging or earlier on request), real multi-touch feel, physical controller, Windows window/mouse capture, and the Mobile-renderer look.
- **Follow-up:** opening the project in the 4.5.1 editor will add `uid=` lines to the `.tscn` files; commit those. Build-mode touch buttons arrive with WB-011.

### 2026-12-05 — M1 Build loop: WB-005 to WB-011 (Godot 4.5.1)
- **WB-005 parts:** `PartDefinition` and `PartConnector` Resources, `PartCatalog` (lookup by stable `part_id`, `validate()`, placeholder for unknown ids that keeps the original id), 8 definitions in `resources/parts/` plus `starter_catalog.tres`, 8 part scenes plus `part_missing.tscn` in `scenes/parts/` (frozen `RigidBody3D` on the `parts` layer).
- **WB-006 build mode:** `GameState` node (Explore ↔ Build, transition table ready for WB-012), `BuildController`, `PlacementGhost` (see-through preview, blue when valid, orange when not, with the reason as text in the HUD).
- **WB-007 snapping:** `SnapSolver`: surface snap (rests the part on what you aim at), grid snap (on/off, 0.5 m cell, configurable), connector snap onto placed parts. Rotation step 15° default, cycles 15/45/90, settable.
- **WB-008 tools:** place, select (highlight), move (pick up, drop, cancel), rotate in place, copy (place more of the selected part with its rotation), delete. Same nodes throughout; no scene reloads.
- **WB-009 connections:** `ConnectionGraph` with typed links by instance id; `ConstructionService` links touching, facing connectors of compatible types and refreshes links on place, move, remove and undo. `ConnectorRules` explains mismatches ("Wheels attach to the wheel mounts on a cart chassis.").
- **WB-010 undo/redo:** `UndoRedoService` on Godot's `UndoRedo` (100 steps): place, move, rotate, delete; links come back with the parts.
- **WB-011 UI:** `BuildHud` (code-built from the catalog): status line, Tool/Undo/Redo/Grid/Turn/Done, part palette with a text marker on the current part, Place/Turn/Move/Copy/Delete. Buttons are 52 px tall for touch, never take focus. Crosshair for controller/touch aim. Touch taps aim (and select in Select); touch controls now listen after the GUI so buttons get touches first. New actions: `build_tool_toggle` (Tab/LT), `build_move` (M), `build_duplicate` (C/R3).
- **Validation reasons:** no surface, missing definition, outside the build area, overlap (names what's in the way), incompatible connector, part budget (200 parts).
- **Tests added:** `test_part_catalog.gd`, `test_construction.gd` (+ `build_fixture.gd`), `test_undo_redo.gd`, `test_build_mode.gd` (end-to-end in the main scene via actions, HUD buttons, real key/pad events and touch taps). Manual device steps: `docs/MANUAL_QA.md`.
- **Commands run and results (Godot 4.5.1, Linux headless):**
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/run_tests.gd`: exit 0, 32 tests, 354 checks, 0 failed. The only warnings come from tests that feed deliberately bad data.
  - `godot --headless --path . --quit-after 120`: exit 0, no errors or warnings.
  - Screenshot (Xvfb, OpenGL Compatibility fallback): HUD layout, palette, crosshair, preview and all 8 parts render. Found and fixed: the crosshair at screen centre put the preview behind the player, so it now sits at 40% height.
- **Acceptance:** every M1 criterion is covered by an automated test (8 ids load, missing id handled; ghost follows the ray with valid/invalid text; snap toggle and configurable rotation; each tool keeps node references; links persist and mismatches are explained; undo/redo of place/move/rotate/delete; the full loop driven by controller actions and by HUD buttons). Not verified on real devices yet: see `docs/MANUAL_QA.md`.
- **Limitations / follow-up:** rotation is around the vertical axis only (tilting parts is not in MVP). The palette's lower buttons sit where the floating joystick can start on short phone screens; buttons win, so the joystick must start beside them (revisit with device testing). Links are recomputed from geometry; save/load (WB-015) will store them from `graph.to_array()`. Part budget 200 is a placeholder until WB-020 profiling.

### 2026-12-05 — M2 Test and persist: WB-012 to WB-016 (Godot 4.5.1)
- **WB-012 state machine:** `GameState` modes Explore, Build, Simulate, Paused and UI focus, with an explicit transition table (`can_enter`, `request_mode`, `is_testing`). Build tools lock while testing; the player's controls turn off while a menu has focus.
- **WB-013 snapshot, reset and physics:** `SimulationSnapshot` records every part (id, part id, transform) before a test. `SimulationController` builds temporary physics for the test: each group of structurally linked parts becomes one `RigidBody3D` copied from the real parts, wheels become their own bodies on hinge joints, and groups touching the ground stay anchored. The real parts are hidden and never moved, so stopping frees the copies, shows the parts again and checks them against the snapshot (repairs and warns if anything differs). Pause takes the test bodies out of the physics step; slow motion runs at 0.4×.
- **WB-014 test cart and bridge challenge:** `TestCart` (`VehicleBody3D`, 4 wheels, drives itself at up to 3 m/s) on its own `test_cart` layer (4). `ChallengeDefinition` Resource plus `resources/challenges/challenge_bridge_cart.tres` ("Bridge the gap"). `ChallengeEvaluator` places a goal flag and reports made it across / fell / got stuck (4 s) / didn't reach the flag (45 s), with friendly wording and one hint at a time. Never punishes: stopping the test always gives back the build.
- **WB-015 blueprint serializer:** `BlueprintSerializer`, JSON schema version 1 (parts with instance id, part id and transform as 12 numbers; connections; name, id, save time). Loading checks everything: not JSON, missing or newer version, missing parts list, size (1 MB), part count (2000), coordinates (±1000), scaled or mirrored parts. Bad parts are skipped with a warning, unknown part ids load as "?" placeholders, connections to missing parts are dropped. `migrate()` is the hook for future versions.
- **WB-016 save slots and autosave:** `SaveService`: 3 slots plus autosave in `user://saves`. Writes go to `.tmp`, are read back and checked, and only then replace the slot (the old file becomes `.bak`). A damaged slot loads its backup with a message. Loading replaces the build as one undoable step. Autosave every 30 s when something changed (not during a test), when leaving build mode, and when the app goes to the background or closes (Android). The last autosave is restored on start. `SaveMenu` (Saves button, or P / Start outside a test) works by touch, mouse and controller focus.
- **HUD:** bottom bar with Build, Test, Saves; during a test Pause/Resume, Slow motion, Stop test; the top line shows the objective, then the result and tip.
- **New input:** `sim_slow_motion` (L / controller X). `simulate_toggle` (T / Back) starts and stops a test; `pause_menu` (P / Start) pauses a test or opens Saves.
- **Tests added:** `test_game_state.gd`, `test_simulation.gd` (exact reset, building locked, bridge success and fall with hint, repeated runs don't leak bodies, pause and slow motion, wheel hinges, key/pad input), `test_persistence.gd` (round trip, bad data, slots, safe writes and `.bak` fallback, undoable load, autosave and restore on start, save menu with controller focus). `tests/test_helpers.gd` spawns Main with a test save folder.
- **Commands run and results (Godot 4.5.1, Linux headless):**
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/run_tests.gd`: exit 0, 44 tests, 453 checks, 0 failed. The only warnings come from tests that feed deliberately bad data.
  - `godot --headless --path . --quit-after 120`: exit 0, no errors or warnings.
  - Screenshots (Xvfb, OpenGL Compatibility fallback): test HUD, cart crossing a 4-panel bridge to the flag ("The cart made it across!"), save menu. The only error in that run is the container having no audio device.
- **Acceptance:** editing is locked during a test and transitions follow the table; reset restores the exact build after success and after a fall; the cart reaches the goal and the challenge reports the result; save/load keeps transforms and connections and handles bad data; slots save to `user://` and recover from missing or damaged files. All covered by automated tests. Not verified on real devices yet: see `docs/MANUAL_QA.md`.
- **Limitations / follow-up:** anchored groups don't bend or break (no stress model in MVP; game physics, not engineering). The test cart drives itself; driving it yourself is later. A test run itself is not saved; the build is, and the app-pause autosave is safe during a test because the real parts never move. Physics tuning (cart, friction, hinge) is checked on Linux only; check feel on a phone. No save naming or delete yet in the menu.

### 2026-12-05 — M3 part 1: WB-017 tutorial and help, WB-018 accessibility and settings (Godot 4.5.1)
- **WB-017 tutorial:** `TutorialStep` / `TutorialDefinition` Resources and `resources/tutorial/tutorial_first_build.tres` (7 steps: start building, place, snap so parts connect, undo, test, stop the test to reset, closing message). `TutorialService` moves on when the player actually does each thing, watched through existing signals (`GameState`, `ConstructionService`, new `UndoRedoService.undone`). It starts by itself on a first launch only; finishing or skipping is remembered in the settings. `TutorialPanel` shows the step in the free part of the screen, worded for the input method in use (`InputPrompts`: touch / keyboard and mouse / controller, using the current bindings, so remapped keys show correctly). Hide tips (pause), Show tips, Skip and Close by touch and mouse; Replay, Hide/Show and Skip in the game menu for controllers.
- **Help:** `GameMenu` (Menu button, or P / Start outside a test): Resume, Saves, Settings, Controls and help, Replay tutorial, Hide/Show tips, Skip. `HelpMenu` lists every action with its current keys or buttons plus four short tips. Menus share a `ModalMenu` base (UI focus mode, controller focus, Esc / B / Start goes back one menu).
- **WB-018 settings:** `SettingsService` (child node of Main, no autoload; `user://settings.cfg`, ConfigFile with a version). Interface size 80–150% (`content_scale_factor`), high contrast (shared `UiTheme`: opaque panels, white borders and text, outlined labels), thick yellow focus outline always on, reduced motion (character turns instantly; any later effect must check it), look speed, invert up/down, mouse look hold or click-to-toggle, camera distance, volumes for Main/Music/Effects/Interface (buses created at start). Values are type-checked and clamped on load; a damaged or newer file falls back to the defaults with a warning. Sliders save when the menu closes or the app is paused/closed; everything else saves at once.
- **Remapping:** `InputRemap`: 27 gameplay actions, one keyboard/mouse and one controller binding each (other bindings of the action are kept). Conflicts are refused with the name of the action already using it. Menu actions (ui_*) can't be changed, so menus always work. Bindings are saved as plain numbers, never objects; damaged entries are skipped and never leave an action unbound. Reset all settings restores everything except tutorial progress.
- **HUD layout:** the build HUD now lays itself out from the screen size: the status line moves to its own row when narrow, the palette and action columns scroll when short, and other overlays use `BuildHud.get_free_area()`. Found through screenshots at 130% and 150%, where the palette ran off screen and the tutorial covered buttons. Covered by `test_large_interface_still_fits`.
- **Tests added:** `test_tutorial.gd` (definition covers place/snap/undo/test/reset; prompts per device; full walkthrough; hide, skip, replay; finished tutorial doesn't restart), `test_settings.gd` (checking and saving values, damaged/newer files, rebinding and conflicts, settings reach the player and theme, settings menu with controller focus and real key/pad events, settings and bindings survive a restart, help shows new bindings, layout at 100/130/150%). `test_persistence.gd` updated: Start now opens the game menu, Saves goes to the save menu, B goes back. Test helper uses a separate settings file and keeps the tutorial off unless asked.
- **Commands run and results (Godot 4.5.1, Linux headless):**
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/run_tests.gd`: exit 0, 54 tests, 562 checks, 0 failed. The only warnings come from tests that feed deliberately bad data.
  - `godot --headless --path . --quit-after 120`: exit 0, no errors or warnings.
  - Screenshots (Xvfb, OpenGL Compatibility fallback): tutorial for keyboard, controller and touch; game menu; settings in high contrast; controls and help; build HUD at 100%, 130% and 150%.
- **Acceptance:** tutorial can be skipped, hidden and replayed, and teaches place, snap, undo, test and reset; UI scale, remapping, camera and audio options and reduced motion all work and persist. Covered by automated tests. Not verified on devices: see `docs/MANUAL_QA.md`.
- **Limitations / follow-up:** there are no sounds yet, so volume sliders have nothing to play and captions/subtitles (spec) come with the first sounds. Reduced motion has little to reduce today (no camera shake or effects yet). The Esc key is kept for cancelling a rebind, so it can only come back to Cancel / back through Reset. On a 16:9 screen at 150% the build columns scroll and the tutorial box sits over part of the view (Hide tips moves it out of the way). Touch controls have no layout options yet beyond interface size. Rebinding is keyboard/mouse and controller only (touch has fixed on-screen buttons).

### 2026-12-06 — M3 part 2: WB-019 QA and bug bash, WB-020 profiling and budget (Godot 4.5.1)
- **WB-019 method:** every `docs/QA_CHECKLIST.md` item now names the automated test that covers it; `tests/test_bug_bash.gd` (12 off-the-happy-path cases); `tests/test_soak.gd` seeded random play session (400 steps in the suite) and `tests/soak.gd` for longer runs, checking after every step that the game is consistent (no test bodies or hidden parts outside a test, at most one menu and matching mode, player controls match the mode, selection valid, normal time scale, part budget kept).
- **Bugs found and fixed (details in `docs/BUG_LOG.md`):** BUG-001 (P0) the Build key during a test switched to build mode without stopping the test, leaving test copies running and the real parts hidden: the build key is now ignored during a test and `SimulationController` resets the build if test mode is ever left another way. BUG-002 (P1) the Build key and other buttons still acted behind an open menu: fixed in `BuildController` and `ModalMenu`. BUG-003 (P2) slow motion could be set outside a test from code. BUG-004/005 from M3 part 1 (layout at large interface sizes, key names) recorded. Three P2 items left open with reasons (BUG-006 to BUG-008).
- **Soak result:** 8 seeds × 2000 random steps (16,000 actions) with `tests/soak.gd`: 0 failures, no errors or warnings.
- **WB-020:** `tests/profile.gd` measures physics frame time (median / 95th percentile) in build mode and in tests, plus start test, reset, save and load, for 0–200 connected parts, 50–200 loose falling parts and the bridge; with a display it also records draw calls. Results and budget in `docs/PERFORMANCE.md`. Physics medians 0.5–3.7 ms everywhere (budget 16.7 ms); starting a test with 200 parts 37–49 ms; loading 200 parts 89–120 ms.
- **Optimization made from the profile:** the sun's default 4-split shadows drew each part about 4.4 times; 2 splits with a 45 m distance halves draw calls (200 parts: 891 → 422) with no visible change in screenshots.
- **Tests added:** `test_bug_bash.gd` (12 tests), `test_soak.gd`; long-run `tests/soak.gd` and `tests/profile.gd` (not part of the suite, documented commands).
- **Commands run and results (Godot 4.5.1, Linux headless):**
  - `godot --headless --path . --editor --quit`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/run_tests.gd`: exit 0, 67 tests, 602 checks, 0 failed. The only warnings come from tests that feed deliberately bad data or leave a test the wrong way on purpose.
  - `godot --headless --path . --quit-after 120`: exit 0, no errors or warnings.
  - `godot --headless --path . -s res://tests/soak.gd -- 8 2000`: exit 0, 0 failed seeds.
  - `godot --headless --path . -s res://tests/profile.gd` (twice) and the same under Xvfb with the Compatibility renderer for draw calls.
- **Acceptance:** critical paths are repeatable by automated tests and a long random session; issues are logged and prioritized (WB-019). A representative scene is profiled and the part and physics budget is documented (WB-020), for CPU and draw-call counts.
- **Limitations / follow-up:** no GPU time, thermals or battery numbers: those need a phone (steps in `docs/PERFORMANCE.md`). Phone CPU speed is estimated at 2–3× slower than the test machine, not measured. The worst case (200 loose falling parts) may be near the budget on a phone; mitigations are listed in order. Open P2 bugs in `docs/BUG_LOG.md`.

### 2026-12-06 — M3 part 3: WB-021 package the playable vertical slice (Godot 4.5.1)
- **Export presets** (`export_presets.cfg`, no secrets in it): Android (APK, arm64-v8a, no Gradle build, immersive, package `com.wonderbuild.slice` 0.1.0 / code 1), Windows Desktop (x86_64, data embedded, no rcedit needed), Linux (x86_64, used for the smoke test). `tests/*` left out of exports.
- **Build process:** `tools/export.sh [debug|release]` checks the Godot version, runs the editor check and the tests, exports all three presets into `build/` (git-ignored) and smoke-tests the Linux build. Android signing only through Godot's keystore environment variables; release refuses to run without a release keystore.
- **Project:** `application/config/version` 0.1.0 and an app icon (`icon.svg`, drawn for the project).
- **Docs:** `docs/BUILDING.md` (setup, templates, Android SDK, keystores, export, install, where files are kept, what was verified), `CHANGELOG.md`, `docs/KNOWN_ISSUES.md`, `docs/THIRD_PARTY.md` (Godot MIT; no other assets or plugins), README section. The Godot MIT notice is shown in-game in Controls and help (tested).
- **Commands run and results (Godot 4.5.1, Linux):**
  - Official 4.5.1 export templates downloaded; SHA-512 matches the release's `SHA512-SUMS.txt`.
  - Android SDK command-line tools with platform-tools, build-tools 35.0.1 and platform 35 installed in a scratch folder; debug keystore made with `keytool` (scratch, not in the repo).
  - `GODOT=... ./tools/export.sh debug`: exit 0. Tests 67 / 603 checks / 0 failed; Windows `WonderBuild.exe` (PE32+ x86-64, 94.8 MB), Android `WonderBuild.apk` (27.8 MB), Linux build; Linux smoke test exit 0 with no errors.
  - `apksigner verify build/android/WonderBuild.apk`: exit 0. `aapt2 dump badging`: package `com.wonderbuild.slice`, version 0.1.0 (1), target SDK 35, arm64-v8a, label WonderBuild.
  - Editor check, tests and launch check as above: all exit 0, no errors or warnings.
- **Acceptance:** clean launch instructions (`docs/BUILDING.md`), known issues (`docs/KNOWN_ISSUES.md`) and a build artifact process (`tools/export.sh`) exist and were run end to end.
- **Limitations / follow-up:** the Windows .exe and the APK were built but not run: there is no Windows machine or phone here. The APK is debug-signed and arm64 only; the .exe isn't code-signed. Before a public release: device checks, a release keystore, your own package name, and a store listing with privacy details (no data leaves the device today).

## Current focus
M3 is done: the vertical slice is packaged. Next is the owner's device pass (`docs/MANUAL_QA.md`, `docs/PERFORMANCE.md` → Device checks) and fixing what it finds. M4 tasks (WB-022+) wait until the slice passes on real devices, per CLAUDE.md.

### WB-026 completion log (2026-12-06)
- **Scope:** the sound pass recommended after M3: original sounds, an audio service, captions. Asked for by the owner after their device check ("it seems fine").
- **Sounds:** 14 short sounds made by `tools/make_sounds.py` (sine and noise synthesis, fixed seed, no third-party material): button click, place, snap, remove, can't place, undo, redo, test start, reset, success chime, gentle try-again tones (no buzzer), unlock, visitor cheer, and a 1 s cart purr that loops. Imported as WAV; `cart_loop.wav.import` sets forward looping.
- **Data:** `SoundCue` (id, sound, bus, volume, pitch variation, caption) and `SoundSet` resources; `resources/audio/sound_set.tres` lists all cues.
- **AudioService** (`scripts/audio/audio_service.gd`, child of Main): listens to `BuildController.acted` (new signal: placed, snapped, moved, deleted, blocked), undo/redo, test start/stop/pause and the challenge result, and clicks for every button under the UI layer. Pool of 6 players so sounds never cut each other off. The cart purr follows the speed of the cart (or a player-built vehicle) and pauses with the test. Uses the existing Effects / Interface buses, so the volume sliders now do something.
- **Captions:** Settings → Sound → "Captions: show sounds as text" (off by default). `CaptionsPanel` shows up to 3 lines like "[parts joined: snap]" at the bottom of the free screen area for 2.5 s. Clicks are not captioned.
- **Tests:** `tests/test_audio.gd` (5 tests): every cue loads, has a caption and a real bus, the purr loops; build, undo/redo, test and result events play the right cue; purr plays, pauses and stops with the test; captions off by default, shown when on, capped and fading.
- **Commands:** editor check exit 0, no errors; tests exit 0 (72 tests, 681 checks, 0 failed); launch check exit 0, no errors. The test runner now waits 0.25 s before quitting so the audio server can let go of the last sounds (otherwise Godot reported one sound still in use at exit).
- **Limitations:** no music yet (the Music bus and slider exist). Sounds were checked by their waveforms and in tests, not by ear on a phone speaker: the owner should listen and say if anything is too loud or too quiet. The container has no audio device, so playback itself was not heard here.

### WB-027 completion log (2026-12-06)
- **Scope:** 3 new challenges and a way to pick any of them (owner's request, item 2). Rewards stay empty: progress only marks challenges done (and feeds optional themed decorations in WB-023).
- **Data:** `ChallengeDefinition` gains `success_message`, `props_scene` (extra ground for the challenge) and `validate()`; new objective `delivery_reaches_goal`. `ChallengeCatalog` resource (`resources/challenges/challenge_catalog.tres`) lists the challenges in order. Main now takes the catalog instead of one challenge.
- **Challenges:**
  - *The long crossing* (`long_crossing`): a 10 m river with a stepping pillar in the middle (`scenes/challenges/props_long_crossing.tscn`).
  - *Up to the lookout* (`lookout`): the flag is on a 2 m high platform; build a way up (ramps on blocks, for example).
  - *Delivery run* (`delivery`): build your own cart (chassis with wheels); the test cart pushes it down a lane to the flag. Only the player's vehicle counts, and one built inside the goal is refused with a friendly message.
- **ChallengeEvaluator:** `set_challenge()` swaps the flag and props (one `ChallengeProps` node under the world); it watches the test cart or the player's vehicles; success when any watched body reaches the goal; fell / stuck / too long when all of them did. Messages say "delivery" or "cart" as fits.
- **SimulationController:** keeps the player-built vehicle bodies of a test (`get_vehicle_bodies()`) and `get_focus_body()` (test cart, else the first vehicle) for the camera and the cart sound.
- **ProgressService** (`user://progress.cfg`, versioned ConfigFile): finished challenges and the challenge picked last; a damaged or newer file starts fresh with a warning. Main marks a challenge done on success.
- **ChallengeMenu** (Menu → Challenges): every challenge with its description, "✓ Done" and "(playing now)" in words, and a Play button. Picking stops a running test, keeps the build, swaps the ground and puts the player back at the spawn point (so new ground never appears on top of them). Help gained a tip about it.
- **Tests:** `tests/test_challenges.gd` (8 tests): catalog valid; each new challenge ends with a try-again result without a build; a reference build solves each one (seven panels over the river; a ramp, four blocks and a ramp up to the lookout; a chassis with four wheels pushed to the flag); a delivery starting in the goal doesn't count; switching keeps the build, swaps the ground, moves the flag, respawns the player; menu picking works by buttons and records progress; progress and the current challenge survive a restart; damaged progress starts fresh.
- **Commands:** editor check exit 0, no errors; tests exit 0 (80 tests, 728 checks, 0 failed; warnings only from tests that use bad data on purpose).
- **Limitations:** parts built for one challenge stay when another is picked and can overlap the new ground (nothing breaks; the player can move or delete them). A ramp-jump challenge was left out: jumps depend on exact speeds and would be fiddly with the slow test cart. Player-built carts have no motors yet (GAME_DESIGN: motors come after core stability), which is why the build-your-own-cart challenge is a push.

### WB-028 completion log (2026-12-06)
- **BUG-006** (part placed inside the player): `ConstructionService._find_overlap` also checks the player's layer (3, bit value 4) and says "That's where you are standing. Step aside first." Only new placements and moves are checked; loading, undo and redo never are, so saved builds always come back.
- **BUG-007** (cart drives through the player during a test): decided on a follow-the-cart camera, on by default. `Player.watch(target)` makes the camera pivot follow the target smoothly (still turnable by mouse, stick and touch), stops walking and jumping, and hides the character. Main starts it on `test_started` with `SimulationController.get_focus_body()` and ends it on `test_stopped`. Settings → Camera → "Camera follows the cart during tests" (`follow_cart`) gives the old free camera back.
- **BUG-008** (tutorial covers the view at 150%): `TutorialPanel` goes compact when the box would take more than 30% of the free height (see the bug log for numbers).
- **Tests:** three regression tests in `tests/test_bug_bash.gd`; the soak test now also picks challenges, opens the challenge menu, and checks that the camera isn't watching outside a test and that the challenge ground is there exactly once.
- **Screenshots** (Xvfb, Compatibility renderer, 1280×720): compact tutorial at 150% with touch prompts, follow camera on the long crossing with captions on, lookout climb, delivery push, challenge menu.

### WB-022 completion log (2026-12-06)
- **Scope:** lightweight, capped visitors that give friendly feedback on builds and tests. Started at the owner's request after their device check ("Do 1 to 3 then start with WB-022 till WB-025").
- **Visitor** (`scenes/visitors/visitor.tscn`, `scripts/visitors/visitor.gd`): a small toy figure (capsule body in one of five colours, round head, speech bubble). No physics body, so it never blocks building or a test. Explicit states: ARRIVING (walk to a spot 2.5–3.5 m from the thing it came to see) → WATCHING (face it for 7 s) → LEAVING (walk to the island edge, then removed); REACTING (cheer, 2 s) can interrupt and then carries on. Walks over the ground and parts with one downward ray per physics frame.
- **VisitorService** (`scripts/visitors/visitor_service.gd`): at most 3 visitors; one Timer brings one every 20 s if there is something built; nobody comes to an empty island. The first line depends on the build (a cart, a big build of 30+ parts, joined parts, or something general). After a test everyone reacts: cheers for a success (and one more visitor comes), encouragement otherwise. Never criticism.
- **Lines:** `resources/visitors/visitor_lines.tres` (`VisitorLines` resource), short and kind; a test checks length and a list of unkind words.
- **Settings:** World → "Visitors come to see your builds" (on by default): off sends everyone home and stops arrivals. Reduced motion stops the cheering hop.
- **Sound:** the existing `visitor_cheer` cue plays (and is captioned) when visitors cheer.
- **Tests:** `tests/test_visitors.gd` (6 tests): lines kind and present; nobody visits an empty island; the cap of 3 holds; visitors have no physics bodies and say something on arrival; a visitor goes ARRIVING → WATCHING → LEAVING and is removed; cheering after a successful bridge test plays the cheer and brings another visitor; turning visitors off removes them and stops the timer; reduced motion means no hop.
- **Commands:** editor check exit 0, no errors; tests exit 0 (89 tests, 1015 checks, 0 failed); launch check exit 0, no errors. Soak 4 × 1500 steps with challenges in the mix: 0 failures. Screenshot of three visitors at the bridge (Xvfb, Compatibility renderer).
- **Cost:** 3 visitors add 9 meshes, 3 labels and 3 rays per physics frame at most; nothing runs when nobody is visiting except one Timer.
- **Limitations:** visitors walk in straight lines and step through parts that stand in their way (they don't path-find); speech bubbles are text only (no voices).

### WB-023 completion log (2026-12-06)
- **Scope:** themed zones as optional, cosmetic unlocks; Creative stays unrestricted.
- **Data:** `ZoneDefinition` (id, title, description, `unlock_challenge_id`, decorations scene; `validate()` refuses decorations with collision) and `ZoneCatalog` (`resources/zones/zone_catalog.tres`, checked against the challenge catalog at start).
- **Zones** (the five GAME_DESIGN themes, decorations along the island edges, made by `tools/make_scenery.py`, meshes only, no shadows): Meadowworks (trees and flowers, from the start), Waterway (dock, boat, reeds, lily pads: finish *Bridge the gap*), Festival Park (bunting, flags, balloons: *The long crossing*), SkyFoundry (beacon tower, clouds, blimp: *Up to the lookout*), Geargarden (big gears: *Delivery run*).
- **ZoneService:** shows each added zone unless hidden; the first time a challenge is finished it adds its zone with a notice that is always shown ("New island theme: Waterway! (Menu → Island themes)"), the unlock sound and cheering visitors. `ProgressService` now also keeps which themes the player hid.
- **ZonesMenu** (Menu → Island themes): each theme with its description; added ones have a Showing / Hidden button; locked ones say which challenge adds them and that it is optional.
- **Creative unrestricted (tested):** with no progress at all every part is in the palette and can be placed, and every challenge can be picked; decorations have no collision and a part fits right where one stands.
- **Tests:** `tests/test_zones.gd` (5 tests): catalog valid and covering the five design themes; new players have all of Creative; decorations never block building; finishing the bridge adds Waterway with notice, sound and cheers, and a repeat success adds nothing; the themes menu hides and shows, says how locked themes are added, remembers across restarts, and can't force on a locked theme.
- **Commands:** editor check exit 0, no errors; tests exit 0 (94 tests, 1065 checks, 0 failed, no script errors); launch check exit 0, no errors; soak 3 × 1000 steps, 0 failures.
- **Limitations:** decorations are simple primitive shapes; themes don't change the ground colours or music yet; there is no "reset progress" button in the menus (progress lives in `user://progress.cfg`).

### WB-024 completion log (2026-12-06)
- **Deliverable:** `docs/design/COOP_PROPOSAL.md`, a separate proposal with no implementation (as the acceptance criteria ask).
- **Covers:** scope and non-goals (no public lobbies, no strangers, no free chat); abuse controls (single-use expiring invite codes, fixed quick messages and pings only, host build permissions, per-author undo and checkpoints, remove and block, rate limits, co-op off by default behind a parental gate, no accounts); replication architecture for Godot 4.5 (ENet, host-authoritative edit intents validated with the existing `validate_placement`, ordered broadcast, late join from blueprint JSON, host-only physics with 20 Hz transform sync and a bandwidth estimate); the code changes it would need; phases with gates (LAN first, relay only after legal review); a test plan; questions for the owner.
- **No code changed.**

### WB-025 completion log (2026-12-06)
- **Deliverable:** `docs/design/BLUEPRINT_SHARING.md`, a design with no implementation.
- **Covers:** curated-only principles (no open publishing, no comments or public counts); the shared format (save schema v1 in a wrapper, names from word lists, thumbnails drawn on the device, nothing typed); phases A (share files/codes with people you know, no server), B (team-picked read-only Showcase), C (submissions with human review); privacy (data collected per phase, children's rules to review with a lawyer, withdrawal and deletion); moderation (automatic checks, human review of every submission with guidelines); reporting (two-tap report, hide for the reporter, auto-hide after 3 reports pending review); player and parent content settings with defaults; security (data-only import, signed Showcase list, limits); first build step and questions for the owner.
- **No code changed.**

### BUG-009 fix (2026-12-06, owner report from Android)
- **Report:** "When placing parts the part would glitch and not be centered in the crosshair when moving the crosshair on android."
- **Checked first:** the screen-to-world mapping is right: a probe at 1152×648 and 2400×1080 with 100% and 150% interface size showed the ray lands exactly under the crosshair.
- **Fixed:** preview updated every drawn frame instead of every physics tick (`BuildController._process`); connector snap held until the aim is 1 m away (`SnapSolver.CONNECTOR_KEEP_RADIUS`); crosshair kept centred, or at its tapped place, when the screen or interface size changes.
- **Tests:** two `test_bug_009_*` tests in `tests/test_bug_bash.gd`. Editor check exit 0; tests 96 / 1076 checks / 0 failed; launch check exit 0.
- **Not verified on the device:** needs the owner to try it on the phone.

### BUG-010 fix (2026-12-06, owner report from Android)
- **Report:** "There's no reset button for the stage or tutorial."
- **Found:** Replay tutorial already existed, but the game menu was taller than a phone screen, so it (and Skip tutorial) was off the bottom edge. There was no way to clear the whole island or reset challenge progress.
- **Fixed:** `ModalMenu` puts every menu's content in a scroll area sized to the screen and adds a two-press confirm button helper. Game menu: Restart tutorial and Clear island (one undoable step; stops a running test; player goes back to the start). Challenges menu: Start over (`ProgressService.reset()` clears Done marks and hidden themes, keeps the current challenge; themes refresh).
- **Tests:** `tests/test_resets.gd` (4 tests). Editor check exit 0; tests 100 / 1112 checks / 0 failed; launch check exit 0.
- **Not verified on the device:** needs the owner to try it on the phone.

### WB-029 completion log (2026-12-07)
- **Owner request:** no sharing or co-op for now; make the game look better. Split into WB-029 (world), WB-030 (parts, cart, character), WB-031 (interface).
- **What was wrong (measured, not guessed):** screenshots with the real Mobile renderer (Vulkan, software driver) showed everything dark and murky (orange character brown, sand banks grey, grass teal) because the ACES tonemap and weak sun crushed the colours. The OpenGL fallback was the opposite: washed out to near white. A grey band sat on the horizon where the sky's ground colour met the sea.
- **Lighting:** filmic tonemap with white point 3, light contrast and saturation lift, warmer and stronger sun from the front-left (shapes show three tones), less ambient, light distance haze. Sky ground colours now match the sea, so the horizon band is gone. Chosen from side-by-side variant renders.
- **Island:** new `RoundedBox` mesh builder (`scripts/render/rounded_box.gd`) and generator `tools/make_meshes.gd` (meshes saved in `resources/meshes/`, nothing built at run time). The island, banks and ramp have soft edges; `shaders/toy_ground.gdshader` gives grass tops with soft 2 m tiles, a grass lip and layered soil sides (a cut-away toy diorama). A walkable sand beach rings the island, so walking off the edge no longer drops you into the sea to respawn.
- **Sea:** `shaders/sea.gdshader` on a 1.6 km quad: turquoise shallows fading to deep blue, shore foam and slow ripples moving out, swell only near the camera. Settings → Reduced motion stills it.
- **Fallback renderer:** `WorldLook` (`scripts/world/world_look.gd`, root of the island scene) gives the Compatibility renderer its own exposure (linear tonemap, dimmer sun and ambient) on a copy of the environment, so both renderers look alike.
- **Challenge ground:** long crossing and lookout banks use the island's ground material (`tools/make_scenery.py` regenerated); river water is brighter.
- **Cost:** two extra meshes (beach, sea already existed) and two small shaders without textures; island meshes are 384 vertices each.
- **Tests:** `tests/test_world_look.gd` (5 tests: rounded boxes face out with the exact surface area, meshes match their collision boxes, walking off the edge lands on the beach, reduced motion stills the sea, the fallback look doesn't change the saved environment). `tests/run_tests.gd` can now run some files only (`TEST_ONLY=name`).
- **Commands:** `godot --headless --path . --editor --quit` exit 0; `godot --headless --path . -s res://tests/run_tests.gd` exit 0, 105 tests / 1136 checks / 0 failed; `godot --headless --path . --quit-after 120` exit 0.
- **Limitations:** the software Vulkan driver here breaks lighting whenever sun shadows are on, so Mobile screenshots were taken with shadows off and shadows checked on the OpenGL renderer; the owner should confirm the look on the phone. Mobile GPU cost of the two shaders not measured on a device.

### WB-030 completion log (2026-12-07)
- **Toy material:** `shaders/toy_plastic.gdshader`: smooth plastic with a soft rim of light, darker undersides (reads as contact shadow even without a shadow map) and an optional painted-wood grain (beams). Every colour is in one table in `tools/make_meshes.gd`, which writes `resources/materials/toy_*.tres`.
- **Parts:** rounded meshes for block, beam, long beam, panel, pillar and cart chassis; a new rounded wedge (`RoundedBox.build_wedge`) for the ramp, stretched back to the exact prism size so its toe meets the ground. Wheels have round tyres (torus), a yellow hub and a cap. Colours kept close to before so players still recognise parts. Collision shapes, sizes, masses and connectors are unchanged.
- **Test cart:** rounded blue body, white bumper, round tyres with hubs, headlights and an aerial with a pennant (no new collision).
- **Builder:** the capsule is replaced by a toy builder (yellow hard hat, orange overalls, blue trousers, boots, eyes) with a walk cycle: legs and arms swing and the body bobs with walking speed, still in the air, when stopped, and with reduced motion. The collision capsule is unchanged.
- **Visitors:** same toy material, faces with eyes and a woolly hat in their top's colour.
- **Cost:** `docs/PERFORMANCE.md` → Look pass: 478 draw calls at 200 parts (budget 500), 129k primitives. Three rounding steps per edge doubled triangles for no visible gain, so parts use two; small builder pieces, the island, beach and sea cast no shadows.
- **Tests:** `tests/test_toy_look.gd` (4 tests: the ramp mesh matches the prism and faces out, every part looks the size it is with the toy material and no inward faces, the placement preview still replaces the toy material, the builder is the right height, swings its legs when walking and not with reduced motion).
- **Commands:** `godot --headless --path . --editor --quit` exit 0; `godot --headless --path . -s res://tests/run_tests.gd` exit 0, 109 tests / 1168 checks / 0 failed; `godot --headless --path . --quit-after 120` exit 0; `xvfb-run godot --path . --rendering-method gl_compatibility -s res://tests/profile.gd` (table above).
- **Limitations:** not seen on a phone yet; Mobile screenshots here have shadows off (software Vulkan limit, see WB-029).

### WB-031 completion log (2026-12-07)
- **Style** (`scripts/ui/ui_theme.gd`): deep navy rounded panels with a soft shadow and white text; cream "toy key" buttons with navy text and a darker bottom edge that flattens when pressed; hard-hat yellow for the selected part, pressed buttons, slider fill and menu titles; the engine font made bolder for buttons (`FontVariation`, no new font). Menus dim the world with a navy tint. All text measured at WCAG AA contrast (4.5:1) or better.
- **Readability fixes found on the way:** the engine's switch icons vanished on navy, so Settings switches now use drawn icons (yellow with a tick when on, slate when off; faded when disabled). The focus ring was cut off by scroll areas; menus now keep 10 px round their buttons and HUD columns don't clip while everything fits.
- **Two-press buttons** (Clear island, Start over) turn coral once pressed, back to cream when the menu reopens; in high contrast a thick border shows it instead of colour.
- **Part palette:** each part has a small picture in its toy colour (`assets/icons/part_*.png`, drawn by `tools/make_icons.py` with Pillow, which isn't shipped); the `> ` marker for the current part stays, so it isn't shown by colour alone.
- **High contrast** is unchanged (black and white), so players who need it lose nothing.
- **Test runner:** a test file that fails to parse now counts as a failure and the run carries on; before, the runner hung.
- **Tests:** `tests/test_ui_look.gd` (5 tests: contrast of button and panel text, pressed keys sit lower, switch icons set, high contrast still replaces the style, every part has a palette picture, armed buttons turn coral and reset, focus ring not cut off). The existing phone-screen test (`test_resets.gd`) still passes at 100% and 150%.
- **Room for the game:** button and panel padding kept slim; the status line no longer makes the top row taller than its buttons; the tutorial box uses tighter padding (`TipPanel`) so it still goes compact only on crowded screens (`test_bug_008` passes). The high-contrast test now checks the label outline, which only high contrast has.
- **Checks:** editor check (exit 0), launch check (exit 0) and 114 headless tests (1202 checks, 0 failed) on Godot 4.5.1.
- **Limitations:** checked in screenshots at 1280×720 and 2400×1080 (tests), not yet on the phone.

### WB-032 completion log (2026-12-08)
- **Owner request:** "Improve graphics and detail". Screenshots showed the island as an empty green table with a bare horizon. Split into WB-032 (world detail) and WB-033 (building feedback).
- **Decorations** (`tools/make_decor.gd`, fixed seed, Godot primitive meshes only): 17 trees (round and pine), 10 bushes, rocks on the island and the beach, 44 patches of flowers and grass, grass and flowers along the back of the banks, and stepping stones from the start towards the gap and down to the beach. Six small islands on the horizon (hazed towards the sky colour) and 14 puffy clouds.
- **Cheap by design:** everything is merged into three vertex-coloured meshes sharing one material (`shaders/toy_decor.gdshader`, the toy-plastic look plus a gentle wind sway weighted per vertex): trees/rocks (cast shadows), flowers/grass/stones (no shadows), far islands/clouds (no shadows). About 31 000 triangles in all; hidden cylinder caps dropped.
- **Out of the way:** trees, bushes and big rocks have simple cylinder collision on the world layer (you can't walk or build through them) and all stand more than 18.5 m from the centre, beyond where visitors start walking in. Nothing is on challenge ground, the delivery lane, the banks or the ramp. Flowers and stones have no collision and sit nearly flush, so a part placed over them hides them.
- **Goal flag:** one mesh: stone foot, white pole with a yellow ball, and a yellow/navy chequered banner that waves.
- **Reduced motion:** `WorldLook.set_reduced_motion` also sets the decor material's sway to 0 (trees, flowers and flag hold still).
- **Cost (Compatibility renderer, `tests/profile.gd`):** draw calls 0 parts 100, 200 parts 487–489 (budget 500); triangles drawn with an empty island 12 k → 67 k, at 200 parts 129 k → 184 k. See `docs/PERFORMANCE.md`.
- **Tests:** `tests/test_world_detail.gd` (one surface and shared material per decor mesh, triangle budget 40 000, shadow settings, collision on the world layer and outside the visitor circle and building/challenge ground, decor in the world, reduced motion stops sway, flag mesh).

### WB-033 completion log (2026-12-08)
- **`BuildEffects`** (`scripts/render/build_effects.gd`, a node in Main, wired in `Main` by signals only): placed or moved parts pop (their own meshes grow from 82% to 106% and settle in 0.24 s; the physics body is never scaled, and a second pop mid-way settles to the true rest size). A dust puff at the part's base, pale yellow when it snapped to another part. Deleting leaves a puff where the part stood (`BuildController.last_deleted_position`). A solved challenge throws a burst of confetti in the toy colours over the goal flag; failed tests get none (no "you lost" effect).
- **Light on the phone:** 4 pooled one-shot `CPUParticles3D` puffs and one confetti emitter, hidden when finished, so nothing draws while idle; no shadows; unshaded.
- **Reduced motion:** no pop, puffs or confetti.
- **Tests:** in `tests/test_world_detail.gd`: pop plays and settles exactly, body not scaled, puffs hide when done, delete puff, confetti only on success and over the flag, all skipped with reduced motion.
- **Checks:** editor check (exit 0), launch check (exit 0) and 120 headless tests (1358 checks, 0 failed) on Godot 4.5.1.
- **Limitations:** screenshots only (software Vulkan without shadows, and the Compatibility renderer); not yet seen on the phone. Visitors still walk through placed parts, as before.

### WB-034 completion log (2026-12-11)
- **Why:** every placed part was its own physics body with its own meshes, about 2 draw calls each (picture and shadow): 487 at 200 parts against a budget of 500, so no room for more detail.
- **`PartBatcher`** (`scripts/render/part_batcher.gd`, a node in Main): switches off the meshes of settled parts and draws them with one `MultiMeshInstance3D` per mesh, material and shadow setting. Only the picture changes: the part nodes, bodies, collision, snapping, undo and saves are untouched. Changes (add, remove, move, look change) are collected and applied once per frame before drawing, so loading 200 parts is one rebuild.
- **Drawn on their own:** a part is outside the batch while it is highlighted (selected), hidden (being moved) or popping (`ConstructionService.part_look_changed`, `is_part_settled`, `set_part_animating`; `BuildEffects` marks the pop). Meshes with several surfaces or their own override keep their own draw call.
- **Tests:** the originals are hidden and the test draws copies; the batch hides during a test and rebuilds when it stops. The copies are made by `duplicate()`, which would copy a batched mesh's hidden flag, so `SimulationController` now shows each copy's meshes.
- **Result (Compatibility renderer, `tests/profile.gd`):** draw calls with 200 parts 487 to 103 (connected) and 489 to 103 (loose); flat at about 103 from 50 parts up. Part regions of screenshots are pixel-identical before and after (largest difference 1 of 255).
- **Cost:** triangles drawn went up (200 parts: 184 k to 247 k) because one MultiMesh covers the whole island and cannot be culled part by part. Fine for a worst case in view; if a phone is vertex-bound, split the batch into map cells.
- **Not improved:** during a test the copies move, so they are still drawn one by one (about 490 draw calls with 200 parts, as before). Within budget but with no headroom; frozen (anchored) copies could be batched next.
- **Tests:** `tests/test_part_batching.gd` (6 tests: shared groups and hidden originals, each mesh drawn where the part is incl. moved, remove/undo/clear, highlight/move/pop draw alone and rejoin, test copies draw and the batch returns, loading 120 parts). The headless renderer can't read MultiMesh data back, so the batcher keeps what it sent and tests read that; the real rendering was checked in screenshots (the ramp's selection glow shows among batched parts).
- **Checks:** editor check (exit 0), launch check (exit 0) and 126 headless tests (1430 checks, 0 failed) on Godot 4.5.1.

### WB-035 completion log (2026-12-14)
- **Owner request:** "Let's improve graphics and detail" (again). The island looked still: nothing moved except the sea, and the ground and sea were flat colour up close.
- **Clouds** now have their own mesh and node and drift once round the island in 20 minutes. **Four seagulls** (`resources/meshes/world_gull.res`, about 390 triangles, toy colours, `shaders/toy_bird.gdshader`) circle just outside the island at different heights, speeds and wing-beat times; the wings flap in the vertex shader (distance from the body decides how much a vertex moves). Both are driven by one looping tween per node in `WorldLook` (nodes tagged with a `drift_seconds` meta), so there is no per-frame script.
- **Ground** (`shaders/toy_ground.gdshader`): soft lighter and darker grass patches and fine speckle close up (fades out with distance, so it doesn't flicker far away), and grain in the soil layers. **Sea** (`shaders/sea.gdshader`): small sun glints that twinkle, strongest in the middle distance, none in the foam or far away.
- **Test cart:** dust puffs behind the rear wheels while it drives faster than 0.8 m/s with a wheel on the ground (`TestCart`, two pooled one-shot emitters, no shadows).
- **Reduced motion:** clouds hold still, gulls are hidden, no cart dust (`SimulationController.reduced_motion`), sea glints stop twinkling with the rest of the sea.
- **Cost (Compatibility renderer, `tests/profile.gd`):** draw calls with 200 parts 103 to 106; triangles +1.6 k for the gulls.
- **Tests:** `tests/test_world_life.gd` (4 tests: clouds and gulls are separate small nodes with different start angles and wing-beat phases, drift runs and reduced motion stills it and brings it back, dust while driving, none with reduced motion).
- **Checks:** editor check (exit 0), launch check (exit 0) and 130 headless tests (1622 checks, 0 failed) on Godot 4.5.1.
- **Limitations:** shader detail is checked in screenshots only (software Vulkan, no shadows); the gulls are small from the start view (about 25 px); not yet seen on the phone.

### WB-036 completion log (2026-12-14)
- **Owner request:** "Use these as loading screen images that fade in and out and use the wonderbuild as the tap to enter title screen" (four images supplied).
- **Slides:** `scripts/ui/intro_screen.gd` (`IntroScreen`, built in code, tweens only) shows the studio logo, the Godot logo and the Claude logo in turn (0.7 s fade in, 1.5 s hold, 0.6 s fade out), each on a flat colour that matches its picture. Any tap, click, key or button skips the slide; presses within 0.25 s of a slide starting and the emulated mouse click a touch sends are ignored so one tap never skips two.
- **Title:** `assets/intro/title_wonderbuild.jpg` fits the screen whole (never cropped, so tall phones keep the logo) over a blurred, dimmed copy of itself (`shaders/intro_backdrop.gdshader`). A navy plate says "Tap to start", "Click or press any key to start" or "Press any button to start" by the last-used input method (`InputPrompts`), and pulses gently. There is no timer: it waits for the player. Entering plays the button click, fades out in 0.5 s and frees the layer.
- **Game flow:** `Main.show_intro` (default true) adds an `IntroLayer` (CanvasLayer 100) and asks `GameState` for UI focus, which locks the player, HUD, tutorial panel and build controller; when the intro finishes it returns to Explore and then starts the tutorial for new players. `Helpers.spawn_main(..., show_intro)`, `tools/screenshots.gd` and the QA shot scripts default it off.
- **Assets (`assets/intro/`):** `studio_logo.jpg` (owner's file as supplied), `godot_logo.jpg` (resized to 1280x720), `claude_logo.png` (flattened onto white), `title_wonderbuild.jpg` (PNG re-saved as JPEG q94, 2.3 MB to 0.6 MB). Imported lossy (q 0.88) except the Claude logo; the title has mipmaps for the blur. About 0.7 MB in the pack.
- **Licences:** see `docs/THIRD_PARTY.md`. The Godot logo is CC BY 4.0 (credit given); the Claude logo is Anthropic's trademark, shown as a "made with" credit at the owner's request, owner to confirm it fits Anthropic's brand guidelines; the studio logo and title art are owner-supplied.
- **Tests:** `tests/test_intro.gd` (9 tests: images load, off in tests, locks play, walks slides to title to enter and unlocks, title waits with no timer, slides advance on their own, one tap skips one slide, prompt wording per device, tutorial waits for the intro).
- **Limitations:** checked in screenshots only (software Vulkan); the 0.25 s tap guard and the fade timing need a feel check on the phone. The Godot slide is a full-bleed 16:9 picture, so on very wide screens its purple edge colour is matched by the flat background rather than stretched.

### WB-037 completion log (2026-12-14)
- **Owner request:** make an icon for Godot and the Android APK from the title screen image; studio logo first, very small and centred; Godot second; Claude third, only the black name with the orange mark on plain white with no gradients; then the title.
- **Icon:** `tools/make_app_icon.py` (Python 3 + Pillow, only needed to remake them) cuts the whole one-line WONDERBUILD logo and the cart-and-bridge scene out of `assets/intro/title_wonderbuild.jpg` and stacks them on a sky-blue gradient (owner did not like the word split in two). Writes `icon.png` (512, now `config/icon`), `assets/icons/android_main_192.png`, and the adaptive pair `android_foreground_432.png` (artwork inside the middle two thirds, which Android never crops) and `android_background_432.png`. `export_presets.cfg` Android preset points at them (`launcher_icons/*`); the monochrome slot is left empty. `icon.svg` is kept, unused. The Windows build uses the project icon.
- **Slides:** studio logo now fills 24% of the screen width, centred (`"width"` per slide, `IntroScreen._fit_picture`). The Claude picture had faint off-white haze in its background; near-white pixels are now pure white (only black, orange and anti-aliasing remain) and the slide has no blurred backdrop. Order is unchanged: studio, Godot, Claude, title.
- **Tests:** 2 more in `tests/test_intro.gd` (studio small and centred, Claude plain white with no haze and no backdrop, icons exist and are wired into the Android preset).
- **Limitations:** the APK icon is checked as image previews (circle mask and legacy) only, not on a phone launcher; I did not build an APK here. The logo is cut from a flattened picture, so its edges are hand-feathered; a clean transparent logo from the owner would look sharper.

### WB-038 to WB-040 completion log (2026-12-14)
- **Owner request:** "Do all that you suggested" (golden-hour lighting, more detail on the cart and parts, batching anchored parts during tests, a transparent logo for a sharper icon).
- **WB-038:** `SimulationController` now records which parts are in anchored groups (`is_part_static`) and `_make_group_body(members, anchored)` gives those bodies collision shapes only (no mesh copies). `PartBatcher` no longer steps aside during a test: it rebuilds on `test_started` and `test_stopped` and, while testing, batches only the static parts (the rest draw as the test's copies). Measured with 200 blocks in 20 towers looking at the build (Compatibility renderer): draw calls in a test 115 to 52. Loose, moving parts are unchanged (they are not static, so their copies draw one by one).
- **WB-039:** new setting `time_of_day` (`day`, `golden`, `dusk`; anything else falls back to day) with `SettingsService.step_time_of_day()` and a "Time of day" button under Settings -> World. `WorldLook.set_time_of_day()` applies a preset table (`WorldLook.TIMES`): sun colour, strength and height, sky, fog, ambient light and sea colours. `WorldLook` now duplicates its environment and sea material at start so presets never edit the scene's shared resources (a new island still starts as day). Compatibility-renderer light strengths are scaled by the same ratios as before.
- **WB-040:** `shaders/toy_plastic.gdshader` gains `part_size` (bolt heads in each face's corners, a thin panel line round big faces), `hazard` (dark diagonal stripes along the bottom of a block's sides) and `lugs` (lighter tread ridges and soft spokes on tyres). The details fade with distance. Values per material are in `tools/make_meshes.gd` (`DETAIL`); the materials were regenerated.
- **Not done:** a transparent-background logo. The icon is cut from the flattened title picture, and a clean cut-out needs the original logo file with transparency from the owner.
- **Tests:** `tests/test_part_batching.gd` (one changed, one new), `tests/test_time_of_day.gd` (5 tests).
- **Limitations:** lighting and shader detail checked in screenshots only (software Vulkan, no shadows); not seen on a phone. Golden hour and dusk change the look only, nothing in play depends on them.

### Claude splash swap (2026-12-15)
- **Owner request:** swap the old Claude splash for a new image and remove its watermark.
- **Done:** `assets/intro/claude_logo.jpg` replaces `claude_logo.png` (removed). The red key badge in the top-left corner sat on a flat dark background, so it was painted over with a patch of the neighbouring background (same grain, soft edge); the image is otherwise unchanged. The slide now uses the picture's own dark colour behind it and the soft backdrop on wider screens, like the Godot slide (this replaces the earlier plain-white Claude slide, per the owner's new image). `test_intro` checks the new file, its size, a clean corner and the backdrop.
- **Licence:** still Anthropic's mark shown as a "made with" credit at the owner's request; the picture came from the owner and carried a third-party watermark, so the owner should confirm they may use it.
