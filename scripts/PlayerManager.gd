## Player manager - handles player registration, shooting logic, and damage
## Coordinates game logic between players on the server
extends Node

# Signals
signal player_connected

# Game balance constants
const WEAPON_DAMAGE = 20

# Player tracking
var players = {}
var local_username = "player"

# Scene references
@onready var world = get_tree().get_current_scene()
@onready var decal_manager = $"../DecalManager"
@onready var chat_manager = $"../ChatManager"

## Registers the local player with the server using preset username
func register_with_preset_username() -> void:
	register_player.rpc_id(1, local_username)


## Server-side RPC to register a new player
## Stores player info and updates their username label
@rpc("any_peer", "reliable", "call_remote")
func register_player(username: String) -> void:
	var new_player_id = multiplayer.get_remote_sender_id()
	players[str(new_player_id)] = {"name": username}

	# Find the player node and set their username
	for child in world.get_children():
		if child.is_in_group("player") and child.name == str(new_player_id):
			child.set_username(username)

## Sends shoot request to server
func shoot() -> void:
	shoot_rpc.rpc_id(1)


## Server-side RPC that processes shooting logic
## Performs raycast hit detection, applies damage, and spawns decals
@rpc("any_peer", "reliable")
func shoot_rpc() -> void:
	if not multiplayer.is_server():
		return

	var player_id = multiplayer.get_remote_sender_id()
	var player = world.get_node_or_null(str(player_id))
	if not player:
		return

	var raycast = player.raycast

	if raycast.is_colliding():
		var hit_object = raycast.get_collider()

		# Always add bullet decal at hit location
		decal_manager.add_bullet_decal(raycast)

		# If we hit another player, apply damage
		if hit_object.is_in_group("player"):
			player.hit_other_player.rpc_id(player_id, hit_object.username)
			hit_object.receive_damage.rpc_id(hit_object.get_multiplayer_authority(), WEAPON_DAMAGE)
			hit_object.health -= WEAPON_DAMAGE
			check_health(hit_object, player)


## Checks if player is dead and triggers respawn if needed
func check_health(player: CharacterBody3D, shot_by: CharacterBody3D) -> void:
	if player.health <= 0:
		player.respawn.rpc()
		death_message(player.username, shot_by.username)


## Broadcasts death message to all clients
func death_message(killed: String, killer: String) -> void:
	chat_manager.send_message.rpc(killed + " was killed by " + killer)
