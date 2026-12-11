@tool
class_name ThemedRichTextLabel
extends RichTextLabel


# ==================================================
# TYPOGRAPHY
# ==================================================

@export_group("Normal Font", "typeface_normal_")

@export var typeface_normal_source: GameFont.Source = GameFont.Source.SECONDARY:
	set(value):
		typeface_normal_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_normal_custom: Font:
	set(value):
		typeface_normal_custom = value
		update_colors()


@export_group("Bold Font", "typeface_bold_")

@export var typeface_bold_source: GameFont.Source = GameFont.Source.SECONDARY_BOLD:
	set(value):
		typeface_bold_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_bold_custom: Font:
	set(value):
		typeface_bold_custom = value
		update_colors()


@export_group("Italic Font", "typeface_italic_")

@export var typeface_italic_source: GameFont.Source = GameFont.Source.CUSTOM:
	set(value):
		typeface_italic_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_italic_custom: Font:
	set(value):
		typeface_italic_custom = value
		update_colors()


@export_group("Bold Italic Font", "typeface_bold_italic_")

@export var typeface_bold_italic_source: GameFont.Source = GameFont.Source.CUSTOM:
	set(value):
		typeface_bold_italic_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_bold_italic_custom: Font:
	set(value):
		typeface_bold_italic_custom = value
		update_colors()


@export_group("Monospace Font", "typeface_mono_")

@export var typeface_mono_source: GameFont.Source = GameFont.Source.CUSTOM:
	set(value):
		typeface_mono_source = value
		notify_property_list_changed()
		update_colors()

@export var typeface_mono_custom: Font:
	set(value):
		typeface_mono_custom = value
		update_colors()


# ==================================================
# FONT COLOR
# ==================================================

@export_group("Font Color", "font_")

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


# ==================================================
# OUTLINE
# ==================================================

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


# ==================================================
# SHADOW
# ==================================================

@export_group("Shadow", "shadow_")

@export var shadow_source: GamePalette.Source = GamePalette.Source.BACKGROUND:
	set(value):
		shadow_source = value
		notify_property_list_changed()
		update_colors()

@export var shadow_custom: Color = Color.BLACK:
	set(value):
		shadow_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var shadow_alpha: float = 0.0:
	set(value):
		shadow_alpha = value
		update_colors()


# ==================================================
# SELECTION
# ==================================================

@export_group("Selection", "selection_")

@export var selection_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		selection_source = value
		notify_property_list_changed()
		update_colors()

@export var selection_custom: Color = Color.WHITE:
	set(value):
		selection_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var selection_alpha: float = 0.3:
	set(value):
		selection_alpha = value
		update_colors()


# ==================================================
# SELECTED TEXT
# ==================================================

@export_group("Selected Text", "selected_")

@export var selected_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		selected_source = value
		notify_property_list_changed()
		update_colors()

@export var selected_custom: Color = Color.WHITE:
	set(value):
		selected_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var selected_alpha: float = 1.0:
	set(value):
		selected_alpha = value
		update_colors()


@export_group("")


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
	var property_name = str(property.name)

	# Typography custom properties
	if property_name.begins_with("typeface_"):
		if property_name.ends_with("_custom"):
			var source_name = (
				property_name.trim_suffix("_custom")
				+ "_source"
			)

			if get(source_name) != GameFont.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		return

	# Palette custom properties
	if property_name.ends_with("_custom"):
		var source_name = (
			property_name.trim_suffix("_custom")
			+ "_source"
		)

		if get(source_name) != GamePalette.Source.CUSTOM:
			property.usage &= ~PROPERTY_USAGE_EDITOR

	# Hide native font overrides
	match property_name:
		"theme_override_fonts/normal_font", \
		"theme_override_fonts/bold_font", \
		"theme_override_fonts/italics_font", \
		"theme_override_fonts/bold_italics_font", \
		"theme_override_fonts/mono_font":
			property.usage &= ~PROPERTY_USAGE_EDITOR

	# Hide native color overrides
	match property_name:
		"theme_override_colors/default_color", \
		"theme_override_colors/font_outline_color", \
		"theme_override_colors/font_shadow_color", \
		"theme_override_colors/selection_color", \
		"theme_override_colors/font_selected_color":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# THEME UPDATE
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return

	update_fonts()
	update_palette()


# ==================================================
# FONTS
# ==================================================

func update_fonts() -> void:

	GameFont.apply(
		self,
		typeface_normal_source,
		typeface_normal_custom,
		"normal_font"
	)

	GameFont.apply(
		self,
		typeface_bold_source,
		typeface_bold_custom,
		"bold_font"
	)

	GameFont.apply(
		self,
		typeface_italic_source,
		typeface_italic_custom,
		"italics_font"
	)

	GameFont.apply(
		self,
		typeface_bold_italic_source,
		typeface_bold_italic_custom,
		"bold_italics_font"
	)

	GameFont.apply(
		self,
		typeface_mono_source,
		typeface_mono_custom,
		"mono_font"
	)


# ==================================================
# PALETTE
# ==================================================

func update_palette() -> void:

	apply_palette_color(
		"default_color",
		font_source,
		font_custom,
		font_alpha
	)

	apply_palette_color(
		"font_outline_color",
		outline_source,
		outline_custom,
		outline_alpha
	)

	apply_palette_color(
		"font_shadow_color",
		shadow_source,
		shadow_custom,
		shadow_alpha
	)

	apply_palette_color(
		"selection_color",
		selection_source,
		selection_custom,
		selection_alpha
	)

	apply_palette_color(
		"font_selected_color",
		selected_source,
		selected_custom,
		selected_alpha
	)


func apply_palette_color(
	property_name: StringName,
	source: GamePalette.Source,
	custom: Color,
	alpha: float
) -> void:

	var resolved = GamePalette.resolve(source, custom)
	resolved.a *= alpha

	add_theme_color_override(
		property_name,
		resolved
	)
