extends Node

@export_file("*.tscn") var floor_template_path: String = "res://scenes/levels/level_01.tscn"
@export_file("*.tscn") var market_scene_path: String = "res://scenes/market/market.tscn"
@export_file("*.tscn") var player_scene_path: String = "res://scenes/character/player.tscn"

func _ready() -> void:
	var manager := get_node_or_null("/root/RunManager")
	if manager == null:
		push_error("RunStart: registre scripts/run/run_manager.gd como Autoload RunManager.")
		return
	manager.start_run(RunSceneProvider.new(floor_template_path, market_scene_path), player_scene_path)
