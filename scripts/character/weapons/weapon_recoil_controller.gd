class_name WeaponRecoilController
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var recoil_data: WeaponRecoilData


# ==================================================
# INTERNAL STATE
# ==================================================

var pattern_progress: float = 0.0
var shot_spread: float = 0.0

var time_since_last_shot: float = 0.0

var current_recoil: Vector2 = Vector2.ZERO

var _rng := RandomNumberGenerator.new()


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_rng.randomize()


# ==================================================
# UPDATE
# ==================================================

func _process(delta: float) -> void:
	if recoil_data == null:
		return

	time_since_last_shot += delta

	update_recoil_recovery(delta)
	update_spread_recovery(delta)


# ==================================================
# RECOIL PATTERN
# ==================================================

func get_pattern_offset() -> Vector2:
	if recoil_data == null:
		return Vector2.ZERO

	var pattern := recoil_data.recoil_pattern

	if pattern.is_empty():
		return Vector2.ZERO

	var index: int = clampi(
		roundi(pattern_progress),
		0,
		pattern.size() - 1
	)

	return (
		pattern[index]
		* recoil_data.recoil_multiplier
	)


# ==================================================
# ACCURACY
# ==================================================

func get_spread(
	horizontal_speed: float,
	is_grounded: bool,
	is_crouching: bool,
	aim_weight: float
) -> float:

	if recoil_data == null:
		return 0.0

	# Base spread.

	var base_spread: float = (
		recoil_data.crouching_spread
		if is_crouching
		else recoil_data.standing_spread
	)

	# ADS influence on base accuracy.

	base_spread *= lerpf(
		1.0,
		recoil_data.ads_spread_multiplier,
		clampf(aim_weight, 0.0, 1.0)
	)

	# Movement inaccuracy.

	var speed_ratio: float = clampf(
		horizontal_speed / maxf(
			recoil_data.reference_move_speed,
			0.001
		),
		0.0,
		1.0
	)

	var movement_penalty: float = (
		speed_ratio * speed_ratio
		* recoil_data.movement_spread
	)

	if is_crouching:
		movement_penalty *= (
			recoil_data.crouch_movement_multiplier
		)

	# Airborne inaccuracy.

	var airborne_penalty: float = (
		0.0
		if is_grounded
		else recoil_data.airborne_spread
	)

	return (
		base_spread
		+ movement_penalty
		+ airborne_penalty
		+ shot_spread
	)


# ==================================================
# RANDOM SPREAD
# ==================================================

func generate_random_spread(
	spread: float
) -> Vector2:

	var angle: float = _rng.randf_range(
		0.0,
		TAU
	)

	var radius: float = (
		sqrt(_rng.randf()) * spread
	)

	return Vector2(
		cos(angle),
		sin(angle)
	) * radius


# ==================================================
# REGISTER SHOT
# ==================================================

func register_shot(
	horizontal_speed: float,
	is_grounded: bool,
	is_crouching: bool,
	aim_weight: float
) -> Vector2:

	if recoil_data == null:
		return Vector2.ZERO

	current_recoil = get_pattern_offset()

	var spread: float = get_spread(
		horizontal_speed,
		is_grounded,
		is_crouching,
		aim_weight
	)

	var shot_direction_offset: Vector2 = (
		current_recoil
		+ generate_random_spread(spread)
	)

	pattern_progress = minf(
		pattern_progress + 1.0,
		float(recoil_data.recoil_pattern.size())
	)

	shot_spread = minf(
		shot_spread + recoil_data.spread_per_shot,
		recoil_data.max_shot_spread
	)

	time_since_last_shot = 0.0

	return shot_direction_offset


# ==================================================
# RECOIL RECOVERY
# ==================================================

func update_recoil_recovery(delta: float) -> void:
	if time_since_last_shot < recoil_data.recoil_recovery_delay:
		return

	pattern_progress = move_toward(
		pattern_progress,
		0.0,
		recoil_data.recoil_recovery_speed * delta
	)

	if pattern_progress <= 0.0:
		current_recoil = Vector2.ZERO


# ==================================================
# SPREAD RECOVERY
# ==================================================

func update_spread_recovery(delta: float) -> void:
	if time_since_last_shot < recoil_data.spread_recovery_delay:
		return

	shot_spread = move_toward(
		shot_spread,
		0.0,
		recoil_data.spread_recovery_speed * delta
	)


# ==================================================
# RESET
# ==================================================

func reset() -> void:
	pattern_progress = 0.0
	shot_spread = 0.0
	current_recoil = Vector2.ZERO

	time_since_last_shot = 0.0
