# Performance profile and budget (WB-020)

Measured 2026-12-06 with `tests/profile.gd` on Godot 4.5.1, Linux, a 4-thread Intel Xeon 2.1 GHz cloud
machine (no GPU). Re-run it after any change to parts, physics or the HUD:

```
godot --headless --path . -s res://tests/profile.gd                    # CPU: physics frame times, one-off costs
xvfb-run godot --path . --rendering-method gl_compatibility -s res://tests/profile.gd   # adds draw-call counts
```

**What this does and doesn't tell us.** CPU numbers are real but from a server CPU; a mid-range Android phone
is expected to be roughly 2–3× slower per core (an estimate, not measured). Rendering numbers are *counts*
(draw calls, objects) from the OpenGL Compatibility renderer, not GPU time, and the Mobile renderer counts
differ somewhat. GPU cost, thermals and battery need a real phone: see "Device checks" below.

## Scenarios
- **connected:** towers of stacked blocks that all touch, so a test makes one anchored body (many links, many shapes).
- **loose:** blocks spread out in the air, so a test makes one falling body per block that all pile up (worst case for physics).
- **bridge:** the 4-panel solution of the bridge challenge (the normal case).

## Results (CPU)
Physics frame time is Godot's `TIME_PHYSICS_PROCESS` (scripts plus the physics step), as median / 95th
percentile in ms after a 60-frame warm-up, 240 frames each. The budget at 60 ticks per second is 16.7 ms for
the whole frame. 95th-percentile values jump between runs on this shared machine; medians were stable.

| Build | Parts | Test bodies | Active bodies / pairs in test | Build mode | Test | Start test (ms) | Stop + reset (ms) | Save (ms) | Load (ms) |
|---|---|---|---|---|---|---|---|---|---|
| connected | 0 | 0 | 2 / 3 | 0.62 / 0.64 | 0.58 / 0.76 | 1.1 | 0.3 | 0.6 | 0.3 |
| connected | 50 | 1 | 2 / 3 | 0.61 / 14.65 | 0.55 / 1.54 | 7.4 | 0.7 | 4.0 | 15.1 |
| connected | 100 | 1 | 2 / 3 | 0.84 / 1.38 | 0.54 / 0.57 | 15.9 | 1.1 | 6.7 | 31.1 |
| connected | 200 | 1 | 2 / 3 | 0.64 / 98.83 | 0.47 / 0.52 | 36.7 | 1.9 | 14.5 | 89.2 |
| loose | 50 | 50 | 2 / 59 | 0.72 / 5.29 | 0.71 / 1.23 | 6.0 | 0.8 | 3.1 | 4.7 |
| loose | 100 | 100 | 2 / 169 | 0.68 / 21.43 | 0.87 / 3.87 | 7.7 | 1.7 | 6.0 | 13.5 |
| loose | 200 | 200 | 149 / 472 | 0.56 / 31.60 | 2.77 / 4.56 | 14.1 | 2.7 | 8.2 | 26.2 |
| bridge | 4 | 1 | 2 / 1 | 0.76 / 59.12 | 0.57 / 0.70 | 1.4 | 0.3 | 0.8 | 1.2 |

Across three runs the medians stayed between 0.5 and 3.7 ms in every scenario.

## Results (rendering counts, build mode)
| Build | Parts | Draw calls (4-split shadows, before) | Draw calls (2-split shadows, now) | Objects (now) |
|---|---|---|---|---|
| empty island | 0 | 91 | 74 | 206 |
| connected | 100 | 491 | 248 | 380 |
| connected | 200 | 891 | 422 | 577 |
| loose | 200 | 873 | 402 | 557 |
| bridge | 4 | 103 | 82 | 214 |

**Change made from this profile:** the sun used Godot's default 4-split directional shadows, which draws every
part up to five times (about 4.4 draw calls per part). For a 40 m island, 2 splits with a 45 m shadow distance
looks the same in screenshots and halves the draw calls (about 1.7 per part).

## Look pass (WB-029, WB-030), 2026-12-07
Same profile, same machine, after the island, toy parts and builder character. Primitives are triangles drawn
(all passes); they weren't recorded before.

| Build | Parts | Draw calls (before) | Draw calls (now) | Primitives (now) |
|---|---|---|---|---|
| empty island | 0 | 74 | 89 | 12 392 |
| connected | 100 | 248 | 299 | 75 392 |
| connected | 200 | 422 | 476 | 128 538 |
| loose | 200 | 402 | 478 | 129 138 |
| bridge | 4 | 82 | 97 | 14 792 |

