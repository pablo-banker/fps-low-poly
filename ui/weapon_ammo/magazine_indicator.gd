class_name MagazineIndicator
extends Control


@export_group("Animation")

@export var fill_duration: float = 0.15
@export var empty_duration: float = 0.08
@export var fill_delay: float = 0.035
@export var equipped_duration: float = 0.2


@export_group("Appearance")

@export_range(0.0, 1.0, 0.01)
var equipped_alpha: float = 1.0

@export_range(0.0, 1.0, 0.01)
var reserve_alpha: float = 0.6

@export_range(0.0, 1.0, 0.01)
var empty_segment_alpha: float = 0.0


@onready var border: Line2D = $Border
@onready var stock: Control = $Stock


var segments: Array[CanvasItem] = []

var _ammo_tween: Tween
var _equipped_tween: Tween

var _filled_segments: int = -1
var _is_equipped: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	for child in stock.get_children():
		if child is CanvasItem:
			segments.append(child)


# ==================================================
# AMMO
# ==================================================

func update_ammo(
	ammo: int,
	capacity: int,
	instant: bool = false
) -> void:

	if segments.is_empty():
		return

	var ratio: float = 0.0

	if capacity > 0:
		ratio = clampf(
			float(ammo) / float(capacity),
			0.0,
			1.0
		)

	var filled: int = ceili(
		ratio * segments.size()
	)

	if filled == _filled_segments and not instant:
		return

	_filled_segments = filled

	if _ammo_tween != null and _ammo_tween.is_valid():
		_ammo_tween.kill()

	_ammo_tween = null

	if not instant:
		_ammo_tween = create_tween()
		_ammo_tween.set_parallel(true)
		_ammo_tween.set_trans(Tween.TRANS_QUAD)
		_ammo_tween.set_ease(Tween.EASE_OUT)

	for i in range(segments.size()):
		var segment = segments[i]

		var is_filled: bool = (
			i >= segments.size() - filled
		)

		var target_alpha: float = (
			1.0 if is_filled else empty_segment_alpha
		)

		if instant:
			segment.modulate.a = target_alpha
			continue

		var is_filling: bool = (
			target_alpha > segment.modulate.a
		)

		var duration: float = (
			fill_duration if is_filling
			else empty_duration
		)

		var delay: float = 0.0

		if is_filling:
			delay = (
				segments.size() - 1 - i
			) * fill_delay

		_ammo_tween.tween_property(
			segment,
			"modulate:a",
			target_alpha,
			duration
		).set_delay(delay)


# ==================================================
# EQUIPPED STATE
# ==================================================

func set_equipped(
	equipped: bool,
	instant: bool = false
) -> void:

	if _is_equipped == equipped and not instant:
		return

	_is_equipped = equipped

	if _equipped_tween != null and _equipped_tween.is_valid():
		_equipped_tween.kill()

	_equipped_tween = null

	var target_alpha: float = (
		equipped_alpha if equipped
		else reserve_alpha
	)

	if instant:
		border.modulate.a = target_alpha
		stock.modulate.a = target_alpha
		return

	_equipped_tween = create_tween()
	_equipped_tween.set_parallel(true)
	_equipped_tween.set_trans(Tween.TRANS_QUAD)
	_equipped_tween.set_ease(Tween.EASE_OUT)

	_equipped_tween.tween_property(
		border,
		"modulate:a",
		target_alpha,
		equipped_duration
	)

	_equipped_tween.tween_property(
		stock,
		"modulate:a",
		target_alpha,
		equipped_duration
	)
