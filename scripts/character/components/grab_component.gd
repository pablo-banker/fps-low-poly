class_name GrabComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var player: Player
@export var weapon_holder: WeaponHolder
@export var camera: Camera3D


# ==================================================
# SETTINGS
# ==================================================

@export_category("Throw")

@export var throw_action: StringName = &"shoot"

@export var auto_equip_next_item: bool = true

@export var pickup_cooldown: float = 0.5
@export var collision_immunity_duration: float = 1.0


@export_category("Drop")

@export var drop_action: StringName = &"drop"
@export var drop_speed: float = 1.5
@export var drop_upward_speed: float = 0.2
@export var drop_spin: float = 2.0

@export_category("Spawn Protection")

@export_flags_3d_physics var spawn_obstacle_mask: int = 1

# ==================================================
# INTERNAL STATE
# ==================================================

var view_model: ViewModel
var inventory: ItemInventoryComponent
var consumable_use: ConsumableUseController

var is_throwing: bool = false
var item_released: bool = false

var throwing_item: ItemInstance
var throwing_slot: int = -1

var throw_animation: StringName = &""
var cached_world_scene: PackedScene

var is_holding_throw: bool = false
var throw_aim_point_passed: bool = false

var _pending_release: bool = false
var _pending_release_transform: Transform3D
var _finish_after_release: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	set_physics_process(false)

	initialize.call_deferred()


func initialize() -> void:
	if not is_instance_valid(player):
		return

	if not is_instance_valid(weapon_holder):
		return

	if not is_instance_valid(camera):
		return

	view_model = weapon_holder.view_model
	inventory = player.item_inventory

	view_model.item_throw_requested.connect(
		on_item_throw_requested
	)

	view_model.animation_player.animation_finished.connect(
		on_animation_finished
	)
	
	view_model.item_throw_aim_requested.connect(
		on_item_throw_aim_requested
	)

	weapon_holder.weapon_changed.connect(
		on_equipment_changed
	)

	consumable_use = ConsumableUseController.new()
	consumable_use.name = "ConsumableUseController"
	add_child(consumable_use)
	consumable_use.setup(player, weapon_holder)

	set_physics_process(true)


# ==================================================
# INPUT
# ==================================================

func _physics_process(_delta: float) -> void:
	if is_instance_valid(consumable_use) and consumable_use.is_using():
		if player.is_dead or not player.gameplay_enabled or view_model.is_switching:
			consumable_use.cancel(false)
			cancel_throw()
			return
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			consumable_use.cancel(true)
			return
		if Input.is_action_just_pressed(drop_action):
			consumable_use.cancel(true)
			if can_drop():
				drop_item()
			return
		consumable_use.tick()
		return

	if view_model.is_switching:
		cancel_throw()
		return

	if player.is_dead:
		cancel_throw()
		return

	# Process the queued animation release.

	if _pending_release:

		var release_transform := (
			_pending_release_transform
		)

		var should_finish := _finish_after_release

		_pending_release = false
		_finish_after_release = false

		release_throw(release_transform)

		if should_finish and is_throwing:
			finish_throw.call_deferred(
				throw_animation
			)

		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Handle throw preparation.

	if is_throwing:

		if is_holding_throw:
			if not Input.is_action_pressed(
				throw_action
			):
				resume_throw()

		return

	# Drop item.

	if Input.is_action_just_pressed(drop_action):
		if can_drop():
			drop_item()
		return

	# Start throw.

	if Input.is_action_just_pressed(throw_action):
		if is_instance_valid(consumable_use) and consumable_use.try_start():
			return
		if can_throw():
			start_throw()
			
# ==================================================
# VALIDATION
# ==================================================

func can_throw() -> bool:
	if player.is_dead:
		return false

	if view_model.is_switching:
		return false

	if view_model.is_armed():
		return false

	if not view_model.has_item():
		return false

	if is_throwing:
		return false

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false

	var item := view_model.equipped_item

	if item == null or item.data == null:
		return false

	if not item.data.throwable:
		return false

	if item.data.world_scene_path.is_empty():
		return false

	if not view_model.has_animation(&"throw"):
		return false

	if inventory.get_item(
		weapon_holder.equipped_item_slot
	) != item:
		return false

	return true
	
	
	

func can_drop() -> bool:
	if player.is_dead:
		return false

	if view_model.is_switching:
		return false

	if view_model.is_armed():
		return false

	if is_throwing:
		return false

	if not view_model.has_item():
		return false

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false

	var item := view_model.equipped_item

	if item == null or item.data == null:
		return false

	if item.data.world_scene_path.is_empty():
		return false

	if inventory.get_item(
		weapon_holder.equipped_item_slot
	) != item:
		return false

	return true

# ==================================================
# START THROW
# ==================================================

