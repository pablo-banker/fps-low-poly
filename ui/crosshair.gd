@tool
class_name GameCrosshair
extends Control


# ==================================================
# CROSSHAIR
# ==================================================

@export_category("Crosshair")

@export_group("Color")

@export var crosshair_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		crosshair_source = value
		notify_property_list_changed()
		update_palette()

@export var crosshair_color: Color = Color("#22c156"):
	set(value):
		crosshair_color = value
		update_palette()

@export_range(0.0, 1.0, 0.01) var crosshair_alpha: float = 1.0:
	set(value):
		crosshair_alpha = value
		update_palette()


@export_group("Geometry")

@export_range(0.0, 50.0, 0.1) var line_length: float = 4.0:
	set(value):
		line_length = value
		queue_redraw()

@export_range(0.1, 10.0, 0.1) var line_width: float = 2.0:
	set(value):
		line_width = value
		queue_redraw()

@export_range(0.0, 50.0, 0.1) var gap: float = 2.0:
	set(value):
		gap = value
		queue_redraw()

@export var center_dot: bool = false:
	set(value):
		center_dot = value
		queue_redraw()


@export_group("Outline", "outline_")

@export var outline_source: GamePalette.Source = GamePalette.Source.CUSTOM:
	set(value):
		outline_source = value
		notify_property_list_changed()
		update_palette()

@export var outline_color: Color = Color.BLACK:
	set(value):
		outline_color = value
		update_palette()

@export_range(0.0, 1.0, 0.01) var outline_alpha: float = 1.0:
	set(value):
		outline_alpha = value
		update_palette()

@export_range(0.0, 5.0, 0.1) var outline_width: float = 0.0:
	set(value):
		outline_width = value
		queue_redraw()


# ==================================================
# HITMARKER
# ==================================================

@export_category("Hitmarker")

@export_group("Hit Color", "hit_")

@export var hit_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		hit_source = value
		notify_property_list_changed()
		update_palette()

@export var hit_color: Color = Color.WHITE:
	set(value):
		hit_color = value
		update_palette()

@export_range(0.0, 1.0, 0.01) var hit_alpha: float = 1.0:
	set(value):
		hit_alpha = value
		update_palette()


@export_group("Kill Color", "kill_")

@export var kill_source: GamePalette.Source = GamePalette.Source.DANGER:
	set(value):
		kill_source = value
		notify_property_list_changed()
		update_palette()

@export var kill_color: Color = Color.RED:
	set(value):
		kill_color = value
		update_palette()

@export_range(0.0, 1.0, 0.01) var kill_alpha: float = 1.0:
	set(value):
		kill_alpha = value
		update_palette()


@export_group("Animation")

@export_range(0.01, 2.0, 0.01)
var hitmarker_duration: float = 0.15

@export_range(0.0, 1.0, 0.01)
var hitmarker_hold: float = 0.035

@export_range(0.0, 20.0, 0.1)
var hitmarker_expansion: float = 2.5

@export_range(0.01, 2.0, 0.01)
var killmarker_duration: float = 0.25

@export var hitmarker_transition: Tween.TransitionType = Tween.TRANS_CUBIC
@export var hitmarker_easing: Tween.EaseType = Tween.EASE_OUT


@export_group("Geometry")

@export var hitmarker_use_crosshair_base: bool = true:
	set(value):
		hitmarker_use_crosshair_base = value
		notify_property_list_changed()
		queue_redraw()


@export_subgroup("Proportional Settings")

@export_range(0.0, 10.0, 0.1)
var hitmarker_length_multiplier: float = 2.0:
	set(value):
		hitmarker_length_multiplier = value
		queue_redraw()

@export_range(0.0, 10.0, 0.1)
var hitmarker_gap_multiplier: float = 4.0:
	set(value):
		hitmarker_gap_multiplier = value
		queue_redraw()

@export_range(0.1, 10.0, 0.1)
var hitmarker_width_multiplier: float = 1.0:
	set(value):
		hitmarker_width_multiplier = value
		queue_redraw()


@export_subgroup("Independent Settings")

@export_range(0.0, 50.0, 0.1)
var hitmarker_length: float = 8.0:
	set(value):
		hitmarker_length = value
		queue_redraw()

@export_range(0.0, 50.0, 0.1)
var hitmarker_gap: float = 8.0:
	set(value):
		hitmarker_gap = value
		queue_redraw()

@export_range(0.1, 10.0, 0.1)
var hitmarker_width: float = 2.0:
	set(value):
		hitmarker_width = value
		queue_redraw()


# ==================================================
# SHOT FEEDBACK
# ==================================================

@export_category("Shot Feedback")

@export var shot_feedback_enabled: bool = true:
	set(value):
		shot_feedback_enabled = value
		notify_property_list_changed()

		if not value:
			_kill_shot_tween()
			shot_offset = 0.0

@export_range(0.0, 20.0, 0.1)
var shot_expansion: float = 2.0

@export_range(0.01, 2.0, 0.01)
var shot_recovery_duration: float = 0.15

@export var shot_transition: Tween.TransitionType = Tween.TRANS_CUBIC
@export var shot_easing: Tween.EaseType = Tween.EASE_OUT


