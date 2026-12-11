@tool
class_name GamePalette
extends RefCounted


enum Source {
	CUSTOM,
	PRIMARY,
	PRIMARY_DARK,
	BACKGROUND,
	SURFACE,
	BORDER,
	TEXT_PRIMARY,
	TEXT_SECONDARY,
	WARNING,
	DANGER
}


const THEME_TYPE: StringName = &"GamePalette"


static func get_main_theme() -> Theme:
	var path: String = ProjectSettings.get_setting(
		"gui/theme/custom",
		""
	)

	if path.is_empty():
		return null

	return load(path) as Theme


static func resolve(
	source: Source,
	custom_color: Color
) -> Color:

	if source == Source.CUSTOM:
		return custom_color

	var main_theme = get_main_theme()

	if main_theme == null:
		return custom_color

	var color_name = StringName(
		Source.keys()[source].to_lower()
	)

	if not main_theme.has_color(color_name, THEME_TYPE):
		return custom_color

	return main_theme.get_color(
		color_name,
		THEME_TYPE
	)
