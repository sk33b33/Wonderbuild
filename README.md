# WONDERBUILD — Godot + Claude Code Production Kit

This kit is a task-driven development scaffold for building **WonderBuild**, an all-ages construction sandbox in **Godot 4.5.1**, using Claude Code.

## What this package contains
- Game design and gameplay process specification
- Godot architecture and project conventions
- Detailed subsystem specs for construction, snapping, simulation, save/load, challenges, UI, accessibility
- `CLAUDE.md` operating instructions
- Task manager (`TASKS.md`) with dependencies, priorities, acceptance criteria and status
- Progress log and milestone gates
- Specialist agents and subagents
- Reusable Claude Code skills/process workflows
- Prompt templates and QA checklists
- Proposed Godot project folder structure and starter scripts outline

## Current state: playable vertical slice 0.1.0
The kit has been built out into a working Godot 4.5.1 project (milestones M0–M3 in `TASKS.md`).
- Play it: open the folder in Godot 4.5.1 and press F5, or build it with `tools/export.sh` (`docs/BUILDING.md`).
- What's in it: `CHANGELOG.md`. What isn't right yet: `docs/KNOWN_ISSUES.md`.
- Controls: `docs/CONTROLS.md`. Checks for real devices: `docs/MANUAL_QA.md`.
- Since 0.1.0 (M4): sound and captions, four challenges with a picker, visitors, island themes. Co-op and sharing
  are designs only: `docs/design/`.

## Recommended engine
Godot 4.5.1 stable, GDScript 2.0, Mobile renderer. Android (touch) and Windows PC; touch, keyboard/mouse and controller.

## Start
1. Extract this ZIP into a new repository.
2. Install Godot 4.5.1 stable (plus Android export templates for phone builds) and Claude Code.
3. Open Claude Code from the repository root.
4. Prompt: **“Read CLAUDE.md, GAME_DESIGN.md, GODOT_ARCHITECTURE.md, TASKS.md and .claude/skills/project-orchestrator/SKILL.md. Audit the repo and begin task WB-001 only. Update TASKS.md and PROGRESS.md.”**
5. Keep Claude working one task at a time. Ask it to run Godot headless checks where available and never claim validation it did not perform.

## Scope discipline
The first playable slice is intentionally small: one test island, player movement, 8 build parts, snapping, selection/edit tools, undo/redo, physics test mode with a cart, reset, and local blueprint save/load. Multiplayer, procedural world generation, public sharing, complex fluid simulation, and user scripting are later-phase ideas.

This started as a planning and implementation kit; the vertical slice above is now implemented on top of it.
