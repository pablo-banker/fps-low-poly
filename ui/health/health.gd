class_name HealthHUD
extends Control


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var health_component: HealthComponent

@onready var health_icon: Control = $Container/Icon
@onready var health_label: Label = $Container/CurrentHealth
@onready var health_bar: Control = $Container/HealthBar

@onready var border_side: CanvasItem = $Border/Side
@onready var border_bottom: CanvasItem = $Border/Bottom


# ==================================================
# ANIMATION SETTINGS
# ==================================================

@export_category("Animation")

@export var damage_duration: float = 0.35
@export var heal_duration: float = 0.45

@export_range(0.0, 1.0, 0.01)
var empty_bar_alpha: float = 0.15

@export var icon_punch_scale: float = 1.15
@export var icon_punch_duration: float = 0.20

@export var border_flash_duration: float = 0.35


# ==================================================
# HEALTH STATES
# ==================================================

@export_category("Health States")

@export_range(0.0, 1.0, 0.01)
var warning_threshold: float = 0.50

@export_range(0.0, 1.0, 0.01)
var critical_threshold: float = 0.25

@export var critical_pulse_duration: float = 0.65

@export_range(0.0, 1.0, 0.01)
var critical_min_alpha: float = 0.35


# ==================================================
# INTERNAL STATE
# ==================================================

var bars: Array[Panel] = []
var bar_styles: Array[ThemedStyleBoxFlat] = []

var displayed_health: float = 0.0
var target_health: float = 0.0
var maximum_health: float = 100.0

var state_color: Color = Color.WHITE
var icon_original_scale: Vector2 = Vector2.ONE

var side_original_alpha: float = 1.0
var bottom_original_alpha: float = 1.0

var health_tween: Tween
var icon_tween: Tween
var border_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	setup_bars()

	icon_original_scale = health_icon.scale

	side_original_alpha = border_side.self_modulate.a
	bottom_original_alpha = border_bottom.self_modulate.a

	if not is_instance_valid(health_component):
		push_warning("HealthHUD: HealthComponent not assigned.")
		return

	health_component.health_changed.connect(
		on_health_changed
	)

	initialize_health()


func setup_bars() -> void:
	bars.clear()
	bar_styles.clear()

	for child in health_bar.get_children():

		if not child is Panel:
			continue

		var panel := child as Panel

		var style := panel.get_theme_stylebox(
			"panel"
		).duplicate() as ThemedStyleBoxFlat

		if style == null:
			push_warning(
				"HealthHUD: Invalid bar style."
			)
			continue

		panel.add_theme_stylebox_override(
			"panel",
			style
		)

		bars.append(panel)
		bar_styles.append(style)


func initialize_health() -> void:
	maximum_health = health_component.max_health
	target_health = health_component.current_health
	displayed_health = target_health

	update_health_state()
	render_health(displayed_health)

	update_border(false)


# ==================================================
# HEALTH EVENTS
# ==================================================

func on_health_changed(
	current: float,
	maximum: float
) -> void:

	var took_damage: bool = current < target_health
	var received_heal: bool = current > target_health

	target_health = current
	maximum_health = maximum

	update_health_state()

	animate_health(took_damage)

	if took_damage:
		play_icon_punch()

	update_border(took_damage)


# ==================================================
# HEALTH ANIMATION
# ==================================================

func animate_health(took_damage: bool) -> void:
	if health_tween != null and health_tween.is_valid():
		health_tween.kill()

	var duration: float = (
		damage_duration if took_damage
		else heal_duration
	)

	health_tween = create_tween()

	health_tween.set_trans(Tween.TRANS_QUAD)
	health_tween.set_ease(Tween.EASE_OUT)

	health_tween.tween_method(
		render_health,
		displayed_health,
		target_health,
		duration
	)


func render_health(value: float) -> void:
	displayed_health = value

	health_label.text = str(ceili(value))

	update_bars()


# ==================================================
# HEALTH BAR
# ==================================================

