## Decal manager - handles spawning bullet holes and blood splatters
## Places decals on surfaces where bullets hit
extends Node

# Decal prefabs
@onready var decal = preload("res://scenes/bullet_decal.tscn")
@onready var decal_blood = preload("res://scenes/bullet_decal_blood.tscn")

# Rotation constant for floor decals
const FLOOR_DECAL_ROTATION = 90


## Adds a bullet decal at the raycast hit location
## Sends RPC to spawn decal on all clients
func add_bullet_decal(raycast: RayCast3D) -> void:
	var collider = raycast.get_collider()
	var collision_normal = raycast.get_collision_normal()
	var collision_point = raycast.get_collision_point()

	add_bullet_decal_rpc.rpc(collider.get_path(), collision_point, collision_normal)


## Server RPC that spawns the decal on all clients
## Uses blood decal for players, normal decal for other surfaces
@rpc("call_local", "authority")
func add_bullet_decal_rpc(parent_path: NodePath, collision_point: Vector3, collision_normal: Vector3) -> void:
	var collider = get_node(parent_path)

	# Choose decal type based on what was hit
	var decal_instance = decal_blood.instantiate() if collider.is_in_group("player") else decal.instantiate()

	# If collider has a decals child node, attach there instead
	if "decals" in collider:
		collider = collider.decals

	collider.add_child(decal_instance, true)

	# Position decal at hit point
	decal_instance.global_transform.origin = collision_point

	# Orient decal based on surface normal
	if collision_normal == Vector3.DOWN:
		decal_instance.rotation_degrees.x = FLOOR_DECAL_ROTATION
	elif collision_normal != Vector3.UP:
		decal_instance.look_at(collision_point - collision_normal, Vector3(0, 1, 0))
