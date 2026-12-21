@tool
class_name BoneSnapMarker
extends Marker3D


@export var snap_skeleton: Skeleton3D
@export var snap_bone_name: String = ""

@export_tool_button("Snap to Bone")
var snap_to_bone_action: Callable:
	get:
		return snap_to_bone


func snap_to_bone() -> void:
	var skeleton := snap_skeleton

	if skeleton == null:
		skeleton = get_parent().get_node_or_null(
			"Skeleton3D"
		) as Skeleton3D

	if skeleton == null:
		push_warning("Skeleton3D not found.")
		return

	var bone_id := skeleton.find_bone(snap_bone_name)

	if bone_id == -1:
		push_warning("Bone not found: " + snap_bone_name)
		return

	var rest_position := skeleton.get_bone_global_rest(
		bone_id
	).origin

	for child in skeleton.get_children():
		if child is ShoulderWidthModifier:
			rest_position += child.get_snap_offset(bone_id)
			break

	var bone_position := skeleton.to_global(rest_position)

	var undo_redo := EditorInterface.get_editor_undo_redo()

	undo_redo.create_action("Snap Marker to Bone")
	undo_redo.add_do_property(
		self, "global_position", bone_position
	)
	undo_redo.add_undo_property(
		self, "global_position", global_position
	)
	undo_redo.commit_action()