func update_bars() -> void:
	if bars.is_empty():
		return

	var ratio: float = 0.0

	if maximum_health > 0.0:
		ratio = clampf(
			displayed_health / maximum_health,
			0.0,
			1.0
		)

	var filled_amount: float = (
		ratio * bars.size()
	)

	for index in range(bars.size()):

		var fill: float = clampf(
			filled_amount - index,
			0.0,
			1.0
		)

		bars[index].self_modulate.a = lerpf(
			empty_bar_alpha,
			1.0,
			fill
		)


# ==================================================
# HEALTH STATE
# ==================================================

func get_health_ratio() -> float:
	if maximum_health <= 0.0:
		return 0.0

	return clampf(
		target_health / maximum_health,
		0.0,
		1.0
	)


func get_color_source() -> GamePalette.Source:
	var ratio: float = get_health_ratio()

	if ratio <= critical_threshold:
		return GamePalette.Source.DANGER

	if ratio <= warning_threshold:
		return GamePalette.Source.WARNING

	return GamePalette.Source.PRIMARY


func update_health_state() -> void:
	var source := get_color_source()

	state_color = GamePalette.resolve(
		source,
		Color.WHITE
	)

	var icon_color := state_color
	icon_color.a = health_icon.self_modulate.a

	health_icon.self_modulate = icon_color

	for style in bar_styles:
		style.background_source = source


func is_critical() -> bool:
	return (
		target_health > 0.0
		and get_health_ratio() <= critical_threshold
	)


# ==================================================
# ICON FEEDBACK
# ==================================================

func play_icon_punch() -> void:
	if icon_tween != null and icon_tween.is_valid():
		icon_tween.kill()

	health_icon.pivot_offset = health_icon.size * 0.5

	health_icon.scale = (
		icon_original_scale * icon_punch_scale
	)

	icon_tween = create_tween()

	icon_tween.set_trans(Tween.TRANS_BACK)
	icon_tween.set_ease(Tween.EASE_OUT)

	icon_tween.tween_property(
		health_icon,
		"scale",
		icon_original_scale,
		icon_punch_duration
	)


# ==================================================
# BORDER
# ==================================================

func update_border(took_damage: bool) -> void:
	if border_tween != null and border_tween.is_valid():
		border_tween.kill()

	if took_damage:
		play_border_flash()
		return

	set_border_color(state_color)

	if is_critical():
		start_critical_pulse()


func set_border_color(color: Color) -> void:
	var side_color := color
	var bottom_color := color

	side_color.a *= side_original_alpha
	bottom_color.a *= bottom_original_alpha

	border_side.self_modulate = side_color
	border_bottom.self_modulate = bottom_color


func play_border_flash() -> void:
	var damage_color := GamePalette.resolve(
		GamePalette.Source.DANGER,
		Color.RED
	)

	set_border_color(damage_color)

	border_tween = create_tween()

	border_tween.set_trans(Tween.TRANS_QUAD)
	border_tween.set_ease(Tween.EASE_OUT)

	border_tween.tween_method(
		set_border_color,
		damage_color,
		state_color,
		border_flash_duration
	)

	border_tween.tween_callback(
		on_border_flash_finished
	)


func on_border_flash_finished() -> void:
	if is_critical():
		start_critical_pulse()


# ==================================================
# CRITICAL HEALTH
# ==================================================

func start_critical_pulse() -> void:
	var full_color := state_color
	var dim_color := state_color

	dim_color.a = critical_min_alpha

	border_tween = create_tween()
	border_tween.set_loops()

	border_tween.set_trans(Tween.TRANS_SINE)
	border_tween.set_ease(Tween.EASE_IN_OUT)

	border_tween.tween_method(
		set_border_color,
		full_color,
		dim_color,
		critical_pulse_duration
	)

	border_tween.tween_method(
		set_border_color,
		dim_color,
		full_color,
		critical_pulse_duration
	)
