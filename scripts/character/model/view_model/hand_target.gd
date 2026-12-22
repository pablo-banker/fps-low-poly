@tool
extends BoneSnapMarker
class_name HandTarget


# ==================================================
# PRIMARY GRIP
# ==================================================

@export_group("Primary Grip")

@export var grip: Node3D:
	set(value):
		grip = value
		update_grip()


@export_range(0.0, 1.0, 0.01)
var grip_weight: float = 0.0:
	set(value):
		grip_weight = clampf(value, 0.0, 1.0)
		update_grip()


# ==================================================
# SLIDE GRIP
# ==================================================

@export_group("Slide Grip", "slide")

@export var slide_grip: Node3D:
	set(value):
		slide_grip = value
		update_grip()


@export_range(0.0, 1.0, 0.01)
var slide_grip_weight: float = 0.0:
	set(value):
		slide_grip_weight = clampf(value, 0.0, 1.0)
		update_grip()


# ==================================================
# MAGAZINE GRIP
# ==================================================

@export_group("Magazine Grip", "magazine")

@export var magazine_grip: Node3D:
	set(value):
		magazine_grip = value
		update_grip()


@export_range(0.0, 1.0, 0.01)
var magazine_grip_weight: float = 0.0:
	set(value):
		magazine_grip_weight = clampf(value, 0.0, 1.0)
		update_grip()


@export_group("Grip Tools")

@export_tool_button("Snap Primary Grip to Target")
var snap_primary_button: Callable = snap_primary_grip

@export_tool_button("Snap Slide Grip to Target")
var snap_slide_button: Callable = snap_slide_grip

@export_tool_button("Snap Magazine Grip to Target")
var snap_magazine_button: Callable = snap_magazine_grip

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	update_grip()


func _process(_delta: float) -> void:
	update_grip()


# ==================================================
# GRIP RESOLUTION
# ==================================================

func update_grip() -> void:
	if not is_inside_tree():
		return

	var resolved_target := get_node_or_null(
		"ResolvedTarget"
	) as Marker3D

	if resolved_target == null:
		return

	var free_transform := global_transform
	var final_transform := free_transform

	# Primary grip has absolute priority.

	if grip_weight > 0.0:

		if is_valid_grip(grip):
			final_transform = free_transform.interpolate_with(
				grip.global_transform,
				grip_weight
			)

	# Secondary slide grip.

	elif slide_grip_weight > 0.0 \
	and is_valid_grip(slide_grip):

		final_transform = free_transform.interpolate_with(
			slide_grip.global_transform,
			slide_grip_weight
		)

	# Secondary magazine grip.

	elif magazine_grip_weight > 0.0 \
	and is_valid_grip(magazine_grip):

		final_transform = free_transform.interpolate_with(
			magazine_grip.global_transform,
			magazine_grip_weight
		)

	resolved_target.global_transform = final_transform


func is_valid_grip(target: Node3D) -> bool:
	return (
		is_instance_valid(target)
		and target.is_inside_tree()
	)


# ==================================================
# GRIP CLEANUP
# ==================================================

func reset_secondary_weights() -> void:
	slide_grip_weight = 0.0
	magazine_grip_weight = 0.0


func clear_grips() -> void:
	reset_secondary_weights()

	grip_weight = 0.0

	grip = null
	slide_grip = null
	magazine_grip = null


func snap_primary_grip() -> void:
	snap_grip_to_target(grip)

func snap_slide_grip() -> void:
	snap_grip_to_target(slide_grip)


func snap_magazine_grip() -> void:
	snap_grip_to_target(magazine_grip)


func snap_grip_to_target(target: Node3D) -> void:
	if not is_valid_grip(target):
		push_warning("Grip not assigned.")
		return

	var parent := target.get_parent() as Node3D

	if parent == null:
		return

	var source_transform := global_transform

	target.transform = (
		parent.global_transform.affine_inverse()
		* source_transform
	)

	print("Grip: ", target.name)
	print("Position: ", target.position)
	print("Rotation: ", target.rotation_degrees)

	print(
		"Transform Match: ",
		target.global_transform.is_equal_approx(
			source_transform
		)
	)

	update_grip()
