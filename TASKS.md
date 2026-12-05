# WonderBuild Task Manager

Claude Code must work task-by-task in dependency order. Do not mark a task complete unless its acceptance criteria are verified. Update Status, Evidence, and `PROGRESS.md`.

Statuses: `TODO` | `IN_PROGRESS` | `BLOCKED` | `DONE`
Priority: `P0` critical, `P1` important, `P2` later.

## Milestones
- **M0 Foundation:** WB-001 to WB-004
- **M1 Build loop:** WB-005 to WB-011
- **M2 Test and persist:** WB-012 to WB-016
- **M3 Vertical slice polish:** WB-017 to WB-021
- **M4 Expansion (deferred):** WB-022+

| ID | Pri | Status | Depends | Task | Acceptance criteria |
|---|---|---|---|---|---|
| WB-001 | P0 | DONE | — | Audit repo and establish Godot project baseline | Engine version, repo status, launch/build validation documented; no existing work overwritten |
| WB-002 | P0 | TODO | WB-001 | Set project folders, autoload/service boundaries, naming | Structure matches PROJECT_STRUCTURE; no unnecessary global singleton |
| WB-003 | P0 | TODO | WB-001 | Configure InputMap for KB/mouse/controller | Actions exist; controller can navigate core controls |
| WB-004 | P0 | TODO | WB-002, WB-003 | Create main scene, test island, player and camera | Player moves/look; clean scene launch |
| WB-005 | P0 | TODO | WB-004 | Create PartDefinition Resource and starter catalog | 8 definitions load by stable ID; missing ID handled gracefully |
| WB-006 | P0 | TODO | WB-005 | Implement build mode state and placement preview | Ghost follows ray; valid/invalid state readable |
| WB-007 | P0 | TODO | WB-006 | Implement grid/surface snap and rotate | Snap toggles and rotation increment configurable |
| WB-008 | P0 | TODO | WB-006 | Implement place/select/move/delete/duplicate | Each tool works without scene reload or lost references |
| WB-009 | P0 | TODO | WB-008 | Implement connection graph and validation | Fixed structural links persist; invalid connector explained |
| WB-010 | P1 | TODO | WB-008 | Implement command-based undo/redo | Place/move/rotate/delete undo and redo correctly |
| WB-011 | P0 | TODO | WB-007, WB-008, WB-009 | Build palette and contextual UI | Mouse and controller can complete core build loop |
| WB-012 | P0 | TODO | WB-009 | Implement Build/Test/Pause state machine | Editing locked in Test; explicit state transitions |
| WB-013 | P0 | TODO | WB-012 | Implement snapshot/reset and physics activation | Test failure/reset restores exact pre-test build |
| WB-014 | P1 | TODO | WB-013 | Implement test cart and bridge objective | Cart reaches goal trigger and challenge reports result |
| WB-015 | P0 | TODO | WB-008, WB-009 | Implement versioned blueprint serializer | Save/load transforms and connections; invalid data handled |
| WB-016 | P1 | TODO | WB-015 | Implement local save slots and autosave | Save to user://; recover from missing/corrupt slot gracefully |
| WB-017 | P1 | TODO | WB-011 | Implement first-time tutorial and help hints | Tutorial can skip/replay; teaches place, snap, undo, test, reset |
| WB-018 | P1 | TODO | WB-011 | Accessibility and settings | UI scale, remapping, camera/audio options and reduced motion |
| WB-019 | P1 | TODO | WB-014, WB-016, WB-017 | Vertical-slice QA and bug bash | All critical paths repeatable; issues logged and prioritized |
| WB-020 | P1 | TODO | WB-019 | Performance profiling and budget | Profile representative scene; part/physics budget documented |
| WB-021 | P1 | TODO | WB-019, WB-020 | Package playable vertical slice | Clean launch instructions, known issues, build artifact process |
| WB-022 | P2 | TODO | WB-021 | Add NPC visitor reactions | Lightweight capped visitor behavior and feedback |
| WB-023 | P2 | TODO | WB-022 | Add themed zone progression | Optional unlocks; Creative remains unrestricted |
| WB-024 | P2 | TODO | WB-021 | Explore invite-only co-op design | Separate proposal, abuse controls, replication architecture; no implementation yet |
| WB-025 | P2 | TODO | WB-021 | Curated blueprint sharing design | Privacy, moderation, reporting and content controls specified |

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
- **Blockers / follow-up:**
  - Windows is the target platform but validation here runs on Linux headless; rendering, input-device and Windows export checks need a Windows machine with Godot 4.7.2.
  - Use Godot 4.7.x locally so the project file and imports stay consistent. Opening the project in the editor will add `config/features=PackedStringArray("4.7", ...)` to `project.godot`; commit that change.

## Current focus
WB-002 (folders, service boundaries, naming) and WB-003 (InputMap), both unblocked by WB-001.
