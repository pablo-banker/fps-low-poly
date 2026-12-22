class_name WeaponAimController
extends Node

@export_category("ADS")
@export var ads_position: Vector3 = Vector3(
	-0.15, 0.115, 0.28
)

@export var ads_speed: float = 12.0
@export var ads_fov: float = 65.0

@export_range(0.0, 1.0) var ads_sway_multiplier: float = 0.15
@export_range(0.0, 1.0) var ads_bob_multiplier: float = 0.10
@export_range(0.0, 1.0) var ads_movement_multiplier: float = 0.10
@export_range(0.0, 1.0) var ads_tilt_multiplier: float = 0.05
@export_range(0.0, 1.0) var ads_vertical_multiplier: float = 0.25
@export_range(0.0, 1.0) var ads_crouch_multiplier: float = 0

@export_category("Item Aim")

@export var item_aim_zoom: float = 10.0
@export var item_aim_speed: float = 10.0


@export_category("References")

@export var crosshair: GameCrosshair

var default_fov: float
var is_aiming: bool = false
var aim_weight: float = 0.0
var is_item_aiming: bool = false
var item_aim_weight: float = 0.0

var _camera: Camera3D
var _player: Player
var _view_model: ViewModel


func setup(camera: Camera3D, player: Player, view_model: ViewModel) -> void:
	_camera = camera
	_player = player
	_view_model = view_model
	default_fov = _camera.fov


func update_aim(delta: float, gun: Gun) -> void:
	handle_ads(delta, gun)
	update_equipment_fov(delta)

	if is_instance_valid(crosshair):
		crosshair.aim_weight = aim_weight


func reset_weapon_aim() -> void:
	is_aiming = false
	aim_weight = 0.0

	if is_instance_valid(crosshair):
		crosshair.aim_weight = 0.0


# ==================================================
# ADS AND FOV
# ==================================================

func handle_ads(delta: float, gun: Gun) -> void:
	is_aiming = (
		is_instance_valid(gun)
		and not _player.is_dead
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and Input.is_action_pressed("aim")
		and not gun.is_reloading
		and not _view_model.is_switching
	)

	var target_weight: float = (
		1.0 if is_aiming else 0.0
	)

	aim_weight = lerpf(
		aim_weight,
		target_weight,
		smooth_weight(ads_speed, delta)
	)


func update_equipment_fov(delta: float) -> void:

	var target_weight: float = (
		1.0 if is_item_aiming
		and not _view_model.is_switching
		and not _player.is_dead
		else 0.0
	)

	item_aim_weight = lerpf(
		item_aim_weight,
		target_weight,
		1.0 - exp(-item_aim_speed * delta)
	)

	var weapon_fov := lerpf(
		default_fov,
		ads_fov,
		aim_weight
	)

	var item_fov := clampf(
		default_fov - item_aim_zoom,
		1.0,
		179.0
	)

	_camera.fov = lerpf(
		weapon_fov,
		item_fov,
		item_aim_weight
	)


func smooth_weight(speed: float, delta: float) -> float:
	return 1.0 - exp(-maxf(speed, 0.0) * delta)
