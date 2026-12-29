class_name ConsumableItemData
extends ItemData

# All consumables use the existing item slots and model pipeline.
@export_category("Consume")
@export_range(1.0, 1000.0, 1.0) var heal_amount: float = 40.0
@export var use_animation: StringName = &"use"
