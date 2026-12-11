class_name WeaponMotionController
extends Node

# ==================================================
# MOUSE SWAY
# ==================================================

@export_category("Mouse Sway")
@export var sway_enabled: bool = true
@export var sway_amount: float = 0.0008
@export var sway_speed: float = 12.0
@export var sway_limit: float = 0.025


# ==================================================
# WEAPON BOBBING
# ==================================================

@export_category("Weapon Bobbing")
@export var bob_enabled: bool = true
@export var bob_amount_x: float = 0.004
@export var bob_amount_y: float = 0.006
@export var bob_speed: float = 12.0

@export var walk_multiplier: float = 0.5
@export var crouch_multiplier: float = 0.3


# ==================================================
# IDLE BREATHING
# ==================================================

@export_category("Idle Breathing")
@export var idle_enabled: bool = true
@export var idle_frequency: float = 1.8
@export var idle_amount_x: float = 0.001
@export var idle_amount_y: float = 0.002
@export var idle_speed: float = 5.0


# ==================================================
# MOVEMENT SWAY
# ==================================================

@export_category("Movement Sway")
@export var movement_sway_enabled: bool = true
@export var movement_sway_x: float = 0.012
@export var movement_sway_z: float = 0.008
@export var movement_sway_speed: float = 10.0


# ==================================================
# MOVEMENT INERTIA
# ==================================================

@export_category("Movement Inertia")
@export var inertia_enabled: bool = true
@export var inertia_amount: float = 0.0012
@export var inertia_limit: float = 0.035
@export var inertia_speed: float = 14.0


# ==================================================
# MOVEMENT INTENSITY
# ==================================================

@export_category("Movement Intensity")
@export_range(0.0, 1.0) var walk_motion_multiplier: float = 0.45
@export_range(0.0, 1.0) var crouch_motion_multiplier: float = 0.25

@export var motion_transition_speed: float = 10.0


# ==================================================
# STRAFE TILT
# ==================================================

@export_category("Strafe Tilt")
@export var strafe_tilt_enabled: bool = true
@export var strafe_tilt_amount: float = 4.0
@export var strafe_tilt_speed: float = 10.0


# ==================================================
# JUMP MOTION
# ==================================================

@export_category("Jump Motion")
@export var jump_motion_enabled: bool = true
@export var jump_impulse: float = 0.035
@export var air_motion_amount: float = 0.004
@export var air_motion_limit: float = 0.04
@export var jump_motion_speed: float = 12.0
@export var jump_recovery: float = 8.0


# ==================================================
# LANDING MOTION
# ==================================================

@export_category("Landing Motion")
@export var landing_motion_enabled: bool = true
@export var landing_amount: float = 0.006
@export var landing_limit: float = 0.065
@export var landing_recovery: float = 10.0


# ==================================================
# CROUCH MOTION
# ==================================================

@export_category("Crouch Motion")
@export var crouch_motion_enabled: bool = true

@export var crouch_position_offset: Vector3 = Vector3(
	0.0, -0.015, 0.025
)

@export var crouch_tilt_amount: float = 2.0
@export var crouch_motion_speed: float = 10.0


# ==================================================
# WEAPON RECOIL
# ==================================================

@export_category("Weapon Recoil")
@export var recoil_amount: float = 0.025
@export var recoil_speed: float = 30.0
@export var recoil_recovery: float = 15.0


var _holder: Node3D
var player: Player
var _aim: WeaponAimController

# Base transform
var initial_position: Vector3
var initial_rotation: Vector3
var initial_basis: Basis

# Mouse sway
var mouse_movement: Vector2 = Vector2.ZERO
var sway_offset: Vector3 = Vector3.ZERO

# Bobbing
var bob_offset: Vector3 = Vector3.ZERO
var current_multiplier: float = 1.0

# Idle
var idle_time: float = 0.0
var idle_offset: Vector3 = Vector3.ZERO

# Movement
var movement_offset: Vector3 = Vector3.ZERO
var inertia_offset: Vector3 = Vector3.ZERO
var motion_multiplier: float = 1.0

# Rotation
var strafe_tilt: float = 0.0

# Jump
var jump_target: float = 0.0
var jump_offset: float = 0.0
var air_offset: float = 0.0

# Landing
var landing_offset: float = 0.0

# Crouch
var crouch_weight: float = 0.0

# Recoil
var recoil_target: Vector3 = Vector3.ZERO
var recoil_offset: Vector3 = Vector3.ZERO


func setup(holder: Node3D, source_player: Player, aim: WeaponAimController) -> void:
	_holder = holder
	player = source_player
	_aim = aim
	initial_position = holder.position
	initial_rotation = holder.rotation
	initial_basis = holder.basis


