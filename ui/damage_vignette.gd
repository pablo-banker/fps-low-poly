class_name DamageVignette
extends ColorRect


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var health_component: HealthComponent


# ==================================================
# DAMAGE FLASH
# ==================================================

@export_category("Damage Flash")

@export var flash_duration: float = 0.45
@export var min_flash_intensity: float = 0.25
@export var max_flash_intensity: float = 0.85
@export var damage_multiplier: float = 2.5


# ==================================================
# CRITICAL HEALTH
# ==================================================

@export_category("Critical Health")

@export_range(0.0, 1.0, 0.01)
var critical_threshold: float = 0.25

@export var critical_min_intensity: float = 0.20
@export var critical_max_intensity: float = 0.45
@export var critical_pulse_duration: float = 0.85

@export var recovery_duration: float = 0.5


# ==================================================
# DEATH
# ==================================================

@export_category("Death")

@export var death_intensity: float = 0.7
@export var death_duration: float = 0.8


# ==================================================
# INTERNAL STATE
# ==================================================

enum HealthState {
	NORMAL,
	CRITICAL,
	DEAD
}

var current_state: HealthState = HealthState.NORMAL

var vignette_material: ShaderMaterial

var flash_intensity: float = 0.0
var ambient_intensity: float = 0.0

var flash_tween: Tween
var ambient_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not material is ShaderMaterial:
		push_warning("DamageVignette: ShaderMaterial missing.")
		return

	vignette_material = material.duplicate() as ShaderMaterial
	material = vignette_material

	update_shader()

	if not is_instance_valid(health_component):
		push_warning("DamageVignette: HealthComponent missing.")
		return

	health_component.damaged.connect(on_damaged)

	health_component.health_changed.connect(
		on_health_changed
	)

	initialize_health.call_deferred()


func initialize_health() -> void:
	on_health_changed(
		health_component.current_health,
		health_component.max_health
	)


# ==================================================
# DAMAGE EVENT
# ==================================================

func on_damaged(amount: float) -> void:
	var damage_ratio: float = amount / maxf(
		health_component.max_health,
		1.0
	)

	var intensity: float = clampf(
		damage_ratio * damage_multiplier,
		min_flash_intensity,
		max_flash_intensity
	)

	play_damage_flash(intensity)


# ==================================================
# DAMAGE FLASH
# ==================================================

func play_damage_flash(intensity: float) -> void:
	if flash_tween != null and flash_tween.is_valid():
		flash_tween.kill()

	set_flash_intensity(
		maxf(flash_intensity, intensity)
	)

	flash_tween = create_tween()

	flash_tween.set_trans(Tween.TRANS_QUAD)
	flash_tween.set_ease(Tween.EASE_OUT)

	flash_tween.tween_method(
		set_flash_intensity,
		flash_intensity,
		0.0,
		flash_duration
	)


# ==================================================
# HEALTH STATE
# ==================================================

func on_health_changed(
	current: float,
	maximum: float
) -> void:

	var ratio: float = current / maxf(maximum, 1.0)

	var next_state: HealthState = HealthState.NORMAL

	if current <= 0.0:
		next_state = HealthState.DEAD

	elif ratio <= critical_threshold:
		next_state = HealthState.CRITICAL

	if current_state == next_state:
		return

	current_state = next_state

	stop_ambient_tween()

	match current_state:

		HealthState.NORMAL:
			fade_ambient(0.0, recovery_duration)

		HealthState.CRITICAL:
			start_critical_effect()

		HealthState.DEAD:
			fade_ambient(
				death_intensity,
				death_duration
			)


# ==================================================
# CRITICAL EFFECT
# ==================================================

func start_critical_effect() -> void:
	ambient_tween = create_tween()

	ambient_tween.set_trans(Tween.TRANS_SINE)
	ambient_tween.set_ease(Tween.EASE_IN_OUT)

	ambient_tween.tween_method(
		set_ambient_intensity,
		ambient_intensity,
		critical_min_intensity,
		critical_pulse_duration
	)

	ambient_tween.tween_callback(
		start_critical_pulse
	)


func start_critical_pulse() -> void:
	if current_state != HealthState.CRITICAL:
		return

	ambient_tween = create_tween()
	ambient_tween.set_loops()

	ambient_tween.set_trans(Tween.TRANS_SINE)
	ambient_tween.set_ease(Tween.EASE_IN_OUT)

	ambient_tween.tween_method(
		set_ambient_intensity,
		critical_min_intensity,
		critical_max_intensity,
		critical_pulse_duration
	)

	ambient_tween.tween_method(
		set_ambient_intensity,
		critical_max_intensity,
		critical_min_intensity,
		critical_pulse_duration
	)


# ==================================================
# AMBIENT TRANSITION
# ==================================================

func fade_ambient(
	target: float,
	duration: float
) -> void:

	ambient_tween = create_tween()

	ambient_tween.set_trans(Tween.TRANS_SINE)
	ambient_tween.set_ease(Tween.EASE_OUT)

	ambient_tween.tween_method(
		set_ambient_intensity,
		ambient_intensity,
		target,
		duration
	)


func stop_ambient_tween() -> void:
	if ambient_tween != null and ambient_tween.is_valid():
		ambient_tween.kill()


# ==================================================
# SHADER CONTROL
# ==================================================

func set_flash_intensity(value: float) -> void:
	flash_intensity = value
	update_shader()


func set_ambient_intensity(value: float) -> void:
	ambient_intensity = value
	update_shader()


func update_shader() -> void:
	if not is_instance_valid(vignette_material):
		return

	var final_intensity: float = clampf(
		maxf(flash_intensity, ambient_intensity),
		0.0,
		1.0
	)

	vignette_material.set_shader_parameter(
		"intensity",
		final_intensity
	)
