class_name WeaponEquipmentController
extends Node

signal weapon_changed(new_gun: Gun)
signal item_equipped(slot_index: int)

var player: Player
var view_model: ViewModel
var _aim: WeaponAimController
var _motion: WeaponMotionController

var gun: Gun
var equipped_weapon: WeaponInstance
var is_item_throwing: bool = false

enum SwitchPhase {
	IDLE,
	UNEQUIPPING,
	EQUIPPING
}

var _switch_phase: SwitchPhase = SwitchPhase.IDLE
var _pending_weapon: WeaponInstance
var _expected_animation: StringName = &""
var _switch_revision: int = 0

# Item Slots
var equipped_item_slot: int = -1

var _pending_item: ItemInstance
var _pending_item_slot: int = -1


func setup(
	source_player: Player,
	source_view_model: ViewModel,
	aim: WeaponAimController,
	motion: WeaponMotionController
) -> void:
	player = source_player
	view_model = source_view_model
	_aim = aim
	_motion = motion
	view_model.animation_player.animation_finished.connect(
		_on_switch_animation_finished
	)


# ==================================================
# EQUIPMENT SELECTION
# ==================================================

func initialize_weapon() -> void:
	if player.inventory.get_primary() != null:
		equip_slot(InventoryComponent.Slot.PRIMARY, true)

	elif player.inventory.get_secondary() != null:
		equip_slot(InventoryComponent.Slot.SECONDARY, true)

	else:
		equip_weapon(null, true)

func equip_slot(
	index: int,
	instant: bool = false
) -> void:

	if not player.inventory.is_valid_slot(index):
		return

	var weapon = player.inventory.get_weapon(index)

	if weapon == null:
		return

	equip_weapon(weapon, instant)

func equip_item_slot(
	index: int,
	instant: bool = false
) -> void:

	var item := player.item_inventory.get_item(index)

	if item == null:
		return

	request_equipment(null, item, index, instant)


func equip_weapon(weapon: WeaponInstance, instant: bool = false) -> void:
	request_equipment(weapon, null, -1, instant)


func get_equip_animation() -> StringName:
	if is_instance_valid(gun):
		if gun.is_empty():
			if view_model.has_animation(&"equip_empty"):
				return &"equip_empty"

	return &"equip"


# ==================================================
# SWITCH STATE MACHINE
# ==================================================

func request_equipment(
	weapon: WeaponInstance,
	item: ItemInstance,
	item_slot: int,
	instant: bool = false
) -> void:

	if player.is_dead:
		return

	if _aim.is_aiming or _aim.aim_weight > 0.01:
		return

	if is_instance_valid(gun) and gun.is_reloading:
		return

	if weapon != null:
		if weapon.data == null:
			return

		if weapon.data.weapon_scene == null:
			return

	if item != null:
		if item.data == null:
			return

		if item.data.view_model_scene == null:
			return

	if not instant:
		if _switch_phase == SwitchPhase.UNEQUIPPING:

			if weapon == _pending_weapon \
			and item == _pending_item \
			and item_slot == _pending_item_slot:
				return

		else:
			if weapon == equipped_weapon \
			and item == view_model.equipped_item \
			and item_slot == equipped_item_slot:
				return

	var was_switching := view_model.is_switching

	var interrupting_throw: bool = (
		view_model.has_item()
		and (
			is_item_throwing
			or not view_model.item_pivot.visible
		)
	)

	_switch_revision += 1

	_expected_animation = &""

	_pending_weapon = weapon
	_pending_item = item
	_pending_item_slot = item_slot

	view_model.is_switching = true

	_aim.reset_weapon_aim()
	_motion.reset_recoil()

	view_model.animation_player.stop(true)

	if instant:
		_commit_weapon_switch(true)
		return

	if was_switching or interrupting_throw:
		_commit_weapon_switch()
		return

	_switch_phase = SwitchPhase.UNEQUIPPING

	_expected_animation = (
		view_model.get_animation_path(&"unequip")
	)

	if not view_model.start_transition(&"unequip"):
		_commit_weapon_switch()


