extends State
class_name PlayerState

var player: Player
var movement: PlayerMovementComponent


func initialize(new_actor: Node) -> void:
	super.initialize(new_actor)

	player = new_actor as Player
	movement = player.movement


func get_grounded_state() -> StringName:
	if movement.is_crouching:
		return &"Crouch"

	if not movement.has_movement_input():
		return &"Idle"

	if movement.is_walking:
		return &"Walk"

	return &"Run"
