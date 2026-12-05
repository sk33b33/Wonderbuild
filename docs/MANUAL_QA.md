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
