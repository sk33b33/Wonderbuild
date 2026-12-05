class_name Main
extends Node
## Root of the running game and its composition root: instances the world,
## player, services and UI, and wires them together here (see
## docs/SERVICE_BOUNDARIES.md). No scene reaches into another by node path.

@export var part_catalog: PartCatalog
@export var challenge: ChallengeDefinition
@export var test_cart_scene: PackedScene
## Where saves go. Tests point this somewhere else before adding Main to the tree.
@export var save_directory: String = "user://saves"
## Load the autosave on start so the player's last build is waiting for them.
@export var restore_autosave: bool = true

@onready var player: Player = $Player
@onready var game_state: GameState = $GameState
@onready var construction: ConstructionService = $ConstructionService
@onready var undo_redo: UndoRedoService = $UndoRedoService
@onready var build_controller: BuildController = $BuildController
@onready var simulation: SimulationController = $SimulationController
@onready var evaluator: ChallengeEvaluator = $ChallengeEvaluator
@onready var save_service: SaveService = $SaveService
@onready var save_menu: SaveMenu = $UI/SaveMenu
@onready var touch_controls: TouchControls = $UI/TouchControls
@onready var build_hud: BuildHud = $UI/BuildHud


func _ready() -> void:
	for problem: String in part_catalog.validate():
		push_warning("Part catalog: %s" % problem)
	construction.setup(part_catalog, $BuiltParts)
	undo_redo.setup(construction)
	build_controller.setup(game_state, construction, undo_redo, part_catalog, $PlacementGhost, player.get_camera())
	evaluator.setup(challenge, $World)
	simulation.setup(game_state, construction, evaluator, $SimBodies, test_cart_scene)
	save_service.save_directory = save_directory
	save_service.setup(construction, game_state, undo_redo)
	save_menu.setup(save_service, game_state)
	build_hud.setup(build_controller, game_state, undo_redo, part_catalog, simulation, evaluator, save_menu)
	game_state.mode_changed.connect(_on_mode_changed)

	touch_controls.look_dragged.connect(player.add_look_input)
	touch_controls.tapped.connect(build_controller.aim_at_touch)

	if restore_autosave and save_service.has_autosave():
		var outcome: Dictionary = save_service.load_into_build(SaveService.AUTOSAVE_SLOT, false)
		print("Restored your last build: %s" % outcome["message"])

	var spawn: Marker3D = $World.get_node_or_null(^"PlayerSpawn") as Marker3D
	if spawn:
		player.set_spawn(spawn.global_transform)
	else:
		push_warning("World has no PlayerSpawn marker; player stays at its scene position.")


func _on_mode_changed(_previous: GameState.Mode, current: GameState.Mode) -> void:
	player.controls_enabled = current != GameState.Mode.UI_FOCUS
