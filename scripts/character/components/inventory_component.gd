
class_name InventoryComponent
extends Node


signal slot_changed(index: int, weapon: WeaponInstance)


enum Slot {
	PRIMARY,
	SECONDARY
}


const SLOT_COUNT: int = 2


# ==================================================
# SETTINGS
# ==================================================

@export_category("Inventory")
@export var starting_weapons: Array[WeaponData] = []


# ==================================================
# INTERNAL STATE
# ==================================================

var slots: Array[WeaponInstance] = []


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	slots.resize(SLOT_COUNT)

	for data in starting_weapons:
		if data == null:
			continue

		var weapon = WeaponInstance.new()
		weapon.data = data

		add_weapon(weapon)


# ==================================================
# ADD WEAPON
# ==================================================

func add_weapon(weapon: WeaponInstance) -> int:
	if weapon == null:
		return -1

	if weapon.data == null:
		return -1

	if slots.has(weapon):
		return -1

	var index = get_weapon_slot(weapon)

	if not is_valid_slot(index):
		return -1

	if slots[index] != null:
		return -1

	slots[index] = weapon

	slot_changed.emit(index, weapon)

	return index


# ==================================================
# REMOVE WEAPON
# ==================================================

func remove_weapon(index: int) -> WeaponInstance:
	if not is_valid_slot(index):
		return null

	var weapon = slots[index]

	if weapon == null:
		return null

	slots[index] = null

	slot_changed.emit(index, null)

	return weapon


# ==================================================
# GET WEAPON
# ==================================================

func get_weapon(index: int) -> WeaponInstance:
	if not is_valid_slot(index):
		return null

	return slots[index]


func get_primary() -> WeaponInstance:
	return get_weapon(Slot.PRIMARY)


func get_secondary() -> WeaponInstance:
	return get_weapon(Slot.SECONDARY)


# ==================================================
# SLOT UTILITIES
# ==================================================

func get_weapon_slot(weapon: WeaponInstance) -> int:
	if weapon == null or weapon.data == null:
		return -1

	match weapon.data.slot_type:
		WeaponData.SlotType.PRIMARY:
			return Slot.PRIMARY

		WeaponData.SlotType.SECONDARY:
			return Slot.SECONDARY

	return -1


func is_valid_slot(index: int) -> bool:
	return index >= 0 and index < slots.size()


func is_slot_empty(index: int) -> bool:
	if not is_valid_slot(index):
		return false

	return slots[index] == null


func can_add_weapon(weapon: WeaponInstance) -> bool:
	var index = get_weapon_slot(weapon)

	return is_slot_empty(index)


func is_full() -> bool:
	return (
		get_primary() != null
		and get_secondary() != null
	)


func get_weapon_count() -> int:
	var count: int = 0

	for weapon in slots:
		if weapon != null:
			count += 1

	return count
