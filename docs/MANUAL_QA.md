# Manual QA on devices

Automated tests run headless on Linux. These steps cover what they can't: real touch, controllers, Windows,
and how things look in the Mobile renderer. Run them with Godot 4.5.1. Record the date, device and result
in `PROGRESS.md`.

## M1 build loop (WB-005 to WB-011)

Do each block three times: once with mouse and keyboard, once with a controller, once on an Android phone.

1. Launch. Walk to the open ground in front of the gap. Enter build mode (Build button, B, or Y).
2. Pick **Block**. Check the see-through preview follows the aim, and the status line says "Can place: Block".
3. Place a block. Place a second one on top: the status says "(connects)" and it sits exactly on the first.
4. Aim so a new block would poke into the first one with the grid off (Grid button / G / L3). The preview
   turns orange and the status reads "Can't place here: Overlaps the block." Pressing Place does nothing.
5. Turn the preview with Turn left/right (Q/E, LB/RB). Change the step with the Turn button: 15°, 45°, 90°.
6. Switch to Select (Tool button / Tab / LT). Select a block: it glows, and the status names it with its connection count.
7. Move it (Move / M / place again on the selected part), drop it somewhere else, then Undo: it returns.
8. Copy it (Copy / C / R3), place the copy. Delete a part, then Undo: it comes back.
9. Build a cart: Cart chassis, then aim a Wheel at the chassis side next to a wheel mount. It snaps on.
   Aim a wheel at a block: "Wheels attach to the wheel mounts on a cart chassis."
10. Leave build mode (Done / Esc / B until it exits). Every part is still there.

Phone-only checks: buttons are easy to hit with a thumb; the joystick and camera drag still work in build mode
outside the buttons; a quick tap moves the aim but a drag doesn't; nothing gets stuck after switching apps.

## M2 test and persist (WB-012 to WB-016)

Again with mouse and keyboard, a controller, and an Android phone.

1. Build four Panels across the gap between the banks (or any bridge). Press Test (T / Back).
   The build tools lock, the cart drives off the west bank, and the top line shows the objective.
2. Pause (Pause button / P / Start): everything stops. Resume. Turn on Slow motion (button / L / X), then off.
3. The cart reaches the flag: "The cart made it across!". Stop test: the bridge is exactly where it was.
4. Delete one panel, test again: the cart falls, the message is friendly and shows a tip. Stop test: nothing lost.
5. Open Saves (Saves button, or P / Start outside a test). Save to Slot 1. Change the build, Load Slot 1,
   then Undo: the changed build is back. With a controller, move through the menu with the D-pad only.
6. Close the app (or switch away on Android and swipe it closed), reopen: the build is restored from the autosave.

Phone-only checks: the test buttons don't cover the cart's path; slow motion and pause feel right; switching
apps during a test and coming back leaves the game in a sensible state; the frame rate stays smooth while the cart drives.
