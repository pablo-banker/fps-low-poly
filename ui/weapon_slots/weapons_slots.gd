class_name WeaponSlotsHUD
extends VBoxContainer


@export_group("References")

@export var weapon_holder: WeaponHolder
@export var inventory: InventoryComponent


@onready var colt_slot: WeaponSlot = $ColtSlot
@onready var pistol_slot: WeaponSlot = $PistolSlot
@onready var punch_slot: WeaponSlot = $PunchSlot


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not is_instance_valid(weapon_holder):
		push_warning("WeaponSlotsHUD: WeaponHolder not assigned.")
		return

	if not is_instance_valid(inventory):
		push_warning("WeaponSlotsHUD: Inventory not assigned.")
		return

	weapon_holder.weapon_changed.connect(
		on_weapon_changed
	)

	inventory.slot_changed.connect(
		on_inventory_changed
	)

	update_slots.call_deferred(true)


# ==================================================
# EVENTS
# ==================================================

func on_weapon_changed(_new_gun: Gun) -> void:
	update_slots()


func on_inventory_changed(
	_slot_index: int,
	_weapon: WeaponInstance
) -> void:
	update_slots()


# ==================================================
# UPDATE SLOTS
# ==================================================

func update_slots(instant: bool = false) -> void:

	var primary_weapon = inventory.get_primary()
	var secondary_weapon = inventory.get_secondary()

	var equipped_weapon = weapon_holder.equipped_weapon

	var is_armed: bool = is_instance_valid(
		weapon_holder.gun
	)
	
	if weapon_holder.view_model.has_item():
		for child in get_children():
			if child is WeaponSlot:
				child.set_active(false)
		return

	# Primary
	update_slot(
		colt_slot,
		primary_weapon != null,
		is_armed and equipped_weapon == primary_weapon,
		instant
	)

	# Secondary
	update_slot(
		pistol_slot,
		secondary_weapon != null,
		is_armed and equipped_weapon == secondary_weapon,
		instant
	)

	# Punch
	update_slot(
		punch_slot,
		true,
		not is_armed,
		instant
	)


# ==================================================
# SLOT VISIBILITY
# ==================================================

func update_slot(
	slot: WeaponSlot,
	available: bool,
	active: bool,
	instant: bool = false
) -> void:

	if not available:
		slot.set_active(false, true)
		slot.hide()
		return

	var was_hidden: bool = not slot.visible

	slot.show()

	slot.set_active(
		active,
		instant or was_hidden
	)
