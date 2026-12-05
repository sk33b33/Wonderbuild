class_name TutorialStep
extends Resource
## One step of a tutorial: what to tell the player and what finishes the step.
## Text may name actions as {action_name}; they are replaced with the player's
## current keys or controller buttons. touch_text is used on touch screens.

## Goals the TutorialService knows how to watch for.
const GOALS: Array[StringName] = [&"entered_build", &"part_placed", &"parts_connected", &"undone",
	&"test_started", &"test_stopped", &""]

@export var step_id: StringName
@export_multiline var text: String
@export_multiline var touch_text: String
## What the player has to do to move on; empty for a closing message.
@export var goal: StringName
