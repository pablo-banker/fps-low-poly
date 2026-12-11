class_name WeaponData
extends Resource


enum SlotType {
	PRIMARY,
	SECONDARY
}


@export_category("Weapon Info")
@export var weapon_id: StringName
@export var display_name: String
@export var slot_type: SlotType = SlotType.PRIMARY


@export_category("Scene")
@export var weapon_scene: PackedScene


@export_category("Animation")
@export var animation_library: StringName
