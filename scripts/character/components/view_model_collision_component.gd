class_name ViewModelCollisionComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var player: Player
@export var camera: Camera3D
@export var view_model: ViewModel


# ==================================================
# COLLISION
# ==================================================

@export_category("Collision")

@export_flags_3d_physics
var collision_mask: int = 1

@export var collision_margin: float = 0.035
@export var camera_clearance: float = 0.025

@export_range(5, 30, 1)
var solve_steps: int = 16


# ==================================================
# RETRACTION
# ==================================================

@export_category("Retraction")

@export_range(0.0, 0.5, 0.01)
var max_retraction: float = 0.10

@export var recovery_speed: float = 12.0


# ==================================================
# DEBUG
# ==================================================

@export_category("Debug")

@export var debug_enabled: bool = false


# ==================================================
# STATE
# ==================================================

var current_weight: float = 0.0
var required_weight: float = 0.0
var no_safe_pose: bool = false


# ==================================================
# PROCESS
# ==================================================

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return

	if not is_instance_valid(view_model):
		return

	if player.is_dead or view_model.is_switching:
		reset_obstruction()
		return

	var gun := view_model.get_gun()

	if not is_instance_valid(gun):
		reset_obstruction()
		return

	var shapes := get_weapon_collision_shapes(gun)

	if shapes.is_empty():
		reset_obstruction()
		return

	var neutral := view_model.get_weapon_neutral_transform()
	var space := view_model.get_world_3d().direct_space_state

	required_weight = solve_pose(
		space,
		gun,
		shapes,
		neutral
	)

	if required_weight > current_weight or no_safe_pose:
		current_weight = required_weight

	else:
		current_weight = lerpf(
			current_weight,
			required_weight,
			1.0 - exp(-recovery_speed * delta)
		)

	var final_pose := build_pose(neutral, current_weight)

	# Validate the interpolated recovery pose.

	if not is_pose_clear(space, gun, shapes, final_pose):
		current_weight = required_weight
		final_pose = build_pose(neutral, current_weight)

	view_model.set_weapon_obstruction_pose(final_pose)


# ==================================================
# WEAPON COLLISION SHAPES
# ==================================================

func get_weapon_collision_shapes(
	gun: Gun
) -> Array[CollisionShape3D]:

	var shapes: Array[CollisionShape3D] = []

	var probe := gun.find_child(
		"WeaponCollisionProbe",
		true,
		false
	) as Area3D

	if not is_instance_valid(probe):
		return shapes

	for child in probe.get_children():
		if child is CollisionShape3D:
			if child.shape != null and not child.disabled:
				shapes.append(child)

	return shapes


# ==================================================
# RETRACTION POSE
# ==================================================

func build_pose(
	neutral: Transform3D,
	weight: float
) -> Transform3D:

	var backward := camera.global_basis.z.normalized()

	var result := neutral

	result.origin += (
		backward * max_retraction * weight
	)

	return result


# ==================================================
# SOLVE
# ==================================================

func solve_pose(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	neutral: Transform3D
) -> float:

	var fallback: float = 0.0

	for i in range(solve_steps + 1):
		var weight := float(i) / float(solve_steps)
		var pose := build_pose(neutral, weight)

		if not is_camera_safe(gun, shapes, pose):
			continue

		fallback = weight

		if is_world_pose_clear(space, gun, shapes, pose):
			no_safe_pose = false
			return weight

	if debug_enabled and not no_safe_pose:
		print("[Obstruction] No collision-free retraction pose.")

	# Rendering is isolated from the world. Use the maximum
	# camera-safe retraction when the obstacle cannot be cleared.
	# Never modify player velocity here.

	no_safe_pose = true

	return fallback


# ==================================================
# COLLISION TEST
# ==================================================

func is_pose_clear(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D
) -> bool:

	return (
		is_camera_safe(gun, shapes, pose)
		and is_world_pose_clear(space, gun, shapes, pose)
	)


func is_world_pose_clear(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D
) -> bool:

	# Detect a wall between the camera and the weapon, even
	# when the collision shapes are entirely behind the wall.

	if not get_pose_occlusion(space, gun, shapes, pose).is_empty():
		return false

	var gun_inverse := gun.global_transform.affine_inverse()

	for collision in shapes:
		var local_shape := gun_inverse * collision.global_transform

		var query := PhysicsShapeQueryParameters3D.new()

		query.shape = collision.shape
		query.transform = pose * local_shape

		query.collision_mask = collision_mask
		query.margin = collision_margin

		query.collide_with_bodies = true
		query.collide_with_areas = false
		query.exclude = [player.get_rid()]

		if not space.intersect_shape(query, 1).is_empty():
			return false

	return true


# ==================================================
# CAMERA LIMIT
# ==================================================

func is_camera_safe(
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D
) -> bool:

	var limit := camera.near + camera_clearance
	var camera_inverse := camera.global_transform.affine_inverse()
	var gun_inverse := gun.global_transform.affine_inverse()

	for collision in shapes:
		var convex := collision.shape as ConvexPolygonShape3D

		if convex == null:
			continue

		var local_shape := gun_inverse * collision.global_transform

		var camera_shape := (
			camera_inverse * pose * local_shape
		)

		for point in convex.points:
			var camera_point := camera_shape * point

			if camera_point.z > -limit:
				return false

	return true


# ==================================================
# CAMERA OCCLUSION
# ==================================================

func get_pose_occlusion(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D
) -> Dictionary:

	var camera_origin := camera.global_position
	var gun_inverse := gun.global_transform.affine_inverse()

	for collision in shapes:
		var local_shape := gun_inverse * collision.global_transform
		var center := get_shape_center(collision.shape)
		var target := pose * local_shape * center

		var query := PhysicsRayQueryParameters3D.create(
			camera_origin,
			target
		)

		query.collision_mask = collision_mask
		query.collide_with_bodies = true
		query.collide_with_areas = false
		query.exclude = [player.get_rid()]

		var hit := space.intersect_ray(query)

		if not hit.is_empty():
			return hit

	return {}


func get_shape_center(shape: Shape3D) -> Vector3:
	var convex := shape as ConvexPolygonShape3D

	if convex == null or convex.points.is_empty():
		return Vector3.ZERO

	var center := Vector3.ZERO

	for point in convex.points:
		center += point

	return center / float(convex.points.size())


# ==================================================
# RESET
# ==================================================

func reset_obstruction() -> void:
	current_weight = 0.0
	required_weight = 0.0
	no_safe_pose = false

	if is_instance_valid(view_model):
		view_model.clear_weapon_obstruction()


# ==================================================
# PUBLIC API
# ==================================================

func is_obstructed() -> bool:
	return required_weight > 0.01 or no_safe_pose


func get_obstruction_amount() -> float:
	return current_weight
