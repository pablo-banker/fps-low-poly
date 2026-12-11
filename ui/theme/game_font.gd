@tool
class_name GameFont
extends RefCounted


enum Source {
	CUSTOM,
	PRIMARY,
	PRIMARY_MEDIUM,
	PRIMARY_SEMIBOLD,
	PRIMARY_BOLD,
	SECONDARY,
	SECONDARY_MEDIUM,
	SECONDARY_SEMIBOLD,
	SECONDARY_BOLD
}


const THEME_TYPE: StringName = &"GameFont"


# ==================================================
# MAIN THEME
# ==================================================

static func get_main_theme() -> Theme:
	return GamePalette.get_main_theme()


# ==================================================
# RESOLVE FONT
# ==================================================

static func resolve(
	source: Source,
	custom_font: Font = null
) -> Font:

	if source == Source.CUSTOM:
		return custom_font

	var main_theme = get_main_theme()

	if main_theme == null:
		return custom_font

	var font_name = StringName(
		Source.keys()[source].to_lower()
	)

	if not String(font_name) in main_theme.get_font_list(THEME_TYPE):
		return custom_font

	var resolved_font = main_theme.get_font(
		font_name,
		THEME_TYPE
	)

	if resolved_font == null:
		return custom_font

	return resolved_font


# ==================================================
# APPLY FONT
# ==================================================

static func apply(
	control: Control,
	source: Source,
	custom_font: Font = null,
	property_name: StringName = &"font"
) -> void:

	var resolved_font = resolve(
		source,
		custom_font
	)

	if resolved_font == null:
		if control.has_theme_font_override(property_name):
			control.remove_theme_font_override(property_name)

		return

	control.add_theme_font_override(
		property_name,
		resolved_font
	)
