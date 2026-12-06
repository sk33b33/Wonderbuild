# Known issues — 0.1.0 vertical slice and later changes

**Hardware.** Everything is tested automatically in a Linux container. The owner played 0.1.0 on an Android phone
and in the Godot editor and reported it "seems fine" (2026-12-06, no device details or numbers yet). Not yet
checked: Windows, a real controller, and the numbers in `docs/PERFORMANCE.md` → Device checks.

## Gameplay and feel
- Bridges don't bend or break: there is no stress model. This is game physics, not real engineering.
- The test cart drives itself; you can't drive it.
- Parts built for one challenge stay when you pick another, and can overlap the new challenge's ground. Nothing
  breaks; move or delete them.
- Player-built carts have no motors yet, so in Delivery run the test cart pushes your cart.
- Physics tuning (cart, friction, wheel hinges) was only checked on the test machine.

## Interface
- No music yet (the Music volume slider has nothing to play). Sound levels were not checked by ear on a phone.
- Reduced motion only affects how the character turns (there are no camera shakes or effects yet).
- In the compact tutorial layout (big interface on a short screen) Skip tutorial is only in the menu.
- Esc can't be chosen as a new key, because it cancels rebinding (Reset all settings brings back the defaults).
- Saves can't be named or deleted in the menu yet.

## Performance
- 200 loose parts falling at once may be heavy on a low-end phone (see `docs/PERFORMANCE.md`).
- Starting a test with a full island causes a short hitch (about 40 ms on the test machine).

## Builds
- The Windows .exe isn't code-signed, so SmartScreen warns.
- The Android build is arm64 only and signed with a debug key; a release build needs your own keystore
  (`docs/BUILDING.md`).
