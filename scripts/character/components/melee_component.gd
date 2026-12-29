class_name MeleeComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var weapon_holder: WeaponHolder
@export var melee_raycast: RayCast3D
@export var crosshair: GameCrosshair


# ==================================================
# ATTACK SETTINGS
# ==================================================

@export_category("Attack Settings")

@export var left_attack_action: StringName = &"shoot"
@export var right_attack_action: StringName = &"aim"

@export var continuous_attack: bool = true

@export var left_animation: StringName = &"punch_l"
@export var right_animation: StringName = &"punch_r"


# ==================================================
# DAMAGE SETTINGS
# ==================================================

@export_category("Damage Settings")

@export var left_damage: float = 15.0
@export var right_damage: float = 15.0

@export_range(0.1, 5.0, 0.1)
var attack_range: float = 1.6

# ==================================================
# AUDIO SETTINGS
# ==================================================

@export_category("Audio")

@export var impact_sound: AudioStreamPlayer

@export var enemy_impact_stream: AudioStream
@export var surface_impact_stream: AudioStream

@export_range(-40.0, 6.0, 0.5)
var impact_volume_db: float = -5.0

@export_group("Pitch Variation")

@export var pitch_min: float = 0.9
@export var pitch_max: float = 1.1

# ==================================================
# DEBUG
# ==================================================

@export_category("Debug")

@export var debug_enabled: bool = false


# ==================================================
# INTERNAL STATE
# ==================================================

var view_model: ViewModel

var is_attacking: bool = false
var current_attack: StringName = &""

var current_damage: float = 0.0
var impact_consumed: bool = false

# A held input from another equipment must not start a punch.
var _left_requires_release: bool = false
var _right_requires_release: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	set_process(false)
	initialize.call_deferred()


func initialize() -> void:
	if not is_instance_valid(weapon_holder):
		push_warning("MeleeComponent: WeaponHolder not assigned.")
		return

	if not is_instance_valid(melee_raycast):
		push_warning("MeleeComponent: RayCast not assigned.")
		return

	view_model = weapon_holder.view_model

	melee_raycast.add_exception(weapon_holder.player)

	melee_raycast.target_position = Vector3(
		0.0,
		0.0,
		-attack_range
	)

	view_model.animation_player.animation_finished.connect(
		on_animation_finished
	)

	view_model.melee_impact.connect(
		on_melee_impact
	)

	weapon_holder.weapon_changed.connect(
		on_weapon_changed
	)

	set_process(true)


# ==================================================
# INPUT
# ==================================================

func _process(_delta: float) -> void:
	if not is_instance_valid(view_model):
		return

	_update_attack_input_locks()

	if view_model.is_switching or view_model.is_armed():
		cancel_attack()
		return

	if not can_attack():
		return

	var left_pressed: bool = false
	var right_pressed: bool = false

	if continuous_attack:
		left_pressed = Input.is_action_pressed(
			left_attack_action
		)

		right_pressed = Input.is_action_pressed(
			right_attack_action
		)

	else:
		left_pressed = Input.is_action_just_pressed(
			left_attack_action
		)

		right_pressed = Input.is_action_just_pressed(
			right_attack_action
		)

	if left_pressed and not _left_requires_release:
		attack(left_animation, left_damage)

	elif right_pressed and not _right_requires_release:
		attack(right_animation, right_damage)


# Also observe release events so a quick release/repress between frames
# can safely rearm the corresponding action.
func _input(event: InputEvent) -> void:
	if event.is_action_released(left_attack_action) and not Input.is_action_pressed(left_attack_action):
		_left_requires_release = false
	if event.is_action_released(right_attack_action) and not Input.is_action_pressed(right_attack_action):
		_right_requires_release = false


func _update_attack_input_locks() -> void:
	var other_equipment := (
		view_model.has_item()
		or view_model.is_armed()
		or view_model.is_switching
		or view_model.current_library != &"unarmed"
	)

	if not Input.is_action_pressed(left_attack_action):
		_left_requires_release = false
	elif other_equipment:
		_left_requires_release = true

	if not Input.is_action_pressed(right_attack_action):
		_right_requires_release = false
	elif other_equipment:
		_right_requires_release = true


