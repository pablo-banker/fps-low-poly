class_name PlayerCameraComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var player: CharacterBody3D
@export var head: Node3D
@export var camera: Camera3D
@export var weapon_holder: WeaponHolder


# ==================================================
# MOUSE LOOK
# ==================================================

@export_category("Mouse Look")

@export var mouse_sensitivity: float = 0.002


# ==================================================
# HEAD BOBBING
# ==================================================

@export_category("Head Bobbing")

@export var head_bob_frequency: float = 12.0
@export var head_bob_amount: float = 0.015
@export var head_bob_speed: float = 12.0


# ==================================================
# CAMERA TILT
# ==================================================

@export_category("Camera Tilt")

@export var tilt_amount: float = 0.2
@export var tilt_speed: float = 12.0


# ==================================================
# LANDING EFFECT
# ==================================================

@export_category("Landing Effect")

@export var landing_intensity: float = 0.008
@export var landing_recovery: float = 12.0
@export var landing_max_offset: float = 0.12


# ==================================================
# CAMERA RECOIL FALLBACK
# ==================================================

@export_category("Camera Recoil Fallback")

@export var recoil_strength: float = 1.5
@export var recoil_speed: float = 25.0
@export var recoil_recovery: float = 12.0
@export var recoil_max: float = 4.0


# ==================================================
# INTERNAL STATE
# ==================================================

var camera_initial_position: Vector3
var camera_initial_rotation: Vector3

var head_bob_time: float = 0.0
var head_bob_offset: Vector3 = Vector3.ZERO

var current_tilt: float = 0.0
var landing_offset: float = 0.0

var recoil_target: float = 0.0
var recoil_current: float = 0.0

var gun: Gun

var _sensitivity_multiplier: float = 1.0
var _ads_sensitivity_multiplier: float = 1.0
var _invert_y: bool = false
var _head_bob_multiplier: float = 1.0
var _camera_tilt_multiplier: float = 1.0

var _game_settings: GameSettingsStore


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	camera_initial_position = camera.position
	camera_initial_rotation = camera.rotation

	weapon_holder.weapon_changed.connect(
		on_weapon_changed
	)

	on_weapon_changed(weapon_holder.gun)

	_game_settings = get_node_or_null("/root/GameSettings") as GameSettingsStore

	if is_instance_valid(_game_settings):
		_game_settings.settings_applied.connect(_apply_game_settings)
		_apply_game_settings()


# ==================================================
# INPUT
# ==================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			handle_mouse_look(event)


# ==================================================
# UPDATE
# ==================================================

func update_camera(delta: float) -> void:
	handle_landing_recovery(delta)
	handle_head_bobbing(delta)
	handle_camera_tilt(delta)
	handle_recoil(delta)


# ==================================================
# WEAPON CHANGE
# ==================================================

func on_weapon_changed(new_gun: Gun) -> void:
	if is_instance_valid(gun):
		if gun.fired.is_connected(add_recoil):
			gun.fired.disconnect(add_recoil)

	gun = new_gun

	reset_recoil()

	if is_instance_valid(gun):
		gun.fired.connect(add_recoil)


# ==================================================
# MOUSE LOOK
# ==================================================

func handle_mouse_look(
	event: InputEventMouseMotion
) -> void:

	var aim_multiplier := lerpf(
		1.0,
		_ads_sensitivity_multiplier,
		clampf(weapon_holder.aim_weight, 0.0, 1.0)
	)

	var sensitivity := mouse_sensitivity * _sensitivity_multiplier * aim_multiplier
	var vertical_direction := 1.0 if _invert_y else -1.0

	player.rotate_y(-event.relative.x * sensitivity)
	head.rotate_x(vertical_direction * event.relative.y * sensitivity)

	head.rotation.x = clampf(
		head.rotation.x,
		deg_to_rad(-89),
		deg_to_rad(89)
	)


# ==================================================
# HEAD BOBBING
# ==================================================

