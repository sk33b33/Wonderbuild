# Vertical Slice QA Checklist

Ticked = covered by an automated test that passes on Godot 4.5.1 headless (WB-019, 2026-12-06). Every line
names the test. "Device" items still need a person with the device: see `docs/MANUAL_QA.md`.

## Build mode
- [x] Palette selection and preview — `test_build_mode::test_enter_and_leave_build_mode`, `test_place_rotate_undo_redo_with_buttons`
- [x] Placement valid/invalid feedback includes symbol/text — `test_build_mode::test_invalid_placement_is_explained_in_text`, `test_construction::test_validation_reasons`
- [x] Grid/surface snap and rotation — `test_construction::test_surface_snap_rests_on_ground_and_snaps_to_grid`, `test_rotation_changes_footprint`
- [x] Select/move/duplicate/delete — `test_build_mode::test_select_move_copy_delete_with_controller_actions`, `test_construction::test_place_move_remove_without_lost_references`
- [x] Connector compatibility — `test_construction::test_connector_snap_and_structural_links`, `test_wheels_fit_wheel_mounts_only`
- [x] Undo/redo for edits — `test_undo_redo` (both tests)
- [x] Controller navigation and actions — `test_build_mode::test_real_input_events_toggle_build_mode`, `test_input_map::test_ui_navigation_works_with_controller`, `test_persistence::test_save_menu_with_controller_focus`, `test_settings::test_settings_menu_with_controller_and_rebinding`
- [ ] Device: real controller, real touch, Windows — `docs/MANUAL_QA.md`

## Simulation
- [x] Enter test captures state — `test_simulation::test_test_mode_locks_building_and_reset_is_exact`
- [x] Build tools locked — same, plus `test_bug_bash::test_build_actions_do_nothing_during_a_test`
- [x] Pause and resume — `test_simulation::test_pause_freezes_and_resume_continues`
- [x] Cart objective succeeds/fails gracefully — `test_simulation::test_bridge_challenge_success_and_failure_with_hints`
- [x] Reset restores exact construction — `test_simulation`, `test_bug_bash` (mid-move, after load + undo, full 200-part build, leaving test mode any other way)
- [x] Repeated test runs do not leak actors/constraints — `test_simulation::test_repeated_runs_do_not_leak`, `test_soak`
- [ ] Device: physics feel and frame rate on a mid-range phone — `docs/PERFORMANCE.md`

## Persistence
- [x] Save/load round trip — `test_persistence::test_blueprint_round_trip`
- [x] Missing part definition handled — `test_construction::test_missing_part_id_restores_as_placeholder`, `test_persistence::test_bad_data_is_rejected_or_skipped`
- [x] Corrupt file handled — `test_persistence::test_save_slots_and_safe_writes`, `test_bug_bash::test_damaged_autosave_on_start_is_survivable`
- [x] Schema version migration strategy documented — `SYSTEM_SPECS/SAVE_LOAD.md`, `BlueprintSerializer.migrate()`; newer versions refused in `test_bad_data_is_rejected_or_skipped`
- [x] Last good save preserved — `test_persistence::test_save_slots_and_safe_writes` (`.tmp` + `.bak`)
- [x] App pause/close autosaves the real build, even mid-test — `test_bug_bash::test_app_pause_during_test_saves_the_real_build`

## UX / performance
- [x] Interface style readable (contrast), switch icons, part pictures, armed buttons, focus ring not cut off — `tests/test_ui_look.gd`
- [x] World decorations cheap, out of the way, still with Reduced motion; goal flag; build pop, puffs and confetti clean up and respect Reduced motion — `tests/test_world_detail.gd`
- [x] Clouds drift, gulls circle, dust behind the cart; all off with Reduced motion — `tests/test_world_life.gd`
- [x] Placed parts drawn in batches look identical; selected, moving and popping parts draw alone; tests and reset unaffected — `tests/test_part_batching.gd`
- [x] Toy parts look their size, preview still shows, builder walk cycle and reduced motion — `tests/test_toy_look.gd`
- [x] Island look: meshes match collision, beach catches the player, sea stills with reduced motion — `tests/test_world_look.gd`
- [x] Menus fit phone screens; Clear island asks first and undoes; Start over clears progress — `tests/test_resets.gd`
- [x] Tutorial skippable/replayable — `test_tutorial::test_hide_skip_and_replay`, `test_walkthrough_teaches_place_snap_undo_test_reset`
- [x] UI scale and accessibility settings — `test_settings` (all), including `test_large_interface_still_fits`
- [x] No colour-only feedback — status text names the problem (`test_invalid_placement_is_explained_in_text`); current part has a "> " marker; results are sentences
- [x] Reduced motion/camera shake — `test_settings::test_settings_reach_the_game` (no camera shake exists yet)
- [x] Profile representative build and physics load — `tests/profile.gd`, results in `docs/PERFORMANCE.md` (CPU only; GPU needs a device)

## Robustness
- [x] Random play sessions stay consistent — `test_soak` (400 steps in the suite), `tests/soak.gd` for longer runs
- [x] Bugs found are logged with priority — `docs/BUG_LOG.md`

## M4 additions (2026-12-06)
- [x] Sounds for build, undo, tests, results and buttons; cart purr loops and pauses — `test_audio` (all)
- [x] Captions show sounds as text when turned on — `test_audio::test_captions_show_sounds_as_text_when_on`
- [x] Each new challenge can be solved and fails gently without a build — `test_challenges`
- [x] Picking a challenge keeps the build; progress survives restarts and damage — `test_challenges`
- [x] BUG-006 to BUG-008 regressions — `test_bug_bash::test_bug_006_*`, `test_bug_007_*`, `test_bug_008_*`
- [x] Visitors capped, kind, leave again, can be turned off, respect reduced motion — `test_visitors`
- [x] Themes are optional; Creative needs no progress; decorations never block building — `test_zones`
- [ ] Device: sound levels on a phone speaker, follow camera feel, visitors and themes on a mid-range phone

## M5 start-up (2026-12-14)
- [x] Logo slides fade in and out, then the title waits for a tap with no timer — `test_intro`
- [x] Play is locked during the intro and unlocked after; the tutorial starts only after — `test_intro`
- [x] One tap skips one slide (emulated touch click ignored); prompt wording follows the input method — `test_intro`
- [ ] Device: title not cropped on a tall phone, fade timing and tap guard feel right (`MANUAL_QA.md` M5 item 14)

## M5 look: batching in tests, time of day, detail (2026-12-14)
- [x] Anchored parts stay batched in a test; bodies keep collision only; all return after — `test_part_batching`
- [x] Time of day: default, bad values, cycling, relighting, scene resources untouched, menu button, saved, reset — `test_time_of_day`
- [ ] Device: golden hour / dusk readability, part detail shimmer, tower test flicker (`MANUAL_QA.md` M5 items 16–18)
