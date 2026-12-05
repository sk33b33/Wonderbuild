# WONDERBUILD — Claude Code Game Development Kit

A complete concept and implementation planning kit for an all-ages, PC-first construction sandbox built with Unreal Engine 5.

## Vision
WonderBuild is a welcoming, playful construction sandbox where players build imaginative structures and machines, bring them to life with approachable physics, and share or challenge their creations. The game combines creative freedom, engineering puzzles, physics playgrounds, and a living world without punishing experimentation.

## Package contents
- `GAME_CONCEPT.md` — vision, audience, pillars, loop, modes, feature design
- `TECHNICAL_ARCHITECTURE.md` — Unreal Engine architecture and subsystem boundaries
- `BUILDING_SYSTEM.md` — modular construction, snapping, placement, editing, persistence
- `PHYSICS_AND_SIMULATION.md` — approachable physics and safe simulation scope
- `UX_ACCESSIBILITY.md` — all-ages UX, accessibility, controls, onboarding
- `CONTENT_AND_PROGRESSION.md` — world progression, unlocks, challenges, economy
- `ROADMAP.md` — milestones and vertical-slice plan
- `PROJECT_STRUCTURE.md` — suggested UE project layout
- `CLAUDE.md` — repository-wide instructions for Claude Code
- `.claude/agents/` — focused specialist agent definitions
- `.claude/skills/` — repeatable workflow skills
- `plans/` — phased implementation plans and acceptance criteria
- `prompts/` — useful Claude Code task prompts
- `docs/DECISIONS.md` — initial architecture decisions
- `docs/RISK_REGISTER.md` — risks and mitigation strategies

## Recommended first milestone
Do not attempt the whole game at once. Build a small, polished vertical slice:
1. One sandbox island
2. A third-person player and camera
3. A construction palette with 8 modular parts
4. Grid snapping, rotate, delete, undo
5. A simple bridge challenge
6. A vehicle test cart
7. Save/load one player-built structure
8. A clear, friendly UI and controller support

## Use with Claude Code
1. Extract this ZIP into a clean project repository.
2. Install Unreal Engine 5 and create/open the project.
3. Keep this kit at the repository root.
4. Start Claude Code in the repository.
5. Ask it to read `CLAUDE.md`, `GAME_CONCEPT.md`, `TECHNICAL_ARCHITECTURE.md`, and `plans/PHASE_00_FOUNDATION.md`.
6. Work in small tasks and require tests/build validation where feasible.

This kit is a planning and scaffolding package, not a prebuilt Unreal project or finished game. Claude Code should create and modify project files in your actual UE workspace.
