# Controls (WB-003)

Default bindings live in Project Settings → Input Map and listen to every device. Gameplay only reads these
actions. Players can rebind every action below (one keyboard/mouse and one controller binding each) in
Menu → Settings → Controls; changes are saved in `user://settings.cfg`. Menu actions (ui_*) are fixed.

| Action | Keyboard / mouse | Controller | Touch (Android) |
|---|---|---|---|
| move_forward / back / left / right | W A S D, arrow keys | Left stick | Left-half virtual joystick |
| look_left / right / up / down | Hold right mouse button + move (`camera_orbit`) | Right stick | Drag on right half |
| jump | Space | A / Cross | Jump button (bottom right) |
| build_toggle | B | Y / Triangle | Build / Done buttons |
| build_place | Left mouse | Right trigger | Tap to aim, then Place (Select tool: tap selects) |
| build_cancel | Esc | B / Circle | Done (cancel = end move, then clear selection, then leave build mode) |
| build_rotate_left / right | Q / E | LB / RB | Turn left / Turn right |
| build_delete | Delete, X | X / Square | Delete |
| build_undo / build_redo | Ctrl+Z / Ctrl+Y, Ctrl+Shift+Z | D-pad left / right | Undo / Redo |
| build_prev_part / next_part | [ / ] | D-pad up / down | Palette buttons |
| build_snap_toggle | G | Left stick click | Grid button |
| build_tool_toggle (Place / Select) | Tab | Left trigger | Tool button |
| build_move | M (or click the selected part again) | Right trigger on the selected part | Move |
| build_duplicate | C | Right stick click | Copy |
| rotation step 15° / 45° / 90° | Turn button | — | Turn button |
| simulate_toggle (start / stop a test) | T | Back / Select | Test / Stop test buttons |
| pause_menu (pause a test; otherwise open the Menu) | P | Start | Pause / Resume, Menu buttons |
| sim_slow_motion (during a test) | L | X / Square | Slow motion button |
| ui_accept / ui_cancel (menus) | Enter, Space / Esc | A / B | Tap |

All build actions go through `BuildController.perform()`, whether they come from a key, a pad button or a HUD
button, so every input method does exactly the same thing. HUD buttons never take focus, so a controller keeps
its own bindings. Controller and touch aim with a crosshair placed slightly above the screen centre; the mouse
aims with the cursor; on touch a quick tap moves the aim (and selects in the Select tool).

During a test the build tools are locked and the bottom bar shows Pause, Slow motion and Stop test. Stopping the
test always puts the build back exactly as it was. The Saves menu takes focus: move between buttons with the
D-pad or arrow keys, A / Enter to choose, B / Esc / Start to close; the player doesn't move while it is open.

The Menu has Saves, Settings, Controls and help, and the tutorial options (replay, hide/show tips, skip), so a
controller can reach everything the touch buttons can. In menus: arrows / D-pad to move, Enter / A to choose,
left/right on a slider to change it, Esc / B / Start to go back one menu. When rebinding, press the new key or
button; Esc cancels a keyboard rebind, and a controller rebind cancels by itself after 5 seconds.

Tutorial and help text names the buttons for the device you used last (touch, keyboard and mouse, or
controller), using your current bindings.
