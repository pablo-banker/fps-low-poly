class_name ViewModel
extends Node3D


@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var weapon_pivot: Node3D = $WeaponPivot
@onready var weapon_animation_controller: WeaponAnimationController = $WeaponAnimationController

@onready var hand_target_r: HandTarget = $HandTarget_R
@onready var hand_target_l: HandTarget = $HandTarget_L

@onready var item_pivot: Node3D = $ItemPivot

signal melee_impact(animation_name: StringName)
signal item_throw_requested
signal item_throw_aim_requested

var gun: Gun

var current_library: StringName = &"unarmed"

var is_switching: bool = false

var item_model: Node3D
var equipped_item: ItemInstance

var weapon_obstruction_delta: Transform3D = Transform3D.IDENTITY

func _ready() -> void:
	clean_weapon_pivot()
	clean_item_pivot()


func clean_weapon_pivot() -> void:
	if Engine.is_editor_hint():
		return

	set_gun(null)

	for child in weapon_pivot.get_children():
		weapon_pivot.remove_child(child)
		child.queue_free()

func clean_item_pivot() -> void:
	if Engine.is_editor_hint():
		return

	for child in item_pivot.get_children():
		item_pivot.remove_child(child)
		child.queue_free()

	item_pivot.hide()

# ==================================================
# WEAPON
# ==================================================

func set_gun(new_gun: Gun) -> void:
	clear_weapon_obstruction()

	hand_target_r.clear_grips()
	hand_target_l.clear_grips()

	weapon_animation_controller.clear_parts()

	gun = new_gun

	if not is_instance_valid(gun):
		current_library = &"unarmed"
		return

	current_library = gun.animation_library

	# Bind animated parts.

	weapon_animation_controller.bind_parts(
		gun.magazine_mesh,
		gun.slide_mesh,
		gun.trigger_mesh
	)

	# Primary grips.

	hand_target_r.grip = gun.grip_r
	hand_target_l.grip = gun.grip_l

	# Secondary grips.

	hand_target_r.slide_grip = gun.slide_grip
	hand_target_l.slide_grip = gun.slide_grip

	hand_target_r.magazine_grip = gun.magazine_grip
	hand_target_l.magazine_grip = gun.magazine_grip
	
	print("Gun SlideGrip: ", gun.slide_grip)
	print("Gun MagazineGrip: ", gun.magazine_grip)

	print("HandTarget_L SlideGrip: ", hand_target_l.slide_grip)
	print("HandTarget_L MagazineGrip: ", hand_target_l.magazine_grip)

	# Enable primary grips.

	hand_target_r.grip_weight = (
		1.0 if is_instance_valid(gun.grip_r) else 0.0
	)

	hand_target_l.grip_weight = (
		1.0 if is_instance_valid(gun.grip_l) else 0.0
	)

	weapon_pivot.show()
	item_pivot.hide()

func get_gun() -> Gun:
	return gun


func is_armed() -> bool:
	return is_instance_valid(gun)


# ==================================================
# MELEE EVENTS
# ==================================================

func notify_melee_impact(animation_name: StringName) -> void:
	if is_switching or is_armed():
		return

	if animation_player.current_animation != animation_name:
		return

	melee_impact.emit(animation_name)

# ==================================================
# ITEMS
# ==================================================

func set_item(item: ItemInstance) -> bool:
	if item == null or item.data == null:
		return false

	if item.data.view_model_scene == null:
		return false

	if is_armed():
		return false

	var instance := item.data.view_model_scene.instantiate()
	var model := instance as Node3D

	if model == null:
		instance.free()
		return false

	var grip := model.get_node_or_null("Grip_R") as Node3D
	var grip_l := model.get_node_or_null("Grip_L") as Node3D

	if grip == null:
		model.free()
		push_warning("Item: Grip_R missing.")
		return false

	clear_item()
	
	hand_target_r.clear_grips()
	hand_target_l.clear_grips()

	equipped_item = item
	item_model = model

	item_pivot.add_child(item_model)

	current_library = item.data.animation_library

	hand_target_r.grip = grip
	hand_target_r.grip_weight = 1.0

	hand_target_l.grip = grip_l
	hand_target_l.grip_weight = 1.0 if is_instance_valid(grip_l) else 0.0

	weapon_pivot.hide()
	item_pivot.show()

	animation_player.clear_caches()

	return true


func clear_item() -> void:
	if equipped_item == null:
		return

	hand_target_r.clear_grips()
	hand_target_l.clear_grips()

	if is_instance_valid(item_model):
		item_model.hide()
		item_pivot.remove_child(item_model)
		item_model.queue_free()

	item_model = null
	equipped_item = null

	item_pivot.hide()

	current_library = &"unarmed"

	animation_player.clear_caches()


func has_item() -> bool:
	return equipped_item != null


func get_item_model() -> Node3D:
	return item_model
	
	
