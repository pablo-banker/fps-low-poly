class_name ValuableCaseController
extends Interactable


# ==================================================
# SIGNALS
# ==================================================

signal captured(interactor: Node3D)
signal delivered(interactor: Node3D)
signal returned_to_spawn


# ==================================================
# STATE
# ==================================================

enum CaseState {
	AVAILABLE,
	CARRIED,
	DELIVERED
}

@export_category("Prompts")
@export var capture_text: String = "RECOLHER MALETA"

var _state: CaseState = CaseState.AVAILABLE
var _carrier: Player
var _collecting: bool = false

@onready var collision: CollisionShape3D = $CollisionShape3D


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:
	var player := interactor as Player
	return (
		super.can_interact(interactor)
		and _state == CaseState.AVAILABLE
		and is_instance_valid(player)
		and not player.is_dead
		and player.gameplay_enabled
	)


func get_interaction_text() -> String:
	return capture_text if _state == CaseState.AVAILABLE else ""


func interact(interactor: Node3D) -> void:
	if _collecting or not can_interact(interactor):
		return

	_collecting = true
	# Keep compatibility with the existing Interactable signal.
	super.interact(interactor)

	_carrier = interactor as Player
	_state = CaseState.CARRIED

	_carrier.tree_exiting.connect(_on_carrier_lost)
	if is_instance_valid(_carrier.health):
		_carrier.health.died.connect(_on_carrier_lost)

	set_world_available(false)
	_collecting = false

	print("[ValuableCase] Maleta recolhida. Entrega pendente.")
	captured.emit(interactor)


# ==================================================
# DELIVERY API
# ==================================================

func can_deliver(interactor: Node3D) -> bool:
	return (
		_state == CaseState.CARRIED
		and is_instance_valid(_carrier)
		and interactor == _carrier
		and not _carrier.is_dead
		and _carrier.gameplay_enabled
	)


# Call from the future elevator delivery interaction, not from pickup.
func deliver(interactor: Node3D) -> bool:
	if not can_deliver(interactor):
		return false

	_state = CaseState.DELIVERED
	_disconnect_carrier()
	set_world_available(false)

	print("[ValuableCase] Maleta entregue.")
	delivered.emit(interactor)
	return true


func return_to_spawn() -> void:
	if _state != CaseState.CARRIED:
		return

	_state = CaseState.AVAILABLE
	_disconnect_carrier()
	set_world_available(true)
	returned_to_spawn.emit()


func _on_carrier_lost() -> void:
	return_to_spawn()


func _disconnect_carrier() -> void:
	if is_instance_valid(_carrier):
		if _carrier.tree_exiting.is_connected(_on_carrier_lost):
			_carrier.tree_exiting.disconnect(_on_carrier_lost)

		if is_instance_valid(_carrier.health):
			if _carrier.health.died.is_connected(_on_carrier_lost):
				_carrier.health.died.disconnect(_on_carrier_lost)

	_carrier = null


# ==================================================
# WORLD VISIBILITY
# ==================================================

func set_world_available(value: bool) -> void:
	visible = value
	set_interaction_enabled(value)
	if is_instance_valid(collision):
		collision.set_deferred("disabled", not value)


# ==================================================
# QUERIES
# ==================================================

func get_case_state() -> CaseState:
	return _state


func is_captured() -> bool:
	return _state != CaseState.AVAILABLE


func is_delivered() -> bool:
	return _state == CaseState.DELIVERED


func get_carrier() -> Player:
	return _carrier
