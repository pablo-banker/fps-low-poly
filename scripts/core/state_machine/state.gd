extends Node
class_name State

signal transition_requested(target_state: StringName)

var actor: Node


func initialize(new_actor: Node) -> void:
	actor = new_actor


func enter() -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func post_physics_update(_delta: float) -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func transition_to(target_state: StringName) -> void:
	transition_requested.emit(target_state)
