class_name SoundCue
extends Resource
## One sound the game can play, with the bus it goes to and the caption shown
## when captions are on (so no information is carried by sound alone).

@export var cue_id: StringName
@export var stream: AudioStream
@export_enum("Effects", "Interface", "Music") var bus: String = "Effects"
@export_range(-24.0, 6.0) var volume_db: float = 0.0
## Random pitch change per play (0.05 = up to 5%), so repeats don't sound robotic.
@export_range(0.0, 0.3) var pitch_variation: float = 0.05
## Short words in brackets, e.g. "[snap]". Empty = no caption (e.g. button clicks).
@export var caption: String = ""
