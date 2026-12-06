# Known issues — 0.1.0 vertical slice

**Not yet checked on real hardware.** Everything was tested automatically in a Linux container. Nobody has yet
played it on an Android phone, on Windows, with a real controller or with real touch. Steps:
`docs/MANUAL_QA.md`, then `docs/PERFORMANCE.md` → Device checks.

## Gameplay and feel
- Bridges don't bend or break: there is no stress model. This is game physics, not real engineering.
- The test cart drives itself; you can't drive it.
- During a test you can still walk around, and the cart passes through you (BUG-007).
- A part can be placed where you're standing; you get pushed out of it (BUG-006).
- Physics tuning (cart, friction, wheel hinges) was only checked on the test machine.

## Interface
- No sounds yet, so the volume sliders have nothing to play and there are no captions yet.
- Reduced motion only affects how the character turns (there are no camera shakes or effects yet).
- On a 16:9 screen at 150% interface size the tutorial box covers part of the view; Hide tips moves it (BUG-008).
- Esc can't be chosen as a new key, because it cancels rebinding (Reset all settings brings back the defaults).
- Saves can't be named or deleted in the menu yet.

## Performance
- 200 loose parts falling at once may be heavy on a low-end phone (see `docs/PERFORMANCE.md`).
- Starting a test with a full island causes a short hitch (about 40 ms on the test machine).

## Builds
- The Windows .exe isn't code-signed, so SmartScreen warns.
- The Android build is arm64 only and signed with a debug key; a release build needs your own keystore
  (`docs/BUILDING.md`).
