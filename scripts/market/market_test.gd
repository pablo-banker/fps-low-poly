extends Node3D

# Standalone test only. This script never goes on the production Market scene.
@export var test_credits: int = 250
@export var start_unarmed: bool = false

@onready var player: Player = $Player


func _ready() -> void:
	if start_unarmed:
		player.inventory.remove_weapon(InventoryComponent.Slot.PRIMARY)
		player.inventory.remove_weapon(InventoryComponent.Slot.SECONDARY)
	var wallet := player.get_node_or_null("Components/CreditComponent") as CreditComponent
	if is_instance_valid(wallet) and test_credits > 0:
		wallet.add_credits(test_credits)