func _commit_weapon_switch(
	instant: bool = false
) -> void:

	var weapon := _pending_weapon
	var item := _pending_item
	var item_slot := _pending_item_slot

	var revision := _switch_revision

	# Ensure the item is still in the inventory.

	if item != null:
		if player.item_inventory.get_item(item_slot) != item:
			item = null
			item_slot = -1

	var reuse_current: bool = (
		not instant
		and weapon == equipped_weapon
		and item == view_model.equipped_item
		and item_slot == equipped_item_slot
		and (
			weapon == null
			or is_instance_valid(gun)
		)
	)

	view_model.animation_player.stop(true)

	if not reuse_current:

		var next_gun: Gun

		# Prepare the next weapon.

		if weapon != null:

			var instance := (
				weapon.data.weapon_scene.instantiate()
			)

			next_gun = instance as Gun

			if next_gun == null:
				instance.free()
				weapon = null

			else:
				next_gun.weapon_instance = weapon
				next_gun.weapon_id = weapon.data.weapon_id
				next_gun.display_name = weapon.data.display_name

				next_gun.animation_library = (
					weapon.data.animation_library
				)

		# Clear the current equipment.

		view_model.clear_item()
		clear_current_weapon()

		equipped_weapon = null
		equipped_item_slot = -1

		gun = null

		# Equip weapon.

		if is_instance_valid(next_gun):

			equipped_weapon = weapon
			gun = next_gun

			view_model.weapon_pivot.add_child(gun)

			gun.apply_initial_transform()

			gun.view_model = view_model
			gun.process_mode = Node.PROCESS_MODE_INHERIT

			gun.show()

			gun.fired.connect(_motion.add_recoil)

			view_model.set_gun(gun)

		# Equip item.

		elif item != null:

			if view_model.set_item(item):
				equipped_item_slot = item_slot

			else:
				view_model.set_gun(null)

		# Equip fists.

		else:
			view_model.set_gun(null)

		view_model.animation_player.clear_caches()

	_switch_phase = SwitchPhase.EQUIPPING

	_expected_animation = &""

	if not reuse_current:

		weapon_changed.emit(gun)

		if revision != _switch_revision:
			return

		item_equipped.emit(equipped_item_slot)

	if revision != _switch_revision:
		return

	if instant:
		_finish_weapon_switch()
		return

	var equip_animation: StringName = get_equip_animation()

	_expected_animation = (
		view_model.get_animation_path(equip_animation)
	)

	if not view_model.start_transition(equip_animation):
		_finish_weapon_switch()

func _on_switch_animation_finished(
	animation_name: StringName
) -> void:

	if not view_model.is_switching:
		return

	if animation_name != _expected_animation:
		return

	_advance_weapon_switch.call_deferred(
		_switch_revision,
		animation_name
	)

func _advance_weapon_switch(
	revision: int,
	animation_name: StringName
) -> void:

	if revision != _switch_revision:
		return

	if animation_name != _expected_animation:
		return

	match _switch_phase:

		SwitchPhase.UNEQUIPPING:
			_commit_weapon_switch()

		SwitchPhase.EQUIPPING:
			_finish_weapon_switch()

func _finish_weapon_switch() -> void:
	_switch_phase = SwitchPhase.IDLE

	_expected_animation = &""

	_pending_weapon = null
	_pending_item = null
	_pending_item_slot = -1

	view_model.is_switching = false

	if view_model.current_library == &"unarmed":
		view_model.play_idle()
	else:
		view_model.apply_idle_pose()
		
	if is_instance_valid(gun):
		if is_instance_valid(gun.slide_mesh):
			print(
				"Slide position after idle: ",
				gun.slide_mesh.position
			)


# ==================================================
# WEAPON CLEANUP
# ==================================================

func clear_current_weapon() -> void:
	# Clear grip and mesh references before deleting.

	view_model.set_gun(null)

	if not is_instance_valid(gun):
		gun = null
		return

	if gun.fired.is_connected(_motion.add_recoil):
		gun.fired.disconnect(_motion.add_recoil)

	if is_instance_valid(gun.animation_player):
		gun.animation_player.stop()

	gun.view_model = null

	gun.hide()
	gun.process_mode = Node.PROCESS_MODE_DISABLED

	gun.queue_free()

	if gun.get_parent() != null:
		gun.get_parent().remove_child(gun)

	gun = null
