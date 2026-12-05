class_name Main
extends Node
## Root of the running game and its composition root: instances the world,
## player, services and UI, and wires them together here (see
## docs/SERVICE_BOUNDARIES.md). No scene reaches into another by node path.

@export var part_catalog: PartCatalog

@onready var player: Player = $Player
@onready var game_state: GameState = $GameState
@onready var construction: ConstructionService = $ConstructionService
@onready var undo_redo: UndoRedoService = $UndoRedoService
@onready var build_controller: BuildController = $BuildController
@onready var touch_controls: TouchControls = $UI/TouchControls
@onready var build_hud: BuildHud = $UI/BuildHud


func _ready() -> void:
	for problem: String in part_catalog.validate():
		push_warning("Part catalog: %s" % problem)
	construction.setup(part_catalog, $BuiltParts)
	undo_redo.setup(construction)
	build_controller.setup(game_state, construction, undo_redo, part_catalog, $PlacementGhost, player.get_camera())
	build_hud.setup(build_controller, game_state, undo_redo, part_catalog)

	touch_controls.look_dragged.connect(player.add_look_input)
	touch_controls.tapped.connect(build_controller.aim_at_touch)

	var spawn: Marker3D = $World.get_node_or_null(^"PlayerSpawn") as Marker3D
	if spawn:
		player.set_spawn(spawn.global_transform)
	else:
		push_warning("World has no PlayerSpawn marker; player stays at its scene position.")
