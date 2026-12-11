extends PlayerState
class_name AirborneState


func physics_update(delta: float) -> void:
	var speed: float = movement.normal_speed

	if movement.is_crouching:
		speed = movement.crouch_speed

	elif movement.is_walking:
		speed = movement.walk_speed

	movement.handle_movement(delta, speed)


func post_physics_update(_delta: float) -> void:
	if player.is_on_floor():
		transition_to(get_grounded_state())
		return

	if player.velocity.y > 0.0:
		if name != &"Jump":
			transition_to(&"Jump")
	else:
		if name != &"Fall":
			transition_to(&"Fall")
