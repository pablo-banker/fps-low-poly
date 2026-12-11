extends Node
class_name PlayerMovementComponent

signal jumped
signal landed(fall_speed: float)

@export_category("References")
@export var player: CharacterBody3D
@export var head: Node3D
@export var collision: CollisionShape3D
@export var crouch_check: ShapeCast3D

@export_category("Movement")
@export var normal_speed: float = 5.0
@export var walk_speed: float = 2.5
@export var jump_velocity: float = 4.5

@export_category("Movement Smoothing")
@export var acceleration: float = 25.0
@export var deceleration: float = 35.0
@export var counter_acceleration: float = 50.0

@export_category("Air Movement")
@export var air_control: float = 2.0
@export var air_friction: float = 0.0

@export_category("Jump Physics")
@export var jump_gravity_multiplier: float = 1.0
@export var fall_gravity_multiplier: float = 1.6
@export var max_fall_speed: float = 25.0

@export_category("Crouch")
@export var crouch_speed: float = 1.8
@export var crouch_height: float = 1.1
@export var standing_height: float = 1.8

@export var crouch_head_height: float = 0.95
@export var standing_head_height: float = 1.6
@export var crouch_transition_speed: float = 10.0

@export_category("Landing")
@export var landing_min_speed: float = 2.0


var is_walking: bool = false
var is_crouching: bool = false

var local_velocity: Vector3 = Vector3.ZERO
var local_acceleration: Vector3 = Vector3.ZERO
var previous_velocity: Vector3 = Vector3.ZERO

var horizontal_speed: float = 0.0
var movement_weight: float = 0.0

var was_on_floor: bool = false
var fall_velocity: float = 0.0

var input_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	collision.shape = collision.shape.duplicate()


# UPDATE

func update_movement(delta: float) -> void:
	if player.is_dead:
		return
	
	was_on_floor = player.is_on_floor()

	update_input()
	handle_gravity(delta)
	handle_crouch(delta)

	is_walking = Input.is_action_pressed("walk")


func post_movement(delta: float) -> void:
	update_movement_data(delta)
	handle_landing()

func prepare_physics() -> void:
	fall_velocity = player.velocity.y


func update_input() -> void:
	input_direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)


func has_movement_input() -> bool:
	return input_direction.length_squared() > 0.001


# GRAVITY

func handle_gravity(delta: float) -> void:
	if player.is_on_floor():
		return

	var gravity_multiplier = jump_gravity_multiplier

	if player.velocity.y < 0.0:
		gravity_multiplier = fall_gravity_multiplier

	player.velocity += (
		player.get_gravity()
		* gravity_multiplier
		* delta
	)

	player.velocity.y = maxf(
		player.velocity.y,
		-max_fall_speed
	)


# JUMP

func handle_jump() -> void:
	if is_crouching:
		return

	if Input.is_action_just_pressed("jump") \
		and player.is_on_floor():

		player.velocity.y = jump_velocity

		jumped.emit()


# MOVEMENT

func handle_movement(
	delta: float,
	speed: float
) -> void:

	var direction = player.global_transform.basis * Vector3(
		input_direction.x,
		0.0,
		input_direction.y
	)

	var current_velocity = Vector2(
		player.velocity.x,
		player.velocity.z
	)

	var target_velocity = Vector2(
		direction.x,
		direction.z
	) * speed

	if player.is_on_floor():

		var rate: float = acceleration

		if not has_movement_input():
			rate = deceleration

		elif current_velocity.dot(target_velocity) < 0.0:
			rate = counter_acceleration

		current_velocity = current_velocity.lerp(
			target_velocity,
			1.0 - exp(-rate * delta)
		)

		if not has_movement_input():
			if current_velocity.length() < 0.05:
				current_velocity = Vector2.ZERO

	else:

		if has_movement_input():
			current_velocity = current_velocity.lerp(
				target_velocity,
				1.0 - exp(-air_control * delta)
			)

		else:
			current_velocity = current_velocity.move_toward(
				Vector2.ZERO,
				air_friction * delta
			)

	player.velocity.x = current_velocity.x
	player.velocity.z = current_velocity.y

# CROUCH

func handle_crouch(delta: float) -> void:
	if Input.is_action_pressed("crouch"):
		is_crouching = true

	elif is_crouching:
		crouch_check.force_shapecast_update()

		if not crouch_check.is_colliding():
			is_crouching = false

	var target_height: float = standing_height
	var target_head: float = standing_head_height

	if is_crouching:
		target_height = crouch_height
		target_head = crouch_head_height

	var weight = 1.0 - exp(
		-crouch_transition_speed * delta
	)

	var shape := collision.shape as CapsuleShape3D

	shape.height = lerpf(
		shape.height,
		target_height,
		weight
	)

	collision.position.y = shape.height / 2.0

	head.position.y = lerpf(
		head.position.y,
		target_head,
		weight
	)


# LANDING

func handle_landing() -> void:
	if not was_on_floor and player.is_on_floor():

		if fall_velocity < -landing_min_speed:
			landed.emit(absf(fall_velocity))


# MOVEMENT DATA

func update_movement_data(delta: float) -> void:
	var real_velocity = player.get_real_velocity()

	var world_acceleration = (
		real_velocity - previous_velocity
	) / maxf(delta, 0.0001)

	var inverse_basis = (
		player.global_transform.basis.inverse()
	)

	local_velocity = inverse_basis * real_velocity

	local_acceleration = (
		inverse_basis * world_acceleration
	)

	horizontal_speed = Vector2(
		local_velocity.x,
		local_velocity.z
	).length()

	movement_weight = clampf(
		horizontal_speed / maxf(normal_speed, 0.001),
		0.0,
		1.0
	)

	previous_velocity = real_velocity
