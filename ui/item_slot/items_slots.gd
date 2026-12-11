class_name ItemsSlotsHUD
extends HBoxContainer


@export_category("References")

@export var inventory: ItemInventoryComponent

@export var weapon_holder: WeaponHolder

# ==================================================
# CONSTANTS
# ==================================================

const SLOT_COUNT: int = 4
const FIRST_KEY: int = 4


# ==================================================
# INTERNAL STATE
# ==================================================

var slots: Array[ItemSlot] = []
var active_slot: int = -1


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	setup_slots()

	connect_inventory.call_deferred()

func setup_slots() -> void:
	slots.clear()

	for child in get_children():
		if child is ItemSlot:
			slots.append(child)

	if slots.size() != SLOT_COUNT:
		push_warning("ItemsSlotsHUD: Expected 4 slots.")

	for index in range(slots.size()):
		slots[index].set_slot_number(
			FIRST_KEY + index
		)

		slots[index].clear_item(true)


# ==================================================
# INVENTORY
# ==================================================

func connect_inventory() -> void:
	if not is_instance_valid(inventory):
		push_warning("ItemsSlotsHUD: Inventory missing.")
		return

	inventory.slot_changed.connect(on_slot_changed)
	
	if is_instance_valid(weapon_holder):
		weapon_holder.item_equipped.connect(
			on_item_equipped
		)

		on_item_equipped(
			weapon_holder.equipped_item_slot
		)

	refresh_inventory()


func refresh_inventory() -> void:
	for index in range(slots.size()):

		var item := inventory.get_item(index)

		if item == null:
			clear_slot(index, true)
			continue

		set_item(
			index,
			item.data.icon,
			true
		)

func on_item_equipped(index: int) -> void:
	if index == -1:
		deselect_all()
		return

	set_active_slot(index)

func on_slot_changed(
	index: int,
	item: ItemInstance
) -> void:

	if item == null:
		clear_slot(index)
		return

	set_item(index, item.data.icon)

# ==================================================
# ITEMS
# ==================================================

func set_item(
	index: int,
	texture: Texture2D,
	instant: bool = false
) -> void:

	if not is_valid_slot(index):
		return

	if texture == null:
		clear_slot(index, instant)
		return

	slots[index].set_item_icon(
		texture,
		instant
	)


func clear_slot(
	index: int,
	instant: bool = false
) -> void:

	if not is_valid_slot(index):
		return

	if active_slot == index:
		deselect_all(instant)

	slots[index].clear_item(instant)


func clear_all(instant: bool = false) -> void:
	deselect_all(instant)

	for slot in slots:
		slot.clear_item(instant)


# ==================================================
# SELECTION
# ==================================================

func set_active_slot(
	index: int,
	instant: bool = false
) -> void:

	if not is_valid_slot(index):
		return

	if not slots[index].has_item():
		return

	if active_slot == index:
		return

	active_slot = index

	for i in range(slots.size()):
		slots[i].set_active(
			i == active_slot,
			instant
		)


func deselect_all(instant: bool = false) -> void:
	active_slot = -1

	for slot in slots:
		slot.set_active(false, instant)


# ==================================================
# VALIDATION
# ==================================================

func is_valid_slot(index: int) -> bool:
	return index >= 0 and index < slots.size()
