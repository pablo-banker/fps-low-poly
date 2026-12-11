extends RigidBody3D

@onready var audio: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var timer: Timer = $Timer

var has_played_sound: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	timer.timeout.connect(queue_free)

func _on_body_entered(_body: Node) -> void:
	if has_played_sound:
		return

	has_played_sound = true

	audio.pitch_scale = randf_range(0.85, 1.15)
	audio.play()
