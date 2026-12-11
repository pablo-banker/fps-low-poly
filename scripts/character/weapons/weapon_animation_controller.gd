@tool
class_name WeaponAnimationController
extends Node


# ==================================================
# REFERENCES
# ==================================================

@export_category("Parts")
@export var magazine: Node3D
@export var slide: Node3D
@export var trigger: Node3D


# ==================================================
# MAGAZINE
# ==================================================

@export_category("Magazine")

@export var magazine_position: Vector3:
	get:
		if is_instance_valid(magazine):
			return magazine.position

		return Vector3.ZERO

	set(value):
		if is_instance_valid(magazine):
			magazine.position = value


@export var magazine_rotation: Vector3:
	get:
		if is_instance_valid(magazine):
			return magazine.rotation

		return Vector3.ZERO

	set(value):
		if is_instance_valid(magazine):
			magazine.rotation = value


# ==================================================
# SLIDE
# ==================================================

@export_category("Slide")

@export var slide_position: Vector3:
	get:
		if is_instance_valid(slide):
			return slide.position

		return Vector3.ZERO

	set(value):
		if is_instance_valid(slide):
			slide.position = value


@export var slide_rotation: Vector3:
	get:
		if is_instance_valid(slide):
			return slide.rotation

		return Vector3.ZERO

	set(value):
		if is_instance_valid(slide):
			slide.rotation = value


# ==================================================
# TRIGGER
# ==================================================

@export_category("Trigger")

@export var trigger_rotation: Vector3:
	get:
		if is_instance_valid(trigger):
			return trigger.rotation

		return Vector3.ZERO

	set(value):
		if is_instance_valid(trigger):
			trigger.rotation = value


# ==================================================
# BINDING
# ==================================================

func bind_parts(
	new_magazine: Node3D,
	new_slide: Node3D,
	new_trigger: Node3D
) -> void:

	magazine = new_magazine
	slide = new_slide
	trigger = new_trigger


func clear_parts() -> void:
	magazine = null
	slide = null
	trigger = null
