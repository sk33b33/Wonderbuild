# Changelog

## Unreleased
- **Start-up:** the Claude slide is now the dark Claude splash picture, with its corner watermark removed.
- **Time of day:** Settings -> World has a Time of day button: Day, Golden hour (warm low sun) or Dusk (pink sky).
  It is remembered and "Reset all settings" brings the day back.
- **Detail:** parts have bolt heads and thin panel lines, blocks have hazard stripes along the bottom, and tyres
  have tread and spokes.
- **Speed:** during a test, parts that stay put are drawn together instead of one by one.
- **App icon:** the game and the Android app now use an icon made from the WonderBuild title picture (the WONDERBUILD logo
  over the cart and bridge, on sky blue), with adaptive icon layers for newer Android phones.
- **Start-up:** the studio logo is small and centred; the Claude slide is plain white with no haze.
- **Start-up:** three logo slides (studio, Godot, Claude) fade in and out, then the WonderBuild title picture waits
  for "Tap to start" (or click, key or button). Any press skips a slide. Reduced motion makes the fades shorter and
  stops the prompt pulsing.
- **Life:** clouds drift across the sky, seagulls circle the island, the sea sparkles in the sun, the grass has
  patches and speckle up close, and the test cart kicks up dust. Reduced motion stills all of it.
- **Detail:** trees, bushes, rocks and patches of flowers and grass round the island, stepping stones, small islands
  and clouds on the horizon, and a chequered goal flag that waves. Placed parts pop with a little puff of dust (yellow
  when they snap), and solving a challenge throws confetti. Reduced motion stills all of it.
- **Look:** brighter, cleaner colours; a soft-edged island with grassy tiles and layered soil, a sandy beach you can
  walk on, and a turquoise sea with foam and gentle ripples (still with Reduced motion).
- **Interface:** navy panels with cream buttons that press down, yellow for what's selected, clear on/off switches,
  and a picture of each part in the palette. High contrast is unchanged.
- **Toys:** parts have soft rounded edges and a toy finish, wheels have real tyres, the test cart has lights and a
  pennant, and you're now a little builder in a hard hat who walks properly. Visitors got faces and hats.
- **Sound:** original sound effects for building, undo/redo, tests, results and buttons, made for this project;
  the cart purrs while it drives. Try-again sounds are gentle. Volume sliders work per kind of sound.
- **Challenges:** three new ones (The long crossing, Up to the lookout, Delivery run) and Menu → Challenges to
  pick any challenge at any time. Finished challenges are marked done and remembered.
- **Visitors:** up to three friendly visitors stroll over to look at your build, say something kind, cheer your
  tests and wander off. Settings → World turns them off; reduced motion stops their hopping.
- **Island themes:** five decorated areas. Meadowworks is there from the start; finishing challenges adds Waterway,
  Festival Park, SkyFoundry and Geargarden. Show or hide each in Menu → Island themes. Nothing in building is locked.
- **Designs (no code):** invite-only co-op proposal and curated blueprint sharing design in `docs/design/`.
- **Resets:** Menu → Restart tutorial and Menu → Clear island (asks first, Undo brings it back); Challenges → Start over
  clears Done marks. Menus scroll on small screens, so nothing sits off the bottom edge any more (BUG-010).
- **Fixes:** the part preview no longer judders or flickers while aiming on phones (BUG-009); parts can't be placed inside your character any more (BUG-006); during tests the camera follows the
  cart and your character waits (BUG-007, can be turned off in Settings); the tutorial box is compact on crowded
  screens (BUG-008).
- **Captions:** Settings → Sound → Captions shows every meaningful sound as short text.

## 0.1.0 — vertical slice (2026-12-06)
First playable slice, built with Godot 4.5.1 for Android and Windows.

- **Explore:** third-person character on a test island with a gap between two banks; touch joystick and look
  drag, keyboard and mouse, or controller.
- **Build:** 8 parts (block, beam, long beam, panel, ramp, pillar, wheel, cart chassis); preview that says why a
  part doesn't fit; grid, surface and connector snapping; place, select, move, rotate, copy, delete; automatic
  connections; undo and redo.
- **Test:** run physics on a copy of your build. A test cart drives toward the flag in the "Bridge the gap"
  challenge, with friendly results and hints. Pause and slow motion. Stopping always gives your build back exactly.
- **Saves:** 3 slots plus autosave, safe writes with a backup, damaged files handled, loading can be undone.
- **Help:** 7-step first-build tutorial (skip, hide, replay), controls and help screen, game menu.
- **Settings:** interface size 80–150%, high contrast, reduced motion, camera options, volumes, and rebinding for
  keyboard/mouse and controller.
- **Quality:** 67 automated tests, random play sessions, a bug log and a performance budget.

Known issues: `docs/KNOWN_ISSUES.md`.
