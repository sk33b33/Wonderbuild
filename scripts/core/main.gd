class_name Main
extends Node
## Root of the running game and its composition root: instances the world,
## player, services and UI, and wires them together here (see
## docs/SERVICE_BOUNDARIES.md). No scene reaches into another by node path.

@export var part_catalog: PartCatalog
@export var challenge: ChallengeDefinition
@export var test_cart_scene: PackedScene
@export var tutorial: TutorialDefinition
@export var sound_set: SoundSet
## Where saves go. Tests point this somewhere else before adding Main to the tree.
@export var save_directory: String = "user://saves"
## Load the autosave on start so the player's last build is waiting for them.
@export var restore_autosave: bool = true
## Where settings go. Tests point this somewhere else.
@export var settings_path: String = "user://settings.cfg"
## Start the tutorial on a first launch (tests turn this off).
@export var start_tutorial: bool = true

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
@onready var captions: CaptionsPanel = $UI/CaptionsPanel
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
	settings.settings_path = settings_path
	SettingsService.ensure_audio_buses()
	UiTheme.apply(ui_theme, false)
	for ui: Control in [build_hud, tutorial_panel, captions, save_menu, game_menu, settings_menu, help_menu]:
		ui.theme = ui_theme
	construction.setup(part_catalog, $BuiltParts)
	undo_redo.setup(construction)
	build_controller.setup(game_state, construction, undo_redo, part_catalog, $PlacementGhost, player.get_camera())
	evaluator.setup(challenge, $World)
	simulation.setup(game_state, construction, evaluator, $SimBodies, test_cart_scene)
	save_service.save_directory = save_directory
	save_service.setup(construction, game_state, undo_redo)
	tutorial_service.setup(tutorial, settings, game_state, construction, undo_redo)
	save_menu.setup(save_service, game_state)
	settings_menu.setup(game_state, settings)
	help_menu.setup(game_state, input_prompts)
	game_menu.setup(game_state, save_menu, settings_menu, help_menu, tutorial_service)
	build_hud.setup(build_controller, game_state, undo_redo, part_catalog, simulation, evaluator, save_menu, game_menu)
	tutorial_panel.setup(tutorial_service, input_prompts, build_hud, game_state)
	audio.setup(sound_set, build_controller, undo_redo, simulation, evaluator, $UI)
	captions.setup(audio, settings, build_hud, game_state)
	game_state.mode_changed.connect(_on_mode_changed)
	settings.changed.connect(_apply_setting)
	settings.load_settings()

	touch_controls.look_dragged.connect(player.add_look_input)
	touch_controls.tapped.connect(build_controller.aim_at_touch)

	if restore_autosave and save_service.has_autosave():
		var outcome: Dictionary = save_service.load_into_build(SaveService.AUTOSAVE_SLOT, false)
		print("Restored your last build: %s" % outcome["message"])

	if start_tutorial:
		tutorial_service.start_if_new()

	var spawn: Marker3D = $World.get_node_or_null(^"PlayerSpawn") as Marker3D
	if spawn:
		player.set_spawn(spawn.global_transform)
	else:
		push_warning("World has no PlayerSpawn marker; player stays at its scene position.")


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
		&"look_sensitivity":
			player.look_sensitivity_scale = settings.get_value(key)
		&"invert_y":
			player.invert_y = settings.get_value(key)
		&"mouse_orbit_toggle":
			player.mouse_orbit_toggle = settings.get_value(key)
		&"camera_distance":
			player.set_camera_distance(settings.get_value(key))
