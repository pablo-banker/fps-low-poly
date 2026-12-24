@tool
class_name ThemedLabel3D
extends Label3D


@export_group("Font Color")

@export var color_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		color_source = value
		notify_property_list_changed()
		update_colors()

@export var custom_color: Color = Color.WHITE:
	set(value):
		custom_color = value
		update_colors()

@export_range(0.0, 1.0, 0.01)
var color_alpha: float = 1.0:
	set(value):
		color_alpha = value
		update_colors()


@export_group("Outline")

@export var outline_source: GamePalette.Source = GamePalette.Source.BACKGROUND:
	set(value):
		outline_source = value
		notify_property_list_changed()
		update_colors()

@export var custom_outline: Color = Color.BLACK:
	set(value):
		custom_outline = value
		update_colors()

@export_range(0.0, 1.0, 0.01)
var outline_alpha: float = 1.0:
	set(value):
		outline_alpha = value
		update_colors()


@export_group("Typography", "typeface_")

@export var typeface_source: GameFont.Source = GameFont.Source.PRIMARY:
	set(value):
		typeface_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_custom: Font:
	set(value):
		typeface_custom = value
		update_colors()


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	var main_theme = GamePalette.get_main_theme()

	if main_theme != null:
		if not main_theme.changed.is_connected(update_colors):
			main_theme.changed.connect(
				update_colors,
				CONNECT_DEFERRED
			)

	update_colors()


# ==================================================
# INSPECTOR
# ==================================================

func _validate_property(property: Dictionary) -> void:
	match property.name:

		"custom_color":
			if color_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"custom_outline":
			if outline_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"typeface_custom":
			if typeface_source != GameFont.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"modulate", \
		"outline_modulate", \
		"font":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLOR UPDATE
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return

	font = GameFont.resolve(
		typeface_source,
		typeface_custom
	)

	var font_color: Color = GamePalette.resolve(
		color_source,
		custom_color
	)

	var outline_color: Color = GamePalette.resolve(
		outline_source,
		custom_outline
	)

	font_color.a *= color_alpha
	outline_color.a *= outline_alpha

	modulate = font_color
	outline_modulate = outline_color
