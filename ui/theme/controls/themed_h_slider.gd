
@tool
class_name ThemedHSlider
extends HSlider


@export_group("Grabber", "grabber_")

@export var grabber_texture: Texture2D:
	set(value):
		grabber_texture = value
		update_colors()

@export var grabber_size: Vector2i = Vector2i(12, 24):
	set(value):
		grabber_size = value
		update_colors()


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


@export_group("Highlight", "highlight_")

@export var highlight_source: GamePalette.Source = GamePalette.Source.PRIMARY:
	set(value):
		highlight_source = value
		notify_property_list_changed()
		update_colors()

@export var highlight_custom: Color = Color.WHITE:
	set(value):
		highlight_custom = value
		update_colors()

@export_range(0.0, 1.0, 0.01) var highlight_alpha: float = 1.0:
	set(value):
		highlight_alpha = value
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


@export_group("")


const ICON_MAP = {
	"normal": "grabber",
	"highlight": "grabber_highlight",
	"disabled": "grabber_disabled"
}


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
		var prefix = property_name.trim_suffix("_custom")

		if ICON_MAP.has(prefix):
			if get(prefix + "_source") != GamePalette.Source.CUSTOM:
				property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name == "grabber_size":
		if grabber_texture != null:
			property.usage &= ~PROPERTY_USAGE_EDITOR

	if property_name.begins_with("theme_override_icons/"):
		var icon_name = property_name.trim_prefix(
			"theme_override_icons/"
		)

		if icon_name in ICON_MAP.values():
			property.usage &= ~PROPERTY_USAGE_EDITOR


# ==================================================
# COLORS
# ==================================================

func update_colors() -> void:
	if not is_node_ready():
		return

	notify_property_list_changed()

	for prefix in ICON_MAP:
		var resolved: Color = GamePalette.resolve(
			get(prefix + "_source"),
			get(prefix + "_custom")
		)

		resolved.a *= float(get(prefix + "_alpha"))

		var texture = create_grabber_texture(resolved)

		add_theme_icon_override(
			ICON_MAP[prefix],
			texture
		)


# ==================================================
# TEXTURE GENERATION
# ==================================================

func create_grabber_texture(tint: Color) -> Texture2D:
	var image: Image

	if grabber_texture != null:
		image = grabber_texture.get_image()

	if image == null or image.is_empty():
		image = Image.create(
			maxi(grabber_size.x, 1),
			maxi(grabber_size.y, 1),
			false,
			Image.FORMAT_RGBA8
		)

		image.fill(Color.WHITE)

	else:
		image = image.duplicate() as Image

		if image.is_compressed():
			if image.decompress() != OK:
				return grabber_texture

		image.convert(Image.FORMAT_RGBA8)

	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel = image.get_pixel(x, y)

			image.set_pixel(
				x,
				y,
				pixel * tint
			)

	return ImageTexture.create_from_image(image)