func release_item_visual() -> void:
	if not has_item():
		return

	hand_target_r.grip_weight = 0.0
	hand_target_r.grip = null

	hand_target_l.grip_weight = 0.0
	hand_target_l.grip = null

	item_pivot.hide()

# ==================================================
# ITEM EVENTS
# ==================================================

func notify_item_throw() -> void:
	if is_switching:
		return

	if not has_item():
		return

	if animation_player.current_animation != get_animation_path(&"throw"):
		return

	item_throw_requested.emit()


func notify_item_throw_aim() -> void:
	if is_switching:
		return

	if not has_item():
		return

	if animation_player.current_animation != get_animation_path(&"throw"):
		return

	item_throw_aim_requested.emit()

# ==================================================
# WEAPON OBSTRUCTION
# ==================================================

# ==================================================
# WEAPON OBSTRUCTION
# ==================================================

func get_weapon_neutral_transform() -> Transform3D:

	if not is_instance_valid(gun):
		return Transform3D.IDENTITY

	var parent := gun.get_parent() as Node3D

	var neutral_local := (
		weapon_obstruction_delta.affine_inverse()
		* gun.transform
	)

	return parent.global_transform * neutral_local


func set_weapon_obstruction_pose(
	world_pose: Transform3D
) -> void:

	if not is_instance_valid(gun):
		return

	var parent := gun.get_parent() as Node3D

	var neutral_local := (
		weapon_obstruction_delta.affine_inverse()
		* gun.transform
	)

	var desired_local := (
		parent.global_transform.affine_inverse()
		* world_pose
	)

	weapon_obstruction_delta = (
		desired_local
		* neutral_local.affine_inverse()
	)

	gun.transform = desired_local


func clear_weapon_obstruction() -> void:

	if is_instance_valid(gun):

		gun.transform = (
			weapon_obstruction_delta.affine_inverse()
			* gun.transform
		)

	weapon_obstruction_delta = Transform3D.IDENTITY

# ==================================================
# ANIMATIONS
# ==================================================

func get_animation_path(
	animation_name: StringName
) -> StringName:

	return StringName(
		"%s/%s" % [
			current_library,
			animation_name
		]
	)


func play_animation(animation_name: StringName) -> void:
	var path = get_animation_path(animation_name)

	if not animation_player.has_animation(path):
		return

	if animation_name == &"throw":

		animation_player.stop(true)
		animation_player.play(path, 0.0)
		animation_player.advance(0.0)

		return

	animation_player.play(path)


func has_animation(animation_name: StringName) -> bool:
	return animation_player.has_animation(
		get_animation_path(animation_name)
	)


func apply_base_pose() -> void:
	var animation_path = get_animation_path(&"base_pose")

	if not animation_player.has_animation(animation_path):
		return

	animation_player.stop(true)
	animation_player.play(animation_path, 0.0)
	animation_player.seek(0.0, true, true)
	animation_player.pause()

func apply_idle_pose() -> void:
	var animation_path = get_animation_path(&"idle")

	if not animation_player.has_animation(animation_path):
		push_warning("Idle animation not found: " + str(animation_path))
		return

	animation_player.clear_caches()

	animation_player.play(animation_path, 0.0)
	animation_player.seek(0.0, true, true)
	animation_player.pause()


func play_idle() -> void:
	var path := get_animation_path(&"idle")

	if not animation_player.has_animation(path):
		return

	animation_player.play(path, 0.15)

# ==================================================
# WEAPON TRANSITIONS
# ==================================================

func play_transition(animation_name: StringName) -> bool:
	var animation_path: StringName = get_animation_path(
		animation_name
	)

	if not animation_player.has_animation(animation_path):
		push_warning(
			"Transition animation not found: " + str(animation_path)
		)
		return false

	var animation: Animation = animation_player.get_animation(
		animation_path
	)

	if animation.loop_mode != Animation.LOOP_NONE:
		push_warning(
			"Transition animation cannot loop: " + str(animation_path)
		)
		return false

	animation_player.stop(true)
	animation_player.play(animation_path, 0.0)
	animation_player.advance(0.0)

	var finished_animation: StringName = await animation_player.animation_finished

	return finished_animation == animation_path


func start_transition(animation_name: StringName) -> bool:
	var animation_path: StringName = get_animation_path(
		animation_name
	)

	if not animation_player.has_animation(animation_path):
		push_warning(
			"Transition animation not found: " + str(animation_path)
		)
		return false

	var animation: Animation = animation_player.get_animation(
		animation_path
	)

	if animation.loop_mode != Animation.LOOP_NONE:
		push_warning("Transition animation cannot loop.")
		return false

	if animation.length <= 0.0:
		return false

	animation_player.stop(true)
	animation_player.play(animation_path, 0.0)
	animation_player.advance(0.0)

	return true

