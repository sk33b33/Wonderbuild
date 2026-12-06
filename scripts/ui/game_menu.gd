class_name GameMenu
extends ModalMenu
## Main menu during play: Resume, Challenges, Island themes, Saves, Settings, Controls and help, and the
## tutorial (restart, show/hide tips, skip), and Clear island. Opens with the Menu button or
## pause_menu (P / Start) when no test is running (during a test those pause).

var _save_menu: SaveMenu
var _settings_menu: ModalMenu
var _help_menu: ModalMenu
var _tutorial: TutorialService
var _challenge_menu: ModalMenu
var _zones_menu: ModalMenu
## Asked (after a second press) to remove every part; Main does it, undoably.
signal clear_island_requested

var _tips_button: Button
var _skip_button: Button


func setup(game_state: GameState, save_menu: SaveMenu, settings_menu: ModalMenu, help_menu: ModalMenu,
		tutorial: TutorialService, challenge_menu: ModalMenu = null, zones_menu: ModalMenu = null) -> void:
	_save_menu = save_menu
	_settings_menu = settings_menu
	_help_menu = help_menu
	_tutorial = tutorial
	_challenge_menu = challenge_menu
	_zones_menu = zones_menu
	setup_menu(game_state, "Menu", 420.0)
	for button: Button in [
		_make_button("Resume", "ResumeButton", close),
		_make_button("Challenges", "ChallengesButton", func() -> void: _challenge_menu.open_from(self)),
		_make_button("Island themes", "ThemesButton", func() -> void: _zones_menu.open_from(self)),
		_make_button("Saves", "SavesMenuButton", func() -> void: _save_menu.open_from(self)),
		_make_button("Settings", "SettingsButton", func() -> void: _settings_menu.open_from(self)),
		_make_button("Controls and help", "HelpButton", func() -> void: _help_menu.open_from(self)),
		_make_button("Restart tutorial", "ReplayTutorialButton", _replay_tutorial),
		_make_confirm_button("Clear island", "Press again to clear (Undo brings it back)", "ClearIslandButton", func() -> void:
			close()
			clear_island_requested.emit()),
	]:
		_box.add_child(button)
	_tips_button = _make_button("", "TipsButton", func() -> void: _tutorial.set_hidden(not _tutorial.is_hidden()))
	_skip_button = _make_button("Skip tutorial", "SkipTutorialMenuButton", func() -> void:
		_tutorial.skip()
		_on_opening())
	_box.add_child(_tips_button)
	_box.add_child(_skip_button)
	tutorial.visibility_changed.connect(func(_shown: bool) -> void: _on_opening())


func _unhandled_input(event: InputEvent) -> void:
	if _game_state == null:
		return
	if not visible and event.is_action_pressed(&"pause_menu") and not _game_state.is_testing():
		if open():
			get_viewport().set_input_as_handled()
		return
	super(event)


func _on_opening() -> void:
	var active: bool = _tutorial.is_active()
	_tips_button.visible = active
	_skip_button.visible = active
	_tips_button.text = "Show tutorial tips" if _tutorial.is_hidden() else "Hide tutorial tips"


func _replay_tutorial() -> void:
	close()
	_tutorial.start()
