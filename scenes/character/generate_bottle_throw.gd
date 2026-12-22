@tool
extends EditorScript

const LIBRARY = &"throw_bottle"
const ANIMATION_NAME = &"throw_generated"

const DURATION = 0.85
const RELEASE_TIME = 0.42

const TIMES = [
	0.00,
	0.16,
	0.32,
	0.42,
	0.58,
	0.85
]


func _run() -> void:
	var selected = EditorInterface.get_selection().get_selected_nodes()

	if selected.is_empty():
		push_warning("Select the AnimationPlayer.")
		return

	var player = selected[0] as AnimationPlayer

	if player == null:
		push_warning("Select the AnimationPlayer.")
		return

	if not player.has_animation("throw_bottle/base_pose"):
		push_warning("Bottle base pose not found.")
		return

	if not player.has_animation("unarmed/base_pose"):
		push_warning("Unarmed base pose not found.")
		return

	var root = player.get_node(player.root_node)

	var pivot = root.get_node("ItemPivot") as Node3D
	var hand = root.get_node("HandTarget_R") as Node3D
	var grip = hand.get("grip") as Node3D

	if not is_instance_valid(grip):
		push_warning("Assign the bottle Grip_R first.")
		return

	if not pivot.is_ancestor_of(grip):
		push_warning("Grip_R must be inside ItemPivot.")
		return

	var grip_offset = (
		pivot.global_transform.affine_inverse()
		* grip.global_transform
	)

	var start_pose = read_pose(
		player.get_animation("throw_bottle/base_pose")
	)

	var end_pose = read_pose(
		player.get_animation("unarmed/base_pose")
	)

	var frames = build_frames(
		start_pose,
		end_pose,
		pivot,
		hand,
		grip_offset
	)

	var animation = Animation.new()

	animation.length = DURATION
	animation.loop_mode = Animation.LOOP_NONE
	animation.step = 0.01

	create_tracks(animation, frames)
	create_throw_event(animation)
	create_visibility_track(animation)

	var library = player.get_animation_library(LIBRARY)

	if library.has_animation(ANIMATION_NAME):
		library.remove_animation(ANIMATION_NAME)

	library.add_animation(
		ANIMATION_NAME,
		animation
	)

	EditorInterface.mark_scene_as_unsaved()

	print("==============================")
	print("Bottle throw generated!")
	print("Animation: throw_bottle/throw_generated")
	print("Duration: ", animation.length)
	print("Tracks: ", animation.get_track_count())
	print("==============================")


# ==================================================
# READ BASE POSES
# ==================================================

func read_pose(animation: Animation) -> Dictionary:
	var pose: Dictionary = {}

	for i in range(animation.get_track_count()):

		if animation.track_get_type(i) != Animation.TYPE_VALUE:
			continue

		if animation.track_get_key_count(i) == 0:
			continue

		var path = String(animation.track_get_path(i))

		pose[path] = animation.track_get_key_value(i, 0)

	return pose


# ==================================================
# BUILD POSES
# ==================================================

func build_frames(
	start: Dictionary,
	finish: Dictionary,
	pivot: Node3D,
	hand: Node3D,
	grip_offset: Transform3D
) -> Array[Dictionary]:

	var frames: Array[Dictionary] = []

	var pivot_position: Vector3 = start["ItemPivot:position"]
	var pivot_rotation: Vector3 = start["ItemPivot:rotation"]

	var left_position: Vector3 = start["HandTarget_L:position"]
	var left_rotation: Vector3 = start["HandTarget_L:rotation"]

	var right_elbow: Vector3 = start["ElbowTarget_R:position"]
	var right_clavicle: Vector3 = start["ClavicleTarget_R:rotation"]


	# ==================================================
	# FRAME 01 - BASE POSE
	# ==================================================

	var f0 = start.duplicate()

	frames.append(f0)


	# ==================================================
	# FRAME 02 - ANTICIPATION
	# ==================================================

	var f1 = start.duplicate()

	f1["ItemPivot:position"] = (
		pivot_position + Vector3(0.08, 0.12, -0.08)
	)

	f1["ItemPivot:rotation"] = (
		pivot_rotation + radians(Vector3(0, -8, -10))
	)

	f1["HandTarget_L:position"] = (
		left_position + Vector3(-0.03, 0.04, 0.02)
	)

	f1["HandTarget_L:rotation"] = (
		left_rotation + radians(Vector3(5, 0, 5))
	)

	f1["ElbowTarget_R:position"] = (
		right_elbow + Vector3(0.08, 0.06, -0.05)
	)

	set_fingers(f1, "L", [0.4, 0.26, 0.30, 0.35, 0.40])

	frames.append(f1)


	# ==================================================
	# FRAME 03 - WIND UP
	# ==================================================

	var f2 = f1.duplicate()

	f2["ItemPivot:position"] = (
		pivot_position + Vector3(0.18, 0.33, -0.18)
	)

	f2["ItemPivot:rotation"] = (
		pivot_rotation + radians(Vector3(5, -15, -28))
	)

	f2["HandTarget_L:position"] = (
		left_position + Vector3(-0.08, 0.08, 0.03)
	)

	f2["ElbowTarget_R:position"] = (
		right_elbow + Vector3(0.18, 0.14, -0.10)
	)

	f2["ClavicleTarget_R:rotation"] = (
		right_clavicle + radians(Vector3(0, 10, 5))
	)

	set_fingers(f2, "L", [0.3, 0.18, 0.22, 0.27, 0.32])

	frames.append(f2)


	# ==================================================
	# FRAME 04 - RELEASE
	# ==================================================

	var f3 = f2.duplicate()

	f3["ItemPivot:position"] = (
		pivot_position + Vector3(-0.15, 0.24, -0.04)
	)

	f3["ItemPivot:rotation"] = (
		pivot_rotation + radians(Vector3(0, 5, 18))
	)

	var release_transform = calculate_hand_transform(
		pivot,
		hand,
		grip_offset,
		f3["ItemPivot:position"],
		f3["ItemPivot:rotation"]
	)

	f3["HandTarget_R:position"] = release_transform.origin

	f3["HandTarget_R:rotation"] = (
		release_transform.basis.orthonormalized().get_euler(
			hand.rotation_order
		)
	)

	f3["HandTarget_R:grip_weight"] = 0.0

	f3["ElbowTarget_R:position"] = (
		right_elbow + Vector3(-0.15, 0.10, -0.03)
	)

	set_fingers(f3, "R", [0.05, 0.05, 0.08, 0.10, 0.12])

	frames.append(f3)


	# ==================================================
	# FRAME 05 - FOLLOW THROUGH
	# ==================================================

	var f4 = f3.duplicate()

	f4["HandTarget_R:position"] = (
		release_transform.origin
		+ Vector3(-0.08, -0.12, 0.02)
	)

	f4["HandTarget_R:rotation"] = (
		Vector3(f3["HandTarget_R:rotation"])
		+ radians(Vector3(5, 5, 15))
	)

	f4["HandTarget_L:position"] = (
		left_position + Vector3(0.02, -0.04, 0)
	)

	set_fingers(f4, "R", [0.18, 0.12, 0.15, 0.18, 0.20])
	set_fingers(f4, "L", [0.4, 0.28, 0.33, 0.38, 0.42])

	frames.append(f4)


	# ==================================================
	# FRAME 06 - UNARMED BASE POSE
	# ==================================================

	var f5 = start.duplicate()

	for path in finish:
		f5[path] = finish[path]

	f5["HandTarget_R:grip_weight"] = 0.0
	f5["HandTarget_L:grip_weight"] = 0.0

	frames.append(f5)


	# Match the free hand to the grip before release.

	for i in range(1, 3):

		var frame = frames[i]

		var matched_transform = calculate_hand_transform(
			pivot,
			hand,
			grip_offset,
			frame["ItemPivot:position"],
			frame["ItemPivot:rotation"]
		)

		frame["HandTarget_R:position"] = matched_transform.origin

		frame["HandTarget_R:rotation"] = (
			matched_transform.basis.orthonormalized().get_euler(
				hand.rotation_order
			)
		)

	return frames


