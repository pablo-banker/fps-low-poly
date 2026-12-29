class_name LevelObjectiveController
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal power_progress_changed(powered_panels: int, required_panels: int)
signal mission_completed
signal objectives_changed


# ==================================================
# MISSION
# ==================================================

enum MissionType {
	POWER_AND_TERMINAL,
	VALUABLE_CASES,
	COMBINED
}

@export_category("Mission")
@export var mission_type: MissionType = MissionType.POWER_AND_TERMINAL

@export_category("References")
@export var power_panels: Array[ElectricalPanelController] = []
@export var terminal: ObjectiveTerminalController
@export var elevator: ElevatorController
@export var valuable_cases: Array[ValuableCaseController] = []


# ==================================================
# INTERNAL STATE
# ==================================================

var _initialized: bool = false
var _completed: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_initialize.call_deferred()


func _initialize() -> void:
	if _initialized:
		return

	# Block travel, not the call button or arrival sequence.
	if is_instance_valid(elevator):
		elevator.set_travel_unlocked(false)

	if is_instance_valid(terminal):
		terminal.set_powered(false)

	if not _validate_references():
		return

	_initialized = true

	if _uses_power():
		for panel in power_panels:
			panel.power_activated.connect(_update_power_progress)
		terminal.objective_completed.connect(_on_terminal_completed)

	if _uses_cases():
		for valuable_case in valuable_cases:
			valuable_case.captured.connect(_on_case_progress_changed)
			valuable_case.delivered.connect(_on_case_progress_changed)
			valuable_case.returned_to_spawn.connect(_refresh_mission)

	if _uses_power():
		_update_power_progress()
	else:
		_refresh_mission()


func _uses_power() -> bool:
	return mission_type == MissionType.POWER_AND_TERMINAL or mission_type == MissionType.COMBINED


func _uses_cases() -> bool:
	return mission_type == MissionType.VALUABLE_CASES or mission_type == MissionType.COMBINED


func _validate_references() -> bool:
	if not is_instance_valid(elevator):
		push_error("LevelObjectiveController: Elevator missing.")
		return false

	if _uses_power():
		if not is_instance_valid(terminal):
			push_error("LevelObjectiveController: Terminal missing.")
			return false

		if power_panels.is_empty():
			push_error("LevelObjectiveController: No power panels assigned.")
			return false

		var registered_panels: Array[ElectricalPanelController] = []
		for panel in power_panels:
			if not is_instance_valid(panel) or registered_panels.has(panel):
				push_error("LevelObjectiveController: Invalid or duplicate power panel.")
				return false
			registered_panels.append(panel)

	if _uses_cases():
		if valuable_cases.is_empty():
			push_error("LevelObjectiveController: No valuable cases assigned.")
			return false

		var registered_cases: Array[ValuableCaseController] = []
		for valuable_case in valuable_cases:
			if not is_instance_valid(valuable_case) or registered_cases.has(valuable_case):
				push_error("LevelObjectiveController: Invalid or duplicate valuable case.")
				return false
			registered_cases.append(valuable_case)

	return true


# ==================================================
# POWER PROGRESS
# ==================================================

func _update_power_progress() -> void:
	if not _initialized or _completed or not _uses_power():
		return

	var powered := get_powered_panel_count()
	var required := get_required_panel_count()
	var all_powered := required > 0 and powered == required

	terminal.set_powered(all_powered)
	power_progress_changed.emit(powered, required)
	print("[LevelObjective] Power: %d/%d" % [powered, required])

	_refresh_mission()


func _on_terminal_completed() -> void:
	_refresh_mission()


func _power_requirements_met() -> bool:
	if not _uses_power():
		return true

	return (
		get_required_panel_count() > 0
		and get_powered_panel_count() == get_required_panel_count()
		and is_instance_valid(terminal)
		and terminal.is_completed()
	)


# ==================================================
# VALUABLE CASE PROGRESS
# ==================================================

func _on_case_progress_changed(_interactor: Node3D) -> void:
	_refresh_mission()


# Only the elevator delivery zone should call this when a player enters.
func deliver_cases_from(interactor: Node3D) -> int:
	if not _initialized or _completed or not _uses_cases():
		return 0

	var delivered_count := 0
	for valuable_case in valuable_cases:
		if is_instance_valid(valuable_case) and valuable_case.deliver(interactor):
			delivered_count += 1

	return delivered_count


func _case_requirements_met() -> bool:
	if not _uses_cases():
		return true

	return get_required_case_count() > 0 and get_delivered_case_count() == get_required_case_count()


# ==================================================
# MISSION COMPLETION
# ==================================================

func _refresh_mission() -> void:
	if not _initialized:
		return

	if (
		not _completed
		and is_instance_valid(elevator)
		and _power_requirements_met()
		and _case_requirements_met()
	):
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


func get_captured_case_count() -> int:
	var count: int = 0
	for valuable_case in valuable_cases:
		if is_instance_valid(valuable_case) and valuable_case.is_captured():
			count += 1
	return count


func get_delivered_case_count() -> int:
	var count: int = 0
	for valuable_case in valuable_cases:
		if is_instance_valid(valuable_case) and valuable_case.is_delivered():
			count += 1
	return count


func get_required_case_count() -> int:
	return valuable_cases.size()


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
	var entries: Array[Dictionary] = []

	if _uses_power():
		var powered := get_powered_panel_count()
		var required := get_required_panel_count()
		var power_complete := required > 0 and powered >= required
		var terminal_state := "pending"

		if _power_requirements_met():
			terminal_state = "completed"
		elif power_complete:
			terminal_state = "active"

		entries.append({
			"id": &"restore_power",
			"title": "Restaurar energia",
			"state": "completed" if power_complete else "active",
			"current": powered,
			"total": required
		})
		entries.append({
			"id": &"activate_terminal",
			"title": "Ativar terminal",
			"state": terminal_state
		})

	if _uses_cases():
		var captured := get_captured_case_count()
		var delivered := get_delivered_case_count()
		var required := get_required_case_count()
		var capture_complete := required > 0 and captured >= required
		var delivery_complete := required > 0 and delivered >= required
		var delivery_state := "pending"

		if delivery_complete:
			delivery_state = "completed"
		elif captured > delivered:
			delivery_state = "active"

		entries.append({
			"id": &"capture_cases",
			"title": "Recolher maletas" if required != 1 else "Recolher maleta",
			"state": "completed" if capture_complete else "active",
			"current": captured,
			"total": required
		})
		entries.append({
			"id": &"deliver_cases",
			"title": "Entregar no elevador",
			"state": delivery_state,
			"current": delivered,
			"total": required
		})

	# In all modes, the exit prompt is not counted as a mission requirement.
	entries.append({
		"id": &"return_to_elevator",
		"title": "Retornar ao elevador",
		"state": "active" if _completed else "pending",
		"counts_toward_total": false
	})

	return entries
