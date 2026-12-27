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

@export_range(0.0, 0.15, 0.005)
var movement_clearance: float = 0.04

@export_range(5, 30, 1)
var solve_steps: int = 16


# ==================================================
# HIGH READY
# ==================================================

@export_category("High Ready")

@export_range(0.0, 0.5, 0.01)
var max_retraction: float = 0.10

@export_range(0.0, 90.0, 1.0)
var max_pitch: float = 0.0

@export_range(0.0, 0.3, 0.01)
var max_lift: float = 0.0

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

	if not is_instance_valid(player):
		return

	if not is_instance_valid(camera):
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

	var probe := gun.find_child(
		"WeaponCollisionProbe",
		true,
		false
	) as Area3D

	if probe == null:
		reset_obstruction()
		return

	var shapes: Array[CollisionShape3D] = []

	for child in probe.get_children():

		if child is CollisionShape3D:

			if child.shape != null and not child.disabled:
				shapes.append(child)

	if shapes.is_empty():
		reset_obstruction()
		return

	var neutral := view_model.get_weapon_neutral_transform()

	var grip_local := Vector3.ZERO

	if is_instance_valid(gun.grip_r):

		grip_local = gun.to_local(
			gun.grip_r.global_position
		)

	var space := (
		view_model.get_world_3d().direct_space_state
	)

	required_weight = solve_pose(
		space,
		gun,
		shapes,
		neutral,
		grip_local
	)

	if required_weight > current_weight or no_safe_pose:

		current_weight = required_weight

	else:

		current_weight = lerpf(
			current_weight,
			required_weight,
			1.0 - exp(-recovery_speed * delta)
		)

	var final_pose := build_pose(
		neutral,
		grip_local,
		current_weight
	)

	# Validate the interpolated pose.

	if not is_pose_clear(
		space,
		gun,
		shapes,
		final_pose
	):

		current_weight = required_weight

		final_pose = build_pose(
			neutral,
			grip_local,
			current_weight
		)

	view_model.set_weapon_obstruction_pose(
		final_pose
	)


# ==================================================
# BUILD HIGH READY POSE
# ==================================================

func build_pose(
	neutral: Transform3D,
	grip_local: Vector3,
	weight: float
) -> Transform3D:

	var right := (
		camera.global_transform.basis.x.normalized()
	)

	var up := (
		camera.global_transform.basis.y.normalized()
	)

	var backward := (
		camera.global_transform.basis.z.normalized()
	)

	var rotation_basis := Basis(
		right,
		deg_to_rad(max_pitch * weight)
	)

	var grip_world := neutral * grip_local

	var offset := (
		backward * max_retraction * weight
		+ up * max_lift * weight
	)

	var result := neutral

	result.basis = rotation_basis * neutral.basis

	result.origin = (
		grip_world
		+ offset
		+ rotation_basis * (
			neutral.origin - grip_world
		)
	)

	return result


# ==================================================
# SOLVE
# ==================================================

func solve_pose(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	neutral: Transform3D,
	grip_local: Vector3
) -> float:

	var fallback: float = 0.0

	for i in range(solve_steps + 1):

		var weight := float(i) / float(solve_steps)

		var pose := build_pose(
			neutral,
			grip_local,
			weight
		)

		if not is_camera_safe(gun, shapes, pose):
			continue

		fallback = weight

		if is_pose_clear(
			space,
			gun,
			shapes,
			pose
		):

			no_safe_pose = false

			return weight

	if debug_enabled and not no_safe_pose:
		print("[Obstruction] No safe high-ready pose.")

	no_safe_pose = true

	return fallback


# ==================================================
# COLLISION TEST
# ==================================================

