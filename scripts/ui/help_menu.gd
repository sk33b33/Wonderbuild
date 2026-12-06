class_name HelpMenu
extends ModalMenu
## Controls and help: what each action does with the current bindings for the
## input method in use, plus a few tips. Changing bindings is in Settings.

const TIPS: PackedStringArray = [
	"Nothing you do can break your build for good: Undo takes back edits, and stopping a test puts everything back.",
	"Blue preview: the part fits. Orange preview: it doesn't, and the top line says why.",
	"Parts placed against each other snap together and connect. Wheels only fit the wheel mounts on a cart chassis.",
	"Your build saves itself. Use Saves to keep different builds in slots.",
	"Menu → Challenges lets you pick another challenge at any time. Your build stays where it is.",
]

var _prompts: InputPrompts
var _list: Label


func setup(game_state: GameState, prompts: InputPrompts) -> void:
	_prompts = prompts
	setup_menu(game_state, "Controls and help", 640.0, true)
	var close_button := _make_button("Close", "CloseButton", close)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(close_button)
	_box.add_child(_make_label("Change any of these in Settings."))
	_list = _make_label("")
	_list.name = "ControlsList"
	_box.add_child(_list)
	for tip: String in TIPS:
		_box.add_child(_make_label("• " + tip))
	_box.add_child(_make_label("Licences", 24))
	_box.add_child(_make_label("WonderBuild %s is made with the Godot Engine." % ProjectSettings.get_setting("application/config/version", "")))
	var licence := _make_label(Engine.get_license_text(), 14)
	licence.name = "LicenceText"
	_box.add_child(licence)


func _on_opening() -> void:
	var lines: PackedStringArray = []
	match _prompts.device:
		InputPrompts.Device.TOUCH:
			lines.append("Touch: left side of the screen moves, drag on the right side to look, tap to aim while building. Every build action has a button.")
		InputPrompts.Device.CONTROLLER:
			lines.append("Controller:")
		_:
			lines.append("Keyboard and mouse:")
	if _prompts.device != InputPrompts.Device.TOUCH:
		for action: StringName in InputRemap.action_names():
			var kind: InputRemap.Kind = InputRemap.Kind.CONTROLLER if _prompts.device == InputPrompts.Device.CONTROLLER else InputRemap.Kind.KEYBOARD
			var bound: String = InputRemap.describe_action(action, kind)
			if bound != "—":
				lines.append("%s: %s" % [InputRemap.display_name(action), bound])
	_list.text = "\n".join(lines)
