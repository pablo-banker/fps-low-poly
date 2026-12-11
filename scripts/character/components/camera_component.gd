extends Node
class_name PlayerCameraComponent

@export_category("References")
@export var player: CharacterBody3D
@export var head: Node3D
@export var camera: Camera3D
@export var weapon_holder: WeaponHolder

@export_category("Mouse Look")
@export var mouse_sensitivity: float = 0.002

@export_category("Head Bobbing")
@export var head_bob_frequency: float = 12.0
@export var head_bob_amount: float = 0.015
@export var head_bob_speed: float = 12.0

@export_category("Camera Tilt")
@export var tilt_amount: float = 0.2
@export var tilt_speed: float = 12.0

@export_category("Landing Effect")
@export var landing_intensity: float = 0.008
@export var landing_recovery: float = 12.0
@export var landing_max_offset: float = 0.12

@export_category("Camera Recoil")
@export var recoil_strength: float = 1.5
@export var recoil_speed: float = 25.0
@export var recoil_recovery: float = 12.0


var camera_initial_position: Vector3

var head_bob_time: float = 0.0
var head_bob_offset: Vector3 = Vector3.ZERO

var current_tilt: float = 0.0
var landing_offset: float = 0.0

var recoil_target: float = 0.0
var recoil_current: float = 0.0


var gun: Gun

func _ready() -> void:
	camera_initial_position = camera.position

	weapon_holder.weapon_changed.connect(on_weapon_changed)

	on_weapon_changed(weapon_holder.gun)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			handle_mouse_look(event)


func update_camera(delta: float) -> void:
	handle_landing_recovery(delta)
	handle_head_bobbing(delta)
	handle_camera_tilt(delta)
	handle_recoil(delta)


func on_weapon_changed(new_gun: Gun) -> void:
	if is_instance_valid(gun):
		if gun.fired.is_connected(add_recoil):
			gun.fired.disconnect(add_recoil)

	gun = new_gun

	recoil_target = 0.0
	recoil_current = 0.0

	if is_instance_valid(gun):
		gun.fired.connect(add_recoil)

# MOUSE LOOK

func handle_mouse_look(
	event: InputEventMouseMotion
) -> void:

	player.rotate_y(
		-event.relative.x * mouse_sensitivity
	)

	head.rotate_x(
		-event.relative.y * mouse_sensitivity
	)

	head.rotation.x = clampf(
		head.rotation.x,
		deg_to_rad(-89),
		deg_to_rad(89)
	)


# HEAD BOBBING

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
			delta * head_bob_frequency * multiplier
		)

		target.x = sin(head_bob_time * 0.5)
		target.y = sin(head_bob_time)

		target *= head_bob_amount * multiplier

	head_bob_offset = head_bob_offset.lerp(
		target,
		1.0 - exp(-head_bob_speed * delta)
	)

	camera.position = (
		camera_initial_position
		+ head_bob_offset
		+ Vector3(0, landing_offset, 0)
	)


# CAMERA TILT

func handle_camera_tilt(delta: float) -> void:
	var local_velocity = (
		player.global_transform.basis.inverse()
		* player.velocity
	)

	var lateral_movement = clampf(
		local_velocity.x / maxf(player.normal_speed, 0.001),
		-1.0,
		1.0
	)

	var target_tilt = (
		-lateral_movement * deg_to_rad(tilt_amount)
	)

	if not player.is_on_floor():
		target_tilt = 0.0

	current_tilt = lerpf(
		current_tilt,
		target_tilt,
		1.0 - exp(-tilt_speed * delta)
	)

	camera.rotation.z = current_tilt


# LANDING

func apply_landing(fall_speed: float) -> void:
	landing_offset = -minf(
		absf(fall_speed) * landing_intensity,
		landing_max_offset
	)


func handle_landing_recovery(delta: float) -> void:
	landing_offset = lerpf(
		landing_offset,
		0.0,
		1.0 - exp(-landing_recovery * delta)
	)


# RECOIL

func add_recoil() -> void:
	recoil_target += deg_to_rad(recoil_strength)


func handle_recoil(delta: float) -> void:
	recoil_target = lerpf(
		recoil_target,
		0.0,
		1.0 - exp(-recoil_recovery * delta)
	)

	recoil_current = lerpf(
		recoil_current,
		recoil_target,
		1.0 - exp(-recoil_speed * delta)
	)

	camera.rotation.x = recoil_current
