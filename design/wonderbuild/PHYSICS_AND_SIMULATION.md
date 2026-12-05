# Physics and Simulation

## Goals
Simulation should feel delightful, readable, and stable—not like a harsh engineering exam. Use believable cause/effect but tune for fun and accessibility.

## MVP physics
- gravity
- rigid-body collision
- structural connections
- wheels and simple cart movement
- ramps and momentum
- basic mass differences
- reset to pre-test snapshot

## Later systems
- structural stress / break thresholds
- wind zones
- buoyancy
- motors and hinges
- spring suspension
- simple electrical/power routing
- chain reactions and dominoes

## Simulation controls
Start, pause, slow motion (0.5x), reset, camera follow, results.
Entering simulation locks build editing. On exit, ask whether to keep a successful result or restore build snapshot; default should preserve build.

## Stability strategy
- Keep first structural model simplified; do not promise real-world engineering accuracy.
- Use bounded part counts and active-body limits.
- Prefer explicit connection constraints over arbitrary mesh welding.
- Make stress visualization optional and understandable.
- Avoid catastrophic, noisy or visually overwhelming effects by default.
- Add deterministic challenge checks where possible.

## Challenge evaluation
Objectives should be readable and multi-path:
- cart reaches target
- bridge remains connected for N seconds
- lift reaches platform
- visitors can traverse path
Use goal triggers and tolerances, not fragile pixel-perfect conditions.

## Safety / tone
Destruction is playful, non-graphic, and reversible. No real-world hazardous instructions or realistic weapon construction. The game focuses on harmless machines, structures, rides, and experiments.
