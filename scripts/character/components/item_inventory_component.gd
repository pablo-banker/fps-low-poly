class_name ItemInventoryComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal slot_changed(index: int, item: ItemInstance)
signal item_added(index: int, item: ItemInstance)
signal item_removed(index: int, item: ItemInstance)


# ==================================================
# CONSTANTS
# ==================================================

const SLOT_COUNT: int = 4


# ==================================================
# SETTINGS
# ==================================================

@export_category("Inventory")

@export var starting_items: Array[ItemData] = []


# ==================================================
# INTERNAL STATE
# ==================================================

var slots: Array[ItemInstance] = []


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	slots.resize(SLOT_COUNT)

	for data in starting_items:
		if data != null:
			add_item(data)


# ==================================================
# ADD ITEM
# ==================================================

func add_item(data: ItemData) -> int:
	if data == null:
		return -1

	return add_instance(ItemInstance.new(data))


func add_instance(item: ItemInstance) -> int:
	if item == null or item.data == null:
		return -1

	if slots.has(item):
		return -1

	var index := get_first_empty_slot()

	if index == -1:
		return -1

	slots[index] = item

	slot_changed.emit(index, item)
	item_added.emit(index, item)

	return index


# ==================================================
# REMOVE ITEM
# ==================================================

func remove_item(index: int) -> ItemInstance:
	if not is_valid_slot(index):
		return null

	var item := slots[index]

	if item == null:
		return null

	slots[index] = null

	slot_changed.emit(index, null)
	item_removed.emit(index, item)

	return item


# ==================================================
# GETTERS
# ==================================================

func get_item(index: int) -> ItemInstance:
	if not is_valid_slot(index):
		return null

	return slots[index]


func get_first_empty_slot() -> int:
	for index in range(slots.size()):
		if slots[index] == null:
			return index

	return -1


func get_item_count() -> int:
	var count: int = 0

	for item in slots:
		if item != null:
			count += 1

	return count


func has_item(index: int) -> bool:
	return get_item(index) != null


func is_full() -> bool:
	return get_first_empty_slot() == -1


func is_valid_slot(index: int) -> bool:
	return index >= 0 and index < slots.size()
