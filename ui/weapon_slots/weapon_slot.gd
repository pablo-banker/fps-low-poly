class_name WeaponSlot
extends Control


@export_group("State")

@export var starts_active: bool = false


@export_group("Animation")

@export_range(0.01, 1.0, 0.01)
var activate_duration: float = 0.25

@export_range(0.01, 1.0, 0.01)
var deactivate_duration: float = 0.18

@export var transition: Tween.TransitionType = Tween.TRANS_CUBIC
@export var easing: Tween.EaseType = Tween.EASE_OUT


@export_group("Appearance")

@export_range(0.0, 1.0, 0.01)
var active_alpha: float = 1.0

@export_range(0.0, 1.0, 0.01)
var inactive_alpha: float = 0.45

@export_range(1.0, 1.2, 0.01)
var active_scale: float = 1.03

@export var slide_distance: float = 4.0


@onready var active_panel: Panel = $Active
@onready var content: Control = $Content


var _is_active: bool = false
var _slide_offset: float = 0.0
var _tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	content.resized.connect(_update_pivot)

	_update_pivot()
	set_active(starts_active, true)


# ==================================================
# STATE
# ==================================================

func set_active(
	value: bool,
	instant: bool = false
) -> void:

	if _is_active == value and not instant:
		return

	_is_active = value

	_kill_tween()

	if instant:
		_apply_state()
		return

	_animate_state()


func is_active() -> bool:
	return _is_active


# ==================================================
# IMMEDIATE STATE
# ==================================================

func _apply_state() -> void:
	active_panel.modulate.a = 1.0 if _is_active else 0.0
	active_panel.visible = _is_active

	content.modulate.a = active_alpha if _is_active else inactive_alpha

	content.scale = (
		Vector2.ONE * active_scale
		if _is_active
		else Vector2.ONE
	)

	_set_slide_offset(
		0.0 if _is_active else slide_distance
	)


# ==================================================
# ANIMATION
# ==================================================

func _animate_state() -> void:
	var duration: float = (
		activate_duration
		if _is_active
		else deactivate_duration
	)

	var panel_alpha: float = 1.0 if _is_active else 0.0

	var content_alpha: float = (
		active_alpha
		if _is_active
		else inactive_alpha
	)

	var target_scale: Vector2 = (
		Vector2.ONE * active_scale
		if _is_active
		else Vector2.ONE
	)

	var target_offset: float = (
		0.0 if _is_active else slide_distance
	)

	active_panel.show()

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(transition)
	_tween.set_ease(easing)

	# Border + Smoke
	_tween.tween_property(
		active_panel,
		"modulate:a",
		panel_alpha,
		duration
	)

	# Content fade
	_tween.tween_property(
		content,
		"modulate:a",
		content_alpha,
		duration
	)

	# Content scale
	_tween.tween_property(
		content,
		"scale",
		target_scale,
		duration
	)

	# Content slide
	_tween.tween_method(
		_set_slide_offset,
		_slide_offset,
		target_offset,
		duration
	)

	_tween.chain().tween_callback(
		_on_animation_finished
	)


# ==================================================
# HELPERS
# ==================================================

func _set_slide_offset(value: float) -> void:
	content.position.x += value - _slide_offset
	_slide_offset = value


func _update_pivot() -> void:
	content.pivot_offset = content.size / 2.0


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = null


func _on_animation_finished() -> void:
	if not _is_active:
		active_panel.hide()

	_tween = null