# ==================================================
# ADS
# ==================================================

@export_category("ADS")

@export var hide_on_ads: bool = true:
	set(value):
		hide_on_ads = value
		queue_redraw()

@export_range(0.0, 1.0, 0.01)
var ads_alpha: float = 0.0:
	set(value):
		ads_alpha = value
		queue_redraw()


# ==================================================
# DYNAMIC SPREAD
# ==================================================

@export_category("Dynamic Spread")

@export var dynamic_spread_enabled: bool = true

@export_range(0.0, 20.0, 0.1)
var spread_pixels_per_degree: float = 6.0

@export_range(0.0, 100.0, 0.1)
var max_spread_offset: float = 50.0

@export var spread_open_speed: float = 22.0
@export var spread_close_speed: float = 12.0

# ==================================================
# INTERNAL STATE
# ==================================================

const CROSSHAIR_DIRECTIONS = [
	Vector2.UP,
	Vector2.DOWN,
	Vector2.LEFT,
	Vector2.RIGHT
]

const HITMARKER_DIRECTIONS = [
	Vector2(-0.70710678, -0.70710678),
	Vector2(0.70710678, -0.70710678),
	Vector2(-0.70710678, 0.70710678),
	Vector2(0.70710678, 0.70710678)
]


var hitmarker_alpha: float = 0.0:
	set(value):
		hitmarker_alpha = value
		queue_redraw()

var hitmarker_offset: float = 0.0:
	set(value):
		hitmarker_offset = value
		queue_redraw()

var shot_offset: float = 0.0:
	set(value):
		shot_offset = value
		queue_redraw()


var resolved_crosshair_color: Color = Color.WHITE
var resolved_outline_color: Color = Color.BLACK
var resolved_hit_color: Color = Color.WHITE
var resolved_kill_color: Color = Color.RED

var current_hit_color: Color = Color.WHITE

var hitmarker_tween: Tween
var shot_tween: Tween

var _last_hit_was_kill: bool = false
var _main_theme: Theme

var aim_weight: float = 0.0:
	set(value):
		aim_weight = clampf(value, 0.0, 1.0)
		queue_redraw()
		
var spread_offset: float = 0.0:
	set(value):
		spread_offset = value
		queue_redraw()

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	resized.connect(queue_redraw)

	_main_theme = GamePalette.get_main_theme()

	if _main_theme != null:
		if not _main_theme.changed.is_connected(update_palette):
			_main_theme.changed.connect(
				update_palette,
				CONNECT_DEFERRED
			)

	update_palette()

	queue_redraw()


# ==================================================
# INSPECTOR
# ==================================================

func _validate_property(property: Dictionary) -> void:

	match property.name:

		"crosshair_color":
			if crosshair_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"outline_color":
			if outline_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"hit_color":
			if hit_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"kill_color":
			if kill_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"hitmarker_length_multiplier", \
		"hitmarker_gap_multiplier", \
		"hitmarker_width_multiplier":
			if not hitmarker_use_crosshair_base:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"hitmarker_length", \
		"hitmarker_gap", \
		"hitmarker_width":
			if hitmarker_use_crosshair_base:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"shot_expansion", \
		"shot_recovery_duration", \
		"shot_transition", \
		"shot_easing":
			if not shot_feedback_enabled:
				property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# PALETTE
# ==================================================

func update_palette() -> void:
	if not is_node_ready():
		return

	resolved_crosshair_color = resolve_color(
		crosshair_source,
		crosshair_color,
		crosshair_alpha
	)

	resolved_outline_color = resolve_color(
		outline_source,
		outline_color,
		outline_alpha
	)

	resolved_hit_color = resolve_color(
		hit_source,
		hit_color,
		hit_alpha
	)

	resolved_kill_color = resolve_color(
		kill_source,
		kill_color,
		kill_alpha
	)

	current_hit_color = (
		resolved_kill_color
		if _last_hit_was_kill
		else resolved_hit_color
	)

	queue_redraw()


func resolve_color(
	source: GamePalette.Source,
	custom: Color,
	alpha: float
) -> Color:

	var resolved = GamePalette.resolve(
		source,
		custom
	)

	resolved.a *= alpha

	return resolved


# ==================================================
# DRAW
# ==================================================

func _draw() -> void:
	var center: Vector2 = size / 2.0

	draw_crosshair(center)
	draw_hitmarker(center)


# ==================================================
# CROSSHAIR
# ==================================================

