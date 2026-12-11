@tool
class_name ThemedStyleBoxFlat
extends StyleBoxFlat


# ==================================================
# BACKGROUND PALETTE
# ==================================================

@export_category("Palette")

@export var background_source: GamePalette.Source = GamePalette.Source.SURFACE:
	set(value):
		background_source = value
		notify_property_list_changed()
		queue_color_update()


@export var custom_background: Color = Color.BLACK:
	set(value):
		custom_background = value
		queue_color_update()


@export_range(0.0, 1.0, 0.01) var background_alpha: float = 1.0:
	set(value):
		background_alpha = value
		queue_color_update()

@export var background_draw_center: bool = true:
	get:
		return draw_center
	set(value):
		draw_center = value


@export var background_skew: Vector2 = Vector2.ZERO:
	get:
		return skew
	set(value):
		skew = value

# ==================================================
# BORDER PALETTE
# ==================================================

@export_group("Border")

@export var border_source: GamePalette.Source = GamePalette.Source.BORDER:
	set(value):
		border_source = value
		notify_property_list_changed()
		queue_color_update()


@export var custom_border: Color = Color.WHITE:
	set(value):
		custom_border = value
		queue_color_update()


@export_range(0.0, 1.0, 0.01) var border_alpha: float = 1.0:
	set(value):
		border_alpha = value
		queue_color_update()


@export var blend: bool = false:
	get:
		return border_blend
	set(value):
		border_blend = value

# ==================================================
# INTERNAL STATE
# ==================================================

var update_pending: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _init() -> void:
	queue_color_update()


# ==================================================
# INSPECTOR
# ==================================================

func _validate_property(property: Dictionary) -> void:
	match property.name:

		"custom_background":
			if background_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"custom_border":
			if border_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"bg_color", "border_color", "draw_center", "skew", "border_blend":
			property.usage &= ~PROPERTY_USAGE_EDITOR

		"background_draw_center", "background_skew", "blend":
			property.usage &= ~PROPERTY_USAGE_STORAGE

# ==================================================
# COLOR UPDATE
# ==================================================

func queue_color_update() -> void:
	if update_pending:
		return

	update_pending = true
	update_colors.call_deferred()


func update_colors() -> void:
	update_pending = false

	var main_theme = GamePalette.get_main_theme()

	if main_theme != null:
		if not main_theme.changed.is_connected(queue_color_update):
			main_theme.changed.connect(
				queue_color_update,
				CONNECT_DEFERRED
			)

	var new_background = GamePalette.resolve(
		background_source,
		custom_background
	)

	var new_border = GamePalette.resolve(
		border_source,
		custom_border
	)

	new_background.a *= background_alpha
	new_border.a *= border_alpha

	if bg_color != new_background:
		bg_color = new_background

	if border_color != new_border:
		border_color = new_border
