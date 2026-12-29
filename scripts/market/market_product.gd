class_name MarketProduct
extends Resource

enum Kind {
	WEAPON,
	MAGAZINE,
	ITEM
}

@export_category("Product")
@export var product_id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.MAGAZINE
@export_range(1, 1000000, 1) var price: int = 25
@export var enabled: bool = true
@export var icon: Texture2D

@export_category("Weapon")
@export var weapon_data: WeaponData
@export_range(1, 10, 1) var initial_magazines: int = 1

@export_category("Magazine")
@export var magazine_template: Magazine
@export var compatible_weapon_id: StringName
@export_range(1, 20, 1) var max_total_magazines: int = 5

@export_category("Item")
@export var item_data: ItemData


func get_category() -> String:
	match kind:
		Kind.WEAPON:
			return "ARMAS"
		Kind.MAGAZINE:
			return "MUNIÇÃO"
		Kind.ITEM:
			return "EQUIPAMENTOS"
	return ""
