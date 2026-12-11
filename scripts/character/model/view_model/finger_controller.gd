@tool
class_name FingerController
extends SkeletonModifier3D


# ==================================================
# SETTINGS
# ==================================================

@export_enum("R", "L") var side: String = "R"


# ==================================================
# FINGER CURL
# ==================================================

@export_category("Finger Curl")

@export_range(0.0, 1.0, 0.01)
var thumb_curl: float = 0.0

@export_range(0.0, 1.0, 0.01)
var index_curl: float = 0.0

@export_range(0.0, 1.0, 0.01)
var middle_curl: float = 0.0

@export_range(0.0, 1.0, 0.01)
var ring_curl: float = 0.0

@export_range(0.0, 1.0, 0.01)
var pinky_curl: float = 0.0


# ==================================================
# THUMB
# ==================================================

@export_category("Thumb Rotations")

@export var thumb_01_rotation: Vector3 = Vector3.ZERO
@export var thumb_02_rotation: Vector3 = Vector3.ZERO
@export var thumb_03_rotation: Vector3 = Vector3.ZERO


# ==================================================
# INDEX
# ==================================================

@export_category("Index Rotations")

@export var index_01_rotation: Vector3 = Vector3.ZERO
@export var index_02_rotation: Vector3 = Vector3.ZERO
@export var index_03_rotation: Vector3 = Vector3.ZERO


# ==================================================
# MIDDLE
# ==================================================

@export_category("Middle Rotations")

@export var middle_01_rotation: Vector3 = Vector3.ZERO
@export var middle_02_rotation: Vector3 = Vector3.ZERO
@export var middle_03_rotation: Vector3 = Vector3.ZERO


# ==================================================
# RING
# ==================================================

@export_category("Ring Rotations")

@export var ring_01_rotation: Vector3 = Vector3.ZERO
@export var ring_02_rotation: Vector3 = Vector3.ZERO
@export var ring_03_rotation: Vector3 = Vector3.ZERO


# ==================================================
# PINKY
# ==================================================

@export_category("Pinky Rotations")

@export var pinky_01_rotation: Vector3 = Vector3.ZERO
@export var pinky_02_rotation: Vector3 = Vector3.ZERO
@export var pinky_03_rotation: Vector3 = Vector3.ZERO


# ==================================================
# MODIFIER
# ==================================================

func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()

	if skeleton == null:
		return

	apply_finger(
		skeleton,
		"Thumb",
		thumb_curl,
		thumb_01_rotation,
		thumb_02_rotation,
		thumb_03_rotation
	)

	apply_finger(
		skeleton,
		"Index",
		index_curl,
		index_01_rotation,
		index_02_rotation,
		index_03_rotation
	)

	apply_finger(
		skeleton,
		"Middle",
		middle_curl,
		middle_01_rotation,
		middle_02_rotation,
		middle_03_rotation
	)

	apply_finger(
		skeleton,
		"Ring",
		ring_curl,
		ring_01_rotation,
		ring_02_rotation,
		ring_03_rotation
	)

	apply_finger(
		skeleton,
		"Pinky",
		pinky_curl,
		pinky_01_rotation,
		pinky_02_rotation,
		pinky_03_rotation
	)


# ==================================================
# FINGER CONTROL
# ==================================================

func apply_finger(
	skeleton: Skeleton3D,
	finger: String,
	curl: float,
	rotation_01: Vector3,
	rotation_02: Vector3,
	rotation_03: Vector3
) -> void:

	apply_joint(
		skeleton,
		"%s_01_%s" % [finger, side],
		rotation_01,
		curl
	)

	apply_joint(
		skeleton,
		"%s_02_%s" % [finger, side],
		rotation_02,
		curl
	)

	apply_joint(
		skeleton,
		"%s_03_%s" % [finger, side],
		rotation_03,
		curl
	)


# ==================================================
# JOINT ROTATION
# ==================================================

func apply_joint(
	skeleton: Skeleton3D,
	bone_name: String,
	rotation_degrees: Vector3,
	curl: float
) -> void:

	var bone_id := skeleton.find_bone(bone_name)

	if bone_id == -1:
		return

	var rest_rotation := skeleton.get_bone_rest(
		bone_id
	).basis.orthonormalized().get_rotation_quaternion()

	var closed_rotation := Quaternion.from_euler(
		rotation_degrees * (PI / 180.0)
	)

	var curl_rotation := Quaternion.IDENTITY.slerp(
		closed_rotation,
		clampf(curl, 0.0, 1.0)
	)

	skeleton.set_bone_pose_rotation(
		bone_id,
		(rest_rotation * curl_rotation).normalized()
	)
