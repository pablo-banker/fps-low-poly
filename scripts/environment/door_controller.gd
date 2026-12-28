class_name DoorController
extends Interactable


# ==================================================
# SIGNALS
# ==================================================

signal opened
signal closed
signal locked_interaction


# ==================================================
# ENUMS
# ==================================================

enum DoorState {
	CLOSED,
	OPENING,
	OPEN,
	CLOSING
}


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var hinge: AnimatableBody3D
@export var handle: Node3D


# ==================================================
# SETTINGS
# ==================================================

@export_category("Door")

@export var locked: bool = false
@export var bidirectional: bool = true
@export var fixed_open_direction: float = -1.0


# ==================================================
# DOOR ANIMATION
# ==================================================

@export_category("Door Animation")

@export_range(10.0, 180.0, 1.0)
var open_angle: float = 90.0

@export_range(0.1, 3.0, 0.05)
var open_duration: float = 0.65

@export_range(0.1, 3.0, 0.05)
var close_duration: float = 0.65


# ==================================================
# HANDLE ANIMATION
# ==================================================

@export_category("Handle Animation")

@export var handle_rotation_offset := Vector3(
	0.0,
	0.0,
	45.0
)

@export_range(0.01, 1.0, 0.01)
var handle_duration: float = 0.15


# ==================================================
# PROMPTS
# ==================================================

@export_category("Prompts")

@export var open_text: String = "ABRIR PORTA"
@export var close_text: String = "FECHAR PORTA"
@export var locked_text: String = "PORTA TRANCADA"


# ==================================================
# INTERNAL STATE
# ==================================================

var state: DoorState = DoorState.CLOSED

var closed_rotation: float = 0.0

var handle_rest_rotation: Vector3

var door_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	if not is_instance_valid(hinge):
		hinge = get_node_or_null(".") as AnimatableBody3D

	if not is_instance_valid(hinge):
		push_error("DoorController: Hinge missing.")
		return

	closed_rotation = hinge.rotation.y

	if is_instance_valid(handle):
		handle_rest_rotation = handle.rotation_degrees


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:

	return (
		is_instance_valid(hinge)
		and super.can_interact(interactor)
		and not is_busy()
	)


func get_interaction_text() -> String:

	if locked:
		return locked_text

	match state:

		DoorState.CLOSED:
			return open_text

		DoorState.OPEN:
			return close_text

	return ""


func interact(interactor: Node3D) -> void:

	if not can_interact(interactor):
		return

	if locked:
		locked_interaction.emit()
		return

	super.interact(interactor)

	match state:

		DoorState.CLOSED:
			open_door(interactor)

		DoorState.OPEN:
			close_door()


# ==================================================
# OPENING DIRECTION
# ==================================================

func resolve_opening_direction(
	interactor: Node3D
) -> float:

	if not bidirectional:
		return 1.0 if fixed_open_direction > 0.0 else -1.0

	if not is_instance_valid(interactor):
		return -1.0

	var local_position := to_local(
		interactor.global_position
	)

	return 1.0 if local_position.z > 0.0 else -1.0


# ==================================================
# OPEN
# ==================================================

func open_door(interactor: Node3D = null) -> void:

	if not is_instance_valid(hinge):
		return

	if locked or state != DoorState.CLOSED:
		return

	state = DoorState.OPENING

	var direction := resolve_opening_direction(
		interactor
	)

	var target_rotation := (
		closed_rotation
		+ deg_to_rad(open_angle * direction)
	)

	animate_door(
		target_rotation,
		open_duration,
		finish_open
	)


func finish_open() -> void:

	state = DoorState.OPEN

	opened.emit()


# ==================================================
# CLOSE
# ==================================================

func close_door() -> void:

	if not is_instance_valid(hinge):
		return

	if state != DoorState.OPEN:
		return

	state = DoorState.CLOSING

	animate_door(
		closed_rotation,
		close_duration,
		finish_close
	)


func finish_close() -> void:

	state = DoorState.CLOSED

	closed.emit()


# ==================================================
# ANIMATION
# ==================================================

func animate_door(
	target_rotation: float,
	duration: float,
	callback: Callable
) -> void:

	stop_door_tween()

	door_tween = create_tween()

	door_tween.set_process_mode(
		Tween.TWEEN_PROCESS_PHYSICS
	)

	door_tween.set_trans(Tween.TRANS_SINE)
	door_tween.set_ease(Tween.EASE_IN_OUT)

	# Press handle
	if is_instance_valid(handle):

		var pressed_rotation := (
			handle_rest_rotation
			+ handle_rotation_offset
		)

		door_tween.tween_property(
			handle,
			"rotation_degrees",
			pressed_rotation,
			handle_duration
		)

	# Rotate door
	door_tween.tween_property(
		hinge,
		"rotation:y",
		target_rotation,
		duration
	)

	# Release handle during door movement
	if is_instance_valid(handle):

		door_tween.parallel().tween_property(
			handle,
			"rotation_degrees",
			handle_rest_rotation,
			minf(handle_duration, duration)
		)

	door_tween.tween_callback(callback)


func stop_door_tween() -> void:

	if door_tween != null and door_tween.is_valid():
		door_tween.kill()


# ==================================================
# LOCK
# ==================================================

func set_locked(value: bool) -> void:

	locked = value


# ==================================================
# STATE QUERIES
# ==================================================

func is_open() -> bool:

	return state == DoorState.OPEN


func is_busy() -> bool:

	return (
		state == DoorState.OPENING
		or state == DoorState.CLOSING
	)
