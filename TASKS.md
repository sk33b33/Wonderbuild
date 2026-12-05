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
| WB-001 | P0 | TODO | — | Audit repo and establish Godot project baseline | Engine version, repo status, launch/build validation documented; no existing work overwritten |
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

## Current focus
WB-001 only. Audit and baseline before coding.
