extends Node
class_name CombatComponent

@export_category("References")
@export var player: CharacterBody3D
@export var weapon_holder: WeaponHolder
@export var shoot_raycast: RayCast3D
@export var crosshair: Control

@export_category("Bullet Impact")
@export var bullet_impact_scene: PackedScene

var gun: Gun

func _ready() -> void:
	shoot_raycast.add_exception(player)

	weapon_holder.weapon_changed.connect(on_weapon_changed)

	on_weapon_changed(weapon_holder.gun)
	
	

func handle_shot() -> void:
	if not is_instance_valid(gun):
		return
	
	shoot_raycast.force_raycast_update()
	crosshair.play_shot_feedback()

	if not shoot_raycast.is_colliding():
		return

	var collider = shoot_raycast.get_collider()
	var point = shoot_raycast.get_collision_point()
	var normal = shoot_raycast.get_collision_normal()

	if is_instance_valid(collider):
		if collider.has_method("take_damage"):
			collider.take_damage(gun.damage)

			crosshair.show_hitmarker(collider.is_dead)

			return

	spawn_bullet_impact(point, normal)


func spawn_bullet_impact(
	point: Vector3,
	normal: Vector3
) -> void:

	if bullet_impact_scene == null:
		return

	var impact = bullet_impact_scene.instantiate() as Node3D

	get_tree().current_scene.add_child(impact)

	impact.global_position = point + normal * 0.005

	var tangent = Vector3.RIGHT

	if absf(normal.dot(tangent)) > 0.99:
		tangent = Vector3.FORWARD

	var axis_z = tangent.cross(normal).normalized()
	var axis_x = normal.cross(axis_z).normalized()

	impact.global_basis = Basis(
		axis_x,
		normal,
		axis_z
	)

	impact.play()


func on_weapon_changed(new_gun: Gun) -> void:
	if is_instance_valid(gun):
		if gun.fired.is_connected(handle_shot):
			gun.fired.disconnect(handle_shot)

	gun = new_gun

	if is_instance_valid(gun):
		gun.fired.connect(handle_shot)