# ==================================================
# ATTACK VALIDATION
# ==================================================

func can_attack() -> bool:
	if not is_instance_valid(view_model):
		return false

	if view_model.has_item():
		return false

	if view_model.is_switching:
		return false

	if view_model.is_armed():
		return false

	if view_model.current_library != &"unarmed":
		return false

	if is_attacking:
		return false

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false

	return true


# ==================================================
# ATTACK
# ==================================================

func attack(
	animation_name: StringName,
	damage: float
) -> void:

	if not can_attack():
		return

	if not view_model.has_animation(animation_name):
		push_warning(
			"Punch animation not found: " + str(animation_name)
		)
		return

	current_attack = view_model.get_animation_path(
		animation_name
	)

	var animation: Animation = (
		view_model.animation_player.get_animation(
			current_attack
		)
	)

	if animation.loop_mode != Animation.LOOP_NONE:
		push_warning("Punch animation cannot loop.")
		current_attack = &""
		return

	is_attacking = true
	current_damage = damage
	impact_consumed = false

	view_model.animation_player.play(
		current_attack,
		0.0
	)


# ==================================================
# IMPACT
# ==================================================

func on_melee_impact(animation_name: StringName) -> void:
	if not is_attacking:
		return

	if impact_consumed:
		return

	if animation_name != current_attack:
		return

	if view_model.is_switching or view_model.is_armed():
		return

	impact_consumed = true

	melee_raycast.target_position = Vector3(
		0.0,
		0.0,
		-attack_range
	)

	melee_raycast.force_raycast_update()

	if not melee_raycast.is_colliding():

		if debug_enabled:
			print("Melee: Miss")

		return

	var collider = melee_raycast.get_collider()

	if not is_instance_valid(collider):
		return

	# Enemy impact
	if collider.has_method("take_damage"):

		play_impact_sound(enemy_impact_stream)

		collider.take_damage(current_damage)

		var killed: bool = false

		if is_instance_valid(collider):
			killed = collider.get("is_dead") == true

		if is_instance_valid(crosshair):
			crosshair.show_hitmarker(killed)

		if debug_enabled:
			print(
				"Melee: Damage = ",
				current_damage
			)

		return

	# Surface impact
	play_impact_sound(surface_impact_stream)

	if debug_enabled:
		print("Melee: Surface impact")
		
# ==================================================
# AUDIO
# ==================================================

func play_impact_sound(stream: AudioStream) -> void:
	if not is_instance_valid(impact_sound):
		return

	if stream == null:
		return

	impact_sound.stream = stream
	impact_sound.volume_db = impact_volume_db

	impact_sound.pitch_scale = randf_range(
		pitch_min,
		pitch_max
	)

	impact_sound.play()

# ==================================================
# ANIMATION EVENTS
# ==================================================

func on_animation_finished(
	animation_name: StringName
) -> void:

	if not is_attacking:
		return

	if animation_name != current_attack:
		return

	finish_attack.call_deferred(
		animation_name
	)


func finish_attack(animation_name: StringName) -> void:
	if not is_attacking:
		return

	if animation_name != current_attack:
		return

	if view_model.is_switching or view_model.is_armed():
		cancel_attack()
		return

	cancel_attack()

	if not view_model.has_item():
		view_model.play_idle()


# ==================================================
# WEAPON CHANGE
# ==================================================

func on_weapon_changed(_new_gun: Gun) -> void:
	# Instant transitions (including a consumed Medkit) can happen
	# between _process calls. Capture the held actions before rearming.
	_left_requires_release = Input.is_action_pressed(left_attack_action)
	_right_requires_release = Input.is_action_pressed(right_attack_action)
	cancel_attack()


# ==================================================
# CANCEL ATTACK
# ==================================================

func cancel_attack() -> void:
	is_attacking = false
	current_attack = &""
	current_damage = 0.0
	impact_consumed = false
