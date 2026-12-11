class_name HealthAudioComponent
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var health: HealthComponent

@onready var damage_sound: AudioStreamPlayer = $DamageSound
@onready var breathing_sound: AudioStreamPlayer = $BreathingSound
@onready var heartbeat_sound: AudioStreamPlayer = $HeartbeatSound


# ==================================================
# DAMAGE SOUND
# ==================================================

@export_category("Damage Sound")

@export var damage_volume_db: float = -8.0

@export var damage_pitch_min: float = 0.9
@export var damage_pitch_max: float = 1.1


# ==================================================
# BREATHING
# ==================================================

@export_category("Breathing")

@export_range(0.0, 1.0, 0.01)
var breathing_threshold: float = 0.50

@export var breathing_min_volume: float = -25.0
@export var breathing_max_volume: float = -8.0

@export var breathing_min_pitch: float = 0.9
@export var breathing_max_pitch: float = 1.4


# ==================================================
# HEARTBEAT
# ==================================================

@export_category("Heartbeat")

@export_range(0.0, 1.0, 0.01)
var heartbeat_threshold: float = 0.25

@export var heartbeat_min_volume: float = -25.0
@export var heartbeat_max_volume: float = -5.0

@export var heartbeat_min_pitch: float = 1.0
@export var heartbeat_max_pitch: float = 1.5


# ==================================================
# TRANSITION
# ==================================================

@export_category("Transition")

@export var transition_duration: float = 0.6
@export var silence_db: float = -60.0


# ==================================================
# INTERNAL STATE
# ==================================================

var breathing_tween: Tween
var heartbeat_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	breathing_sound.stop()
	heartbeat_sound.stop()

	breathing_sound.volume_db = silence_db
	heartbeat_sound.volume_db = silence_db

	if not is_instance_valid(health):
		push_warning(
			"HealthAudioComponent: Health not assigned."
		)
		return

	health.damaged.connect(on_damaged)
	health.health_changed.connect(on_health_changed)

	initialize.call_deferred()


func initialize() -> void:
	on_health_changed(
		health.current_health,
		health.max_health
	)


# ==================================================
# DAMAGE EVENT
# ==================================================

func on_damaged(_amount: float) -> void:
	if damage_sound.stream == null:
		return

	damage_sound.volume_db = damage_volume_db

	damage_sound.pitch_scale = randf_range(
		damage_pitch_min,
		damage_pitch_max
	)

	damage_sound.play()


# ==================================================
# HEALTH EVENT
# ==================================================

func on_health_changed(
	current: float,
	maximum: float
) -> void:

	var ratio: float = clampf(
		current / maxf(maximum, 1.0),
		0.0,
		1.0
	)

	if current <= 0.0:
		stop_health_effects()
		return

	update_breathing(ratio)
	update_heartbeat(ratio)


# ==================================================
# BREATHING
# ==================================================

func update_breathing(ratio: float) -> void:
	var active: bool = ratio <= breathing_threshold

	var intensity: float = get_intensity(
		ratio,
		breathing_threshold
	)

	var target_volume: float = lerpf(
		breathing_min_volume,
		breathing_max_volume,
		intensity
	)

	var target_pitch: float = lerpf(
		breathing_min_pitch,
		breathing_max_pitch,
		intensity
	)

	breathing_tween = animate_audio(
		breathing_sound,
		breathing_tween,
		active,
		target_volume,
		target_pitch
	)


# ==================================================
# HEARTBEAT
# ==================================================

func update_heartbeat(ratio: float) -> void:
	var active: bool = ratio <= heartbeat_threshold

	var intensity: float = get_intensity(
		ratio,
		heartbeat_threshold
	)

	var target_volume: float = lerpf(
		heartbeat_min_volume,
		heartbeat_max_volume,
		intensity
	)

	var target_pitch: float = lerpf(
		heartbeat_min_pitch,
		heartbeat_max_pitch,
		intensity
	)

	heartbeat_tween = animate_audio(
		heartbeat_sound,
		heartbeat_tween,
		active,
		target_volume,
		target_pitch
	)


# ==================================================
# AUDIO INTENSITY
# ==================================================

func get_intensity(
	ratio: float,
	threshold: float
) -> float:

	if threshold <= 0.0:
		return 0.0

	return clampf(
		1.0 - ratio / threshold,
		0.0,
		1.0
	)


# ==================================================
# AUDIO TRANSITION
# ==================================================

func animate_audio(
	player: AudioStreamPlayer,
	previous_tween: Tween,
	active: bool,
	target_volume: float,
	target_pitch: float
) -> Tween:

	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()

	if player.stream == null:
		return null

	if active:
		if not player.playing:
			player.volume_db = silence_db
			player.pitch_scale = target_pitch
			player.play()

	elif not player.playing:
		return null

	var final_volume: float = (
		target_volume if active else silence_db
	)

	var tween := create_tween()

	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		player,
		"volume_db",
		final_volume,
		transition_duration
	)

	tween.tween_property(
		player,
		"pitch_scale",
		target_pitch,
		transition_duration
	)

	if not active:
		tween.chain().tween_callback(player.stop)

	return tween


# ==================================================
# DEATH
# ==================================================

func stop_health_effects() -> void:
	if breathing_tween != null and breathing_tween.is_valid():
		breathing_tween.kill()

	if heartbeat_tween != null and heartbeat_tween.is_valid():
		heartbeat_tween.kill()

	breathing_sound.stop()
	heartbeat_sound.stop()

	breathing_sound.volume_db = silence_db
	heartbeat_sound.volume_db = silence_db
