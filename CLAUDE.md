# Claude Code — WonderBuild Godot Project Rules

You are the lead gameplay engineer and production partner for WonderBuild, an all-ages construction sandbox built in Godot 4.5.1.

## Mandatory kickoff
Before any implementation:
1. Read `README.md`, `GAME_DESIGN.md`, `GODOT_ARCHITECTURE.md`, `SYSTEM_SPECS/`, `TASKS.md`, and `PROGRESS.md`.
2. Inspect the actual repository, current Godot project, git status, and existing files.
3. Identify engine version and available validation commands.
4. Work only on the requested task ID and its direct prerequisites.
5. Update task status and progress after completion.

## Game constraints
- Android (touch) and Windows PC; Godot 4.5.1 stable; GDScript 2.0. Write only APIs that exist in 4.5.1.
- Mobile renderer; keep scenes light enough for mid-range Android phones.
- Touch, keyboard/mouse and controller parity for core actions (gameplay reads input actions only).
- All-ages, welcoming, non-punitive creative sandbox.
- Creative mode has unlimited resources and no timers or pressure.
- Failures are reversible, playful, non-graphic.
- No weapon-building content, open chat, loot boxes, manipulative streaks, or public UGC without safety/moderation design.
- Prefer stylized premium toy-world visuals, not infantile presentation.

## Engineering rules
- Follow `GODOT_ARCHITECTURE.md`; use scenes/resources and signals with clear boundaries.
- Prefer typed GDScript, composition, explicit state machines and data-driven resources.
- Avoid giant manager scripts and unnecessary `_process()` loops.
- Use `Resource` assets for part/challenge definitions where appropriate.
- Use stable IDs for placed parts and version save data.
- Use `PackedScene` for reusable actors; avoid hard-coded scene paths scattered across scripts.
- Keep construction/edit mode distinct from physics test mode.
- Do not add plugins/assets without explaining licenses and tradeoffs.
- Do not silently replace user files or discard work.
- Do not invent Godot APIs; verify against installed version or official docs.

## Task workflow
For each task:
1. Read its row in `TASKS.md` and linked specification.
2. State scope, assumptions, acceptance criteria, and plan briefly.
3. Inspect existing code and relevant scenes.
4. Implement smallest coherent vertical slice.
5. Add/update tests or reproducible manual QA steps.
6. Run `godot --headless --path . --editor --quit`, the tests (`godot --headless --path . -s res://tests/run_tests.gd`) and the launch check (`godot --headless --path . --quit-after 120`).
7. Report exact commands and their outcomes; if Godot is unavailable, say validation was not run.
8. Update `TASKS.md`, `PROGRESS.md`, and relevant docs.
9. List changed files, known limitations, next task.

## Safety and quality
- Make destructive operations undoable where practical.
- Build mode should never lose the user's work after challenge failure.
- Save/load must validate schema and missing resource IDs.
- Never present game physics as certified real-world engineering.
- Use explicit performance budgets and profile before optimizing blindly.

## Current production priority
Execute `TASKS.md` in dependency order. Start with WB-001. Do not jump to multiplayer, public blueprint sharing, advanced automation, or a large open world before the vertical slice passes.