func draw_crosshair(center: Vector2) -> void:
	var visibility_weight: float = 1.0

	if hide_on_ads:
		visibility_weight = lerpf(
			1.0,
			ads_alpha,
			aim_weight
		)

	if visibility_weight <= 0.001:
		return

	var current_color: Color = resolved_crosshair_color
	var current_outline: Color = resolved_outline_color

	current_color.a *= visibility_weight
	current_outline.a *= visibility_weight

	var current_gap: float = (
		gap
		+ shot_offset
		+ spread_offset
	)

	for direction in CROSSHAIR_DIRECTIONS:

		var start: Vector2 = (
			center + direction * current_gap
		)

		var end: Vector2 = (
			center + direction * (
				current_gap + line_length
			)
		)

		if outline_width > 0.0:
			var outline_start: Vector2 = (
				center + direction * maxf(
					0.0,
					current_gap - outline_width
				)
			)

			var outline_end: Vector2 = (
				end + direction * outline_width
			)

			draw_line(
				outline_start,
				outline_end,
				current_outline,
				line_width + outline_width * 2.0
			)

		draw_line(
			start,
			end,
			current_color,
			line_width
		)

	if center_dot:

		var radius: float = line_width / 2.0

		if outline_width > 0.0:
			draw_circle(
				center,
				radius + outline_width,
				current_outline
			)

		draw_circle(
			center,
			radius,
			current_color
		)

# ==================================================
# HITMARKER
# ==================================================

func show_hitmarker(is_kill: bool = false) -> void:
	if not is_node_ready():
		return

	_kill_hitmarker_tween()

	_last_hit_was_kill = is_kill

	current_hit_color = (
		resolved_kill_color
		if is_kill
		else resolved_hit_color
	)

	hitmarker_alpha = 1.0
	hitmarker_offset = 0.0

	var duration: float = (
		killmarker_duration
		if is_kill
		else hitmarker_duration
	)

	var hold: float = minf(
		hitmarker_hold,
		duration * 0.5
	)

	hitmarker_tween = create_tween()

	hitmarker_tween.set_parallel(true)
	hitmarker_tween.set_trans(hitmarker_transition)
	hitmarker_tween.set_ease(hitmarker_easing)

	# Fade out
	hitmarker_tween.tween_property(
		self,
		"hitmarker_alpha",
		0.0,
		duration - hold
	).set_delay(hold)

	# Expansion
	hitmarker_tween.tween_property(
		self,
		"hitmarker_offset",
		hitmarker_expansion,
		duration
	)


func draw_hitmarker(center: Vector2) -> void:
	if hitmarker_alpha <= 0.0:
		return

	var marker_color: Color = current_hit_color

	marker_color.a *= hitmarker_alpha

	var hm_length: float = get_hitmarker_length()

	var hm_gap: float = (
		get_hitmarker_gap() + hitmarker_offset
	)

	var hm_width: float = get_hitmarker_width()

	for direction in HITMARKER_DIRECTIONS:

		var start: Vector2 = (
			center + direction * hm_gap
		)

		var end: Vector2 = (
			center + direction * (
				hm_gap + hm_length
			)
		)

		draw_line(
			start,
			end,
			marker_color,
			hm_width,
			true
		)


# ==================================================
# HITMARKER PROPORTIONS
# ==================================================

func get_hitmarker_length() -> float:
	if hitmarker_use_crosshair_base:
		return line_length * hitmarker_length_multiplier

	return hitmarker_length


func get_hitmarker_gap() -> float:
	if hitmarker_use_crosshair_base:
		return gap * hitmarker_gap_multiplier

	return hitmarker_gap


func get_hitmarker_width() -> float:
	if hitmarker_use_crosshair_base:
		return line_width * hitmarker_width_multiplier

	return hitmarker_width


# ==================================================
# SHOT FEEDBACK
# ==================================================

func play_shot_feedback() -> void:
	if not is_node_ready():
		return

	if not shot_feedback_enabled:
		return

	_kill_shot_tween()

	shot_offset = maxf(
		shot_offset,
		shot_expansion
	)

	shot_tween = create_tween()
	shot_tween.set_trans(shot_transition)
	shot_tween.set_ease(shot_easing)

	shot_tween.tween_property(
		self,
		"shot_offset",
		0.0,
		shot_recovery_duration
	)


# ==================================================
# RESET
# ==================================================

func reset_feedback() -> void:
	_kill_shot_tween()
	_kill_hitmarker_tween()

	shot_offset = 0.0
	hitmarker_alpha = 0.0
	hitmarker_offset = 0.0


# ==================================================
# TWEEN HELPERS
# ==================================================

func _kill_hitmarker_tween() -> void:
	if hitmarker_tween != null and hitmarker_tween.is_valid():
		hitmarker_tween.kill()

	hitmarker_tween = null


func _kill_shot_tween() -> void:
	if shot_tween != null and shot_tween.is_valid():
		shot_tween.kill()

	shot_tween = null


# ==================================================
# DYNAMIC SPREAD UPDATE
# ==================================================

func update_weapon_spread(
	spread: float,
	delta: float
) -> void:

	var target: float = 0.0

	if dynamic_spread_enabled:
		target = clampf(
			spread * spread_pixels_per_degree,
			0.0,
			max_spread_offset
		)

	var speed: float = (
		spread_open_speed
		if target > spread_offset
		else spread_close_speed
	)

	var next_offset: float = lerpf(
		spread_offset,
		target,
		1.0 - exp(-maxf(speed, 0.0) * delta)
	)

	if absf(next_offset - target) < 0.01:
		next_offset = target

	if not is_equal_approx(spread_offset, next_offset):
		spread_offset = next_offset


func reset_weapon_spread() -> void:
	spread_offset = 0.0
