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
| BUG-006 | P2 | FIXED | review | A part can be placed where the player stands. The player is pushed out (tested), but it can be a surprise. | The overlap check includes the player: "That's where you are standing. Step aside first." `test_bug_006_placing_inside_the_player_is_refused_with_a_reason` |
| BUG-007 | P2 | FIXED | review | During a test the player can still walk around and stand on the bridge; the cart passes through them (it doesn't collide with the player layer). Harmless but looks odd. | Follow-the-cart camera during tests: the camera follows the cart (or the player's cart in Delivery run) and can still be turned; the character waits, hidden. Settings → Camera → "Camera follows the cart during tests" turns it off for the old free camera. `test_bug_007_camera_follows_the_cart_and_the_player_waits` |
| BUG-008 | P2 | FIXED | screenshots | On a 16:9 screen at 150% the tutorial box covers part of the view. | Compact layout when the box would take over 30% of the free height: no step counter, smaller text, one small Hide / OK button beside the text (Skip stays in the menu). At 150% on 1280×720 it went from about half the free height (105 px) to a third (72 px, two lines). `test_bug_008_tutorial_goes_compact_on_a_crowded_screen` |
| BUG-009 | P1 | FIXED | owner, Android | Placing parts on Android: the part "glitched" and wasn't centred on the crosshair while moving the crosshair. | Three causes fixed: (1) the preview updated only on physics ticks (60/s), so on phones drawing at 90/120 Hz, or unevenly at 60, it lagged and juddered behind the camera; it now updates every drawn frame. (2) Near another part the preview flipped between snapping to a connector and not (or between two connectors) at the edge of the 0.75 m snap range; a held snap is now kept until the aim is 1 m away. (3) The centred crosshair didn't follow screen or interface-size changes; it now does, and a tapped one keeps its place. By design the part's *base* sits at the crosshair, the grid (0.5 m) can shift it up to 0.25 m, and a connector snap places it beside the part it joins. `test_bug_009_*` (2 tests). Needs the owner to confirm on the phone. |
| BUG-010 | P1 | FIXED | owner, Android | "There's no reset button for the stage or tutorial." On a phone the game menu was taller than the screen, so Replay tutorial and Skip tutorial sat below the bottom edge (Skip at 654 px of 648 visible at 100%; Replay at 518 of 432 at 150%). There was also no way to clear the whole build or start the challenges again. | Every menu now scrolls inside the screen. Game menu: **Restart tutorial** (renamed from Replay tutorial) and **Clear island**, which asks first (press twice) and can be undone with Undo. Challenges: **Start over** clears Done marks and themes added by challenges after asking; the current challenge stays. `tests/test_resets.gd` (4 tests). Needs the owner to confirm on the phone. |

Checked and fine (no bug): empty-build test; start and stop in the same frame; actions during a test change
nothing; starting a test mid-move keeps the part where it was; app pause during a test saves the real build,
not the falling copies; quitting mid-test in slow motion restores normal time; loading with a selection and
undoing the load; damaged autosave on start; rebinding Test moves it to the new key only; full 200-part build
tests and resets exactly.
