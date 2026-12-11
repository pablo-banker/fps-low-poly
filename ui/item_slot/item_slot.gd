class_name ItemSlot
extends Control


# ==================================================
# REFERENCES
# ==================================================

@onready var active_panel: Control = $Active
@onready var content: Control = $Content
@onready var number_label: Label = $Content/Number
@onready var icon_container: Control = $Content/Icon

@onready var item_texture: TextureRect = (
	$Content/Icon/ItemTexture
)

@onready var empty_icon: TextureRect = $EmptyIcon


# ==================================================
# SETTINGS
# ==================================================

@export_category("Slot")

@export_range(4, 7, 1)
var slot_number: int = 4


# ==================================================
# ANIMATION
# ==================================================

@export_category("Animation")

@export var animation_duration: float = 0.20
@export var pickup_duration: float = 0.30

@export var active_scale: float = 1.05
@export var pickup_scale: float = 1.25

@export_range(0.0, 1.0, 0.01)
var inactive_alpha: float = 0.45

@export_range(0.0, 1.0, 0.01)
var empty_alpha: float = 0.30


# ==================================================
# INTERNAL STATE
# ==================================================

var occupied: bool = false
var is_active: bool = false

var state_tween: Tween
var icon_tween: Tween

var content_original_scale: Vector2
var icon_original_scale: Vector2


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	content_original_scale = content.scale
	icon_original_scale = icon_container.scale

	number_label.text = str(slot_number)

	clear_item(true)


# ==================================================
# SLOT NUMBER
# ==================================================

func set_slot_number(value: int) -> void:
	slot_number = value
	number_label.text = str(value)


# ==================================================
# ITEM
# ==================================================

func set_item_icon(
	texture: Texture2D,
	instant: bool = false
) -> void:

	if texture == null:
		clear_item(instant)
		return

	stop_icon_tween()

	occupied = true

	item_texture.texture = texture
	icon_container.show()
	icon_container.modulate.a = 1.0

	empty_icon.hide()

	update_visual_state(instant)

	if not instant:
		play_pickup_animation()
	else:
		icon_container.scale = icon_original_scale


func clear_item(instant: bool = false) -> void:
	stop_icon_tween()

	occupied = false
	is_active = false

	empty_icon.show()

	update_visual_state(instant)

	if instant:
		finish_clear()
		return

	icon_tween = create_tween()

	icon_tween.tween_property(
		icon_container,
		"modulate:a",
		0.0,
		animation_duration
	)

	icon_tween.tween_callback(finish_clear)


func finish_clear() -> void:
	item_texture.texture = null

	icon_container.hide()
	icon_container.scale = icon_original_scale
	icon_container.modulate.a = 0.0


# ==================================================
# ACTIVE STATE
# ==================================================

func set_active(
	value: bool,
	instant: bool = false
) -> void:

	is_active = value and occupied

	update_visual_state(instant)


func update_visual_state(instant: bool) -> void:
	if state_tween != null and state_tween.is_valid():
		state_tween.kill()

	var target_alpha: float = 0.0
	var target_content_alpha: float = empty_alpha
	var target_scale: Vector2 = content_original_scale

	if occupied:
		target_content_alpha = inactive_alpha

	if is_active:
		target_alpha = 1.0
		target_content_alpha = 1.0

		target_scale = (
			content_original_scale * active_scale
		)

	content.pivot_offset = content.size * 0.5

	if instant:
		active_panel.modulate.a = target_alpha
		content.modulate.a = target_content_alpha
		content.scale = target_scale
		return

	state_tween = create_tween()

	state_tween.set_parallel(true)
	state_tween.set_trans(Tween.TRANS_QUAD)
	state_tween.set_ease(Tween.EASE_OUT)

	state_tween.tween_property(
		active_panel,
		"modulate:a",
		target_alpha,
		animation_duration
	)

	state_tween.tween_property(
		content,
		"modulate:a",
		target_content_alpha,
		animation_duration
	)

	state_tween.tween_property(
		content,
		"scale",
		target_scale,
		animation_duration
	)


# ==================================================
# PICKUP ANIMATION
# ==================================================

func play_pickup_animation() -> void:
	stop_icon_tween()

	icon_container.pivot_offset = (
		icon_container.size * 0.5
	)

	icon_container.scale = (
		icon_original_scale * pickup_scale
	)

	icon_container.modulate.a = 0.0

	icon_tween = create_tween()

	icon_tween.set_parallel(true)
	icon_tween.set_trans(Tween.TRANS_BACK)
	icon_tween.set_ease(Tween.EASE_OUT)

	icon_tween.tween_property(
		icon_container,
		"scale",
		icon_original_scale,
		pickup_duration
	)

	icon_tween.tween_property(
		icon_container,
		"modulate:a",
		1.0,
		pickup_duration
	).set_trans(Tween.TRANS_QUAD)


func stop_icon_tween() -> void:
	if icon_tween != null and icon_tween.is_valid():
		icon_tween.kill()


# ==================================================
# GETTERS
# ==================================================

func has_item() -> bool:
	return occupied
