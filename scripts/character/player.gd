extends CharacterBody3D
class_name Player


@onready var movement: PlayerMovementComponent = $Components/MovementComponent
@onready var camera_controller: PlayerCameraComponent = $Components/CameraComponent
@onready var audio: PlayerAudioComponent = $Components/AudioComponent
@onready var combat: CombatComponent = $Components/CombatComponent
@onready var inventory: InventoryComponent = $Components/InventoryComponent
@onready var health: HealthComponent = $Components/HealthComponent
@onready var item_inventory: ItemInventoryComponent = $Components/ItemInventoryComponent
@onready var view_model_collision: ViewModelCollisionComponent = $Components/ViewModelCollisionComponent

@onready var weapon_holder: WeaponHolder = $Head/Camera3D/WeaponHolder
@onready var state_machine: StateMachine = $StateMachine

# ==================================================
# DEATH SETTINGS
# ==================================================

@export_category("Death")

@export var gameplay_nodes: Array[Node] = []

var saved_process_modes: Dictionary = {}
var gameplay_enabled: bool = true


# COMBAT

var view_model: ViewModel:
	get:
		return weapon_holder.view_model


var gun: Gun:
	get:
		return weapon_holder.gun

# COMPATIBILITY

var normal_speed: float:
	get:
		return movement.normal_speed

var is_walking: bool:
	get:
		return movement.is_walking

var is_crouching: bool:
	get:
		return movement.is_crouching

var head_bob_time: float:
	get:
		return camera_controller.head_bob_time

var local_velocity: Vector3:
	get:
		return movement.local_velocity

var local_acceleration: Vector3:
	get:
		return movement.local_acceleration

var horizontal_speed: float:
	get:
		return movement.horizontal_speed

var movement_weight: float:
	get:
		return movement.movement_weight

# HEALTH

var current_health: float:
	get:
		return health.current_health


var max_health: float:
	get:
		return health.max_health


var is_dead: bool:
	get:
		return health.is_dead

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	movement.jumped.connect(audio.play_jump)
	movement.landed.connect(handle_landing)

	state_machine.initialize(self)
	
	health.damaged.connect(on_damaged)
	health.healed.connect(on_healed)
	health.died.connect(on_death)
	
	health.health_changed.connect(on_health_state_changed)

# ==================================================
# INPUT
# ==================================================

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton:
		if event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return

		if not event.shift_pressed:
			return

		match event.physical_keycode:
			KEY_J:
				take_damage(10.0)

			KEY_K:
				heal(20.0)

			KEY_L:
				health.reset_health()

# ==================================================
# PHYSICS
# ==================================================

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector3.ZERO
		return

	movement.update_movement(delta)

	state_machine.physics_update(delta)

	# ViewModel collision constraint.

	movement.prepare_physics()

	move_and_slide()

	movement.post_movement(delta)

	state_machine.post_physics_update(delta)

	camera_controller.update_camera(delta)

	audio.update_audio()
	
# ==================================================
# EVENTS
# ==================================================

func handle_landing(fall_speed: float) -> void:
	camera_controller.apply_landing(fall_speed)

	audio.play_landing(fall_speed)


# ==================================================
# HEALTH
# ==================================================

func take_damage(amount: float) -> void:
	health.take_damage(amount)


func heal(amount: float) -> void:
	health.heal(amount)


func get_health_ratio() -> float:
	return health.get_health_ratio()
	
# ==================================================
# HEALTH EVENTS
# ==================================================

func on_health_state_changed(current: float, _maximum: float) -> void:
	if current > 0.0 and not gameplay_enabled:
		set_gameplay_enabled(true)

func on_damaged(amount: float) -> void:
	print("Player damage: ", amount)
	print("Current health: ", current_health)


func on_healed(amount: float) -> void:
	print("Player healed: ", amount)
	print("Current health: ", current_health)

func on_death() -> void:
	set_gameplay_enabled(false)

	print("Player died")


# ==================================================
# GAMEPLAY STATE
# ==================================================

func set_gameplay_enabled(enabled: bool) -> void:
	if gameplay_enabled == enabled:
		return

	gameplay_enabled = enabled

	if enabled:
		enable_gameplay()
	else:
		disable_gameplay()


func disable_gameplay() -> void:
	velocity = Vector3.ZERO

	saved_process_modes.clear()

	for node in gameplay_nodes:
		if not is_instance_valid(node):
			continue

		if saved_process_modes.has(node):
			continue

		saved_process_modes[node] = node.process_mode

		node.process_mode = Node.PROCESS_MODE_DISABLED


func enable_gameplay() -> void:
	for node in saved_process_modes:
		if not is_instance_valid(node):
			continue

		node.process_mode = saved_process_modes[node]

	saved_process_modes.clear()
