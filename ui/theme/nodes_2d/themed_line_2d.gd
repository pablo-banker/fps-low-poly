@tool
class_name ThemedLine2D
extends Line2D


@export_group("Palette", "palette_")

@export var palette_source: GamePalette.Source = GamePalette.Source.CUSTOM:
	set(value):
		palette_source = value
		notify_property_list_changed()
		update_color()

@export var palette_custom: Color = Color.WHITE:
	set(value):
		palette_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var palette_alpha: float = 1.0:
	set(value):
		palette_alpha = value
		update_color()


@export_group("")


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	var main_theme = GamePalette.get_main_theme()

	if main_theme != null:
		if not main_theme.changed.is_connected(update_color):
			main_theme.changed.connect(
				update_color,
				CONNECT_DEFERRED
			)

	update_color()


# ==================================================
# INSPECTOR
# ==================================================

func _validate_property(property: Dictionary) -> void:
	match property.name:

		"palette_custom":
			if palette_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"default_color":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLOR UPDATE
# ==================================================

func update_color() -> void:
	if not is_node_ready():
		return

	var resolved = GamePalette.resolve(
		palette_source,
		palette_custom
	)

	resolved.a *= palette_alpha

	if default_color != resolved:
		default_color = resolved
