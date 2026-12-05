class_name Main
extends Node
## Root of the running game. Composes the world, the player and the UI, and
## wires them together with signals so no scene reaches into another by node
## path. Gameplay services (construction, simulation, persistence) will be
## added as child nodes here and handed to the nodes that need them; see
## docs/SERVICE_BOUNDARIES.md.

@onready var player: Player = $Player
@onready var touch_controls: TouchControls = $UI/TouchControls


func _ready() -> void:
	touch_controls.look_dragged.connect(player.add_look_input)
	var spawn: Marker3D = $World.get_node_or_null(^"PlayerSpawn") as Marker3D
	if spawn:
		player.set_spawn(spawn.global_transform)
	else:
		push_warning("World has no PlayerSpawn marker; player stays at its scene position.")