func start_throw() -> void:
	if not can_throw():
		return

	var item := view_model.equipped_item

	cached_world_scene = load(
		item.data.world_scene_path
	) as PackedScene

	if cached_world_scene == null:
		push_warning("GrabComponent: Invalid world scene.")
		return

	var animation_path := view_model.get_animation_path(
		&"throw"
	)

	var animation := view_model.animation_player.get_animation(
		animation_path
	)

	if animation.loop_mode != Animation.LOOP_NONE:
		push_warning("Throw animation cannot loop.")
		cached_world_scene = null
		return

	throwing_item = item
	throwing_slot = weapon_holder.equipped_item_slot

	is_throwing = true
	item_released = false

	is_holding_throw = false
	throw_aim_point_passed = false

	weapon_holder.is_item_throwing = true
	weapon_holder.is_item_aiming = false

	throw_animation = animation_path

	view_model.play_animation(&"throw")

func release_throw(
	desired_transform: Transform3D
) -> void:

	if not is_throwing:
		return

	if item_released or is_holding_throw:
		return

	if player.is_dead or view_model.is_switching:
		return

	if throwing_item == null:
		return

	if throwing_item.data == null:
		return

	if view_model.equipped_item != throwing_item:
		return

	if inventory.get_item(throwing_slot) != throwing_item:
		return

	if cached_world_scene == null:
		return

	var world := get_tree().current_scene

	if not is_instance_valid(world):
		return

	var instance := cached_world_scene.instantiate()

	var body := instance as RigidBody3D

	if body == null:
		instance.free()
		return

	# Validate the spawn position.

	var result: Variant = get_safe_spawn_transform(
		body,
		throwing_item.data,
		desired_transform
	)

	# No safe position found.

	if result == null:

		body.free()

		view_model.apply_idle_pose()

		cancel_throw()

		return

	var spawn_transform: Transform3D = result

	# Configure the physical item.

	var pickup := instance as ItemPickup

	if pickup != null:
		pickup.item_data = throwing_item.data
		pickup.interaction_enabled = false

	world.add_child(body)

	body.global_transform = spawn_transform

	body.add_collision_exception_with(player)

	body.continuous_cd = true
	body.freeze = false
	body.sleeping = false

	# Apply throw physics.

	apply_throw_velocity(body)

	# Enable impact damage.

	var impact_component := body.get_node_or_null(
		"ImpactComponent"
	) as ItemImpactComponent

	if is_instance_valid(impact_component):
		impact_component.arm_throw(player)

	# Play throw audio.

	ItemAudio.play_local(
		player,
		throwing_item.data.throw_sound
	)

	# Release the visual item.

	item_released = true

	view_model.release_item_visual()

	inventory.remove_item(throwing_slot)

	# Cooldowns.

	start_collision_cooldown(body)

	if pickup != null:
		start_pickup_cooldown(pickup)

func drop_item() -> void:
	if not can_drop():
		return

	var item := view_model.equipped_item
	var slot := weapon_holder.equipped_item_slot

	var model := view_model.get_item_model()

	if not is_instance_valid(model):
		return

	var world := get_tree().current_scene

	if not is_instance_valid(world):
		return

	var world_scene := load(
		item.data.world_scene_path
	) as PackedScene

	if world_scene == null:
		return

	var instance := world_scene.instantiate()
	var body := instance as RigidBody3D

	if body == null:
		instance.free()
		return

	var pickup := instance as ItemPickup

	if pickup != null:
		pickup.item_data = item.data
		pickup.interaction_enabled = false

	# Capture the current item transform.

	var result: Variant = get_safe_spawn_transform(
		body,
		item.data,
		model.global_transform
	)

	if result == null:
		body.free()
		return

	var spawn_transform: Transform3D = result

	# Spawn the physical item.

	world.add_child(body)

	body.global_transform = spawn_transform

	body.add_collision_exception_with(player)

	body.continuous_cd = true
	body.freeze = false
	body.sleeping = false

	# Apply drop velocity.

	var forward := (
		-camera.global_transform.basis.z.normalized()
	)

	var right := (
		camera.global_transform.basis.x.normalized()
	)

	body.linear_velocity = (
		forward * drop_speed
		+ Vector3.UP * drop_upward_speed
		+ player.velocity
	)

	body.angular_velocity = right * drop_spin

	# Remove the item from the inventory.

	view_model.release_item_visual()

	inventory.remove_item(slot)

	start_collision_cooldown(body)

	if pickup != null:
		start_pickup_cooldown(pickup)

	# Return to fists.

	weapon_holder.equip_weapon(null, true)

# ==================================================
# RELEASE EVENT
# ==================================================

func on_item_throw_requested() -> void:
	if not is_throwing:
		return

	if item_released or is_holding_throw:
		return

	if _pending_release:
		return

	if player.is_dead or view_model.is_switching:
		return

	if view_model.equipped_item != throwing_item:
		return

	if inventory.get_item(throwing_slot) != throwing_item:
		return

	var model := view_model.get_item_model()

	if not is_instance_valid(model):
		return

	_pending_release_transform = model.global_transform

	_pending_release = true
	
