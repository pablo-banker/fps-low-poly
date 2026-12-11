class_name ItemPickup
extends Interactable


# ==================================================
# SETTINGS
# ==================================================

@export_category("Item")

@export var item_data: ItemData


# ==================================================
# INTERNAL STATE
# ==================================================

var collected: bool = false


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:
	if not super.can_interact(interactor):
		return false

	if collected or item_data == null:
		return false

	if not interactor is Player:
		return false

	var player := interactor as Player

	if player.is_dead:
		return false

	if not is_instance_valid(player.item_inventory):
		return false

	return not player.item_inventory.is_full()


func interact(interactor: Node3D) -> void:
	if not can_interact(interactor):
		return

	var player := interactor as Player

	var index := player.item_inventory.add_item(
		item_data
	)

	if index == -1:
		return

	collected = true
	interaction_enabled = false

	interacted.emit(interactor)

	print(
		"Item collected: ",
		item_data.display_name,
		" | Slot: ",
		index + 4
	)
	
	ItemAudio.play_local(
		player,
		item_data.pickup_sound
	)

	queue_free()


# ==================================================
# INTERACTION TEXT
# ==================================================

func get_interaction_text() -> String:
	if item_data == null:
		return "PICK UP ITEM"

	return "PICK UP " + item_data.display_name.to_upper()
