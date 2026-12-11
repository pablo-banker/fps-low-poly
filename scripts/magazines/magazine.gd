extends Resource
class_name Magazine

@export var magazine_name: String = "Pistol Magazine"
@export var capacity: int = 15
@export var current_ammo: int = 15
@export var magazine_type: String = "pistol"


func is_empty() -> bool:
	return current_ammo <= 0


func is_full() -> bool:
	return current_ammo >= capacity


func consume_ammo() -> bool:
	if is_empty():
		return false

	current_ammo -= 1
	return true
