class_name PowerSwitchController
extends Interactable


# ==================================================
# SIGNALS
# ==================================================

signal activated


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")
@export var door: DoorController


# ==================================================
# SETTINGS
# ==================================================

@export_category("Switch")

@export_range(-180.0, 180.0, 1.0)
var activation_angle: float = -180.0

@export_range(0.05, 2.0, 0.05)
var activation_duration: float = 0.35

@export_category("Prompts")
@export var activate_text: String = "ATIVAR ENERGIA"


# ==================================================
# INTERNAL STATE
# ==================================================

var _activated: bool = false
var _activating: bool = false
var _rest_rotation: Quaternion


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_rest_rotation = quaternion

	if not is_instance_valid(door):
		door = get_node_or_null("../Door") as DoorController

	if not is_instance_valid(door):
		push_warning("PowerSwitchController: Door missing.")


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:
	return (
		super.can_interact(interactor)
		and is_instance_valid(door)
		and door.is_open()
		and not _activated
		and not _activating
	)


func get_interaction_text() -> String:
	return activate_text


func interact(interactor: Node3D) -> void:
	if not can_interact(interactor):
		return

	super.interact(interactor)

	activate()


# ==================================================
# ACTIVATION
# ==================================================

func activate() -> void:
	if _activated or _activating:
		return

	if not is_instance_valid(door) or not door.is_open():
		return

	_activating = true

	# Apply the offset on the local X axis of the original FBX pivot.
	var target_rotation := (
		_rest_rotation
		* Quaternion(Vector3.RIGHT, deg_to_rad(activation_angle))
	).normalized()

	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		self,
		"quaternion",
		target_rotation,
		activation_duration
	)

	tween.tween_callback(_finish_activation)


func _finish_activation() -> void:
	_activating = false
	_activated = true
	activated.emit()


# ==================================================
# PUBLIC API
# ==================================================

func is_activated() -> bool:
	return _activated


func is_busy() -> bool:
	return _activating
