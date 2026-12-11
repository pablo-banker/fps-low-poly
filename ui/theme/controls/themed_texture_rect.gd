@tool
class_name ThemedTextureRect
extends TextureRect


@export_group("Palette")

@export var color_source: GamePalette.Source = GamePalette.Source.CUSTOM:
	set(value):
		color_source = value
		notify_property_list_changed()
		update_color()

@export var custom_color: Color = Color.WHITE:
	set(value):
		custom_color = value
		update_color()

@export_range(0.0, 1.0, 0.01) var color_alpha: float = 1.0:
	set(value):
		color_alpha = value
		update_color()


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

		"custom_color":
			if color_source != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

		"self_modulate":
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLOR UPDATE
# ==================================================

func update_color() -> void:
	if not is_node_ready():
		return

	var resolved_color = GamePalette.resolve(
		color_source,
		custom_color
	)

	resolved_color.a *= color_alpha

	if self_modulate != resolved_color:
		self_modulate = resolved_color
