## Gun sound player - plays gunshot sounds with random pitch variation
extends AudioStreamPlayer3D

# Pitch variation range for variety in gunshot sounds
const PITCH_MIN = 0.90
const PITCH_MAX = 1.10


## Plays the gunshot sound with randomized pitch
func _play(from_position: float = 0.0) -> void:
	randomize()
	pitch_scale = randf_range(PITCH_MIN, PITCH_MAX)
	self.play(from_position)
