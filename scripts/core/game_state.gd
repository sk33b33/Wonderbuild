class_name GameState
extends Node
## The one authoritative gameplay mode (GODOT_ARCHITECTURE.md). Only the
## listed transitions are allowed; SIMULATE/PAUSED are wired up in WB-012.

signal mode_changed(previous: Mode, current: Mode)

enum Mode { EXPLORE, BUILD, SIMULATE, PAUSED, UI_FOCUS }

const ALLOWED: Dictionary = {
	Mode.EXPLORE: [Mode.BUILD],
	Mode.BUILD: [Mode.EXPLORE],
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