func is_pose_clear(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D,
	camera_offset: Vector3 = Vector3.ZERO
) -> bool:

	if not is_camera_safe(gun, shapes, pose, camera_offset):
		return false

	if not get_pose_occlusion(
		space,
		gun,
		shapes,
		pose,
		camera_offset
	).is_empty():
		return false

	for collision in shapes:

		var local_shape := (
			gun.global_transform.affine_inverse()
			* collision.global_transform
		)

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
	pose: Transform3D,
	camera_offset: Vector3 = Vector3.ZERO
) -> bool:

	var limit := camera.near + camera_clearance
	var camera_transform := camera.global_transform
	camera_transform.origin += camera_offset

	for collision in shapes:

		var convex := collision.shape as ConvexPolygonShape3D

		if convex == null:
			continue

		var local_shape := (
			gun.global_transform.affine_inverse()
			* collision.global_transform
		)

		var camera_shape := (
			camera_transform.affine_inverse()
			* pose
			* local_shape
		)

		for point in convex.points:

			var camera_point := camera_shape * point

			if camera_point.z > -limit:
				return false

	return true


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


# ==================================================
# MOVEMENT LIMIT
# ==================================================

func limit_movement(
	velocity: Vector3,
	delta: float
) -> Vector3:

	if not is_instance_valid(player):
		return velocity

	if not is_instance_valid(camera):
		return velocity

	if not is_instance_valid(view_model):
		return velocity

	if view_model.is_switching or player.is_dead:
		return velocity

	if not is_instance_valid(view_model.get_gun()):
		return velocity

	if delta <= 0.0:
		return velocity

	var motion := Vector3(
		velocity.x,
		0.0,
		velocity.z
	) * delta

	if motion.length_squared() < 0.000001:
		return velocity

	var result := get_buffered_movement_clearance(
		motion
	)

	var fraction: float = result["fraction"]
	var normal: Vector3 = result["normal"]

	# Recovery from an invalid pose.
	# Allow retreat without reusing a stale collision normal.

	if result.get("recovery", false):

		var backward := player.global_basis.z
		backward.y = 0.0
		backward = backward.normalized()

		var retreating := (
			player.movement.input_direction.y > 0.0
			and motion.normalized().dot(backward) > 0.5
		)

		if retreating:
			return velocity

		return Vector3(
			0.0,
			velocity.y,
			0.0
		)

	var safe_motion := motion * fraction

	# Wall sliding.

	normal.y = 0.0

	if normal.length_squared() > 0.0001:

		normal = normal.normalized()

		if motion.dot(normal) < 0.0:

			var slide_motion := motion.slide(normal)

			var slide_result := (
				get_buffered_movement_clearance(
					slide_motion
				)
			)

			var slide_fraction: float = (
				slide_result["fraction"]
			)

			var safe_slide := (
				slide_motion * slide_fraction
			)

			if safe_slide.length_squared() > safe_motion.length_squared():
				safe_motion = safe_slide

	return Vector3(
		safe_motion.x / delta,
		velocity.y,
		safe_motion.z / delta
	)


func get_buffered_movement_clearance(
	motion: Vector3
) -> Dictionary:

	var distance := motion.length()

	if distance < 0.00001:
		return {
			"fraction": 1.0,
			"normal": Vector3.ZERO
		}

	var direction := motion.normalized()

	var extended_distance := (
		distance + movement_clearance
	)

	var result := get_movement_clearance(
		direction * extended_distance
	)

	var fraction: float = result["fraction"]

	var safe_distance := maxf(
		0.0,
		extended_distance * fraction
		- movement_clearance
	)

	result["fraction"] = clampf(
		safe_distance / distance,
		0.0,
		1.0
	)

	return result


