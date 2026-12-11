class_name WeaponHolder
extends Node3D

signal weapon_changed(new_gun: Gun)
signal item_equipped(slot_index: int)

@export_category("References")
@export var camera: Camera3D
@export var player: Player

@onready var view_model: ViewModel = $ViewModel
@onready var equipment: WeaponEquipmentController = $EquipmentController
@onready var aim: WeaponAimController = $AimController
@onready var motion: WeaponMotionController = $MotionController


# ==================================================
# PUBLIC STATE
# ==================================================

var gun: Gun:
	get:
		return equipment.gun if is_instance_valid(equipment) else null

var equipped_weapon: WeaponInstance:
	get:
		return equipment.equipped_weapon if is_instance_valid(equipment) else null

var equipped_item_slot: int:
	get:
		return equipment.equipped_item_slot if is_instance_valid(equipment) else -1

var is_item_throwing: bool:
	get:
		return equipment.is_item_throwing if is_instance_valid(equipment) else false
	set(value):
		equipment.is_item_throwing = value

var is_item_aiming: bool:
	get:
		return aim.is_item_aiming if is_instance_valid(aim) else false
	set(value):
		aim.is_item_aiming = value

var is_aiming: bool:
	get:
		return aim.is_aiming if is_instance_valid(aim) else false
	set(value):
		aim.is_aiming = value

var aim_weight: float:
	get:
		return aim.aim_weight if is_instance_valid(aim) else 0.0
	set(value):
		aim.aim_weight = value

var item_aim_weight: float:
	get:
		return aim.item_aim_weight if is_instance_valid(aim) else 0.0
	set(value):
		aim.item_aim_weight = value

var default_fov: float:
	get:
		return aim.default_fov if is_instance_valid(aim) else 75.0
	set(value):
		aim.default_fov = value



# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	aim.setup(camera, player, view_model)
	motion.setup(self, player, aim)
	equipment.setup(player, view_model, aim, motion)

	equipment.weapon_changed.connect(_on_weapon_changed)
	equipment.item_equipped.connect(_on_item_equipped)

	motion.connect_movement_signals.call_deferred()
	equipment.initialize_weapon.call_deferred()


func _on_weapon_changed(new_gun: Gun) -> void:
	weapon_changed.emit(new_gun)


func _on_item_equipped(slot_index: int) -> void:
	item_equipped.emit(slot_index)


# ==================================================
# INPUT
# ==================================================

func _input(event: InputEvent) -> void:
	motion.handle_input(event)


func _unhandled_input(event: InputEvent) -> void:
	if player.is_dead:
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event.is_echo():
		return

	if event.is_action_pressed(&"slot_1"):
		equip_slot(InventoryComponent.Slot.PRIMARY)

	elif event.is_action_pressed(&"slot_2"):
		equip_slot(InventoryComponent.Slot.SECONDARY)

	elif event.is_action_pressed(&"slot_3"):
		equip_weapon(null)

	elif event.is_action_pressed(&"slot_4"):
		equip_item_slot(0)

	elif event.is_action_pressed(&"slot_5"):
		equip_item_slot(1)

	elif event.is_action_pressed(&"slot_6"):
		equip_item_slot(2)

	elif event.is_action_pressed(&"slot_7"):
		equip_item_slot(3)


# ==================================================
# UPDATE
# ==================================================

func _process(delta: float) -> void:
	aim.update_aim(delta, gun)
	motion.update_motion(delta)


# ==================================================
# EQUIPMENT API
# ==================================================

func initialize_weapon() -> void:
	equipment.initialize_weapon()


func equip_slot(index: int, instant: bool = false) -> void:
	equipment.equip_slot(index, instant)


func equip_item_slot(index: int, instant: bool = false) -> void:
	equipment.equip_item_slot(index, instant)


func equip_weapon(weapon: WeaponInstance, instant: bool = false) -> void:
	equipment.equip_weapon(weapon, instant)


func request_equipment(
	weapon: WeaponInstance,
	item: ItemInstance,
	item_slot: int,
	instant: bool = false
) -> void:
	equipment.request_equipment(weapon, item, item_slot, instant)


func clear_current_weapon() -> void:
	equipment.clear_current_weapon()


func add_recoil() -> void:
	motion.add_recoil()
