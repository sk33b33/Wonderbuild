class_name Main
extends Node
## Root of the running game and its composition root: instances the world,
## player, services and UI, and wires them together here (see
## docs/SERVICE_BOUNDARIES.md). No scene reaches into another by node path.

@export var part_catalog: PartCatalog
@export var challenge_catalog: ChallengeCatalog
@export var test_cart_scene: PackedScene
@export var tutorial: TutorialDefinition
@export var sound_set: SoundSet
@export var visitor_scene: PackedScene
@export var visitor_lines: VisitorLines
@export var zone_catalog: ZoneCatalog
## Where saves go. Tests point this somewhere else before adding Main to the tree.
@export var save_directory: String = "user://saves"
## Load the autosave on start so the player's last build is waiting for them.
@export var restore_autosave: bool = true
## Where settings go. Tests point this somewhere else.
@export var settings_path: String = "user://settings.cfg"
## Where challenge progress goes. Tests point this somewhere else.
@export var progress_path: String = "user://progress.cfg"
## Start the tutorial on a first launch (tests turn this off).
@export var start_tutorial: bool = true
## Shows the logo slides and the tap-to-start title before play begins.
@export var show_intro: bool = true

## The one Theme every screen shares (UiTheme rebuilds it for high contrast).
var ui_theme: Theme = Theme.new()

@onready var player: Player = $Player
@onready var game_state: GameState = $GameState
@onready var construction: ConstructionService = $ConstructionService
@onready var undo_redo: UndoRedoService = $UndoRedoService
@onready var build_controller: BuildController = $BuildController
@onready var simulation: SimulationController = $SimulationController
@onready var evaluator: ChallengeEvaluator = $ChallengeEvaluator
@onready var save_service: SaveService = $SaveService
@onready var settings: SettingsService = $SettingsService
@onready var tutorial_service: TutorialService = $TutorialService
@onready var input_prompts: InputPrompts = $InputPrompts
@onready var audio: AudioService = $AudioService
@onready var visitors: VisitorService = $VisitorService
@onready var build_effects: BuildEffects = $BuildEffects
@onready var part_batcher: PartBatcher = $PartBatcher
@onready var zones: ZoneService = $ZoneService
@onready var zones_menu: ZonesMenu = $UI/ZonesMenu
@onready var captions: CaptionsPanel = $UI/CaptionsPanel
@onready var progress: ProgressService = $ProgressService
@onready var challenge_menu: ChallengeMenu = $UI/ChallengeMenu
@onready var save_menu: SaveMenu = $UI/SaveMenu
@onready var game_menu: GameMenu = $UI/GameMenu
@onready var settings_menu: SettingsMenu = $UI/SettingsMenu
@onready var help_menu: HelpMenu = $UI/HelpMenu
@onready var tutorial_panel: TutorialPanel = $UI/TutorialPanel
@onready var touch_controls: TouchControls = $UI/TouchControls
@onready var build_hud: BuildHud = $UI/BuildHud


func _ready() -> void:
	for problem: String in part_catalog.validate():
		push_warning("Part catalog: %s" % problem)
	for problem: String in challenge_catalog.validate():
		push_warning("Challenges: %s" % problem)
	for problem: String in zone_catalog.validate(challenge_catalog):
		push_warning("Zones: %s" % problem)
	settings.settings_path = settings_path
	SettingsService.ensure_audio_buses()
	UiTheme.apply(ui_theme, false)
	for ui: Control in [build_hud, tutorial_panel, captions, save_menu, game_menu, settings_menu, help_menu, challenge_menu, zones_menu]:
		ui.theme = ui_theme
	construction.setup(part_catalog, $BuiltParts)
	undo_redo.setup(construction)
	build_controller.setup(game_state, construction, undo_redo, part_catalog, $PlacementGhost, player.get_camera())
	progress.progress_path = progress_path
	progress.load_progress()
	var first: ChallengeDefinition = challenge_catalog.get_challenge(progress.current_challenge)
	evaluator.setup(first if first != null else challenge_catalog.first(), $World)
	evaluator.finished.connect(_on_test_finished)
	simulation.setup(game_state, construction, evaluator, $SimBodies, test_cart_scene)
	save_service.save_directory = save_directory
	save_service.setup(construction, game_state, undo_redo)
	tutorial_service.setup(tutorial, settings, game_state, construction, undo_redo)
	save_menu.setup(save_service, game_state)
	settings_menu.setup(game_state, settings)
	help_menu.setup(game_state, input_prompts)
	challenge_menu.setup(game_state, challenge_catalog, progress, evaluator)
	challenge_menu.challenge_picked.connect(select_challenge)
	zones_menu.setup(game_state, zones, challenge_catalog)
	game_menu.setup(game_state, save_menu, settings_menu, help_menu, tutorial_service, challenge_menu, zones_menu)
	game_menu.clear_island_requested.connect(clear_island)
	build_hud.setup(build_controller, game_state, undo_redo, part_catalog, simulation, evaluator, save_menu, game_menu)
	tutorial_panel.setup(tutorial_service, input_prompts, build_hud, game_state)
	audio.setup(sound_set, build_controller, undo_redo, simulation, evaluator, $UI)
	captions.setup(audio, settings, build_hud, game_state)
	build_effects.setup(build_controller, construction, evaluator)
	part_batcher.setup(construction, simulation)
	visitors.setup(visitor_scene, visitor_lines, construction, simulation, evaluator, settings, audio, $Visitors)
	zones.setup(zone_catalog, progress, $World, audio, visitors, captions)
	game_state.mode_changed.connect(_on_mode_changed)
	simulation.test_started.connect(_on_test_started)
	simulation.test_stopped.connect(func() -> void: player.watch(null))
	settings.changed.connect(_apply_setting)
	settings.load_settings()

	touch_controls.look_dragged.connect(player.add_look_input)
	touch_controls.tapped.connect(build_controller.aim_at_touch)

	if restore_autosave and save_service.has_autosave():
		var outcome: Dictionary = save_service.load_into_build(SaveService.AUTOSAVE_SLOT, false)
		print("Restored your last build: %s" % outcome["message"])

	if show_intro:
		_start_intro()
	elif start_tutorial:
		tutorial_service.start_if_new()

	var spawn: Marker3D = $World.get_node_or_null(^"PlayerSpawn") as Marker3D
	if spawn:
		player.set_spawn(spawn.global_transform)
	else:
		push_warning("World has no PlayerSpawn marker; player stays at its scene position.")


