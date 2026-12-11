class_name InteractionUI
extends Control


# ==================================================
# REFERENCES
# ==================================================

@onready var key_panel: Control = $Margin/Content/Key

@onready var key_label: Label = (
	$Margin/Content/Key/KeyLabel
)

@onready var action_label: Label = (
	$Margin/Content/ActionLabel
)

# ==================================================
# LAYOUT
# ==================================================

@export_category("Layout")

@export var viewport_padding: int = 12

@onready var margin: MarginContainer = $Margin

# ==================================================
# ANIMATION
# ==================================================

@export_category("Animation")

@export var key_punch_scale: float = 1.15
@export var key_punch_duration: float = 0.20


# ==================================================
# INTERNAL STATE
# ==================================================

var key_original_scale: Vector2 = Vector2.ONE
var key_tween: Tween

signal preferred_size_changed(new_size: Vector2i)

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	key_original_scale = key_panel.scale

	if get_parent() is SubViewport:
		set_anchors_and_offsets_preset(
			Control.PRESET_FULL_RECT
		)


# ==================================================
# CONTENT
# ==================================================

func set_action_text(text: String) -> void:
	action_label.text = text
	request_resize()


func set_key_text(text: String) -> void:
	key_label.text = text
	request_resize()


# ==================================================
# FEEDBACK
# ==================================================

func play_interaction_feedback() -> void:
	if key_tween != null and key_tween.is_valid():
		key_tween.kill()

	key_panel.pivot_offset = key_panel.size * 0.5

	key_panel.scale = (
		key_original_scale * key_punch_scale
	)

	key_tween = create_tween()

	key_tween.set_trans(Tween.TRANS_BACK)
	key_tween.set_ease(Tween.EASE_OUT)

	key_tween.tween_property(
		key_panel,
		"scale",
		key_original_scale,
		key_punch_duration
	)


# ==================================================
# RESPONSIVE LAYOUT
# ==================================================

func request_resize() -> void:
	resize_to_content.call_deferred()


func resize_to_content() -> void:
	var content_size: Vector2 = (
		margin.get_combined_minimum_size()
	)

	var final_size: Vector2 = Vector2(
		maxf(content_size.x, get_combined_minimum_size().x),
		maxf(content_size.y, get_combined_minimum_size().y)
	).ceil()

	set_anchors_preset(Control.PRESET_TOP_LEFT)

	size = final_size

	position = Vector2.ONE * viewport_padding

	var viewport_size: Vector2i = Vector2i(
		size + Vector2.ONE * viewport_padding * 2
	)

	preferred_size_changed.emit(viewport_size)
