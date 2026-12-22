class_name WeaponRecoilData
extends Resource


# ==================================================
# RECOIL PATTERN
# ==================================================

@export_category("Recoil Pattern")

# X = Horizontal
# Y = Vertical
# Values in degrees

@export var recoil_pattern: PackedVector2Array = PackedVector2Array([
	Vector2(0.0, 0.0),
	Vector2(0.1, 0.4),
	Vector2(-0.1, 0.8),
	Vector2(0.2, 1.2),
	Vector2(0.3, 1.5),
	Vector2(-0.2, 1.8),
	Vector2(-0.4, 2.0),
	Vector2(0.1, 2.2)
])

@export var recoil_multiplier: float = 1.0


# ==================================================
# BASE SPREAD
# ==================================================

@export_category("Base Spread")

@export var standing_spread: float = 0.20
@export var crouching_spread: float = 0.10

@export_range(0.0, 1.0, 0.01)
var ads_spread_multiplier: float = 0.5


# ==================================================
# MOVEMENT INACCURACY
# ==================================================

@export_category("Movement Inaccuracy")

@export var movement_spread: float = 4.0
@export var airborne_spread: float = 8.0

@export var reference_move_speed: float = 5.0

@export_range(0.0, 1.0, 0.01)
var crouch_movement_multiplier: float = 0.65


# ==================================================
# FIRING INACCURACY
# ==================================================

@export_category("Firing Inaccuracy")

@export var spread_per_shot: float = 0.20
@export var max_shot_spread: float = 2.0


# ==================================================
# RECOVERY
# ==================================================

@export_category("Recovery")

@export var recoil_recovery_delay: float = 0.30
@export var recoil_recovery_speed: float = 5.0

@export var spread_recovery_delay: float = 0.20
@export var spread_recovery_speed: float = 0.65


# ==================================================
# CAMERA RECOIL
# ==================================================

@export_category("Camera Recoil")

@export var camera_recoil_strength: float = 1.5
@export var camera_recoil_speed: float = 25.0
@export var camera_recoil_recovery: float = 12.0

@export_range(0.0, 1.0, 0.01)
var camera_recoil_ads_multiplier: float = 0.8

@export var camera_recoil_max: float = 4.0
