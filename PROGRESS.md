# Progress Log

## Current milestone
Vertical slice 0.1.0 packaged (M0–M3 done); device pass next

## Current task
Device pass on Android, Windows and a controller (owner), then fixes; M4 waits for that

## Completed
- Initial design/production kit generated.
- Task graph and acceptance criteria defined.
- WB-001: Godot 4.7.2 project baseline (`project.godot`, `.gitignore`, `.gitattributes`); headless editor check passes.
- WB-002/003/004 (M0 done): Godot 4.5.1 + Android setup, folder structure and service boundaries, InputMap with touch controls, test island with third-person player. 12 headless tests pass.
- WB-005 to WB-011 (M1 done): 8-part catalog, build mode with preview, grid/surface/connector snapping, place/select/move/rotate/copy/delete, connection graph, undo/redo, touch-friendly build HUD. 32 headless tests pass.
- WB-012 to WB-016 (M2 done): Build/Test/Pause states, exact reset after tests, test cart and "Bridge the gap" challenge, versioned blueprint saves, 3 slots plus autosave. 44 headless tests pass.
- WB-017, WB-018 (M3 part 1): first-build tutorial (skip, hide, replay; worded for touch, keyboard or controller), game menu and controls help, settings (interface size, high contrast, reduced motion, camera, volumes) and control remapping. 54 headless tests pass.
- WB-019, WB-020 (M3 part 2): bug bash with edge-case tests and random play sessions (1 serious bug fixed: Build during a test), bug log, CPU and draw-call profile with budget, shadows tuned for mobile. 67 headless tests pass.
- WB-021 (M3 done): export presets, `tools/export.sh`, Windows .exe and Android APK built and checked, build docs, changelog, known issues, licence notes.

## Blockers
- The next step needs the owner: install the APK on a phone and run the .exe on Windows (no devices in the dev container). On-device checks (Android phone, real touch, controller, Windows, Mobile-renderer look) cannot run in the Linux dev container and need the owner's devices with Godot 4.5.1.

## Log
### 2026-12-05 — Kit created
- Defined all-ages sandbox scope and Godot 4 architecture.
- Created task manager, agents, skills, specs and QA process.

### 2026-12-05 — WB-001 done
- Audited repo: kit files only, no prior Godot project; nothing overwritten.
- Pinned Godot 4.7.2-stable (official build, checksum verified).
- `godot --headless --path . --editor --quit` exits 0 with no errors. Running the game exits 1 with "no main scene defined", expected until WB-004.
- Full evidence in `TASKS.md` completion log.

### 2026-12-05 — M0 Foundation done (WB-002, WB-003, WB-004)
- Re-pinned to Godot 4.5.1 with Android (touch, Mobile renderer, landscape) as a target, at the owner's request.
- Folder structure, no-autoload service boundaries (`docs/SERVICE_BOUNDARIES.md`), 23-action InputMap (`docs/CONTROLS.md`), on-screen touch controls, test island with banks and a gap, third-person player and camera.
- Editor check, launch check and 12 headless tests (151 checks) pass on Godot 4.5.1. Not yet run on a phone. Evidence in `TASKS.md`.

### 2026-12-05 — M1 Build loop done (WB-005 to WB-011)
- Parts are data (`PartDefinition` Resources) with typed connectors; unknown ids load as a "missing part" placeholder.
- Build mode: preview with valid/invalid colour and text, grid/surface/connector snapping, rotation steps 15/45/90.
- Tools: place, select, move, rotate, copy, delete, all undoable. Connections link automatically; wheels only fit wheel mounts.
- Build HUD works by mouse, controller and touch; touch taps aim and select.
- Editor check, launch check and 32 headless tests (354 checks) pass on Godot 4.5.1. Not yet tried on a phone, controller or Windows: steps in `docs/MANUAL_QA.md`. Evidence in `TASKS.md`.

### 2026-12-05 — M2 Test and persist done (WB-012 to WB-016)
- Test button (T / Back) runs physics on copies of the build; the real parts never move, so Stop test always gives back the exact build. Pause (P / Start) and slow motion (L / X).
- Test cart drives itself toward the flag; "Bridge the gap" reports made it across / fell / stuck / too long, with one tip at a time.
- Saves: JSON schema v1, checked on load; 3 slots plus autosave with safe writes and backup; loading can be undone; autosave restored on start and written when Android pauses the app.
- Editor check, launch check and 44 headless tests (453 checks) pass on Godot 4.5.1. Not yet tried on a phone, controller or Windows: steps in `docs/MANUAL_QA.md`. Evidence in `TASKS.md`.

### 2026-12-05 — M3 part 1: WB-017 and WB-018 done
- First launch starts a 7-step tutorial: build, place, snap, undo, test, reset. It moves on when you do each thing, names the right keys/buttons for the device you're using, and can be hidden, skipped or replayed from the menu.
- New Menu (button, P or Start outside a test): Saves, Settings, Controls and help, tutorial options.
- Settings: interface size 80–150%, high contrast, reduced motion, look speed, invert, click-to-toggle mouse look, camera distance, four volume sliders, and rebinding for keyboard/mouse and controller with conflict checks. Saved in `user://settings.cfg`, checked on load.
- Screenshots at 130% and 150% showed the build palette running off screen; the HUD now lays itself out from the screen size and a test covers it.
- Editor check, launch check and 54 headless tests (562 checks) pass on Godot 4.5.1. Not yet tried on a phone, controller or Windows. Evidence in `TASKS.md`.

### 2026-12-06 — M3 part 2: WB-019 and WB-020 done
- QA checklist traced test by test; 12 edge-case tests; random play sessions (16,000 actions clean after fixes).
- Fixed BUG-001 (P0): pressing Build during a test left the test running in build mode with your parts hidden. Fixed BUG-002 (P1): buttons acted behind open menus. Log in `docs/BUG_LOG.md`.
- Profile in `docs/PERFORMANCE.md`: physics well within budget on the test machine; draw calls halved by using 2 shadow splits (200 parts: 891 → 422). Phone checks still needed.
- Editor check, launch check and 67 headless tests (602 checks) pass on Godot 4.5.1.

### 2026-12-06 — M3 done: WB-021 vertical slice 0.1.0 packaged
- `tools/export.sh` checks the project, runs the tests and builds Windows, Android and Linux into `build/`; Linux build smoke-tested.
- Built with the official Godot 4.5.1 templates (checksum checked): `WonderBuild.exe` (94.8 MB) and `WonderBuild.apk` (27.8 MB, arm64, debug-signed, signature verified).
- `docs/BUILDING.md`, `CHANGELOG.md`, `docs/KNOWN_ISSUES.md`, `docs/THIRD_PARTY.md`; Godot licence notice in the game.
- Not yet run on Windows or a phone.

## Next action
Owner device pass: install `build/android/WonderBuild.apk` on a mid-range phone and run `build/windows/WonderBuild.exe`, following `docs/MANUAL_QA.md` and `docs/PERFORMANCE.md` → Device checks. Report results; fix what they find before starting M4 (WB-022).
