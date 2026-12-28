class_name LevelObjectiveController
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal power_progress_changed(powered_panels: int, required_panels: int)
signal mission_completed
signal objectives_changed


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var power_panels: Array[ElectricalPanelController] = []
@export var terminal: ObjectiveTerminalController
@export var elevator: ElevatorController


# ==================================================
# INTERNAL STATE
# ==================================================

var _initialized: bool = false
var _completed: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	# Ensure the devices and the elevator have finished their _ready().
	_initialize.call_deferred()


func _initialize() -> void:
	if _initialized:
		return

	# Block travel, not the arrival sequence or the call button.
	if is_instance_valid(elevator):
		elevator.set_travel_unlocked(false)

	if is_instance_valid(terminal):
		terminal.set_powered(false)

	if not _validate_references():
		return

	_initialized = true

	for panel in power_panels:
		panel.power_activated.connect(_update_power_progress)

	terminal.objective_completed.connect(_on_terminal_completed)

	_update_power_progress()


func _validate_references() -> bool:
	if not is_instance_valid(elevator):
		push_error("LevelObjectiveController: Elevator missing.")
		return false

	if not is_instance_valid(terminal):
		push_error("LevelObjectiveController: Terminal missing.")
		return false

	if power_panels.is_empty():
		push_error("LevelObjectiveController: No power panels assigned.")
		return false

	var registered: Array[ElectricalPanelController] = []

	for panel in power_panels:
		if not is_instance_valid(panel):
			push_error("LevelObjectiveController: Invalid power panel.")
			return false

		if registered.has(panel):
			push_error("LevelObjectiveController: Duplicate power panel.")
			return false

		registered.append(panel)

	return true


# ==================================================
# POWER PROGRESS
# ==================================================

func _update_power_progress() -> void:
	if not _initialized or _completed:
		return

	var powered := get_powered_panel_count()
	var required := get_required_panel_count()

	var all_powered := powered == required

	terminal.set_powered(all_powered)

	power_progress_changed.emit(powered, required)
	objectives_changed.emit()

	print("[LevelObjective] Power: %d/%d" % [powered, required])

	# Also handle a terminal that was already completed at initialization.
	if all_powered and terminal.is_completed():
		_on_terminal_completed()


# ==================================================
# MISSION COMPLETION
# ==================================================

func _on_terminal_completed() -> void:
	if not _initialized or _completed:
		return

	if get_powered_panel_count() != get_required_panel_count():
		return

	if not is_instance_valid(terminal) or not terminal.is_completed():
		return

	if not is_instance_valid(elevator):
		return

	_completed = true

	elevator.set_travel_unlocked(true)

	print("[LevelObjective] Mission completed. Elevator unlocked.")

	mission_completed.emit()
	objectives_changed.emit()


# ==================================================
# STATE QUERIES
# ==================================================

func get_powered_panel_count() -> int:
	var count: int = 0

	for panel in power_panels:
		if is_instance_valid(panel) and panel.is_powered():
			count += 1

	return count


func get_required_panel_count() -> int:
	return power_panels.size()


func is_completed() -> bool:
	return _completed


# ==================================================
# OBJECTIVE PRESENTATION API
# ==================================================

func get_floor_number() -> int:
	if is_instance_valid(elevator):
		return elevator.floor_number

	return 1


func get_objective_entries() -> Array[Dictionary]:
	var powered := get_powered_panel_count()
	var required := get_required_panel_count()
	var power_complete := required > 0 and powered >= required

	var power_state := "completed" if power_complete else "active"
	var terminal_state := "pending"

	if _completed:
		terminal_state = "completed"
	elif power_complete:
		terminal_state = "active"

	# Returning to the elevator is an exit instruction, not another
	# requirement for unlocking travel.
	return [
		{
			"id": &"restore_power",
			"title": "Restaurar energia",
			"state": power_state,
			"current": powered,
			"total": required
		},
		{
			"id": &"activate_terminal",
			"title": "Ativar terminal",
			"state": terminal_state
		},
		{
			"id": &"return_to_elevator",
			"title": "Retornar ao elevador",
			"state": "active" if _completed else "pending",
			"counts_toward_total": false
		}
	]