The builder is 15 small meshes (small ones cast no shadow) and parts use rounded meshes with two steps per
edge (three steps doubled the triangles for no visible gain at play distance). The island, beach and sea cast no
shadows. Still under 500 draw calls at the 200-part limit, but with less room: if the phone check shows draw calls
are the problem, step 2 below (one `MultiMeshInstance3D` per part type) comes first. Physics is unchanged
(collision shapes didn't change).

## World detail and build effects (WB-032, WB-033), 2026-12-08
Same profile, same machine (Compatibility renderer), after trees, flowers, far islands, clouds and the new flag.

| Build | Parts | Draw calls (WB-030) | Draw calls (now) | Primitives (WB-030) | Primitives (now) |
|---|---|---|---|---|---|
| empty island | 0 | 89 | 100 | 12 392 | 67 362 |
| connected | 100 | 299 | 310 | 75 392 | 130 362 |
| connected | 200 | 476 | 487 | 128 538 | 183 504 |
| loose | 200 | 478 | 489 | 129 138 | 184 104 |
| bridge | 4 | 97 | 108 | 14 792 | 69 762 |

All decorations are three merged meshes with one material (about 31 000 triangles): trees and rocks cast shadows
(drawn once per shadow split), flowers, grass, far islands and clouds do not. The first version drew every flower
into the shadow maps (125 000 triangles on an empty island); splitting the small things out and dropping hidden
cylinder caps brought it down to 67 000. Build effects add nothing while idle (pooled one-shot particles hide when
finished). Draw calls at 200 parts are now 11 under the budget: one `MultiMeshInstance3D` per part type (step 2
below) is the first thing to do if a phone shows draw calls are the limit.

## Batching settled parts (WB-034), 2026-12-11
Same profile and machine. `PartBatcher` draws placed parts of one kind with one `MultiMeshInstance3D` per mesh and
material (see `scripts/render/part_batcher.gd`).

| Build | Parts | Draw calls (before) | Draw calls (now) | Primitives (before) | Primitives (now) |
|---|---|---|---|---|---|
| empty island | 0 | 100 | 100 | 67 362 | 67 362 |
| connected | 50 | 191 | 103 | 94 662 | 112 362 |
| connected | 100 | 310 | 103 | 130 362 | 157 362 |
| connected | 200 | 487 | 103 | 183 504 | 247 404 |
| loose | 200 | 489 | 103 | 184 104 | 247 404 |
| bridge | 4 | 108 | 102 | 69 762 | 69 762 |

Draw calls no longer grow with the number of parts. Triangles drawn do: one batch can't be culled part by part, so
every part is drawn (and shadowed) whether or not it is on screen. That is the worst case anyway when you look at
the whole build; if a phone turns out to be vertex-bound, split the batch into map cells. Selected, moving and popping
parts and the test's copies are still drawn one by one: a test with 200 parts is still about 490 draw calls.

## Life and detail (WB-035), 2026-12-14
Draw calls at 200 parts 103 to 106 (four gulls and the clouds are five small objects, some off screen); triangles
drawn +1.6 k. Shader detail (grass speckle, sea glints) costs a few more instructions per pixel and fades out with
distance; check it on a phone with the sea filling the screen. Clouds and gull orbits are looping tweens, not scripts.

## Anchored parts in tests, time of day and part detail (WB-038 to WB-040), 2026-12-14
Anchored parts (resting on the ground or a bank, never moving in a test) stay in `PartBatcher` during a test and
their bodies keep no mesh copies. 200 blocks in 20 towers, test running, Compatibility renderer: draw calls 115 to
52. Loose parts that move are still drawn as individual copies. Time of day only changes colours and one light
(no extra objects). The part detail is in the shader (a few more instructions per pixel, faded with distance); no
extra geometry or draw calls. Check all three on a phone.

## Budget (vertical slice)
| Item | Budget | Measured here | Status |
|---|---|---|---|
| Parts per island | 200 (`ConstructionService.max_parts`, refused with a reason) | 200 tested | kept |
| Physics frame, build mode | ≤ 4 ms median on a mid-range phone | ≤ 0.9 ms (≈ 2–3 ms expected on a phone) | OK, check on device |
| Physics frame, test | ≤ 8 ms median on a mid-range phone | ≤ 3.7 ms worst case, 200 loose bodies (≈ 8–11 ms expected on a phone) | at risk for the worst case only; check on device |
| Dynamic test bodies | 200 (one per loose part at most) | 149 active / 472 pairs at 200 | kept; lower if the phone check fails |
| Draw calls, build mode | ≤ 500 | 103 at 200 parts (batched, WB-034); tests still about 490 | OK; check tests on device |
| Start test (one-off) | ≤ 100 ms on a phone | 37–49 ms at 200 parts | OK, check on device |
| Load a save (one-off) | ≤ 500 ms on a phone | 89–120 ms at 200 parts | OK |

## If a device check fails, in this order
1. Physics in tests too slow: cap dynamic test bodies (merge or freeze loose parts after they settle), or run
   physics at 30 ticks per second on low-end phones.
2. Too many draw calls: build mode is batched (WB-034) and so are anchored parts in tests (WB-038). Only moving parts are still drawn one by one.
3. Hitch when starting a test or loading: the test copies duplicate node trees, and loading recomputes links
   for each part added; both can be batched. Measure on the phone first.

Not done now: none of these are needed by the numbers we have, and the rules say profile before optimizing.

## Device checks (need a person and a phone, Godot 4.5.1, Mobile renderer)
1. Export to a mid-range Android phone (see `docs/BUILDING.md`). Turn on Debug → Monitors in the remote debugger.
2. Build the 4-panel bridge and run the test: note FPS, Physics Process time and draw calls.
3. Fill the island to 200 parts (towers, then loose parts in the air) and test again. Note the same numbers and
   whether the phone gets hot after 5 minutes.
4. Record the phone model and numbers here and in `PROGRESS.md`.
