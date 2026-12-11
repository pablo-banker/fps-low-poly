
@tool
class_name ThemedProgressBar
extends ProgressBar


@export_group("Font", "font_")

@export var font_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		font_source = value
		notify_property_list_changed()
		update_colors()

@export var font_custom: Color = Color.WHITE:
	set(value):
		font_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var font_alpha: float = 1.0:
	set(value):
		font_alpha = value
		update_colors()


@export_group("Outline", "outline_")

@export var outline_source: GamePalette.Source = GamePalette.Source.BACKGROUND:
	set(value):
		outline_source = value
		notify_property_list_changed()
		update_colors()

@export var outline_custom: Color = Color.BLACK:
	set(value):
		outline_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var outline_alpha: float = 1.0:
	set(value):
		outline_alpha = value
		update_colors()


@export_group("Typography", "typeface_")

@export var typeface_source: GameFont.Source = GameFont.Source.PRIMARY_BOLD:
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

		"font_custom":
			if font_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"outline_custom":
			if outline_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"theme_override_colors/font_color", \
		"theme_override_colors/font_outline_color":
			property.usage &= ~PROPERTY_USAGE_EDITOR
		
		"typeface_custom":
			if typeface_source != GameFont.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"theme_override_fonts/font":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLORS
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return
	
	GameFont.apply(
		self,
		typeface_source,
		typeface_custom
	)

	var resolved_font = GamePalette.resolve(
		font_source,
		font_custom
	)

	var resolved_outline = GamePalette.resolve(
		outline_source,
		outline_custom
	)

	resolved_font.a *= font_alpha
	resolved_outline.a *= outline_alpha

	add_theme_color_override(
		"font_color",
		resolved_font
	)

	add_theme_color_override(
		"font_outline_color",
		resolved_outline
	)