## Switches challenge (from the challenge menu). A running test is stopped
## first; the build itself is kept. The player goes back to the spawn point
## so new ground never appears on top of them.
func select_challenge(challenge_id: StringName) -> bool:
	var definition: ChallengeDefinition = challenge_catalog.get_challenge(challenge_id)
	if definition == null:
		push_warning("No challenge '%s'." % challenge_id)
		return false
	if simulation.is_testing():
		simulation.stop_test()
	if definition == evaluator.challenge:
		return true
	evaluator.set_challenge(definition)
	progress.set_current_challenge(challenge_id)
	player.respawn()
	return true


## BUG-007: during a test the camera follows the cart (unless turned off in Settings).
func _on_test_started() -> void:
	if settings.get_value(&"follow_cart"):
		player.watch(simulation.get_focus_body())


## Removes every part as one undoable step and puts the player back at the
## spawn point (Menu → Clear island). A running test is stopped first.
func clear_island() -> void:
	if simulation.is_testing():
		simulation.stop_test()
	if construction.part_count() == 0:
		captions.show_notice("The island is already empty.")
		return
	undo_redo.replace_build([], "Clear island")
	player.respawn()
	captions.show_notice("Island cleared. Changed your mind? Build, then Undo brings it all back.")


func _on_test_finished(result: ChallengeEvaluator.Result, _text: String, _hint: String) -> void:
	if result == ChallengeEvaluator.Result.SUCCESS:
		progress.mark_completed(evaluator.challenge.challenge_id)


## The logo slides and title sit above everything. Play is locked (UI focus)
## until the player taps through; the tutorial starts after that.
func _start_intro() -> void:
	var layer := CanvasLayer.new()
	layer.name = "IntroLayer"
	layer.layer = 100
	add_child(layer)
	var intro := IntroScreen.new()
	intro.name = "Intro"
	intro.input_prompts = input_prompts
	intro.reduced_motion = settings.get_value(&"reduced_motion")
	intro.theme = ui_theme
	layer.add_child(intro)
	game_state.request_mode(GameState.Mode.UI_FOCUS)
	intro.entered.connect(func() -> void: audio.play(&"ui_click"))
	intro.finished.connect(func() -> void:
		layer.queue_free()
		game_state.request_mode(GameState.Mode.EXPLORE)
		if start_tutorial:
			tutorial_service.start_if_new())


func _on_mode_changed(_previous: GameState.Mode, current: GameState.Mode) -> void:
	player.controls_enabled = current != GameState.Mode.UI_FOCUS


## Applies settings that belong to the player and the UI (SettingsService
## applies the engine-wide ones itself).
func _apply_setting(key: StringName) -> void:
	match key:
		&"high_contrast":
			UiTheme.apply(ui_theme, settings.get_value(key))
		&"reduced_motion":
			player.reduced_motion = settings.get_value(key)
			build_effects.reduced_motion = settings.get_value(key)
			simulation.reduced_motion = settings.get_value(key)
			($World as WorldLook).set_reduced_motion(settings.get_value(key))
		&"time_of_day":
			($World as WorldLook).set_time_of_day(str(settings.get_value(key)))
		&"look_sensitivity":
			player.look_sensitivity_scale = settings.get_value(key)
		&"invert_y":
			player.invert_y = settings.get_value(key)
		&"mouse_orbit_toggle":
			player.mouse_orbit_toggle = settings.get_value(key)
		&"camera_distance":
			player.set_camera_distance(settings.get_value(key))
