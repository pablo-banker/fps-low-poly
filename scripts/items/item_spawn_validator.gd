class_name ItemSpawnValidator
extends RefCounted


const WALL_MARGIN: float = 0.02


# ==================================================
# SPAWN VALIDATION
# ==================================================

static func resolve(
	camera: Camera3D,
	player: CollisionObject3D,
	desired_transform: Transform3D,
	radius: float,
	collision_mask: int
) -> Variant:

	if not is_instance_valid(camera):
		return null

	if not is_instance_valid(player):
		return null

	var world := camera.get_world_3d()

	if world == null:
		return null

	var space := world.direct_space_state

	if space == null:
		return null

	radius = maxf(radius, 0.01)

	var origin := camera.global_position

	var target := desired_transform.origin

	var motion := target - origin
	var distance := motion.length()

	if distance < radius + WALL_MARGIN:
		return null

	# Create a conservative collision volume.

	var shape := SphereShape3D.new()
	shape.radius = radius

	var query := PhysicsShapeQueryParameters3D.new()

	query.shape = shape

	query.collision_mask = collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var excluded: Array[RID] = [
		player.get_rid()
	]

	query.exclude = excluded

	query.margin = 0.005

	query.transform = Transform3D(
		Basis.IDENTITY,
		origin
	)

	query.motion = Vector3.ZERO

	# Validate the starting position.

	if not space.intersect_shape(query, 1).is_empty():
		return null

	# Sweep from the camera to the desired position.

	query.motion = motion

	var fractions := space.cast_motion(query)

	if fractions.size() < 2:
		return null

	var safe_fraction := clampf(
		fractions[0],
		0.0,
		1.0
	)

	var safe_distance := distance * safe_fraction

	# Keep some clearance from the obstacle.

	if safe_fraction < 1.0:
		safe_distance -= WALL_MARGIN

	if safe_distance < radius + WALL_MARGIN:
		return null

	var safe_position := (
		origin
		+ motion.normalized() * safe_distance
	)

	# Validate the final position.

	query.motion = Vector3.ZERO

	query.transform = Transform3D(
		Basis.IDENTITY,
		safe_position
	)

	if not space.intersect_shape(query, 1).is_empty():
		return null

	# Preserve the original item rotation.

	var result := desired_transform

	result.origin = safe_position

	result.basis = (
		result.basis.orthonormalized()
	)

	return result
