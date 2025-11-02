## Network manager - handles server/client connections and player spawning
## Manages multiplayer peer connections using ENet
extends Node

# Constants
const Player = preload("res://scenes/player.tscn")
const PORT = 8888

# Scene references
@onready var world = get_tree().get_current_scene()
@onready var player_manager = $"../PlayerManager"

# Network state
var players = {}
var enet_peer = ENetMultiplayerPeer.new()

## Starts the game as a server
## Creates server peer and sets up connection callbacks
func start_server() -> void:
	# upnp_setup()  # Uncomment to enable UPnP port forwarding

	enet_peer.create_server(PORT)
	multiplayer.multiplayer_peer = enet_peer
	multiplayer.peer_connected.connect(add_player)
	multiplayer.peer_disconnected.connect(remove_player)


## Connects to a server as a client
func start_client(addr: String) -> void:
	enet_peer.create_client(addr, PORT)
	multiplayer.multiplayer_peer = enet_peer


## Called when a peer connects to the server
## Spawns a player instance for the new peer
func add_player(peer_id: int) -> void:
	var player = Player.instantiate()
	player.name = str(peer_id)
	world.add_child(player)

	# Connect health bar for local player
	if player.is_multiplayer_authority():
		player.health_changed.connect(world.update_health_bar)

	# Connect shooting to player manager
	player.shoot.connect(player_manager.shoot)


## Server-side RPC to register player information
@rpc("any_peer", "reliable")
func register_player(new_player_info: Dictionary) -> void:
	var new_player_id = multiplayer.get_remote_sender_id()
	players[new_player_id] = new_player_info


## Called when a peer disconnects
## Removes the player from the scene
func remove_player(peer_id: int) -> void:
	var player = get_node_or_null(str(peer_id))
	if player:
		player.queue_free()


## Called by MultiplayerSpawner when a node is spawned
## Sets up signal connections for spawned players
func _on_multiplayer_spawner_spawned(node: Node) -> void:
	if node.is_multiplayer_authority():
		node.health_changed.connect(world.update_health_bar)

	if node.is_in_group("player"):
		node.shoot.connect(player_manager.shoot)

## Attempts to set up UPnP port forwarding for hosting
## Discovers gateway, maps port, and displays external IP if successful
func upnp_setup() -> void:
	var upnp = UPNP.new()

	# Discover UPnP gateway
	var discover_result = upnp.discover()
	if discover_result != UPNP.UPNP_RESULT_SUCCESS:
		push_warning("UPnP discovery failed with error: %s" % discover_result)
		return

	# Validate gateway
	if not upnp.get_gateway() or not upnp.get_gateway().is_valid_gateway():
		push_warning("UPnP gateway is invalid")
		return

	# Map port for external connections
	var map_result = upnp.add_port_mapping(PORT)
	if map_result != UPNP.UPNP_RESULT_SUCCESS:
		push_warning("UPnP port mapping failed with error: %s" % map_result)
		return

	# Success - display external address
	var external_address = upnp.query_external_address()
	print("UPnP setup successful! External address: %s" % external_address)

	# Update UI with hosting information
	# TODO: Move this to a dedicated UIManager class
	$"../../CanvasLayer/HUD/HostingLabel".text = "Hosting: %s" % external_address
	$"../../CanvasLayer/HUD/UpnpLabel".show()
