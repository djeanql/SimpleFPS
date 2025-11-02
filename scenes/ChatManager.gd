## Chat manager - handles displaying death messages and other chat
extends Node

@onready var chat_label = $"../../CanvasLayer/HUD/ChatLabel"


## Server RPC to send a chat message to all clients
@rpc("authority")
func send_message(message: String) -> void:
	chat_label.text = message
