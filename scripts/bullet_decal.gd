## Bullet decal - manages lifetime of bullet hole and blood decals
## Automatically removes decal after timer expires
extends Node3D


## Called when the cleanup timer expires
## Removes the decal from the scene
func _on_timer_timeout() -> void:
	queue_free()
