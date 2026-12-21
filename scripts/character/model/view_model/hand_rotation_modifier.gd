@tool
class_name HandRotationModifier
extends SkeletonModifier3D

@export_category("Hand Rotation")
@export var bone_name: String = "Hand_R"
@export var target: Node3D
@export var rotation_offset: Vector3 = Vector3.ZERO

@export_tool_button("Calculate Offset")
var calculate_offset_action: Callable:
	get:
		return calculate_offset


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()

	if skeleton == null or target == null:
		return

	var bone_id := skeleton.find_bone(bone_name)

	if bone_id == -1:
		return

	var target_basis := (
		skeleton.global_basis.inverse()
		* target.global_basis
	).orthonormalized()

	target_basis *= Basis.from_euler(
		rotation_offset * (PI / 180.0)
	)

	var parent_id := skeleton.get_bone_parent(bone_id)

	if parent_id != -1:
		var parent_basis := skeleton.get_bone_global_pose(
			parent_id
		).basis

		target_basis = (
			parent_basis.inverse() * target_basis
		).orthonormalized()

	skeleton.set_bone_pose_rotation(
		bone_id,
		target_basis.get_rotation_quaternion()
	)


func calculate_offset() -> void:
	var skeleton := get_skeleton()

	if skeleton == null or target == null:
		return

	var bone_id := skeleton.find_bone(bone_name)

	if bone_id == -1:
		return

	var bone_basis := skeleton.get_bone_global_rest(
		bone_id
	).basis.orthonormalized()

	var target_basis := (
		skeleton.global_basis.inverse()
		* target.global_basis
	).orthonormalized()

	var new_offset := (
		target_basis.inverse() * bone_basis
	).get_euler() * (180.0 / PI)

	var undo_redo := EditorInterface.get_editor_undo_redo()

	undo_redo.create_action("Calculate Rotation Offset")
	undo_redo.add_do_property(self, "rotation_offset", new_offset)
	undo_redo.add_undo_property(self, "rotation_offset", rotation_offset)
	undo_redo.commit_action()
