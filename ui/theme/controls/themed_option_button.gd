
@tool
class_name ThemedOptionButton
extends OptionButton


@export_group("Normal", "normal_")

@export var normal_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		normal_source = value
		notify_property_list_changed()
		update_colors()

@export var normal_custom: Color = Color.WHITE:
	set(value):
		normal_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var normal_alpha: float = 1.0:
	set(value):
		normal_alpha = value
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


@export_group("Pressed", "pressed_")

@export var pressed_source: GamePalette.Source = GamePalette.Source.PRIMARY_DARK:
	set(value):
		pressed_source = value
		notify_property_list_changed()
		update_colors()

@export var pressed_custom: Color = Color.WHITE:
	set(value):
		pressed_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var pressed_alpha: float = 1.0:
	set(value):
		pressed_alpha = value
		update_colors()


@export_group("Hover Pressed", "hover_pressed_")

@export var hover_pressed_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		hover_pressed_source = value
		notify_property_list_changed()
		update_colors()

@export var hover_pressed_custom: Color = Color.WHITE:
	set(value):
		hover_pressed_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var hover_pressed_alpha: float = 1.0:
	set(value):
		hover_pressed_alpha = value
		update_colors()


@export_group("Focus", "focus_")

@export var focus_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		focus_source = value
		notify_property_list_changed()
		update_colors()

@export var focus_custom: Color = Color.WHITE:
	set(value):
		focus_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var focus_alpha: float = 1.0:
	set(value):
		focus_alpha = value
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


@export_group("Arrow", "arrow_")

@export var arrow_follow_font: bool = true:
	set(value):
		arrow_follow_font = value
		update_colors()


@export_group("")


# ==================================================
# PALETTE MAPPING
# ==================================================

const COLOR_MAP = {
	"normal": [
		"font_color",
		"icon_normal_color"
	],
	"hover": [
		"font_hover_color",
		"icon_hover_color"
	],
	"pressed": [
		"font_pressed_color",
		"icon_pressed_color"
	],
	"hover_pressed": [
		"font_hover_pressed_color",
		"icon_hover_pressed_color"
	],
	"focus": [
		"font_focus_color",
		"icon_focus_color"
	],
	"disabled": [
		"font_disabled_color",
		"icon_disabled_color"
	],
	"outline": [
		"font_outline_color"
	]
}

@export_group("Typography", "typeface_")

@export var typeface_source: GameFont.Source = GameFont.Source.SECONDARY_MEDIUM:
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

	if property_name == "theme_override_constants/modulate_arrow":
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

	add_theme_constant_override(
		"modulate_arrow",
		int(arrow_follow_font)
	)
