class_name TutorialDefinition
extends Resource
## A tutorial as data: an ordered list of steps.

@export var tutorial_id: StringName
@export var title: String = "Tutorial"
@export var steps: Array[TutorialStep] = []


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if steps.is_empty():
		problems.append("%s has no steps." % tutorial_id)
	for i: int in steps.size():
		var step: TutorialStep = steps[i]
		if step == null:
			problems.append("%s step %d is empty." % [tutorial_id, i + 1])
		elif not step.goal in TutorialStep.GOALS:
			problems.append("%s step '%s' has an unknown goal '%s'." % [tutorial_id, step.step_id, step.goal])
	return problems
