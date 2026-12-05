extends RefCounted
## Android/touch: the on-screen joystick and jump button drive the same actions as keys and pads.

var runner: Object


func _make_controls() -> TouchControls:
	var controls: TouchControls = (load("res://scenes/ui/touch_controls.tscn") as PackedScene).instantiate()
	controls.force_enabled = true
	runner.root.add_child(controls)
	return controls


func _touch(controls: TouchControls, index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	controls._unhandled_input(e)


func _drag(controls: TouchControls, index: int, pos: Vector2, relative: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = relative
	e.screen_relative = relative
	controls._unhandled_input(e)


func test_joystick_presses_move_actions() -> void:
	var controls: TouchControls = _make_controls()
	await runner.process_frame
	runner.check(controls.visible, "forced touch controls are hidden")
	runner.check(controls.size.x > 1000.0 and controls.size.y > 600.0, "touch controls do not fill the screen (%s)" % controls.size)
	_touch(controls, 0, Vector2(200, 500), true)
	_drag(controls, 0, Vector2(200, 390), Vector2(0, -110))
	runner.check(Input.get_action_strength(&"move_forward") > 0.9, "full up drag did not press move_forward")
	runner.check(Input.get_action_strength(&"move_back") == 0.0, "move_back pressed while pushing forward")
	_drag(controls, 0, Vector2(255, 500), Vector2(55, 110))
	runner.check(is_equal_approx(Input.get_action_strength(&"move_right"), 0.5), "half right drag is not 0.5 strength")
	runner.check(Input.get_action_strength(&"move_forward") == 0.0, "move_forward still pressed after centering")
	_touch(controls, 0, Vector2(255, 500), false)
	runner.check(Input.get_action_strength(&"move_right") == 0.0, "lifting the finger did not release movement")
	controls.free()


func test_jump_button_and_look_drag() -> void:
	var controls: TouchControls = _make_controls()
	await runner.process_frame
	var looked: Array[Vector2] = []
	controls.look_dragged.connect(func(d: Vector2) -> void: looked.append(d))
	_touch(controls, 1, controls.get_jump_button_center(), true)
	runner.check(Input.is_action_pressed(&"jump"), "jump button did not press jump")
	_touch(controls, 2, Vector2(900, 300), true)
	_drag(controls, 2, Vector2(930, 300), Vector2(30, 0))
	runner.check(looked.size() == 1 and looked[0] == Vector2(30, 0), "right-side drag did not emit look_dragged")
	_touch(controls, 1, controls.get_jump_button_center(), false)
	runner.check(not Input.is_action_pressed(&"jump"), "jump not released")
	_touch(controls, 2, Vector2(930, 300), false)
	controls.free()


func test_backgrounding_app_releases_everything() -> void:
	var controls: TouchControls = _make_controls()
	await runner.process_frame
	_touch(controls, 0, Vector2(200, 500), true)
	_drag(controls, 0, Vector2(90, 500), Vector2(-110, 0))
	_touch(controls, 1, controls.get_jump_button_center(), true)
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	runner.check(Input.get_action_strength(&"move_left") == 0.0, "move_left stuck after focus loss")
	runner.check(not Input.is_action_pressed(&"jump"), "jump stuck after focus loss")
	controls.free()


func test_quick_tap_emits_tapped_but_drag_does_not() -> void:
	var controls: TouchControls = _make_controls()
	await runner.process_frame
	var taps: Array[Vector2] = []
	controls.tapped.connect(func(p: Vector2) -> void: taps.append(p))
	_touch(controls, 0, Vector2(900, 300), true)
	_touch(controls, 0, Vector2(904, 302), false)
	runner.check(taps == [Vector2(904, 302)], "quick tap on the right half did not emit tapped (%s)" % [taps])
	_touch(controls, 1, Vector2(300, 300), true)
	_drag(controls, 1, Vector2(380, 300), Vector2(80, 0))
	_touch(controls, 1, Vector2(380, 300), false)
	runner.check(taps.size() == 1, "a joystick drag was treated as a tap")
	runner.check(Input.get_action_strength(&"move_right") == 0.0, "joystick not released after drag")
	controls.free()
