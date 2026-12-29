class_name ElevatorDeliveryZone
extends Area3D


@export_category("References")
@export var objective_controller: LevelObjectiveController


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_resolve_controller.call_deferred()


func _resolve_controller() -> void:
	if is_instance_valid(objective_controller):
		return

	# The zone can be nested inside the reusable elevator scene.
	var ancestor: Node = get_parent()
	while ancestor != null:
		var controller := ancestor.get_node_or_null(
			"LevelObjectiveController"
		) as LevelObjectiveController

		if is_instance_valid(controller):
			objective_controller = controller
			return
		ancestor = ancestor.get_parent()

	push_warning("ElevatorDeliveryZone: LevelObjectiveController missing.")


func _on_body_entered(body: Node3D) -> void:
	if not body is Player:
		return

	if not is_instance_valid(objective_controller):
		_resolve_controller()

	if not is_instance_valid(objective_controller):
		return

	# Collision mask accepts only the Player layer. The objective
	# controller verifies that this player actually carries each case.
	var delivered := objective_controller.deliver_cases_from(body)

	if delivered > 0:
		print("[ElevatorDeliveryZone] Maletas entregues: ", delivered)
