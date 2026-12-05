class_name GameState
extends Node
## The one authoritative gameplay mode (GODOT_ARCHITECTURE.md). Only the
## listed transitions are allowed, so modes can't be mixed up.
##   EXPLORE <-> BUILD; either -> SIMULATE (test) or UI_FOCUS (a menu)
##   SIMULATE <-> PAUSED; SIMULATE/PAUSED -> back to BUILD or EXPLORE (reset)

signal mode_changed(previous: Mode, current: Mode)

enum Mode { EXPLORE, BUILD, SIMULATE, PAUSED, UI_FOCUS }

const ALLOWED: Dictionary = {
	Mode.EXPLORE: [Mode.BUILD, Mode.SIMULATE, Mode.UI_FOCUS],
	Mode.BUILD: [Mode.EXPLORE, Mode.SIMULATE, Mode.UI_FOCUS],
	Mode.SIMULATE: [Mode.PAUSED, Mode.BUILD, Mode.EXPLORE],
	Mode.PAUSED: [Mode.SIMULATE, Mode.BUILD, Mode.EXPLORE],
	Mode.UI_FOCUS: [Mode.EXPLORE, Mode.BUILD],
}

var mode: Mode = Mode.EXPLORE


func can_enter(next: Mode) -> bool:
	return next in ALLOWED.get(mode, [])


## Returns false (and changes nothing) if the transition isn't allowed.
func request_mode(next: Mode) -> bool:
	if not can_enter(next):
		return false
	var previous: Mode = mode
	mode = next
	mode_changed.emit(previous, next)
	return true


func is_building() -> bool:
	return mode == Mode.BUILD


## True while a test is running or paused: building is locked.
func is_testing() -> bool:
	return mode == Mode.SIMULATE or mode == Mode.PAUSED
