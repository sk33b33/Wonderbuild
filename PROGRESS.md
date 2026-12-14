# Progress Log

## Current milestone
M5 look and feel (WB-029 to WB-040). Blueprint sharing and co-op are on hold until the owner asks for them.

## Current task
None in progress. WB-029 to WB-040 (look pass, draw-call headroom, life and detail, start-up slides and title) done; waiting for the owner to try it on the phone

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
- Owner played 0.1.0 on Android and in the Godot editor: "it seems fine" (2026-12-06). Asked for sound, more challenges, the open bugs, then WB-022 to WB-025.
- WB-026 sound and captions; WB-027 three new challenges and a challenge picker; WB-028 BUG-006 to BUG-008 fixed; WB-022 visitors; WB-023 themed zones; WB-024 co-op proposal and WB-025 sharing design (documents only).

## Blockers
- On-device numbers (frame time, draw calls, heat) and Windows / controller checks still need the owner's devices: `docs/MANUAL_QA.md`, `docs/PERFORMANCE.md` → Device checks. Sound levels need someone to listen on a phone.
- WB-024 and WB-025 are designs only: building co-op or sharing needs the owner's decisions (questions at the end of each document) and, for anything online, a legal review.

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

### 2026-12-06 — M4: sound, challenges, bug fixes, visitors, themes, co-op and sharing designs
- Sounds made for the game (place, snap, undo, test, success, gentle try-again, cart purr and more) with captions you can turn on.
- Three new challenges (The long crossing, Up to the lookout, Delivery run) and Menu → Challenges to pick any of them; finished ones are remembered.
- Fixed BUG-006 (parts placed inside you), BUG-007 (camera now follows the cart during tests), BUG-008 (compact tutorial on crowded screens).
- Visitors: up to three come to look, say kind things and cheer your tests.
- Island themes: five decorated areas from the design (Meadowworks from the start; Waterway, Festival Park, SkyFoundry and Geargarden added by finishing challenges), shown or hidden in Menu → Island themes. Nothing in building is locked.
- Designs for invite-only co-op (`docs/design/COOP_PROPOSAL.md`) and curated sharing (`docs/design/BLUEPRINT_SHARING.md`); nothing built yet.
- Editor check, launch check and 94 headless tests (1065 checks) pass on Godot 4.5.1; random play sessions clean.

### 2026-12-06 — BUG-009 and BUG-010 (owner reports from Android)
- BUG-009: the part preview no longer judders or slips off the crosshair while aiming on phones.
- BUG-010: menus scroll on phone screens (Restart tutorial was off screen); new Clear island (asks first, undoable) and Challenges → Start over.
- Editor check, launch check and 100 headless tests (1112 checks) pass on Godot 4.5.1.

### 2026-12-07 — WB-029 look pass 1: lighting, sky, sea and island
- Owner: "No share build or co-op for now ... let's get the game looking better." Planned WB-029 to WB-031.
- Lighting retuned from side-by-side renders on the real Mobile renderer (colours were dark and murky) and the OpenGL fallback (washed out); both now match.
- Island with soft edges, grass tiles and layered soil sides, a walkable beach ring, and a stylised sea with shore foam and ripples.
- Editor check, launch check and 105 headless tests (1136 checks) pass on Godot 4.5.1.

### 2026-12-07 — WB-030 look pass 2: toy parts, test cart and builder
- Parts have soft rounded edges and a toy plastic material (beams look like painted wood); wheels have round tyres and hubs.
- The test cart got a rounded body, bumper, headlights and a pennant; visitors got faces and woolly hats.
- The capsule is now a little builder in a hard hat with a walk cycle (still with reduced motion).
- 478 draw calls at 200 parts (budget 500). Editor check, launch check and 109 headless tests (1168 checks) pass.

### 2026-12-07 — WB-031 look pass 3: interface style
- Navy panels, cream toy-key buttons that press down, yellow for selected and titles; readable switches and sliders.
- Part palette shows a small picture of each part; two-press buttons turn coral when armed.
- High contrast unchanged. The test runner no longer hangs on a broken test file.
- Editor check, launch check and 114 headless tests (1202 checks) pass on Godot 4.5.1.

### 2026-12-08 — WB-032 world detail, WB-033 building feedback
- Owner: "Improve graphics and detail".
- Trees, bushes, rocks, flower and grass patches, stepping stones, far islands and clouds, a chequered goal flag; three merged meshes, one material, gentle sway (off with Reduced motion).
- Placed parts pop with a dust puff (yellow on snap), deleting leaves a puff, success throws confetti; all off with Reduced motion.
- 487–489 draw calls at 200 parts (budget 500). Editor check, launch check and 120 headless tests (1358 checks) pass.

### 2026-12-11 — WB-034 batch settled parts
- Placed parts of one kind are drawn together (one MultiMesh per mesh and material): 200 parts went from 487 to 103 draw calls in build mode, looking pixel-identical. Selected, moving and popping parts, and tests, draw on their own as before.
- During a test the copies are still drawn one by one (about 490 at 200 parts). Triangles drawn rose (184 k to 247 k at 200 parts) because the batch can't be culled per part.
- Editor check, launch check and 126 headless tests (1430 checks) pass on Godot 4.5.1.

### 2026-12-14 — WB-035 life and detail
- Owner: "Let's improve graphics and detail".
- Clouds drift, four seagulls circle the island, the sea has sun glints, the grass has patches and speckle, the test cart kicks up dust. All still with Reduced motion.
- 106 draw calls at 200 parts in build mode. Editor check, launch check and 130 headless tests (1622 checks) pass on Godot 4.5.1.

### 2026-12-14 — WB-036 start-up slides and title
- Owner supplied four pictures: studio logo, Godot logo, Claude logo and the WonderBuild title art. The first three fade in and out as slides; the title waits for a tap, click, key or button. Play is locked until then and the tutorial starts after. Details in the TASKS.md log.

### 2026-12-14 — WB-037 app icon and intro polish
- Owner: icon for Godot and the APK from the title art; studio logo very small and centred; Claude slide plain white. Done; see the TASKS.md log. Needs an APK build and a look at the launcher icon on the phone.

### 2026-12-14 — WB-038 to WB-040 batching, time of day, detail
- Owner: "Do all that you suggested". Anchored parts stay batched during tests (115 to 52 draw calls for 200 blocks in towers), Settings -> World has Day / Golden hour / Dusk, and parts and tyres have bolts, panel lines, hazard stripes and lugs. A transparent-background logo is still needed from the owner for a sharper icon.

## Next action
Owner: rebuild (`tools/export.sh` or F5 in Godot 4.5.1) and look at the game on the phone: `docs/MANUAL_QA.md` → M5 (items 9–11 are new). Say what you like and what still looks off. Build mode is now about 103 draw calls at 200 parts (WB-034); tests are still about 490, so watch a big build during a test. Possible next look work: a title screen, birds, a nicer test-cart run (dust behind the wheels), more detail on the banks.