# ==================================================
# THROW AIM
# ==================================================

func on_item_throw_aim_requested() -> void:
	if not is_throwing:
		return

	if player.is_dead or view_model.is_switching:
		return

	if throwing_item == null:
		return

	if throwing_item.data == null:
		return

	if item_released or throw_aim_point_passed:
		return

	throw_aim_point_passed = true

	if not Input.is_action_pressed(throw_action):
		return

	var hold_time := throwing_item.data.throw_hold_time

	var animation := view_model.animation_player.get_animation(
		throw_animation
	)

	if hold_time < 0.0 or hold_time >= animation.length:
		push_warning("GrabComponent: Invalid throw hold time.")
		return

	is_holding_throw = true

	view_model.animation_player.seek(
		hold_time,
		true,
		true
	)

	view_model.animation_player.pause()

	weapon_holder.is_item_aiming = true


func resume_throw() -> void:
	if not is_throwing:
		return

	if not is_holding_throw:
		return

	is_holding_throw = false

	weapon_holder.is_item_aiming = false

	view_model.animation_player.play(
		throw_animation,
		0.0
	)

# ==================================================
# THROW PHYSICS
# ==================================================

func apply_throw_velocity(body: RigidBody3D) -> void:
	var data := throwing_item.data

	var forward := (
		-camera.global_transform.basis.z.normalized()
	)

	var right := (
		camera.global_transform.basis.x.normalized()
	)

	body.linear_velocity = (
		forward * data.throw_speed
		+ Vector3.UP * data.throw_upward_speed
		+ player.velocity * data.inherit_player_velocity
	)

	body.angular_velocity = (
		right * data.throw_spin
	)


# ==================================================
# COOLDOWNS
# ==================================================

func start_collision_cooldown(body: RigidBody3D) -> void:
	var timer := get_tree().create_timer(
		collision_immunity_duration
	)

	timer.timeout.connect(
		func():
			if is_instance_valid(body) \
			and is_instance_valid(player):

				body.remove_collision_exception_with(player)
	)


func start_pickup_cooldown(pickup: ItemPickup) -> void:
	var timer := get_tree().create_timer(
		pickup_cooldown
	)

	timer.timeout.connect(
		func():
			if is_instance_valid(pickup):
				pickup.interaction_enabled = true
	)


# ==================================================
# ANIMATION FINISHED
# ==================================================

func on_animation_finished(
	animation_name: StringName
) -> void:

	if not is_throwing:
		return

	if animation_name != throw_animation:
		return

	finish_throw.call_deferred(animation_name)


func finish_throw(animation_name: StringName) -> void:
	if not is_throwing:
		return

	if animation_name != throw_animation:
		return
		
	if _pending_release:
		_finish_after_release = true
		return

	if view_model.is_switching:
		cancel_throw()
		return

	if not item_released:
		view_model.apply_idle_pose()
		cancel_throw()
		return

	var next_slot: int = -1

	if auto_equip_next_item:
		next_slot = find_next_item(throwing_item.data)

	cancel_throw()

	if next_slot != -1:
		weapon_holder.equip_item_slot(next_slot, true)
	else:
		weapon_holder.equip_weapon(null, true)


# ==================================================
# NEXT ITEM
# ==================================================

func find_next_item(data: ItemData) -> int:
	for index in range(ItemInventoryComponent.SLOT_COUNT):

		var item := inventory.get_item(index)

		if item == null or item.data == null:
			continue

		if item.data.item_id == data.item_id:
			return index

	return -1


# ==================================================
# EQUIPMENT CHANGE
# ==================================================

func on_equipment_changed(_gun: Gun) -> void:
	cancel_throw()

	if not view_model.has_item():
		return

	var item := view_model.equipped_item

	if item == null or item.data == null:
		return

	ItemAudio.play_local(
		player,
		item.data.equip_sound
	)


func cancel_throw() -> void:
	is_throwing = false
	item_released = false

	is_holding_throw = false
	throw_aim_point_passed = false

	throwing_item = null
	throwing_slot = -1

	throw_animation = &""
	cached_world_scene = null

	weapon_holder.is_item_throwing = false
	weapon_holder.is_item_aiming = false
	
	_pending_release = false
	_finish_after_release = false
	_pending_release_transform = Transform3D.IDENTITY


# ==================================================
# SPAWN PROTECTION
# ==================================================

func get_safe_spawn_transform(
	body: RigidBody3D,
	data: ItemData,
	desired_transform: Transform3D
) -> Variant:

	return ItemSpawnValidator.resolve(
		camera,
		player,
		desired_transform,
		data.spawn_clearance_radius,
		body.collision_mask | spawn_obstacle_mask
	)

