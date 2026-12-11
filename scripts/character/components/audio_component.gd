extends Node
class_name PlayerAudioComponent

@export_category("References")
@export var player: CharacterBody3D
@export var footstep_sound: AudioStreamPlayer3D
@export var jump_sound: AudioStreamPlayer3D
@export var landing_sound: AudioStreamPlayer3D

@export_category("Footsteps")
@export var footstep_sounds: Array[AudioStream] = []

@export_category("Landing Sound")
@export var landing_min_volume: float = -18.0
@export var landing_max_volume: float = -4.0
@export var landing_max_speed: float = 15.0

var last_step_index: int = -1


func update_audio() -> void:
	handle_footsteps()


func handle_footsteps() -> void:
	var step_index = int(floor(
		(player.head_bob_time + PI / 2.0) / TAU
	))

	var new_step = step_index != last_step_index

	last_step_index = step_index

	if not player.is_on_floor():
		return

	if player.is_walking or player.is_crouching:
		return

	if player.get_real_velocity().length() < 0.1:
		return

	if new_step:
		play_footstep()


func play_footstep() -> void:
	if footstep_sounds.is_empty():
		return

	footstep_sound.stream = footstep_sounds.pick_random()
	footstep_sound.pitch_scale = randf_range(0.92, 1.08)
	footstep_sound.play()


func play_jump() -> void:
	jump_sound.pitch_scale = randf_range(0.95, 1.05)
	jump_sound.play()


func play_landing(fall_speed: float) -> void:
	var intensity = clampf(
		fall_speed / landing_max_speed,
		0.0,
		1.0
	)

	landing_sound.volume_db = lerpf(
		landing_min_volume,
		landing_max_volume,
		intensity
	)

	landing_sound.pitch_scale = randf_range(0.95, 1.05)
	landing_sound.play()
