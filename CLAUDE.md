# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: [CHOOSE: Web / Godot 4 / Unity / Unreal Engine 5]
- **Language**: [CHOOSE: TypeScript / GDScript / C# / C++ / Blueprint]
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Project Structure

@.claude/docs/directory-structure.md

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line under this comment is engine-specific,
     and there is none until an engine is set. /setup-engine, the grow's record
     step and /project-settings (engine.name) write
     @docs/engine-reference/<engine>/VERSION.md here for the chosen engine. Skills
     that need the pinned version read that file on demand either way. -->


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Coordination Rules

@.claude/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Coding Standards

@.claude/docs/coding-standards.md

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)

---

# WonderBuild — Project Instructions

This repository is **WonderBuild**: an all-ages, PC-first construction sandbox in
**Unreal Engine 5** (C++ and Blueprints). The framework above (Claude Code Game
Studios) gives the process; the WonderBuild design kit in `design/wonderbuild/`
is the spec. Where they differ, the WonderBuild rules below win for this game.

## First actions
1. Read `design/wonderbuild/README.md`, `GAME_CONCEPT.md`, `TECHNICAL_ARCHITECTURE.md`,
   `BUILDING_SYSTEM.md` and the current phase plan in `design/wonderbuild/plans/`.
2. If `project.yaml` has no engine yet, run `/setup-engine unreal <version>` with
   the UE version actually installed. Don't guess a version.
3. Inspect the existing repo and Unreal project before you change anything.
4. Summarize the current state, risks and a small plan. Ask before broad
   architectural changes or new external dependencies or plugins.

## Product constraints
- PC-first Windows, keyboard/mouse and controller support.
- All-ages, welcoming, non-punitive creative sandbox.
- Creative mode stays free of timers and resource pressure.
- Physics failures are reversible and non-graphic.
- No weapon construction, realistic harmful devices, open chat, loot boxes or
  manipulative progression.
- Prioritize a playable vertical slice over feature breadth.

## Engineering rules
- Use UE5 conventions and the module boundaries in `design/wonderbuild/TECHNICAL_ARCHITECTURE.md`.
- Prefer data-driven definitions (Data Assets for parts and challenges) and reusable components.
- Avoid unnecessary Tick; use events and timers, and profile.
- Keep build-mode and simulation-mode state transitions explicit.
- Validate data and fall back gracefully on missing assets.
- Version serialized data; never silently break save compatibility.
- Use Enhanced Input. Use Chaos only where it adds value; keep first-slice physics bounded.
- Keep editor-only tools separate from runtime modules.
- Don't invent APIs: verify them against the pinned engine version.
- If UnrealBuildTool or the editor is unavailable, say validation was not
  performed. Never claim a build succeeded.

## Workflow
For each task: state the goal and acceptance criteria, inspect the relevant files,
propose a minimal plan, implement the smallest coherent change, run the
available build/tests, report changed files, validation and limitations, then
update `design/wonderbuild/plans/PROGRESS.md`.

## WonderBuild agents and skills
- Agents: `gameplay-architect`, `building-systems`, `physics-qa`,
  `ux-accessibility`, `unreal-engine-engineer` (alongside the studio's
  `unreal-specialist` and its UE sub-specialists).
- Skills: `/implement-feature`, `/physics-feature`, `/release-check`.

## Current focus
Phase 00 (Foundation), then Phase 01 (Building). No multiplayer or advanced
simulation until the vertical-slice gates in `design/wonderbuild/ROADMAP.md` pass.
