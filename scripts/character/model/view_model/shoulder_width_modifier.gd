@tool
class_name ShoulderWidthModifier
extends SkeletonModifier3D


@export_category("Shoulder Width")

@export var right_bone: String = "Clavicle_R"
@export var left_bone: String = "Clavicle_L"

@export_range(-0.1, 0.5, 0.001)
var extra_width: float = 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()

	if skeleton == null:
		return

	var right_id := skeleton.find_bone(right_bone)
	var left_id := skeleton.find_bone(left_bone)

	if right_id == -1 or left_id == -1:
		return

	if skeleton.get_bone_parent(right_id) != skeleton.get_bone_parent(left_id):
		return

	var right_rest := skeleton.get_bone_rest(right_id).origin
	var left_rest := skeleton.get_bone_rest(left_id).origin

	var direction := (right_rest - left_rest).normalized()
	var offset := direction * extra_width * 0.5

	skeleton.set_bone_pose_position(
		right_id,
		right_rest + offset
	)

	skeleton.set_bone_pose_position(
		left_id,
		left_rest - offset
	)


func get_snap_offset(bone_id: int) -> Vector3:
	var skeleton := get_skeleton()

	if skeleton == null or not active:
		return Vector3.ZERO

	var right_id := skeleton.find_bone(right_bone)
	var left_id := skeleton.find_bone(left_bone)

	if right_id == -1 or left_id == -1:
		return Vector3.ZERO

	var parent_id := skeleton.get_bone_parent(right_id)

	if parent_id != skeleton.get_bone_parent(left_id):
		return Vector3.ZERO

	var right_rest := skeleton.get_bone_rest(right_id).origin
	var left_rest := skeleton.get_bone_rest(left_id).origin

	var offset := (
		(right_rest - left_rest).normalized()
		* extra_width * 0.5 * influence
	)

	if parent_id != -1:
		offset = skeleton.get_bone_global_rest(
			parent_id
		).basis * offset

	var current_id := bone_id

	while current_id != -1:
		if current_id == right_id:
			return offset

		if current_id == left_id:
			return -offset

		current_id = skeleton.get_bone_parent(current_id)

	return Vector3.ZERO
