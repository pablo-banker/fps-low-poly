extends CharacterBody3D


# ==================================================
# SIGNALS
# ==================================================

signal damaged(amount: float)
signal died


# ==================================================
# HIT FEEDBACK
# ==================================================

@export_category("Hit Feedback")

@export var hit_flash_duration: float = 0.08
@export var hit_flash_color: Color = Color.WHITE


# ==================================================
# REFERENCES
# ==================================================

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var health: HealthComponent = $Components/HealthComponent


# ==================================================
# INTERNAL STATE
# ==================================================

var material: StandardMaterial3D
var original_color: Color
var hit_tween: Tween


# ==================================================
# HEALTH PROPERTIES
# ==================================================

var current_health: float:
	get:
		return health.current_health


var max_health: float:
	get:
		return health.max_health


var is_dead: bool:
	get:
		return health.is_dead


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	setup_material()

	health.damaged.connect(on_damaged)
	health.died.connect(on_death)


func setup_material() -> void:
	var active_material = mesh.get_active_material(0)

	if not active_material is StandardMaterial3D:
		return

	material = active_material.duplicate() as StandardMaterial3D

	mesh.material_override = material

	original_color = material.albedo_color


# ==================================================
# HEALTH
# ==================================================

func take_damage(amount: float) -> void:
	health.take_damage(amount)


func heal(amount: float) -> void:
	health.heal(amount)


func get_health_ratio() -> float:
	return health.get_health_ratio()


# ==================================================
# HEALTH EVENTS
# ==================================================

func on_damaged(amount: float) -> void:
	damaged.emit(amount)

	play_hit_flash()

	print(
		"Enemy Health: ",
		current_health,
		" / ",
		max_health
	)


func on_death() -> void:
	died.emit()

	die()


# ==================================================
# DEATH
# ==================================================

func die() -> void:
	if hit_tween != null and hit_tween.is_valid():
		hit_tween.kill()

	queue_free()


# ==================================================
# HIT FEEDBACK
# ==================================================

func play_hit_flash() -> void:
	if not is_instance_valid(material):
		return

	if hit_tween != null and hit_tween.is_valid():
		hit_tween.kill()

	material.albedo_color = hit_flash_color

	hit_tween = create_tween()

	hit_tween.set_trans(Tween.TRANS_QUAD)
	hit_tween.set_ease(Tween.EASE_OUT)

	hit_tween.tween_property(
		material,
		"albedo_color",
		original_color,
		hit_flash_duration
	)
