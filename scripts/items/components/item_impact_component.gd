class_name ItemImpactComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal impact_detected(
	collider: Node,
	impact_speed: float
)

signal damage_dealt(
	target: Node,
	damage: int
)


# ==================================================
# REFERENCES
# ==================================================

@onready var body: RigidBody3D = get_parent() as RigidBody3D
@onready var pickup: ItemPickup = get_parent() as ItemPickup

@onready var break_component: ItemBreakComponent = get_parent().get_node_or_null("BreakComponent") as ItemBreakComponent

# ==================================================
# INTERNAL STATE
# ==================================================

var previous_speed: float = 0.0
var sound_cooldown: float = 0.0

var was_thrown: bool = false
var damage_consumed: bool = false

var thrower: Node3D


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not is_instance_valid(body):
		push_warning(
			"ItemImpactComponent requires a RigidBody3D parent."
		)

		set_physics_process(false)
		return

	if not is_instance_valid(pickup):
		push_warning(
			"ItemImpactComponent requires an ItemPickup."
		)

		set_physics_process(false)
		return

	body.body_entered.connect(on_body_entered)


# ==================================================
# UPDATE
# ==================================================

func _physics_process(delta: float) -> void:
	sound_cooldown = maxf(
		sound_cooldown - delta,
		0.0
	)

	previous_speed = body.linear_velocity.length()


# ==================================================
# THROW STATE
# ==================================================

func arm_throw(source: Node3D) -> void:
	was_thrown = true
	damage_consumed = false

	thrower = source

	previous_speed = body.linear_velocity.length()


func disarm_throw() -> void:
	was_thrown = false
	damage_consumed = true

	thrower = null


# ==================================================
# IMPACT
# ==================================================

func on_body_entered(collider: Node) -> void:
	if pickup.item_data == null:
		return

	if pickup.collected:
		return

	if is_instance_valid(break_component):
		if break_component.is_broken:
			return

	var impact_speed := maxf(
		previous_speed,
		body.linear_velocity.length()
	)

	# Apply damage.

	apply_impact_damage(collider, impact_speed)

	impact_detected.emit(
		collider,
		impact_speed
	)

	# Check destruction.

	if is_instance_valid(break_component):
		if break_component.try_break(impact_speed):
			return

	# Play normal impact sound.

	play_impact_sound(impact_speed)

# ==================================================
# IMPACT DAMAGE
# ==================================================

func apply_impact_damage(
	collider: Node,
	impact_speed: float
) -> void:

	if not was_thrown:
		return

	if damage_consumed:
		return

	if not is_instance_valid(collider):
		return

	if collider == thrower:
		return

	# Consume damage on the first collision.

	damage_consumed = true

	var data := pickup.item_data

	if not data.impact_damage_enabled:
		return

	if impact_speed < data.impact_damage_min_speed:
		return

	var target := find_damage_target(collider)

	if target == null:
		return

	var damage := calculate_impact_damage(impact_speed)

	if damage <= 0:
		return

	target.call_deferred("take_damage", damage)

	damage_dealt.emit(target, damage)


func find_damage_target(collider: Node) -> Node:
	var target: Node = collider

	while is_instance_valid(target):

		# Prevent friendly fire.

		if target is Player:
			return null

		if target == thrower:
			return null

		if target.has_method("take_damage"):
			return target

		target = target.get_parent()

	return null


func calculate_impact_damage(
	impact_speed: float
) -> int:

	var data := pickup.item_data

	if impact_speed < data.impact_damage_min_speed:
		return 0

	var speed_range := maxf(
		data.impact_damage_max_speed
		- data.impact_damage_min_speed,
		0.001
	)

	var intensity := clampf(
		(
			impact_speed
			- data.impact_damage_min_speed
		) / speed_range,
		0.0,
		1.0
	)

	return roundi(
		lerpf(
			float(data.impact_min_damage),
			float(data.impact_max_damage),
			intensity
		)
	)


# ==================================================
# IMPACT AUDIO
# ==================================================

func play_impact_sound(impact_speed: float) -> void:
	var data := pickup.item_data

	if data.impact_sound == null:
		return

	if sound_cooldown > 0.0:
		return

	if impact_speed < data.impact_min_speed:
		return

	var world := get_tree().current_scene

	if not is_instance_valid(world):
		return

	var intensity := clampf(
		impact_speed / 12.0,
		0.0,
		1.0
	)

	var volume_db := lerpf(
		-20.0,
		0.0,
		intensity
	)

	ItemAudio.play_world(
		world,
		data.impact_sound,
		body.global_position,
		volume_db
	)

	sound_cooldown = data.impact_sound_cooldown
