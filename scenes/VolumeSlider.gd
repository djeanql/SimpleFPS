## Volume slider - controls audio bus volume
## Converts between linear slider values and decibel audio levels
extends HSlider

@export var audio_bus_name := "Master"
@onready var _bus := AudioServer.get_bus_index(audio_bus_name)


## Initializes the slider with current audio bus volume
func _ready() -> void:
	value = db_to_linear(AudioServer.get_bus_volume_db(_bus))


## Called when slider value changes
## Converts linear value to decibels and updates audio bus
func _on_value_changed(new_value: float) -> void:
	AudioServer.set_bus_volume_db(_bus, linear_to_db(new_value))
