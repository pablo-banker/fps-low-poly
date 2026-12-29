class_name RunSceneProvider
extends RefCounted

# Temporary fixed floor template. The procedural generator will replace
# instantiate_floor() without changing the elevator or Player.
var floor_template_path: String
var market_scene_path: String

func _init(floor_path: String, market_path: String) -> void:
	floor_template_path = floor_path
	market_scene_path = market_path

func get_floor_path(_floor_number: int) -> String:
	return floor_template_path

func instantiate_floor(template: PackedScene, _floor_number: int) -> Node3D:
	return _instantiate_world(template)

func instantiate_market(template: PackedScene) -> Node3D:
	return _instantiate_world(template)

func _instantiate_world(template: PackedScene) -> Node3D:
	if template == null:
		return null
	var node := template.instantiate()
	if not node is Node3D:
		node.free()
		return null
	return node as Node3D
