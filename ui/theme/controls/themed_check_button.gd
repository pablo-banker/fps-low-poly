
@tool
class_name ThemedCheckButton
extends CheckButton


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


@export_group("Hover", "hover_")

@export var hover_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		hover_source = value
		notify_property_list_changed()
		update_colors()

@export var hover_custom: Color = Color.WHITE:
	set(value):
		hover_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var hover_alpha: float = 1.0:
	set(value):
		hover_alpha = value
		update_colors()


@export_group("Disabled", "disabled_")

@export var disabled_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		disabled_source = value
		notify_property_list_changed()
		update_colors()

@export var disabled_custom: Color = Color.WHITE:
	set(value):
		disabled_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var disabled_alpha: float = 0.5:
	set(value):
		disabled_alpha = value
		update_colors()


@export_group("Checked", "checked_")

@export var checked_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		checked_source = value
		notify_property_list_changed()
		update_colors()

@export var checked_custom: Color = Color.WHITE:
	set(value):
		checked_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var checked_alpha: float = 1.0:
	set(value):
		checked_alpha = value
		update_colors()


@export_group("Unchecked", "unchecked_")

@export var unchecked_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		unchecked_source = value
		notify_property_list_changed()
		update_colors()

@export var unchecked_custom: Color = Color.WHITE:
	set(value):
		unchecked_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var unchecked_alpha: float = 1.0:
	set(value):
		unchecked_alpha = value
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


@export_group("")


# ==================================================
# PALETTE MAPPING
# ==================================================

const COLOR_MAP = {
	"font": [
		"font_color",
		"font_pressed_color"
	],
	"hover": [
		"font_hover_color",
		"font_hover_pressed_color",
		"font_focus_color"
	],
	"disabled": [
		"font_disabled_color"
	],
	"checked": [
		"button_checked_color"
	],
	"unchecked": [
		"button_unchecked_color"
	],
	"outline": [
		"font_outline_color"
	]
}


@export_group("Typography", "typeface_")

@export var typeface_source: GameFont.Source = GameFont.Source.SECONDARY:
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
	var property_name = str(property.name)
	
	if property_name == "typeface_custom":
		if typeface_source != GameFont.Source.CUSTOM:
			property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name == "theme_override_fonts/font":
		property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name.ends_with("_custom"):
		var prefix = property_name.trim_suffix("_custom")

		if COLOR_MAP.has(prefix):
			if get(prefix + "_source") != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name.begins_with("theme_override_colors/"):
		var theme_property = property_name.trim_prefix(
			"theme_override_colors/"
		)

		for properties in COLOR_MAP.values():
			if theme_property in properties:
				property.usage &= ~PROPERTY_USAGE_EDITOR
				break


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

	for prefix in COLOR_MAP:
		var resolved: Color = GamePalette.resolve(
			get(prefix + "_source"),
			get(prefix + "_custom")
		)

		resolved.a *= float(get(prefix + "_alpha"))

		for property_name in COLOR_MAP[prefix]:
			add_theme_color_override(
				property_name,
				resolved
			)
