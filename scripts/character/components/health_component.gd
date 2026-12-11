class_name HealthComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal healed(amount: float)
signal died


# ==================================================
# SETTINGS
# ==================================================

@export_category("Health")

@export_range(1.0, 10000.0, 1.0)
var max_health: float = 100.0


# ==================================================
# INTERNAL STATE
# ==================================================

var current_health: float

var is_dead: bool:
	get:
		return current_health <= 0.0


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	reset_health()


# ==================================================
# DAMAGE
# ==================================================

func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return

	var previous_health = current_health

	current_health = maxf(
		current_health - amount,
		0.0
	)

	var actual_damage = previous_health - current_health

	damaged.emit(actual_damage)

	health_changed.emit(
		current_health,
		max_health
	)

	if is_dead:
		died.emit()


# ==================================================
# HEAL
# ==================================================

func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return

	var previous_health = current_health

	current_health = minf(
		current_health + amount,
		max_health
	)

	var actual_healing = current_health - previous_health

	if actual_healing <= 0.0:
		return

	healed.emit(actual_healing)

	health_changed.emit(
		current_health,
		max_health
	)


# ==================================================
# RESET
# ==================================================

func reset_health() -> void:
	current_health = max_health

	health_changed.emit(
		current_health,
		max_health
	)


# ==================================================
# GETTERS
# ==================================================

func get_health_ratio() -> float:
	if max_health <= 0.0:
		return 0.0

	return current_health / max_health


func is_full_health() -> bool:
	return current_health >= max_health
