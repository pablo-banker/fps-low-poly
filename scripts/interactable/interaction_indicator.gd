class_name InteractionIndicator
extends Node3D


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var interaction_component: InteractionComponent

@onready var sprite: Sprite3D = $Sprite3D
@onready var ui_viewport: SubViewport = $SubViewport

@onready var interaction_ui: InteractionUI = $SubViewport/Interaction


# ==================================================
# POSITION
# ==================================================

@export_category("Position")

@export var fallback_height: float = 0.5
@export var float_amplitude: float = 0.025
@export var float_speed: float = 2.0


# ==================================================
# ANIMATION
# ==================================================

@export_category("Animation")

@export var fade_in_duration: float = 0.15
@export var fade_out_duration: float = 0.12

# ==================================================
# REDENRING
# ==================================================

@export_category("Rendering")

@export_range(1, 4, 1)
var render_scale: int = 3

@export var base_pixel_size: float = 0.0015

# ==================================================
# INTERNAL STATE
# ==================================================

var current_target: Interactable

var float_time: float = 0.0
var target_active: bool = false

var fade_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	top_level = true

	sprite.texture = ui_viewport.get_texture()
	sprite.modulate.a = 0.0

	sprite.no_depth_test = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	hide()

	ui_viewport.render_target_update_mode = (
		SubViewport.UPDATE_DISABLED
	)

	set_process(false)

	if not is_instance_valid(interaction_component):
		push_warning(
			"InteractionIndicator: Component missing."
		)
		return

	interaction_component.target_changed.connect(
		on_target_changed
	)

	interaction_component.prompt_changed.connect(
		on_prompt_changed
	)

	interaction_component.interaction_performed.connect(
		on_interaction_performed
	)

	on_target_changed(
		interaction_component.current_target
	)
	
	interaction_ui.preferred_size_changed.connect(
		on_ui_size_changed
	)

	interaction_ui.request_resize()


# ==================================================
# PROCESS
# ==================================================

func _process(delta: float) -> void:
	if not target_active:
		return

	if not is_instance_valid(current_target):
		hide_indicator()
		return

	if current_target.is_queued_for_deletion():
		hide_indicator()
		return

	float_time += delta

	update_position()


# ==================================================
# TARGET
# ==================================================

func on_target_changed(target: Interactable) -> void:
	if not is_instance_valid(target):
		hide_indicator()
		return

	current_target = target

	interaction_ui.set_action_text(
		target.get_interaction_text()
	)

	float_time = 0.0

	update_position()

	show_indicator()


func on_prompt_changed(text: String) -> void:
	if text.is_empty():
		return

	interaction_ui.set_action_text(text)


# ==================================================
# POSITION
# ==================================================

func update_position() -> void:
	if not is_instance_valid(current_target):
		return

	var marker := current_target.find_child(
		"InteractionPoint",
		true,
		false
	) as Node3D

	var target_position: Vector3

	if is_instance_valid(marker):
		target_position = marker.global_position

	else:
		target_position = (
			current_target.global_position
			+ Vector3.UP * fallback_height
		)

	var float_offset: float = (
		sin(float_time * float_speed)
		* float_amplitude
	)

	global_position = (
		target_position
		+ Vector3.UP * float_offset
	)


# ==================================================
# SHOW
# ==================================================

func show_indicator() -> void:
	target_active = true

	stop_fade_tween()

	ui_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS
	)

	show()

	set_process(true)

	fade_tween = create_tween()

	fade_tween.set_trans(Tween.TRANS_QUAD)
	fade_tween.set_ease(Tween.EASE_OUT)

	fade_tween.tween_property(
		sprite,
		"modulate:a",
		1.0,
		fade_in_duration
	)

# ==================================================
# VIEWPORT RESIZE
# ==================================================

func on_ui_size_changed(new_size: Vector2i) -> void:
	var render_size: Vector2i = new_size * render_scale

	ui_viewport.size_2d_override = new_size
	ui_viewport.size_2d_override_stretch = true

	ui_viewport.size = render_size

	sprite.pixel_size = (
		base_pixel_size / float(render_scale)
	)

# ==================================================
# HIDE
# ==================================================

func hide_indicator() -> void:
	if not target_active:
		return

	target_active = false
	current_target = null

	set_process(false)

	stop_fade_tween()

	fade_tween = create_tween()

	fade_tween.set_trans(Tween.TRANS_QUAD)
	fade_tween.set_ease(Tween.EASE_OUT)

	fade_tween.tween_property(
		sprite,
		"modulate:a",
		0.0,
		fade_out_duration
	)

	fade_tween.tween_callback(finish_hide)


func finish_hide() -> void:
	hide()

	ui_viewport.render_target_update_mode = (
		SubViewport.UPDATE_DISABLED
	)


func stop_fade_tween() -> void:
	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()


# ==================================================
# INTERACTION FEEDBACK
# ==================================================

func on_interaction_performed(target: Interactable) -> void:

	if not target_active:
		return

	if current_target != target:
		return

	interaction_ui.play_interaction_feedback()
