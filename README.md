# WonderBuild

An all-ages, PC-first construction sandbox for Unreal Engine 5. Players build
imaginative structures and machines, bring them to life with approachable
physics, and share or challenge their creations.

## Where things are
- `design/wonderbuild/` holds the design kit: concept, architecture, building
  system, physics, UX/accessibility, progression, roadmap, phase plans
  (`plans/`), prompts (`prompts/`), decisions and risks (`docs/`).
- `CLAUDE.md` holds the Claude Code instructions: the studio framework plus the
  WonderBuild rules.
- `.claude/` holds the agents, skills, hooks and rules from
  [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
  v1.3.0 (MIT), plus the WonderBuild agents and skills.
- `docs/CCGS-README.md` is the framework's own guide.

## Getting started
1. Install Unreal Engine 5 and create the project at the repo root
   (`WonderBuild.uproject`, `Source/`, `Content/`).
2. Open Claude Code at the repo root and run `/setup-engine unreal <your UE version>`.
3. Then run `/start`, or use `design/wonderbuild/prompts/START_HERE.md` to begin Phase 00.
