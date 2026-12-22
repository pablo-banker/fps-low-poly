@tool
extends EditorScript

const ANIMATION_PATHS = [
	"throw_bottle/base_pose",
	"unarmed/base_pose"
]


func _run() -> void:
	var selected_nodes = EditorInterface.get_selection().get_selected_nodes()

	if selected_nodes.is_empty():
		push_warning("Selecione o AnimationPlayer.")
		return

	var player = selected_nodes[0] as AnimationPlayer

	if player == null:
		push_warning("O node selecionado não é um AnimationPlayer.")
		return

	for animation_path in ANIMATION_PATHS:
		export_animation(player, animation_path)


func export_animation(
	player: AnimationPlayer,
	animation_path: String
) -> void:

	if not player.has_animation(animation_path):
		push_warning("Animation not found: " + animation_path)
		return

	var animation = player.get_animation(animation_path)

	print("\n========================================")
	print("ANIMATION: ", animation_path)
	print("LENGTH: ", animation.length)
	print("TRACK COUNT: ", animation.get_track_count())
	print("========================================")

	for track_index in range(animation.get_track_count()):

		print("\nTRACK: ", animation.track_get_path(track_index))
		print("TYPE: ", animation.track_get_type(track_index))
		print("INTERPOLATION: ", animation.track_get_interpolation_type(track_index))

		for key_index in range(animation.track_get_key_count(track_index)):

			var time = animation.track_get_key_time(
				track_index,
				key_index
			)

			var value = animation.track_get_key_value(
				track_index,
				key_index
			)

			var transition = animation.track_get_key_transition(
				track_index,
				key_index
			)

			print(
				"  Time: ", time,
				" | Value: ", var_to_str(value),
				" | Easing: ", transition
			)

	print("\n========== END ANIMATION ==========\n")
