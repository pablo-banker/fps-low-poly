class_name ItemBreakComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal broken(world_position: Vector3)


# ==================================================
# REFERENCES
# ==================================================

@onready var body: RigidBody3D = (
	get_parent() as RigidBody3D
)

@onready var pickup: ItemPickup = (
	get_parent() as ItemPickup
)


# ==================================================
# INTERNAL STATE
# ==================================================

var is_broken: bool = false


# ==================================================
# BREAK VALIDATION
# ==================================================

func try_break(impact_speed: float) -> bool:
	if is_broken:
		return false

	if not is_instance_valid(body):
		return false

	if not is_instance_valid(pickup):
		return false

	if pickup.collected:
		return false

	var data := pickup.item_data

	if data == null:
		return false

	if not data.breakable:
		return false

	if impact_speed < data.break_min_speed:
		return false

	is_broken = true
	pickup.interaction_enabled = false

	break_item.call_deferred()

	return true


# ==================================================
# DESTRUCTION
# ==================================================

func break_item() -> void:
	if not is_instance_valid(body):
		return

	var data := pickup.item_data
	var world := get_tree().current_scene

	if not is_instance_valid(world):
		body.queue_free()
		return

	var spawn_transform := body.global_transform
	var inherited_velocity := body.linear_velocity

	body.hide()

	body.collision_layer = 0
	body.collision_mask = 0

	# Play destruction sound.

	ItemAudio.play_world(
		world,
		data.break_sound,
		spawn_transform.origin
	)

	# Spawn fragments.

	if data.break_scene != null:
		spawn_fragments(
			world,
			data,
			spawn_transform,
			inherited_velocity
		)

	broken.emit(spawn_transform.origin)

	body.queue_free()


# ==================================================
# FRAGMENTS
# ==================================================

func spawn_fragments(
	world: Node,
	data: ItemData,
	spawn_transform: Transform3D,
	inherited_velocity: Vector3
) -> void:

	var instance := data.break_scene.instantiate()
	var fragments := instance as Node3D

	if fragments == null:
		instance.free()
		return

	world.add_child(fragments)

	fragments.global_transform = spawn_transform

	var rigid_bodies := fragments.find_children(
		"*",
		"RigidBody3D",
		true,
		false
	)

	for child in rigid_bodies:

		var fragment := child as RigidBody3D

		if fragment == null:
			continue

		var direction := (
			fragment.global_position
			- spawn_transform.origin
		).normalized()

		direction = (
			direction * 0.6
			+ random_direction() * 1.2
			+ Vector3.UP * 0.8
		).normalized()

		fragment.freeze = false
		fragment.sleeping = false

		fragment.linear_velocity = (
			direction
			* data.fragment_speed
			* randf_range(0.5, 1.5)
			+ inherited_velocity * 0.15
		)

		fragment.angular_velocity = (
			random_direction()
			* data.fragment_spin
			* randf_range(0.7, 1.5)
		)

	# Cleanup.

	var timer := get_tree().create_timer(
		maxf(data.fragment_lifetime, 0.1)
	)

	timer.timeout.connect(fragments.queue_free)


# ==================================================
# UTILITIES
# ==================================================

func random_direction() -> Vector3:
	return Vector3(
		randf_range(-1.0, 1.0),
		randf_range(-1.0, 1.0),
		randf_range(-1.0, 1.0)
	).normalized()
