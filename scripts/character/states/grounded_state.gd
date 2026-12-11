extends PlayerState
class_name GroundedState


func physics_update(delta: float) -> void:
	var target_state = get_grounded_state()

	if target_state != name:
		transition_to(target_state)

		# Executa o novo estado no mesmo frame.
		var machine := get_parent() as StateMachine
		machine.physics_update(delta)
		return

	movement.handle_movement(
		delta,
		get_movement_speed()
	)

	movement.handle_jump()


func post_physics_update(_delta: float) -> void:
	if not player.is_on_floor():
		if player.velocity.y > 0.0:
			transition_to(&"Jump")
		else:
			transition_to(&"Fall")


func get_movement_speed() -> float:
	return 0.0
