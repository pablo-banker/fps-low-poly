
@tool
class_name ThemedTextureButton
extends TextureButton


@export_group("Normal", "normal_")

@export var normal_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY:
	set(value):
		normal_source = value
		notify_property_list_changed()
		update_color()

@export var normal_custom: Color = Color.WHITE:
	set(value):
		normal_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var normal_alpha: float = 1.0:
	set(value):
		normal_alpha = value
		update_color()


@export_group("Hover", "hover_")

@export var hover_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		hover_source = value
		notify_property_list_changed()
		update_color()

@export var hover_custom: Color = Color.WHITE:
	set(value):
		hover_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var hover_alpha: float = 1.0:
	set(value):
		hover_alpha = value
		update_color()


@export_group("Pressed", "pressed_")

@export var pressed_source: GamePalette.Source = GamePalette.Source.PRIMARY_DARK:
	set(value):
		pressed_source = value
		notify_property_list_changed()
		update_color()

@export var pressed_custom: Color = Color.WHITE:
	set(value):
		pressed_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var pressed_alpha: float = 1.0:
	set(value):
		pressed_alpha = value
		update_color()


@export_group("Hover Pressed", "hover_pressed_")

@export var hover_pressed_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		hover_pressed_source = value
		notify_property_list_changed()
		update_color()

@export var hover_pressed_custom: Color = Color.WHITE:
	set(value):
		hover_pressed_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var hover_pressed_alpha: float = 1.0:
	set(value):
		hover_pressed_alpha = value
		update_color()


@export_group("Focus", "focus_")

@export var focus_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		focus_source = value
		notify_property_list_changed()
		update_color()

@export var focus_custom: Color = Color.WHITE:
	set(value):
		focus_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var focus_alpha: float = 1.0:
	set(value):
		focus_alpha = value
		update_color()


@export_group("Disabled", "disabled_")

@export var disabled_source: GamePalette.Source = GamePalette.Source.TEXT_SECONDARY:
	set(value):
		disabled_source = value
		notify_property_list_changed()
		update_color()

@export var disabled_custom: Color = Color.WHITE:
	set(value):
		disabled_custom = value
		update_color()

@export_range(0.0, 1.0, 0.01) var disabled_alpha: float = 0.5:
	set(value):
		disabled_alpha = value
		update_color()


@export_group("")

# ==================================================
# INTERNAL STATE
# ==================================================

const MODE_FOCUSED: int = 5

var previous_mode: int = -1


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
# UPDATE
# ==================================================

func _process(_delta: float) -> void:
	var mode = get_palette_state()

	if mode != previous_mode:
		update_color()


func get_palette_state() -> int:
	var mode = get_draw_mode()

	if mode == DRAW_NORMAL and has_focus():
		return MODE_FOCUSED

	return mode


# ==================================================
# INSPECTOR
# ==================================================

func _validate_property(property: Dictionary) -> void:
	var property_name = str(property.name)

	if property_name.ends_with("_custom"):
		var source_name = property_name.trim_suffix("_custom") + "_source"

		if get(source_name) != GamePalette.Source.CUSTOM:
			property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name == "self_modulate":
		property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLORS
# ==================================================

func update_color() -> void:
	if not is_node_ready():
		return

	var mode = get_palette_state()
	var resolved: Color

	match mode:
		DRAW_NORMAL:
			resolved = resolve_color(
				normal_source,
				normal_custom,
				normal_alpha
			)

		DRAW_HOVER:
			resolved = resolve_color(
				hover_source,
				hover_custom,
				hover_alpha
			)

		DRAW_PRESSED:
			resolved = resolve_color(
				pressed_source,
				pressed_custom,
				pressed_alpha
			)

		DRAW_HOVER_PRESSED:
			resolved = resolve_color(
				hover_pressed_source,
				hover_pressed_custom,
				hover_pressed_alpha
			)

		MODE_FOCUSED:
			resolved = resolve_color(
				focus_source,
				focus_custom,
				focus_alpha
			)

		DRAW_DISABLED:
			resolved = resolve_color(
				disabled_source,
				disabled_custom,
				disabled_alpha
			)

		_:
			resolved = resolve_color(
				normal_source,
				normal_custom,
				normal_alpha
			)

	previous_mode = mode

	if self_modulate != resolved:
		self_modulate = resolved


func resolve_color(
	source: GamePalette.Source,
	custom: Color,
	alpha: float
) -> Color:

	var resolved = GamePalette.resolve(source, custom)
	resolved.a *= alpha

	return resolved
