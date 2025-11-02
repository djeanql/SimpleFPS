## World manager - main game scene controller
## Handles UI, pause menu, and coordinates between managers
extends Node

# Signals
signal pause  # Emitted when game is paused
signal unpause  # Emitted when game is unpaused

# UI references
@onready var main_menu = $CanvasLayer/MainMenu
@onready var address_entry = $CanvasLayer/MainMenu/MarginContainer/VBoxContainer/AddressEntry
@onready var username_entry = $CanvasLayer/MainMenu/MarginContainer/VBoxContainer/UsernameEntry
@onready var hud = $CanvasLayer/HUD
@onready var health_bar = $CanvasLayer/HUD/HealthBar
@onready var chat_label = $CanvasLayer/HUD/ChatLabel
@onready var hosting_label = $CanvasLayer/HUD/HostingLabel

# Manager references
@onready var network_manager = $Managers/NetworkManager
@onready var player_manager = $Managers/PlayerManager

# State
var pause_menu_open = false

## Updates window title with FPS counter every frame
func _process(_delta: float) -> void:
	DisplayServer.window_set_title("Simple FPS | FPS: " + str(Engine.get_frames_per_second()))


## Handles pause menu toggle
func _unhandled_input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("quit"):
		if not pause_menu_open:
			$CanvasLayer/PauseMenu.show()
			pause_menu_open = true
			pause.emit()
		else:
			$CanvasLayer/PauseMenu.hide()
			pause_menu_open = false
			unpause.emit()


## Called when host button is pressed
## Starts the game as a server
func _on_host_button_pressed() -> void:
	main_menu.hide()
	hud.show()
	hosting_label.show()

	network_manager.start_server()


## Called when join button is pressed
## Connects to server as a client
func _on_join_button_pressed() -> void:
	main_menu.hide()
	hud.show()

	# Use defaults if fields are empty
	var address = "localhost" if not address_entry.text else address_entry.text
	var username = "player" if not username_entry.text else username_entry.text

	player_manager.local_username = username
	network_manager.start_client(address)


## Called when mouse sensitivity slider changes
func _on_mouse_sensitivity_slider_value_changed(_value: float) -> void:
	get_tree().call_group("player", "change_mouse_sensitivity")


## Called when resume button is pressed in pause menu
func _on_resume_button_pressed() -> void:
	$CanvasLayer/PauseMenu.hide()
	pause_menu_open = false
	unpause.emit()


## Updates the health bar UI when player takes damage
## TODO: Move this to a dedicated UIManager class
func update_health_bar(health_value: int) -> void:
	health_bar.value = health_value


## Called when exit button is pressed
## Quits the game
func _on_exit_button_pressed() -> void:
	get_tree().quit()