func handle_head_bobbing(delta: float) -> void:
	var real_velocity = player.get_real_velocity()

	var speed = Vector2(
		real_velocity.x,
		real_velocity.z
	).length()

	var target = Vector3.ZERO

	if player.is_on_floor() and speed > 0.1:

		var multiplier = speed / maxf(
			player.normal_speed,
			0.001
		)

		head_bob_time += (
			delta
			* head_bob_frequency
			* multiplier
		)

		target.x = sin(head_bob_time * 0.5)
		target.y = sin(head_bob_time)

		target *= head_bob_amount * multiplier * _head_bob_multiplier

	head_bob_offset = head_bob_offset.lerp(
		target,
		smooth_weight(head_bob_speed, delta)
	)

	camera.position = (
		camera_initial_position
		+ head_bob_offset
		+ Vector3(0.0, landing_offset, 0.0)
	)


# ==================================================
# CAMERA TILT
# ==================================================

func handle_camera_tilt(delta: float) -> void:
	var local_velocity = (
		player.global_transform.basis.inverse()
		* player.velocity
	)

	var lateral_movement = clampf(
		local_velocity.x / maxf(
			player.normal_speed,
			0.001
		),
		-1.0,
		1.0
	)

	var target_tilt = (
		-lateral_movement
		* deg_to_rad(tilt_amount) * _camera_tilt_multiplier
	)

	if not player.is_on_floor():
		target_tilt = 0.0

	current_tilt = lerpf(
		current_tilt,
		target_tilt,
		smooth_weight(tilt_speed, delta)
	)

	camera.rotation.z = (
		camera_initial_rotation.z
		+ current_tilt
	)


# ==================================================
# LANDING
# ==================================================

func apply_landing(fall_speed: float) -> void:
	landing_offset = -minf(
		absf(fall_speed) * landing_intensity,
		landing_max_offset
	)


func handle_landing_recovery(delta: float) -> void:
	landing_offset = lerpf(
		landing_offset,
		0.0,
		smooth_weight(landing_recovery, delta)
	)


# ==================================================
# RECOIL DATA
# ==================================================

func get_recoil_data() -> WeaponRecoilData:
	if not is_instance_valid(gun):
		return null

	if not is_instance_valid(gun.recoil_controller):
		return null

	return gun.recoil_controller.recoil_data


# ==================================================
# CAMERA RECOIL
# ==================================================

func add_recoil() -> void:
	var data := get_recoil_data()

	var strength: float = recoil_strength
	var max_recoil: float = recoil_max

	if data != null:

		strength = data.camera_recoil_strength
		max_recoil = data.camera_recoil_max

		strength *= lerpf(
			1.0,
			data.camera_recoil_ads_multiplier,
			clampf(
				weapon_holder.aim_weight,
				0.0,
				1.0
			)
		)

	recoil_target += deg_to_rad(strength)

	recoil_target = clampf(
		recoil_target,
		0.0,
		deg_to_rad(maxf(max_recoil, 0.0))
	)


func handle_recoil(delta: float) -> void:
	var data := get_recoil_data()

	var speed: float = recoil_speed
	var recovery: float = recoil_recovery

	if data != null:
		speed = data.camera_recoil_speed
		recovery = data.camera_recoil_recovery

	recoil_target = lerpf(
		recoil_target,
		0.0,
		smooth_weight(recovery, delta)
	)

	recoil_current = lerpf(
		recoil_current,
		recoil_target,
		smooth_weight(speed, delta)
	)

	camera.rotation.x = (
		camera_initial_rotation.x
		+ recoil_current
	)


# ==================================================
# RECOIL RESET
# ==================================================

func reset_recoil() -> void:
	recoil_target = 0.0
	recoil_current = 0.0

	if is_instance_valid(camera):
		camera.rotation.x = camera_initial_rotation.x


# ==================================================
# SMOOTHING
# ==================================================

func smooth_weight(
	speed: float,
	delta: float
) -> float:

	return 1.0 - exp(
		-maxf(speed, 0.0) * delta
	)


# ==================================================
# GAME SETTINGS
# ==================================================

func _apply_game_settings() -> void:
	if not is_instance_valid(_game_settings):
		return

	_sensitivity_multiplier = float(_game_settings.get_setting("mouse", "sensitivity", 1.0))
	_ads_sensitivity_multiplier = float(_game_settings.get_setting("mouse", "ads_sensitivity", 1.0))
	_invert_y = bool(_game_settings.get_setting("mouse", "invert_y", false))
	_head_bob_multiplier = float(_game_settings.get_setting("gameplay", "head_bob", 1.0))
	_camera_tilt_multiplier = float(_game_settings.get_setting("gameplay", "camera_tilt", 1.0))
