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
var _game_settings: GameSettingsStore
var _fov_multiplier: float = 1.0


func setup(camera: Camera3D, player: Player, view_model: ViewModel) -> void:
	var previous_camera := _camera
	_camera = camera
	_player = player
	_view_model = view_model

	if previous_camera != camera or default_fov <= 0.0:
		default_fov = _camera.fov

	_game_settings = get_node_or_null("/root/GameSettings") as GameSettingsStore

	if is_instance_valid(_game_settings):
		if not _game_settings.settings_applied.is_connected(_apply_game_settings):
			_game_settings.settings_applied.connect(_apply_game_settings)

		_apply_game_settings()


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

	# Scale both hip-fire and ADS from their original Inspector values.
	# The view-model camera and weapon positions are not modified.
	var base_fov := clampf(default_fov * _fov_multiplier, 1.0, 179.0)
	var target_ads_fov := clampf(ads_fov * _fov_multiplier, 1.0, base_fov)

	var weapon_fov := lerpf(
		base_fov,
		target_ads_fov,
		aim_weight
	)

	var item_fov := clampf(
		(default_fov - item_aim_zoom) * _fov_multiplier,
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


func _apply_game_settings() -> void:
	if is_instance_valid(_game_settings):
		_fov_multiplier = float(_game_settings.get_setting("gameplay", "fov", 1.0))
