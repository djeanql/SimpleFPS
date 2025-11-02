## Player character controller
## Handles player movement, camera, shooting, health, and input for the FPS game
extends CharacterBody3D

# Signals
signal health_changed(health_value)  # Emitted when player takes damage or respawns
signal shoot  # Emitted when player fires their weapon

# Scene references
@onready var world = get_tree().get_current_scene()
@onready var network_manager = world.network_manager
@onready var player_manager = world.player_manager
@onready var camera = $Camera3D
@onready var anim_player = $AnimationPlayer
@onready var muzzle_flash = $Camera3D/pistol/MuzzleFlash
@onready var raycast = $Camera3D/RayCast3D
@onready var gun_sound_player = $Camera3D/pistol/GunSoundPlayer
@onready var hit_sound_player = $HitSoundPlayer
@onready var death_sound_player = $DeathSoundPlayer
@onready var decals = $decals
@onready var username_label = $UsernameLabel

# Player state
@export var username = name
@export var health = 100

# Movement constants
const SPEED = 8.0
const JUMP_VELOCITY = 7.0
const GRAVITY = 20.0

# Camera constants
const DEFAULT_MOUSE_SENSITIVITY = 0.003
const MOUSE_SENSITIVITY_SCALE = 1000.0  # Scale factor for UI slider conversion
const PITCH_MIN_VARIATION = 0.85  # Minimum pitch for gunshot sound
const PITCH_MAX_VARIATION = 1.15  # Maximum pitch for gunshot sound

# Player configuration
const MAX_HEALTH = 100
const SERVER_ID = 1  # The server is always peer ID 1

# State variables
var mouse_sensitivity = DEFAULT_MOUSE_SENSITIVITY
var paused = false

## Sets the network authority when entering the scene tree
func _enter_tree() -> void:
	set_multiplayer_authority(str(name).to_int())


## Initializes the player for the local authority only
## Sets up UI connections, captures mouse, and registers player with server
func _ready() -> void:
	if not is_multiplayer_authority():
		return

	# Hide username label for local player
	username_label.hide()

	# Register player with server
	player_manager.register_with_preset_username()
	username = player_manager.local_username
	username_label.text = username

	# Connect UI signals
	get_node("../CanvasLayer/PauseMenu/MarginContainer/VBoxContainer/MouseSensitivitySlider").value_changed.connect(change_mouse_sensitivity)
	world.pause.connect(pause)
	world.unpause.connect(unpause)

	# Initialize camera and input
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.current = true

## Handles input events for camera look and shooting
func _unhandled_input(event: InputEvent) -> void:
	if paused or not is_multiplayer_authority():
		return

	# Handle mouse look
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)

	# Handle shooting
	if Input.is_action_just_pressed("shoot") and anim_player.current_animation != "shoot":
		shoot_effects.rpc()
		shoot.emit()

## Physics update for movement, gravity, and animations
func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	# Apply gravity when not on floor
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	# Handle jump input
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get input direction and convert to world space
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Apply movement or friction
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	# Update animations based on movement state
	# Don't interrupt shooting animation
	if anim_player.current_animation != "shoot":
		if input_dir != Vector2.ZERO and is_on_floor():
			anim_player.play("move")
		else:
			anim_player.play("idle")

	move_and_slide()

## Plays shooting visual and audio effects
## Called via RPC to sync across all clients
@rpc("call_local")
func shoot_effects() -> void:
	gun_sound_player.pitch_scale = randf_range(PITCH_MIN_VARIATION, PITCH_MAX_VARIATION)
	gun_sound_player.play()
	anim_player.stop()
	anim_player.play("shoot")
	muzzle_flash.restart()
	muzzle_flash.emitting = true


## Applies damage to this player
## Server-authoritative: only accepts damage from server (peer ID 1)
@rpc("any_peer", "call_local")
func receive_damage(damage: int) -> void:
	# Verify message is from server for security
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return

	health -= damage
	hit_sound_player.play()
	health_changed.emit(health)


## Respawns the player at origin with full health
## Server-authoritative: only server can trigger respawn
@rpc("any_peer", "call_local")
func respawn() -> void:
	# Verify message is from server for security
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return

	death_sound_player.play()

	# Clean up all blood/bullet decals on player
	for decal in decals.get_children():
		decals.remove_child(decal)

	# Reset position and health
	position = Vector3.ZERO
	health = MAX_HEALTH
	health_changed.emit(health)

## Plays feedback sound when this player hits another player
@rpc("any_peer")
func hit_other_player(player_name: String) -> void:
	$HitOtherPlayerSoundPlayer.play()


## Called when animation finishes to return to idle state
func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "shoot":
		anim_player.play("idle")


## Sets the player's username and updates the label
func set_username(uname: String) -> void:
	username = uname
	username_label.text = username


## Updates mouse sensitivity from UI slider
func change_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = value / MOUSE_SENSITIVITY_SCALE


## Pauses the player and shows mouse cursor
func pause() -> void:
	paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Unpauses the player and captures mouse cursor
func unpause() -> void:
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
