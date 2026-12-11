
@tool
class_name ThemedLineEdit
extends LineEdit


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


@export_group("Placeholder", "placeholder_")

@export var placeholder_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		placeholder_source = value
		notify_property_list_changed()
		update_colors()

@export var placeholder_custom: Color = Color.WHITE:
	set(value):
		placeholder_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var placeholder_alpha: float = 1.0:
	set(value):
		placeholder_alpha = value
		update_colors()


@export_group("Read Only", "readonly_")

@export var readonly_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		readonly_source = value
		notify_property_list_changed()
		update_colors()

@export var readonly_custom: Color = Color.WHITE:
	set(value):
		readonly_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var readonly_alpha: float = 0.6:
	set(value):
		readonly_alpha = value
		update_colors()


@export_group("Caret", "caret_")

@export var caret_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		caret_source = value
		notify_property_list_changed()
		update_colors()

@export var caret_custom: Color = Color.WHITE:
	set(value):
		caret_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var caret_alpha: float = 1.0:
	set(value):
		caret_alpha = value
		update_colors()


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


@export_group("Clear Button", "clear_")

@export var clear_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		clear_source = value
		notify_property_list_changed()
		update_colors()

@export var clear_custom: Color = Color.WHITE:
	set(value):
		clear_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var clear_alpha: float = 1.0:
	set(value):
		clear_alpha = value
		update_colors()


@export_group("Clear Button Pressed", "clear_pressed_")

@export var clear_pressed_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		clear_pressed_source = value
		notify_property_list_changed()
		update_colors()

@export var clear_pressed_custom: Color = Color.WHITE:
	set(value):
		clear_pressed_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var clear_pressed_alpha: float = 1.0:
	set(value):
		clear_pressed_alpha = value
		update_colors()


@export_group("")


# ==================================================
# PALETTE MAPPING
# ==================================================

const COLOR_MAP = {
	"font": "font_color",
	"placeholder": "font_placeholder_color",
	"readonly": "font_uneditable_color",
	"caret": "caret_color",
	"selection": "selection_color",
	"selected": "font_selected_color",
	"outline": "font_outline_color",
	"clear": "clear_button_color",
	"clear_pressed": "clear_button_color_pressed"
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

		if theme_property in COLOR_MAP.values():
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

		add_theme_color_override(
			COLOR_MAP[prefix],
			resolved
		)
