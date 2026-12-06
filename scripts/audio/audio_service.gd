class_name AudioService
extends Node
## Plays the game's sound cues (WB-026 audio pass). Listens to the systems'
## signals rather than being called by them, so gameplay code knows nothing
## about sound. A small pool of players means overlapping sounds never cut
## each other off. Every cue with a caption also emits cue_played, which the
## captions panel shows when Settings → Captions is on.

signal cue_played(cue_id: StringName, caption: String)

const POOL_SIZE: int = 6

@export var sounds: SoundSet

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _cart_player: AudioStreamPlayer
var _simulation: SimulationController
var _ui_root: Node
## Last few cues played, newest last (for tests and debugging).
var history: Array[StringName] = []


func setup(sound_set: SoundSet, build_controller: BuildController, undo_redo: UndoRedoService,
		simulation: SimulationController, evaluator: ChallengeEvaluator, ui_root: Node) -> void:
	sounds = sound_set
	for problem: String in sounds.validate():
		push_warning("Sounds: %s" % problem)
	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		add_child(player)
		_players.append(player)
	_cart_player = AudioStreamPlayer.new()
	_cart_player.name = "CartLoop"
	add_child(_cart_player)
	var loop: SoundCue = sounds.get_cue(&"cart_loop")
	if loop != null:
		_cart_player.stream = loop.stream
		_cart_player.bus = loop.bus
		_cart_player.volume_db = loop.volume_db
	_simulation = simulation
	_ui_root = ui_root

	build_controller.acted.connect(_on_build_acted)
	undo_redo.undone.connect(play.bind(&"undo"))
	undo_redo.redone.connect(play.bind(&"redo"))
	simulation.test_started.connect(_on_test_started)
	simulation.test_stopped.connect(_on_test_stopped)
	simulation.paused_changed.connect(func(paused: bool) -> void: _cart_player.stream_paused = paused)
	evaluator.finished.connect(_on_test_finished)
	for node: Node in ui_root.find_children("*", "BaseButton", true, false):
		_hook_button(node as BaseButton)
	get_tree().node_added.connect(_on_node_added)
	set_process(false)


## Plays a cue by id. Unknown ids are ignored with a warning.
func play(cue_id: StringName) -> void:
	var cue: SoundCue = sounds.get_cue(cue_id) if sounds else null
	if cue == null:
		push_warning("No sound cue '%s'." % cue_id)
		return
	if cue.stream != null and not _players.is_empty():
		var player: AudioStreamPlayer = _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
		player.stream = cue.stream
		player.bus = cue.bus
		player.volume_db = cue.volume_db
		player.pitch_scale = 1.0 + randf_range(-cue.pitch_variation, cue.pitch_variation)
		player.play()
	history.append(cue_id)
	if history.size() > 20:
		history.remove_at(0)
	if cue.caption != "":
		cue_played.emit(cue_id, cue.caption)


func is_cart_sound_playing() -> bool:
	return _cart_player != null and _cart_player.playing and not _cart_player.stream_paused


func _on_build_acted(kind: StringName, _instance_id: String) -> void:
	match kind:
		&"placed", &"moved": play(&"place")
		&"snapped": play(&"snap")
		&"deleted": play(&"remove")
		&"blocked": play(&"blocked")


func _on_test_started() -> void:
	play(&"test_start")
	_cart_player.stream_paused = false
	_cart_player.play()
	var loop: SoundCue = sounds.get_cue(&"cart_loop")
	if loop != null:
		cue_played.emit(&"cart_loop", loop.caption)
	set_process(true)


func _on_test_stopped() -> void:
	set_process(false)
	_cart_player.stop()
	play(&"test_stop")


func _on_test_finished(result: ChallengeEvaluator.Result, _text: String, _hint: String) -> void:
	_cart_player.stop()
	set_process(false)
	play(&"success" if result == ChallengeEvaluator.Result.SUCCESS else &"try_again")


## The purr follows the cart's speed: higher and louder when it goes faster.
func _process(_delta: float) -> void:
	var body: RigidBody3D = _simulation.get_focus_body()
	if body == null or not is_instance_valid(body):
		_cart_player.volume_db = -60.0
		return
	var speed: float = clampf(body.linear_velocity.length() / 4.0, 0.0, 1.5)
	_cart_player.pitch_scale = 0.8 + speed * 0.4
	var base: float = sounds.get_cue(&"cart_loop").volume_db
	_cart_player.volume_db = base - 12.0 * (1.0 - minf(speed, 1.0))


func _on_node_added(node: Node) -> void:
	if node is BaseButton and _ui_root != null and _ui_root.is_ancestor_of(node):
		_hook_button(node as BaseButton)


func _hook_button(button: BaseButton) -> void:
	if not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(&"ui_click")


## Stop everything when leaving the tree so no playback outlives the game.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		player.stop()
	if _cart_player != null:
		_cart_player.stop()
