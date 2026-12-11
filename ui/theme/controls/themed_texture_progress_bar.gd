@tool
class_name ThemedTextureProgressBar
extends TextureProgressBar


@export_group("Under", "under_")

@export var under_source: GamePalette.Source = GamePalette.Source.SURFACE:
	set(value):
		under_source = value
		notify_property_list_changed()
		update_colors()

@export var under_custom: Color = Color.WHITE:
	set(value):
		under_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var under_alpha: float = 1.0:
	set(value):
		under_alpha = value
		update_colors()


@export_group("Progress", "progress_")

@export var progress_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		progress_source = value
		notify_property_list_changed()
		update_colors()

@export var progress_custom: Color = Color.WHITE:
	set(value):
		progress_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var progress_alpha: float = 1.0:
	set(value):
		progress_alpha = value
		update_colors()


@export_group("Over", "over_")

@export var over_source: GamePalette.Source = GamePalette.Source.BORDER:
	set(value):
		over_source = value
		notify_property_list_changed()
		update_colors()

@export var over_custom: Color = Color.WHITE:
	set(value):
		over_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var over_alpha: float = 1.0:
	set(value):
		over_alpha = value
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

	if property_name.ends_with("_custom"):
		var source_name = property_name.trim_suffix("_custom") + "_source"

		if get(source_name) != GamePalette.Source.CUSTOM:
			property.usage &= ~PROPERTY_USAGE_EDITOR

	match property_name:
		"tint_under", "tint_progress", "tint_over":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLORS
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return

	tint_under = resolve_color(
		under_source,
		under_custom,
		under_alpha
	)

	tint_progress = resolve_color(
		progress_source,
		progress_custom,
		progress_alpha
	)

	tint_over = resolve_color(
		over_source,
		over_custom,
		over_alpha
	)


func resolve_color(
	source: GamePalette.Source,
	custom: Color,
	alpha: float
) -> Color:

	var resolved = GamePalette.resolve(source, custom)
	resolved.a *= alpha

	return resolved
