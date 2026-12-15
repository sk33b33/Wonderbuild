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
5. Open Saves (Saves button, or Menu → Saves). Save to Slot 1. Change the build, Load Slot 1,
   then Undo: the changed build is back. With a controller, move through the menu with the D-pad only.
6. Close the app (or switch away on Android and swipe it closed), reopen: the build is restored from the autosave.

Phone-only checks: the test buttons don't cover the cart's path; slow motion and pause feel right; switching
apps during a test and coming back leaves the game in a sensible state; the frame rate stays smooth while the cart drives.

## M3 tutorial, help and settings (WB-017, WB-018)

Clear the game's data first (Android: app info → clear storage; Windows: delete `%APPDATA%/Godot/app_userdata/WonderBuild`).

1. Launch: the tutorial appears. Its text names the right buttons for keyboard, then for a controller after
   pressing a pad button, and on the phone says "tap".
2. Follow it: build, place, place a second part touching the first, undo, test, stop the test. Each step moves on.
   The closing message goes away when you carry on.
3. Restart the game: the tutorial doesn't come back. Menu → Restart tutorial brings it back. Hide tips, Show tips, Skip
   (on screen, and from the Menu with a controller only).
4. Menu → Settings: step Interface size up to 150%. Build mode still fits: nothing off screen, columns scroll, the
   status line readable. Turn on High contrast: every panel and button changes. Back to 100%.
5. Rebind Jump to another key and to another pad button; try a key that's already used (it is refused and says why).
   Restart: the new bindings are kept and Controls and help shows them. Reset all settings.
6. Look speed, invert, click-to-toggle mouse look and camera distance change the camera straight away.

Phone-only checks: Interface size makes the touch buttons and joystick bigger; the tutorial box never blocks a
button you need; sliders are easy to drag with a thumb; settings survive closing the app from the app switcher.

## M4 sound, challenges, visitors and themes (WB-022 to WB-028)
Phone first (sound and touch matter most there), then Windows.
1. Sound: place a part (knock), place one touching another (snap), undo, start a test (rising tones, cart purr),
   let it fail (gentle tones, no buzzer), succeed (chime). Nothing should be too loud or harsh; note any that are.
   Settings → Sound: each slider changes its kind of sound; Captions shows sounds as text at the bottom.
2. Menu → Challenges: play each challenge. The long crossing (river with a pillar), Up to the lookout (build a way
   up), Delivery run (build a chassis with four wheels on the lane; the test cart pushes it). Finished ones say Done.
3. During a test the camera follows the cart and can still be turned; your character waits. Settings → Camera →
   follow off gives the free camera back.
4. Build something and wait: visitors walk over (at most three), say something kind, cheer after tests and leave.
   Settings → World turns them off. Check the phone stays smooth with three visitors and a test running.
5. Finish *Bridge the gap*: a notice says Waterway was added and decorations appear by the north shore.
   Menu → Island themes hides and shows them.
6. Interface size 150% on the phone: the tutorial box is small (one Hide button beside the text).

## M5 look and feel (WB-029 to WB-033)
On the phone, and on Windows if you have it:
1. The island: colours look clean and bright (not grey or washed out), shadows fall to the back-right of things,
   grass has soft tiles, cliffs show layered soil, a sand beach runs round the edge, the sea is turquoise near the
   beach with foam and slow ripples. No grey band on the horizon.
2. Walk off the edge: you land on the beach. Walk into the sea: you come back to the start.
3. Settings → Reduced motion on: the sea stops moving.
4. Place one of each part: edges are soft, beams look like painted wood, the wheel has a round tyre and yellow
   hub. The ramp's thin end touches the ground. The preview is still see-through blue/orange.
5. Walk around: the builder swings arms and legs; with Reduced motion on they stay still. Start a test: the cart
   has headlights and a pennant.
6. Menus: navy panels, cream buttons that look pressed when tapped, yellow titles. Settings switches are easy to
   read on and off. With a controller, the yellow focus ring is fully visible on every button, including the top
   one. Clear island turns coral after the first press. High contrast still turns everything black and white.
7. Build mode: each part in the palette has a small picture; the chosen one is yellow and starts with ">".
8. Note anything that looks too bright, too dark, flickers in the distance, or makes the phone warm or slow.
9. The island: trees and bushes along the edges and behind the banks, flowers and grass in patches, stepping stones
   from the start, small islands and clouds on the horizon. You can't walk through trees, bushes or big rocks; a part
   can't be placed into them. Leaves and the goal flag sway gently; with Reduced motion on they stay still.
10. Place a part: it pops and puffs dust (yellow when it snaps on). Delete one: a small puff. Solve a challenge:
    confetti over the flag. With Reduced motion on: none of these.
11. With 200 parts placed (or a big build), turn around slowly: note any stutter or heat compared with before.
12. Parts are now drawn in batches. Build a bridge and a tower, then: select a part (it glows), move it (it follows the
    aim, the others stay put), delete and undo, run a test and stop it. Nothing should flicker, vanish, appear at the
    wrong place or keep the wrong colour. Note if a big build still stutters, in build mode and during a test.
13. Look up and around: clouds creep across the sky, a few white seagulls circle beyond the island flapping their
    wings, the sea has small sparkles, the grass has soft light and dark patches. Start a test: the cart puffs dust
    from its rear wheels. With Reduced motion on: clouds still, no gulls, no dust, sea still. Note anything that looks
    noisy, flickers in the distance or makes the phone warm.
14. Start the game fresh: the studio, Godot and Claude logos each fade in and out by themselves (about 3 s each),
    then the WonderBuild picture shows with "Tap to start". Tap during a logo: it skips just that one logo (not two).
    Tap on the title: a click sounds, the picture fades, and the island appears with the tutorial for new players.
    Check on a tall phone that the title logo is not cropped and the "Tap to start" plate is easy to see and hit
    nothing else. With a keyboard ("Click or press any key") and a controller ("Press any button") the wording
    changes. With Reduced motion on: fades are quicker and the prompt does not pulse. Note any slide that feels too
    long or too short. The studio logo should be small and centred on black; the Claude slide is the dark Claude splash with the orange mark and white name, with no watermark in the top-left corner.
15. Build an APK (`tools/export.sh`) and install it: the launcher shows the WONDERBUILD logo and cart icon on blue, also with
    a round or squircle launcher shape (nothing important cut off). Note if it looks blurry or cropped.
16. Menu -> Settings -> World -> Time of day: tap it to go Day, Golden hour, Dusk. Golden hour has a warm low sun and
    orange horizon, Dusk a pink sky and cooler light. It should stay easy to see what you build in all three, and
    the choice should still be there after closing the game. Menu -> Settings -> Reset all settings returns to Day.
17. Look closely at parts: little bolt heads in the corners, a thin line round big flat faces, dark stripes along
    the bottom of yellow blocks, and tyres with tread and soft spokes that you can see turning. Note anything that
    looks noisy or shimmers from far away.
18. Build a big tower (50+ parts on the ground) and press Test: the tower stays drawn and nothing flickers or
    vanishes when the test starts or ends. Note FPS and heat as in step 13.