func get_movement_clearance(
	motion: Vector3
) -> Dictionary:

	var result := {
		"fraction": 1.0,
		"normal": Vector3.ZERO
	}

	if motion.length_squared() < 0.000001:
		return result

	var gun := view_model.get_gun()

	var probe := gun.find_child(
		"WeaponCollisionProbe",
		true,
		false
	) as Area3D

	if probe == null:
		return result

	var shapes: Array[CollisionShape3D] = []

	for child in probe.get_children():

		if child is CollisionShape3D:

			if child.shape != null and not child.disabled:
				shapes.append(child)

	if shapes.is_empty():
		return result

	var space := (
		view_model.get_world_3d().direct_space_state
	)

	var neutral := view_model.get_weapon_neutral_transform()

	var grip_local := Vector3.ZERO

	if is_instance_valid(gun.grip_r):

		grip_local = gun.to_local(
			gun.grip_r.global_position
		)

	var best_fraction: float = -1.0
	var best_normal := Vector3.ZERO

	for i in range(solve_steps + 1):

		var weight := float(i) / float(solve_steps)

		var pose := build_pose(
			neutral,
			grip_local,
			weight
		)

		if not is_pose_clear(
			space,
			gun,
			shapes,
			pose
		):
			continue

		var fraction: float = 1.0
		var normal := Vector3.ZERO

		for collision in shapes:

			var local_shape := (
				gun.global_transform.affine_inverse()
				* collision.global_transform
			)

			var query := PhysicsShapeQueryParameters3D.new()

			query.shape = collision.shape
			query.transform = pose * local_shape
			query.motion = motion

			query.collision_mask = collision_mask
			query.margin = collision_margin

			query.collide_with_bodies = true
			query.collide_with_areas = false

			query.exclude = [player.get_rid()]

			var cast := space.cast_motion(query)

			if cast.size() < 2:
				fraction = 0.0
				normal = Vector3.ZERO
				break

			if cast[0] < fraction:

				fraction = cast[0]

				var contact_transform := query.transform

				contact_transform.origin += (
					motion * cast[1]
					+ motion.normalized() * 0.003
				)

				query.transform = contact_transform
				query.motion = Vector3.ZERO

				var rest := space.get_rest_info(query)

				normal = rest.get(
					"normal",
					Vector3.ZERO
				)

		# Validate all collision shapes at the final pose,
		# including visibility from the translated camera.

		var end_pose := pose
		end_pose.origin += motion * fraction

		if not is_pose_clear(
			space,
			gun,
			shapes,
			end_pose,
			motion * fraction
		):

			var occlusion := get_pose_occlusion(
				space,
				gun,
				shapes,
				end_pose,
				motion * fraction
			)

			if not occlusion.is_empty():
				normal = occlusion.get(
					"normal",
					Vector3.ZERO
				)

			var low: float = 0.0
			var high: float = fraction

			for step in range(8):

				var middle := (low + high) * 0.5

				var test_pose := pose
				test_pose.origin += motion * middle

				if is_pose_clear(
					space,
					gun,
					shapes,
					test_pose,
					motion * middle
				):

					low = middle

				else:

					high = middle

			fraction = low

		if fraction > best_fraction:

			best_fraction = fraction
			best_normal = normal

		if best_fraction >= 1.0:
			break

	# No valid starting pose: do not authorize forward movement.

	if best_fraction < 0.0:

		return {
			"fraction": 0.0,
			"normal": Vector3.ZERO,
			"recovery": true
		}

	return {
		"fraction": best_fraction,
		"normal": best_normal,
		"recovery": false
	}


# ==================================================
# CAMERA OCCLUSION
# ==================================================

func get_pose_occlusion(
	space: PhysicsDirectSpaceState3D,
	gun: Gun,
	shapes: Array[CollisionShape3D],
	pose: Transform3D,
	camera_offset: Vector3 = Vector3.ZERO
) -> Dictionary:

	var camera_origin := (
		camera.global_position + camera_offset
	)

	for collision in shapes:

		var local_shape := (
			gun.global_transform.affine_inverse()
			* collision.global_transform
		)

		var center := Vector3.ZERO

		var convex := collision.shape as ConvexPolygonShape3D

		if convex != null and not convex.points.is_empty():

			for point in convex.points:
				center += point

			center /= float(convex.points.size())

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
