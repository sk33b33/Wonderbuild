---
name: physics-feature
description: "WonderBuild: plan and implement a physics/simulation feature with bounded scope, build/simulate separation, reset-to-snapshot and repeat-run tests."
user-invocable: true
---
# Physics Feature Skill

1. State the intended player-facing sensation and readable feedback.
2. Define physics scope and explicit limits/part budget.
3. Keep build-mode and simulation-mode responsibilities separate.
4. Test normal, edge, reset, and repeated-run behavior.
5. Avoid expensive per-part Tick where possible.
6. Profile representative scene.
7. Confirm reset restores the pre-test snapshot.
8. Document that simulation is game-like, not engineering-certified.
