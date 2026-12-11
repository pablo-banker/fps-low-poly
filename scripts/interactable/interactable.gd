class_name Interactable
extends Node3D


# ==================================================
# SIGNALS
# ==================================================

signal interacted(interactor: Node3D)


# ==================================================
# SETTINGS
# ==================================================

@export_category("Interaction")

@export var interaction_text: String = "INTERACT"
@export var interaction_enabled: bool = true


# ==================================================
# INTERACTION
# ==================================================

func can_interact(_interactor: Node3D) -> bool:
	return interaction_enabled


func interact(interactor: Node3D) -> void:
	if not can_interact(interactor):
		return

	interacted.emit(interactor)


func get_interaction_text() -> String:
	return interaction_text


func set_interaction_enabled(enabled: bool) -> void:
	interaction_enabled = enabled
