# Phase 02 — Simulation

## Goal
Build a predictable test mode and first bridge/cart challenge.

## Tasks
- [ ] Save build snapshot on simulation entry.
- [ ] Lock build tools during simulation.
- [ ] Enable physics on eligible parts.
- [ ] Implement simple cart prefab and control/test behavior.
- [ ] Add challenge goal trigger and evaluator.
- [ ] Implement pause, slow motion, reset.
- [ ] Restore or retain structure according to explicit player choice.
- [ ] Add results UI with hint.

## Acceptance criteria
- Bridge challenge can be completed in multiple plausible ways.
- Reset restores pre-test build exactly.
- Simulation state cannot accidentally delete/edit parts.
- No major physics runaway in bounded test scene.
