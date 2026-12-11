@tool
class_name ThemedLabel
extends Label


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

@export_range(0.0, 1.0, 0.01) var color_alpha: float = 1.0:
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

@export_range(0.0, 1.0, 0.01) var outline_alpha: float = 1.0:
	set(value):
		outline_alpha = value
		update_colors()


@export_group("Shadow")

@export var shadow_source: GamePalette.Source = GamePalette.Source.BACKGROUND:
	set(value):
		shadow_source = value
		notify_property_list_changed()
		update_colors()

@export var custom_shadow: Color = Color.BLACK:
	set(value):
		custom_shadow = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var shadow_alpha: float = 0.0:
	set(value):
		shadow_alpha = value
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

		"custom_shadow":
			if shadow_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"theme_override_colors/font_color", \
		"theme_override_colors/font_outline_color", \
		"theme_override_colors/font_shadow_color":
			property.usage &= ~PROPERTY_USAGE_EDITOR
		
		"typeface_custom":
			if typeface_source != GameFont.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"theme_override_fonts/font":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLOR UPDATE
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return
	
	GameFont.apply(
		self,
		typeface_source,
		typeface_custom
	)
		
	GameFont.apply(
		self,
		typeface_source,
		typeface_custom
	)

	var font_color = GamePalette.resolve(
		color_source,
		custom_color
	)

	var outline_color = GamePalette.resolve(
		outline_source,
		custom_outline
	)

	var shadow_color = GamePalette.resolve(
		shadow_source,
		custom_shadow
	)

	font_color.a *= color_alpha
	outline_color.a *= outline_alpha
	shadow_color.a *= shadow_alpha

	add_theme_color_override("font_color", font_color)
	add_theme_color_override("font_outline_color", outline_color)
	add_theme_color_override("font_shadow_color", shadow_color)
