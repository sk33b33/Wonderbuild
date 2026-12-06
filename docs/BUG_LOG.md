# Bug log (WB-019 vertical-slice bug bash)

Priorities: **P0** breaks the build, loses work or traps the player; **P1** wrong behaviour a player will
meet; **P2** polish or rare. Status: OPEN, FIXED (with the regression test), WONTFIX (with the reason).

How bugs were hunted (2026-12-06, Godot 4.5.1, Linux headless + Xvfb screenshots):
- every item of `docs/QA_CHECKLIST.md` traced to an automated test (see the checklist);
- `tests/test_bug_bash.gd`: off-the-happy-path cases a player could try;
- `tests/test_soak.gd` / `tests/soak.gd`: seeded random play sessions mixing build actions, tests, pause,
  slow motion, menus, saves, loads and settings, checking after every step that the game is sane (no test
  bodies outside a test, no hidden parts, one menu at most and matching mode, player controls match the
  mode, selection valid, normal time scale, part budget kept);
- screenshots at 100%, 130% and 150% interface size (M3 part 1).

| ID | Pri | Status | Found by | Summary | Fix / test |
|---|---|---|---|---|---|
| BUG-001 | P0 | FIXED | bug bash | Pressing Build (B / Y) during a test switched to build mode without stopping the test: the test copies and cart kept running, the real parts stayed hidden and out of physics. | `BuildController` ignores the build key during a test; `SimulationController` now resets the build if test mode is left any other way. `test_build_actions_do_nothing_during_a_test`, `test_leaving_test_mode_any_other_way_still_resets` |
| BUG-002 | P1 | FIXED | soak | Build key (B / Y) and other buttons still worked behind an open menu: build mode started with the menu still on screen. | Build toggle ignored in UI focus; open menus swallow button input they don't use. `test_build_key_does_nothing_behind_a_menu` |
| BUG-003 | P2 | FIXED | soak | `SimulationController.set_slow_motion(true)` worked outside a test (only reachable from code; the key and button already checked). | Ignored unless testing. Soak invariant "slow motion outside a test". |
| BUG-004 | P1 | FIXED | screenshots | At 130% / 150% interface size the part palette ran off screen and the tutorial covered build buttons. | HUD lays itself out from the screen size; columns scroll. `test_large_interface_still_fits` |
| BUG-005 | P2 | FIXED | screenshots | Key names like "BracketRight" in tutorial and help text. | Friendly names in `InputRemap.KEY_NAMES`. |
| BUG-006 | P2 | OPEN | review | A part can be placed where the player stands. The player is pushed out (tested), but it can be a surprise. | Consider refusing placements that overlap the player, with a reason. |
| BUG-007 | P2 | OPEN | review | During a test the player can still walk around and stand on the bridge; the cart passes through them (it doesn't collide with the player layer). Harmless but looks odd. | Decide with design: keep (free camera while watching) or follow-the-cart camera. |
| BUG-008 | P2 | OPEN | screenshots | On a 16:9 screen at 150% the tutorial box covers part of the view. | Hide tips works; consider a compact tutorial layout. |

Checked and fine (no bug): empty-build test; start and stop in the same frame; actions during a test change
nothing; starting a test mid-move keeps the part where it was; app pause during a test saves the real build,
not the falling copies; quitting mid-test in slow motion restores normal time; loading with a selection and
undoing the load; damaged autosave on start; rebinding Test moves it to the new key only; full 200-part build
tests and resets exactly.