func connect_movement_signals() -> void:
	if not player.movement.jumped.is_connected(on_jump):
		player.movement.jumped.connect(on_jump)

	if not player.movement.landed.is_connected(on_landing):
		player.movement.landed.connect(on_landing)


func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mouse_movement += event.relative


func update_motion(delta: float) -> void:
	handle_motion_intensity(delta)
	handle_sway(delta)
	handle_movement_sway(delta)
	handle_inertia(delta)
	handle_bobbing(delta)
	handle_idle_bobbing(delta)
	handle_strafe_tilt(delta)
	handle_vertical_motion(delta)
	handle_crouch_motion(delta)
	handle_recoil(delta)
	apply_weapon_transform()


func reset_recoil() -> void:
	recoil_target = Vector3.ZERO
	recoil_offset = Vector3.ZERO


# ==================================================
# TRANSFORM COMPOSITION
# ==================================================

func apply_weapon_transform() -> void:
	var base_position = initial_position.lerp(
		_aim.ads_position,
		_aim.aim_weight
	)

	var sway_factor = lerpf(
		1.0,
		_aim.ads_sway_multiplier,
		_aim.aim_weight
	)

	var bob_factor = lerpf(
		1.0,
		_aim.ads_bob_multiplier,
		_aim.aim_weight
	)

	var movement_factor = lerpf(
		1.0,
		_aim.ads_movement_multiplier,
		_aim.aim_weight
	) * motion_multiplier

	var tilt_factor = lerpf(
		1.0,
		_aim.ads_tilt_multiplier,
		_aim.aim_weight
	) * motion_multiplier

	var vertical_factor = lerpf(
		1.0,
		_aim.ads_vertical_multiplier,
		_aim.aim_weight
	)

	var crouch_factor = lerpf(
		1.0,
		_aim.ads_crouch_multiplier,
		_aim.aim_weight
	)

	var vertical_offset = Vector3(
		0.0,
		jump_offset + air_offset + landing_offset,
		0.0
	)

	var crouch_offset = (
		crouch_position_offset
		* crouch_weight
		* crouch_factor
	)

	# Final position

	_holder.position = (
		base_position
		+ sway_offset * sway_factor
		+ movement_offset * movement_factor
		+ inertia_offset * movement_factor
		+ bob_offset * bob_factor
		+ idle_offset * bob_factor
		+ vertical_offset * vertical_factor
		+ crouch_offset
		+ recoil_offset
	)

	# Final rotation

	var roll = strafe_tilt * tilt_factor

	var pitch = (
		deg_to_rad(crouch_tilt_amount)
		* crouch_weight
		* crouch_factor
	)

	var roll_basis = Basis(Vector3.BACK, roll)
	var pitch_basis = Basis(Vector3.RIGHT, pitch)

	_holder.basis = pitch_basis * roll_basis * initial_basis


# ==================================================
# MOUSE SWAY
# ==================================================

func handle_sway(delta: float) -> void:
	var target = Vector3.ZERO

	if sway_enabled:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			# Normalize mouse movement to a reference of 60 FPS.
			var normalized_mouse = (
				mouse_movement
				/ maxf(delta * 60.0, 0.001)
			)

			target = Vector3(
				-normalized_mouse.x * sway_amount,
				normalized_mouse.y * sway_amount,
				0.0
			)

			target = target.limit_length(sway_limit)

	sway_offset = sway_offset.lerp(
		target,
		smooth_weight(sway_speed, delta)
	)

	mouse_movement = Vector2.ZERO


# ==================================================
# MOVEMENT SWAY
# ==================================================

func handle_movement_sway(delta: float) -> void:
	var target = Vector3.ZERO

	if movement_sway_enabled:
		var local_velocity = player.local_velocity

		local_velocity.y = 0.0

		var normalized_velocity = (
			local_velocity
			/ maxf(player.normal_speed, 0.001)
		).limit_length(1.0)

		target = Vector3(
			-normalized_velocity.x * movement_sway_x,
			0.0,
			-normalized_velocity.z * movement_sway_z
		)

	movement_offset = movement_offset.lerp(
		target,
		smooth_weight(movement_sway_speed, delta)
	)


# ==================================================
# MOVEMENT INERTIA
# ==================================================

func handle_inertia(delta: float) -> void:
	var target = Vector3.ZERO

	if inertia_enabled:
		var acceleration = player.local_acceleration

		target = Vector3(
			-acceleration.x * inertia_amount,
			0.0,
			-acceleration.z * inertia_amount
		)

		target = target.limit_length(inertia_limit)

	inertia_offset = inertia_offset.lerp(
		target,
		smooth_weight(inertia_speed, delta)
	)


