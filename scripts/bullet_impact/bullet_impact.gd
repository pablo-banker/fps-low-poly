extends Node3D

@export_category("Audio")
@export var impact_sounds: Array[AudioStream] = []


@onready var decal: Decal = $Decal
@onready var timer: Timer = $Timer
@onready var debris: GPUParticles3D = $Debris
@onready var dust: GPUParticles3D = $Dust
@onready var impact_sound: AudioStreamPlayer3D = $ImpactSound



func _ready() -> void:
	timer.timeout.connect(queue_free)

	decal.rotation.y = randf_range(0.0, TAU)


func play() -> void:
	debris.restart()
	debris.emitting = true

	dust.restart()
	dust.emitting = true

	play_impact_sound()
	
	
func play_impact_sound() -> void:
	if not impact_sounds.is_empty():
		impact_sound.stream = impact_sounds.pick_random()

	if impact_sound.stream == null:
		return

	impact_sound.pitch_scale = randf_range(0.9, 1.1)
	impact_sound.play()
