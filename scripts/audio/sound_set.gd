class_name SoundSet
extends Resource
## All the game's sound cues, looked up by id.

@export var cues: Array[SoundCue] = []


func get_cue(cue_id: StringName) -> SoundCue:
	for cue: SoundCue in cues:
		if cue != null and cue.cue_id == cue_id:
			return cue
	return null


## Problems a designer should fix (missing streams, duplicate ids).
func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var seen: Dictionary = {}
	for cue: SoundCue in cues:
		if cue == null:
			problems.append("Empty cue slot.")
			continue
		if seen.has(cue.cue_id):
			problems.append("Duplicate cue id '%s'." % cue.cue_id)
		seen[cue.cue_id] = true
		if cue.stream == null:
			problems.append("Cue '%s' has no sound." % cue.cue_id)
	return problems
