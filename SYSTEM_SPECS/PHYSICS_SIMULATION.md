# Physics and Test Mode Specification

## MVP
Gravity, rigid body collisions, fixed structural links, ramps, simple cart, goal trigger, pause, reset, slow motion if robust.

## State transitions
Build → Test: capture snapshot, disable edit tools, enable physics.
Test → Pause: freeze simulation.
Test/Pause → Build: restore snapshot by default; optional keep-result prompt only if implemented safely.

## Test loop
Capture build state → simulate → evaluate goal → show result and hint → reset or return to build.

## Constraints
- Explicit physics part budget.
- Simple collision shapes.
- No per-part polling if signals or central evaluation suffice.
- Never claim real-world structural accuracy.
- Reset must be deterministic enough for repeatable QA.
- Destruction is optional, restrained, non-graphic and reversible.
