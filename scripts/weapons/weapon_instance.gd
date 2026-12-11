class_name WeaponInstance
extends RefCounted

var data: WeaponData

var current_magazine: Magazine
var magazines: Array[Magazine] = []

var initialized: bool = false


func initialize(
	magazine_template: Magazine,
	starting_magazines: int
) -> void:

	if initialized:
		return

	if magazine_template == null:
		return

	current_magazine = (
		magazine_template.duplicate() as Magazine
	)

	magazines.clear()

	for i in range(maxi(starting_magazines - 1, 0)):
		var magazine = (
			magazine_template.duplicate() as Magazine
		)

		magazines.append(magazine)

	initialized = true
