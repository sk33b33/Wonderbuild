class_name ChallengeCatalog
extends Resource
## The challenges on offer, in the order the challenge menu lists them.

@export var challenges: Array[ChallengeDefinition] = []


func get_challenge(challenge_id: StringName) -> ChallengeDefinition:
	for challenge: ChallengeDefinition in challenges:
		if challenge != null and challenge.challenge_id == challenge_id:
			return challenge
	return null


func first() -> ChallengeDefinition:
	return challenges[0] if not challenges.is_empty() else null


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var seen: Dictionary = {}
	for challenge: ChallengeDefinition in challenges:
		if challenge == null:
			problems.append("Empty challenge slot.")
			continue
		if seen.has(challenge.challenge_id):
			problems.append("Duplicate challenge id '%s'." % challenge.challenge_id)
		seen[challenge.challenge_id] = true
		problems.append_array(challenge.validate())
	return problems