# ==================================================
# MOVEMENT INTENSITY
# ==================================================

func handle_motion_intensity(delta: float) -> void:
	var target: float = 1.0

	if player.is_crouching:
		target = crouch_motion_multiplier

	elif player.is_walking:
		target = walk_motion_multiplier

	motion_multiplier = lerpf(
		motion_multiplier,
		target,
		smooth_weight(motion_transition_speed, delta)
	)


# ==================================================
# WEAPON BOBBING
# ==================================================

func handle_bobbing(delta: float) -> void:
	var target = Vector3.ZERO
	var multiplier: float = 1.0

	if player.is_crouching:
		multiplier = crouch_multiplier

	elif player.is_walking:
		multiplier = walk_multiplier

	current_multiplier = lerpf(
		current_multiplier,
		multiplier,
		smooth_weight(motion_transition_speed, delta)
	)

	if bob_enabled and player.is_on_floor():
		var movement_weight = player.movement_weight

		var phase = player.head_bob_time

		target.x = (
			sin(phase * 0.5)
			* bob_amount_x
		)

		target.y = (
			sin(phase)
			* bob_amount_y
		)

		target *= movement_weight * current_multiplier

	bob_offset = bob_offset.lerp(
		target,
		smooth_weight(bob_speed, delta)
	)


# ==================================================
# IDLE BREATHING
# ==================================================

func handle_idle_bobbing(delta: float) -> void:
	var target = Vector3.ZERO

	idle_time += delta * idle_frequency

	if idle_enabled and player.is_on_floor():
		var idle_weight = 1.0 - smoothstep(
			0.0,
			0.2,
			player.horizontal_speed
		)

		target.x = sin(idle_time) * idle_amount_x

		target.y = cos(idle_time) * idle_amount_y

		target *= idle_weight

	idle_offset = idle_offset.lerp(
		target,
		smooth_weight(idle_speed, delta)
	)


# ==================================================
# STRAFE TILT
# ==================================================

func handle_strafe_tilt(delta: float) -> void:
	var target: float = 0.0

	if strafe_tilt_enabled:
		var lateral = clampf(
			player.local_velocity.x
			/ maxf(player.normal_speed, 0.001),
			-1.0,
			1.0
		)

		target = -lateral * deg_to_rad(
			strafe_tilt_amount
		)

	strafe_tilt = lerpf(
		strafe_tilt,
		target,
		smooth_weight(strafe_tilt_speed, delta)
	)


# ==================================================
# JUMP AND LANDING
# ==================================================

func on_jump() -> void:
	if not jump_motion_enabled:
		return

	jump_target = -jump_impulse

func on_landing(fall_speed: float) -> void:
	if landing_motion_enabled:
		landing_offset = -minf(
			fall_speed * landing_amount,
			landing_limit
		)

	jump_target = 0.0

func handle_vertical_motion(delta: float) -> void:
	if not jump_motion_enabled:
		jump_target = 0.0

	jump_offset = lerpf(
		jump_offset,
		jump_target,
		smooth_weight(jump_motion_speed, delta)
	)

	jump_target = lerpf(
		jump_target,
		0.0,
		smooth_weight(jump_recovery, delta)
	)

	var air_target: float = 0.0

	if jump_motion_enabled and not player.is_on_floor():
		air_target = clampf(
			-player.velocity.y * air_motion_amount,
			-air_motion_limit,
			air_motion_limit
		)

	air_offset = lerpf(
		air_offset,
		air_target,
		smooth_weight(jump_motion_speed, delta)
	)

	landing_offset = lerpf(
		landing_offset,
		0.0,
		smooth_weight(landing_recovery, delta)
	)


# ==================================================
# CROUCH MOTION
# ==================================================

func handle_crouch_motion(delta: float) -> void:
	var target: float = 0.0

	if crouch_motion_enabled and player.is_crouching:
		target = 1.0

	crouch_weight = lerpf(
		crouch_weight,
		target,
		smooth_weight(crouch_motion_speed, delta)
	)


# ==================================================
# RECOIL
# ==================================================

func add_recoil() -> void:
	recoil_target.z += recoil_amount

func handle_recoil(delta: float) -> void:
	recoil_target = recoil_target.lerp(
		Vector3.ZERO,
		smooth_weight(recoil_recovery, delta)
	)

	recoil_offset = recoil_offset.lerp(
		recoil_target,
		smooth_weight(recoil_speed, delta)
	)


# ==================================================
# UTILITIES
# ==================================================

func smooth_weight(speed: float, delta: float) -> float:
	return 1.0 - exp(-maxf(speed, 0.0) * delta)
