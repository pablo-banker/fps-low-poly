@tool
extends BoneSnapMarker
class_name HandTarget


@export var grip: Node3D:
	set(value):
		grip = value
		update_grip()


@export_range(0.0, 1.0, 0.01)
var grip_weight: float = 0.0:
	set(value):
		grip_weight = clampf(value, 0.0, 1.0)
		update_grip()


func _ready() -> void:
	update_grip()


func _process(_delta: float) -> void:
	update_grip()


func update_grip() -> void:
	if not is_inside_tree():
		return

	var resolved_target := get_node_or_null(
		"ResolvedTarget"
	) as Marker3D

	if resolved_target == null:
		return

	var free_transform := global_transform

	if not is_instance_valid(grip):
		resolved_target.global_transform = free_transform
		return

	if not grip.is_inside_tree():
		return

	resolved_target.global_transform = (
		free_transform.interpolate_with(
			grip.global_transform,
			grip_weight
		)
	)
