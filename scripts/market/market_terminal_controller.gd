class_name MarketTerminalController
extends Interactable

@export_category("References")
@export var market: MarketController
@export var menu: MarketMenu
@export var screen: MeshInstance3D
@export var status_led: MeshInstance3D

@export_category("Visual")
@export var color_source: GamePalette.Source = GamePalette.Source.PRIMARY
@export var terminal_color: Color = Color("#32e36a")
@export_range(0.0, 8.0, 0.1) var emission_energy: float = 1.5

var _opening: bool = false


func _ready() -> void:
	_set_indicator(screen, "TerminalScreen")
	_set_indicator(status_led, "TerminalStatusLED")


func can_interact(interactor: Node3D) -> bool:
	var player := interactor as Player
	return (
		super.can_interact(interactor)
		and not _opening
		and is_instance_valid(market)
		and is_instance_valid(menu)
		and is_instance_valid(market.get_wallet(player))
		and menu.can_open()
	)


func get_interaction_text() -> String:
	return "ABRIR MERCADO"


func interact(interactor: Node3D) -> void:
	if not can_interact(interactor):
		return
	# Same public signal as the base, guarded across the modal open.
	_opening = true
	if menu.open_market(market, interactor as Player):
		interacted.emit(interactor)
	_opening = false


func _set_indicator(mesh: MeshInstance3D, fallback_name: String) -> void:
	if not is_instance_valid(mesh):
		mesh = find_child(fallback_name, true, false) as MeshInstance3D
	if not is_instance_valid(mesh) or mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return
	var original := mesh.get_active_material(0) as BaseMaterial3D
	var material: BaseMaterial3D
	if original != null:
		material = original.duplicate() as BaseMaterial3D
	else:
		material = StandardMaterial3D.new()
	var resolved_color := GamePalette.resolve(color_source, terminal_color)
	material.albedo_color = resolved_color
	material.emission_enabled = true
	material.emission = resolved_color
	material.emission_energy_multiplier = emission_energy
	mesh.material_override = material
