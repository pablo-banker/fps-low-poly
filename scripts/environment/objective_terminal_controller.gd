class_name ObjectiveTerminalController
extends Interactable


# ==================================================
# SIGNALS
# ==================================================

signal objective_completed
signal power_required


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var screen: MeshInstance3D
@export var status_led: MeshInstance3D


# ==================================================
# SETTINGS
# ==================================================

@export_category("Terminal")

# Enable only for testing or objectives that do not require a power panel.
@export var starts_powered: bool = false

@export_category("Prompts")
@export var offline_text: String = "SEM ENERGIA"
@export var ready_text: String = "ATIVAR TERMINAL"


# ==================================================
# VISUALS
# ==================================================

@export_category("Visuals")

@export var offline_led_color: Color = Color("#e24b45")
@export var ready_led_color: Color = Color("#efba40")
@export var completed_led_color: Color = Color("#35e878")

@export var offline_screen_color: Color = Color("#15222a")
@export var ready_screen_color: Color = Color("#358ec4")
@export var completed_screen_color: Color = Color("#35e878")

@export_range(0.0, 8.0, 0.1)
var emission_energy: float = 1.5


# ==================================================
# STATE
# ==================================================

var _powered: bool = false
var _completed: bool = false

var _screen_material: BaseMaterial3D
var _led_material: BaseMaterial3D


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not is_instance_valid(screen):
		screen = find_child("TerminalScreen", true, false) as MeshInstance3D

	if not is_instance_valid(status_led):
		status_led = find_child("TerminalStatusLED", true, false) as MeshInstance3D

	_screen_material = create_local_material(screen)
	_led_material = create_local_material(status_led)

	_powered = starts_powered

	update_visuals()


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:
	# Offline prompts remain visible, but cannot complete the objective.
	return super.can_interact(interactor) and not _completed


func get_interaction_text() -> String:
	if _completed:
		return ""

	return ready_text if _powered else offline_text


func interact(interactor: Node3D) -> void:
	if not can_interact(interactor):
		return

	if not _powered:
		power_required.emit()
		return

	super.interact(interactor)

	if _completed or not _powered:
		return

	_completed = true
	update_visuals()

	objective_completed.emit()


# ==================================================
# POWER API
# ==================================================

func set_powered(value: bool) -> void:
	_powered = value
	update_visuals()


func is_powered() -> bool:
	return _powered


func is_completed() -> bool:
	return _completed


# ==================================================
# MATERIALS
# ==================================================

func create_local_material(mesh: MeshInstance3D) -> BaseMaterial3D:
	if not is_instance_valid(mesh) or mesh.mesh == null:
		return null

	if mesh.mesh.get_surface_count() == 0:
		return null

	var original := mesh.get_active_material(0) as BaseMaterial3D
	var material: BaseMaterial3D

	if original != null:
		material = original.duplicate() as BaseMaterial3D
	else:
		material = StandardMaterial3D.new()

	# No shared-material state between terminals.
	mesh.material_override = material
	return material


func update_visuals() -> void:
	if _completed:
		set_indicator(_screen_material, completed_screen_color, true)
		set_indicator(_led_material, completed_led_color, true)
	elif _powered:
		set_indicator(_screen_material, ready_screen_color, true)
		set_indicator(_led_material, ready_led_color, true)
	else:
		set_indicator(_screen_material, offline_screen_color, false)
		set_indicator(_led_material, offline_led_color, true)


func set_indicator(material: BaseMaterial3D, color: Color,
		emissive: bool) -> void:
	if material == null:
		return

	material.albedo_color = color
	material.emission_enabled = emissive
	material.emission = color
	material.emission_energy_multiplier = emission_energy
