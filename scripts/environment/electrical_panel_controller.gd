class_name ElectricalPanelController
extends Node3D


# ==================================================
# SIGNALS
# ==================================================

signal power_activated


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var power_switch: PowerSwitchController
@export var status_light: MeshInstance3D


# ==================================================
# STATUS LIGHT
# ==================================================

@export_category("Status Light")

@export var off_color: Color = Color("#e24b45")
@export var on_color: Color = Color("#35e878")

@export_range(0.0, 8.0, 0.1)
var emission_energy: float = 1.5


# ==================================================
# INTERNAL STATE
# ==================================================

var _powered: bool = false
var _status_material: BaseMaterial3D


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not is_instance_valid(power_switch):
		power_switch = get_node_or_null("SwitchLever") as PowerSwitchController

	if not is_instance_valid(status_light):
		status_light = get_node_or_null("StatusLight") as MeshInstance3D

	_initialize_status_light()

	if not is_instance_valid(power_switch):
		push_error("ElectricalPanelController: Power switch missing.")
		return

	_powered = power_switch.is_activated()

	power_switch.activated.connect(_on_switch_activated)

	_update_status_light()


func _initialize_status_light() -> void:
	if not is_instance_valid(status_light) or status_light.mesh == null:
		push_warning("ElectricalPanelController: Status light missing.")
		return

	if status_light.mesh.get_surface_count() == 0:
		return

	# Each panel gets its own material, so activating one does not affect others.
	var original := status_light.get_active_material(0) as BaseMaterial3D

	if original != null:
		_status_material = original.duplicate() as BaseMaterial3D
	else:
		_status_material = StandardMaterial3D.new()

	status_light.material_override = _status_material
	_status_material.emission_enabled = true

	_update_status_light()


# ==================================================
# POWER
# ==================================================

func _on_switch_activated() -> void:
	if _powered:
		return

	_powered = true
	_update_status_light()

	power_activated.emit()


func _update_status_light() -> void:
	if _status_material == null:
		return

	var color := on_color if _powered else off_color
	_status_material.albedo_color = color
	_status_material.emission = color
	_status_material.emission_energy_multiplier = emission_energy


# ==================================================
# PUBLIC API
# ==================================================

func is_powered() -> bool:
	return _powered
