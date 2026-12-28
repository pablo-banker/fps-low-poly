class_name ObjectiveRow
extends HBoxContainer


# ==================================================
# THEME
# ==================================================

@export_category("Theme")

# Values assigned in the scene use the same palette as WeaponAmmo.
@export var active_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY
@export var completed_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY
@export var pending_source: GamePalette.Source = GamePalette.Source.TEXT_PRIMARY


# ==================================================
# REFERENCES
# ==================================================

@onready var status: ThemedLabel = $Status
@onready var description: ThemedLabel = $Description
@onready var progress: ThemedLabel = $Progress


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	# The Rajdhani font may not include every status glyph.
	status.typeface_custom = ThemeDB.fallback_font
	status.typeface_source = GameFont.Source.CUSTOM


# ==================================================
# DATA
# ==================================================

func set_entry(entry: Dictionary) -> void:
	description.text = str(entry.get("title", ""))

	var total := int(entry.get("total", 0))

	progress.visible = total > 0

	if total > 0:
		var current := clampi(int(entry.get("current", 0)), 0, total)
		progress.text = "%d/%d" % [current, total]
	else:
		progress.text = ""

	match str(entry.get("state", "pending")):
		"completed":
			status.text = "✓"
			status.color_source = completed_source
			description.color_source = completed_source
			progress.color_source = completed_source

		"active":
			status.text = "●"
			status.color_source = completed_source
			description.color_source = active_source
			progress.color_source = active_source

		_:
			status.text = "○"
			status.color_source = pending_source
			description.color_source = pending_source
			progress.color_source = pending_source
