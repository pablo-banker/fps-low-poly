class_name CombatComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var player: CharacterBody3D
@export var weapon_holder: WeaponHolder
@export var movement_component: PlayerMovementComponent

@export var shoot_raycast: RayCast3D
@export var crosshair: GameCrosshair


# ==================================================
# BULLET IMPACT
# ==================================================

@export_category("Bullet Impact")

@export var bullet_impact_scene: PackedScene


# ==================================================
# DEBUG
# ==================================================

@export_category("Debug")

@export var debug_enabled: bool = false


# ==================================================
# INTERNAL STATE
# ==================================================

var gun: Gun


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	shoot_raycast.add_exception(player)

	weapon_holder.weapon_changed.connect(
		on_weapon_changed
	)

	on_weapon_changed(weapon_holder.gun)


func _process(delta: float) -> void:
	update_crosshair_spread(delta)

# ==================================================
# SHOT
# ==================================================

func handle_shot() -> void:
	if not is_instance_valid(gun):
		return

	var shot_offset := calculate_shot_offset()

	var original_target := shoot_raycast.target_position

	shoot_raycast.target_position = apply_shot_offset(
		original_target,
		shot_offset
	)

	shoot_raycast.force_raycast_update()

	if is_instance_valid(crosshair):
		if not crosshair.dynamic_spread_enabled or not has_weapon_spread():
			crosshair.play_shot_feedback()

	var collided := shoot_raycast.is_colliding()

	var collider: Object
	var point: Vector3 = Vector3.ZERO
	var normal: Vector3 = Vector3.ZERO

	if collided:
		collider = shoot_raycast.get_collider()
		point = shoot_raycast.get_collision_point()
		normal = shoot_raycast.get_collision_normal()

	# Restore original raycast direction.

	shoot_raycast.target_position = original_target
	shoot_raycast.force_raycast_update()

	if not collided:
		return

	if is_instance_valid(collider):
		if collider.has_method("take_damage"):

			collider.take_damage(gun.damage)

			if is_instance_valid(crosshair):
				var killed: bool = false

				if is_instance_valid(collider):
					killed = collider.get("is_dead") == true

				crosshair.show_hitmarker(killed)

			return

	spawn_bullet_impact(point, normal)


# ==================================================
# SHOT ACCURACY
# ==================================================

func calculate_shot_offset() -> Vector2:
	var horizontal_speed: float = 0.0
	var is_crouching: bool = false

	if is_instance_valid(movement_component):
		horizontal_speed = (
			movement_component.horizontal_speed
		)

		is_crouching = (
			movement_component.is_crouching
		)

	else:
		var real_velocity := player.get_real_velocity()

		horizontal_speed = Vector2(
			real_velocity.x,
			real_velocity.z
		).length()

	var shot_offset := gun.get_shot_offset(
		horizontal_speed,
		player.is_on_floor(),
		is_crouching,
		weapon_holder.aim_weight
	)

	if debug_enabled:
		print(
			"Speed: ", snappedf(horizontal_speed, 0.01),
			" | Grounded: ", player.is_on_floor(),
			" | Crouching: ", is_crouching,
			" | Shot Offset: ", shot_offset
		)

	return shot_offset


# ==================================================
# RAYCAST DIRECTION
# ==================================================

func apply_shot_offset(
	target: Vector3,
	offset: Vector2
) -> Vector3:

	var pitch := deg_to_rad(offset.y)
	var yaw := deg_to_rad(-offset.x)

	var direction := target.rotated(
		Vector3.RIGHT,
		pitch
	)

	direction = direction.rotated(
		Vector3.UP,
		yaw
	)

	return direction


# ==================================================
# BULLET IMPACT
# ==================================================

func spawn_bullet_impact(
	point: Vector3,
	normal: Vector3
) -> void:

	if bullet_impact_scene == null:
		return

	var impact = bullet_impact_scene.instantiate() as Node3D

	get_tree().current_scene.add_child(impact)

	impact.global_position = point + normal * 0.005

	var tangent = Vector3.RIGHT

	if absf(normal.dot(tangent)) > 0.99:
		tangent = Vector3.FORWARD

	var axis_z = tangent.cross(normal).normalized()
	var axis_x = normal.cross(axis_z).normalized()

	impact.global_basis = Basis(
		axis_x,
		normal,
		axis_z
	)

	impact.play()


func has_weapon_spread() -> bool:
	if not is_instance_valid(gun):
		return false

	if not is_instance_valid(gun.recoil_controller):
		return false

	return gun.recoil_controller.recoil_data != null

# ==================================================
# CROSSHAIR SPREAD
# ==================================================

func update_crosshair_spread(delta: float) -> void:
	if not is_instance_valid(crosshair):
		return

	if not has_weapon_spread():
		crosshair.update_weapon_spread(0.0, delta)
		return

	var horizontal_speed: float = 0.0
	var is_crouching: bool = false

	if is_instance_valid(movement_component):

		horizontal_speed = (
			movement_component.horizontal_speed
		)

		is_crouching = (
			movement_component.is_crouching
		)

	else:
		var real_velocity := player.get_real_velocity()

		horizontal_speed = Vector2(
			real_velocity.x,
			real_velocity.z
		).length()

	var current_spread: float = (
		gun.recoil_controller.get_spread(
			horizontal_speed,
			player.is_on_floor(),
			is_crouching,
			weapon_holder.aim_weight
		)
	)

	crosshair.update_weapon_spread(
		current_spread,
		delta
	)

# ==================================================
# WEAPON CHANGE
# ==================================================

func on_weapon_changed(new_gun: Gun) -> void:
	if is_instance_valid(gun):
		if gun.fired.is_connected(handle_shot):
			gun.fired.disconnect(handle_shot)

	gun = new_gun

	if is_instance_valid(gun):
		gun.fired.connect(handle_shot)
	
	if is_instance_valid(crosshair):
		crosshair.reset_weapon_spread()
