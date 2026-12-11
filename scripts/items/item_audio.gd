class_name ItemAudio
extends RefCounted


# ==================================================
# LOCAL AUDIO
# ==================================================

static func play_local(
	parent: Node,
	stream: AudioStream,
	volume_db: float = 0.0
) -> void:

	if stream == null:
		return

	if not is_instance_valid(parent):
		return

	var audio := AudioStreamPlayer.new()

	audio.stream = stream
	audio.volume_db = volume_db
	audio.pitch_scale = randf_range(0.95, 1.05)

	parent.add_child(audio)

	audio.finished.connect(audio.queue_free)

	audio.play()


# ==================================================
# WORLD AUDIO
# ==================================================

static func play_world(
	parent: Node,
	stream: AudioStream,
	world_position: Vector3,
	volume_db: float = 0.0
) -> void:

	if stream == null:
		return

	if not is_instance_valid(parent):
		return

	var audio := AudioStreamPlayer3D.new()

	audio.stream = stream
	audio.volume_db = volume_db
	audio.pitch_scale = randf_range(0.9, 1.1)

	audio.unit_size = 3.0
	audio.max_distance = 30.0

	parent.add_child(audio)

	audio.global_position = world_position

	audio.finished.connect(audio.queue_free)

	audio.play()
