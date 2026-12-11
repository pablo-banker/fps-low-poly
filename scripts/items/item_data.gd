class_name ItemData
extends Resource


@export_category("Identification")

@export var item_id: StringName
@export var display_name: String


@export_category("Visual")

@export var icon: Texture2D
@export_file("*.tscn") var world_scene_path: String
@export var view_model_scene: PackedScene

@export var animation_library: StringName


# ==================================================
# THROW SETTINGS
# ==================================================

@export_category("Throw")

@export var throwable: bool = true
@export var throw_speed: float = 12.0
@export var throw_upward_speed: float = 1.5
@export var throw_spin: float = 15.0
@export var inherit_player_velocity: float = 1.0
@export var throw_hold_time: float = 0.20


# ==================================================
# IMPACT DAMAGE
# ==================================================

@export_category("Impact Damage")

@export var impact_damage_enabled: bool = true
@export var impact_min_damage: int = 5
@export var impact_max_damage: int = 25

@export var impact_damage_min_speed: float = 4.0
@export var impact_damage_max_speed: float = 12.0


# ==================================================
# DESTRUCTION
# ==================================================

@export_category("Destruction")

@export var breakable: bool = false
@export var break_min_speed: float = 6.0

@export var break_scene: PackedScene

@export var fragment_lifetime: float = 5.0
@export var fragment_speed: float = 2.5
@export var fragment_spin: float = 8.0

# ==================================================
# SPAWN PROTECTION
# ==================================================

@export_category("Spawn Protection")

@export_range(0.01, 1.0, 0.01)
var spawn_clearance_radius: float = 0.15

# ==================================================
# AUDIO
# ==================================================

@export_category("Audio")

@export var pickup_sound: AudioStream
@export var equip_sound: AudioStream
@export var throw_sound: AudioStream
@export var impact_sound: AudioStream
@export var break_sound: AudioStream

@export var impact_min_speed: float = 1.5
@export var impact_sound_cooldown: float = 0.15