# ==================================================
# GRIP TRANSFORM
# ==================================================

func calculate_hand_transform(
	pivot: Node3D,
	hand: Node3D,
	grip_offset: Transform3D,
	pivot_position: Vector3,
	pivot_rotation: Vector3
) -> Transform3D:

	var pivot_parent = pivot.get_parent() as Node3D
	var hand_parent = hand.get_parent() as Node3D

	var basis = (
		Basis.from_euler(
			pivot_rotation,
			pivot.rotation_order
		)
		* Basis.from_scale(pivot.scale)
	)

	var pivot_local = Transform3D(
		basis,
		pivot_position
	)

	var grip_global = (
		pivot_parent.global_transform
		* pivot_local
		* grip_offset
	)

	return (
		hand_parent.global_transform.affine_inverse()
		* grip_global
	)


# ==================================================
# FINGERS
# ==================================================

func set_fingers(
	pose: Dictionary,
	side: String,
	values: Array
) -> void:

	var fingers = [
		"thumb_curl",
		"index_curl",
		"middle_curl",
		"ring_curl",
		"pinky_curl"
	]

	for i in range(fingers.size()):

		var path = (
			"Skeleton3D/FingerController_"
			+ side
			+ ":"
			+ fingers[i]
		)

		pose[path] = values[i]


func radians(value: Vector3) -> Vector3:
	return value * PI / 180.0


# ==================================================
# CREATE ANIMATION TRACKS
# ==================================================

func create_tracks(
	animation: Animation,
	frames: Array[Dictionary]
) -> void:

	for path in frames[0]:

		var track = animation.add_track(
			Animation.TYPE_VALUE
		)

		animation.track_set_path(
			track,
			NodePath(path)
		)

		if path.ends_with(":grip_weight"):

			animation.value_track_set_update_mode(
				track,
				Animation.UPDATE_DISCRETE
			)

		elif path.ends_with(":position") \
			or path.ends_with(":rotation"):

			animation.track_set_interpolation_type(
				track,
				Animation.INTERPOLATION_CUBIC
			)

		else:

			animation.track_set_interpolation_type(
				track,
				Animation.INTERPOLATION_LINEAR
			)

		for i in range(frames.size()):

			animation.track_insert_key(
				track,
				TIMES[i],
				frames[i][path]
			)
			
# ==================================================
# THROW EVENT
# ==================================================

func create_throw_event(animation: Animation) -> void:

	var track = animation.add_track(
		Animation.TYPE_METHOD
	)

	animation.track_set_path(track, NodePath("."))

	animation.track_insert_key(
		track,
		0.32,
		{
			"method": &"notify_item_throw_aim",
			"args": []
		}
	)

	animation.track_insert_key(
		track,
		0.42,
		{
			"method": &"notify_item_throw",
			"args": []
		}
	)

# ==================================================
# BOTTLE VISIBILITY
# ==================================================

func create_visibility_track(animation: Animation) -> void:

	var track = animation.add_track(Animation.TYPE_VALUE)

	animation.track_set_path(
		track,
		NodePath("ItemPivot:visible")
	)

	animation.value_track_set_update_mode(
		track,
		Animation.UPDATE_DISCRETE
	)

	animation.track_insert_key(track, 0.0, true)
	animation.track_insert_key(track, RELEASE_TIME, false)
