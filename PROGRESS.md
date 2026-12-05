# Progress Log

## Current milestone
M2 — Test and persist (M0, M1 done)

## Current task
WB-012 — Build/Test/Pause state machine (next; WB-015 also unblocked)

## Completed
- Initial design/production kit generated.
- Task graph and acceptance criteria defined.
- WB-001: Godot 4.7.2 project baseline (`project.godot`, `.gitignore`, `.gitattributes`); headless editor check passes.
- WB-002/003/004 (M0 done): Godot 4.5.1 + Android setup, folder structure and service boundaries, InputMap with touch controls, test island with third-person player. 12 headless tests pass.
- WB-005 to WB-011 (M1 done): 8-part catalog, build mode with preview, grid/surface/connector snapping, place/select/move/rotate/copy/delete, connection graph, undo/redo, touch-friendly build HUD. 32 headless tests pass.

## Blockers
- None blocking. On-device checks (Android phone, real touch, controller, Windows, Mobile-renderer look) cannot run in the Linux dev container and need the owner's devices with Godot 4.5.1.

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

## Next action
Begin WB-012 (Build/Test/Pause state machine), then WB-013 (snapshot/reset and physics).
