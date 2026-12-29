extends Node

# Autoload: RunManager. Remains inactive when opening a standalone scene.
# Player lives here; get_tree().current_scene remains the actual world, so
# existing dropped items, shells and impacts remain attached to that world.

signal run_started
signal location_changed(floor_number: int, at_market: bool)
signal travel_failed(message: String)

var floor_number: int = 1
var at_market: bool = false
var player: Player
var active_world: Node3D
var active_elevator: ElevatorController

var _provider: RunSceneProvider
var _player_scene_path: String
var _transitioning: bool = false
var _running: bool = false
var _pending_destination: ElevatorController.ElevatorDestination = ElevatorController.ElevatorDestination.NONE
var _cabin_pose: Transform3D
var _saved_process_modes: Dictionary = {}
var _blackout: ThemedColorRect

func _ready() -> void:
	# The elevator is the loading screen. Blackout only masks the actual scene swap.
	var layer := CanvasLayer.new()
	layer.name = "SceneSwap"
	layer.layer = 200
	add_child(layer)
	_blackout = ThemedColorRect.new()
	_blackout.name = "Blackout"
	_blackout.custom_color = Color.BLACK
	_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_blackout)
	_blackout.hide()
	get_tree().scene_changed.connect(_on_external_scene_changed)

func is_running() -> bool:
	return _running

func is_transitioning() -> bool:
	return _transitioning

func start_run(provider: RunSceneProvider, player_scene_path: String) -> void:
	if _running or _transitioning or provider == null:
		return
	_provider = provider
	_player_scene_path = player_scene_path
	floor_number = 1
	at_market = false
	_transitioning = true
	_start_run_deferred.call_deferred()

func _start_run_deferred() -> void:
	_blackout.show()
	var packed := await _load_packed(_provider.get_floor_path(1))
	var world := _provider.instantiate_floor(packed, 1)
	if not _validate_world(world, false):
		_fail_start(world, "Primeiro andar inválido.")
		return
	# Prefer the actual embedded Player of the existing Level01 template,
	# preserving any overrides. Future procedural floors can omit it.
	var embedded := world.get_node_or_null("Player") as Player
	if is_instance_valid(embedded):
		embedded.owner = null
		world.remove_child(embedded)
		player = embedded
	else:
		var player_packed := await _load_packed(_player_scene_path)
		if player_packed != null:
			var node := player_packed.instantiate()
			player = node as Player
			if player == null:
				node.free()
	if not is_instance_valid(player):
		_fail_start(world, "Player ausente ou inválido.")
		return

	var elevator := _configure_world(world, 1, false)
	var err := get_tree().change_scene_to_node(world)
	if err != OK:
		_fail_start(world, "Falha ao abrir o primeiro andar: %s" % error_string(err))
		return
	await get_tree().scene_changed
	active_world = world
	active_elevator = elevator
	var marker := world.get_node("PlayerSpawn") as Marker3D
	# Set position before entering the tree. The Player's _ready executes once.
	player.transform = marker.global_transform
	add_child(player)
	player.name = "Player"
	# Initial deferred equipment and interaction setup must run before gameplay.
	await get_tree().process_frame
	_running = true
	_transitioning = false
	_blackout.hide()
	run_started.emit()
	location_changed.emit(floor_number, at_market)
	print("[RunManager] Andar %02d iniciado." % floor_number)

func _validate_world(world: Node3D, market: bool) -> bool:
	if not is_instance_valid(world):
		return false
	var marker := world.get_node_or_null("PlayerSpawn") as Marker3D
	var elevator := world.get_node_or_null("Elevator") as ElevatorController
	if marker == null or elevator == null:
		return false
	if world.has_node("Player") and not world.get_node("Player") is Player:
		return false
	if not market:
		var controller := world.get_node_or_null("LevelObjectiveController") as LevelObjectiveController
		return controller != null and controller.elevator == elevator
	return world.has_node("MarketController") and world.has_node("MarketMenu")

func _configure_world(world: Node3D, number: int, market: bool) -> ElevatorController:
	var elevator := world.get_node("Elevator") as ElevatorController
	# Configure BEFORE _ready so the display, ObjectiveHUD and startup agree.
	elevator.floor_number = number
	elevator.open_on_start = true
	elevator.travel_unlocked = market
	elevator.debug_reopen_after_travel = false
	elevator.market_destination_enabled = not market
	elevator.travel_validator = _authorize_travel.bind(elevator)
	elevator.travel_requested.connect(_on_travel_requested.bind(elevator))
	return elevator

func _authorize_travel(
	destination: ElevatorController.ElevatorDestination,
	interactor: Node3D,
	elevator: ElevatorController
) -> bool:
	if not _running or _transitioning or get_tree().paused:
		return false
	if not is_instance_valid(player) or player.is_dead or interactor != player:
		return false
	if elevator != active_elevator or get_tree().current_scene != active_world:
		return false
	if destination == ElevatorController.ElevatorDestination.MARKET and at_market:
		return false
	if not at_market:
		var controller := active_world.get_node("LevelObjectiveController") as LevelObjectiveController
		if not controller.is_completed():
			return false
	if _player_action_busy():
		return false
	# Existing cabin delivery volume is 1.4 x 1.7 x 1.2 m. Require
	# feet near the actual spawn marker, safely behind the sliding doors.
	var marker := active_world.get_node("PlayerSpawn") as Marker3D
	var marker_local := elevator.to_local(marker.global_position)
	var local_pose := elevator.global_transform.affine_inverse() * player.global_transform
	var offset := local_pose.origin - marker_local
	if absf(offset.x) > 0.65 or absf(offset.z) > 0.52 or absf(offset.y) > 0.40:
		return false

	_cabin_pose = local_pose
	_pending_destination = destination
	_transitioning = true
	_freeze_player()
	return true

func _player_action_busy() -> bool:
	var holder := player.weapon_holder
	if not is_instance_valid(holder) or not is_instance_valid(player.view_model):
		return true
	# Don't interrupt reload/equip/throw/use/ADS. Let the player finish first.
	if player.view_model.is_switching or holder.is_item_throwing or holder.is_item_aiming:
		return true
	if holder.is_aiming or holder.aim_weight > 0.01:
		return true
	if is_instance_valid(player.gun) and player.gun.is_reloading:
		return true
	var grab := player.get_node_or_null("Components/GrabComponent") as GrabComponent
	if is_instance_valid(grab):
		if grab.is_throwing:
			return true
		# The Medkit patch adds this child at runtime; also works without it.
		var use := grab.get_node_or_null("ConsumableUseController")
		if is_instance_valid(use) and use.has_method("is_using") and bool(use.call("is_using")):
			return true
	var melee := player.get_node_or_null("Components/MeleeComponent") as MeleeComponent
	if is_instance_valid(melee) and melee.is_attacking:
		return true
	return Input.is_action_pressed(&"shoot") or Input.is_action_pressed(&"aim")

func _freeze_player() -> void:
	player.velocity = Vector3.ZERO
	var interaction := player.get_node_or_null("Components/InteractionComponent") as InteractionComponent
	if is_instance_valid(interaction):
		interaction.clear_target()
	_saved_process_modes.clear()
	# Explicit ALWAYS/WHEN_PAUSED children (e.g. PauseMenu) must also stop.
	_suspend_node(player)

func _suspend_node(node: Node) -> void:
	if node == player or node.process_mode != Node.PROCESS_MODE_INHERIT:
		_saved_process_modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for child in node.get_children():
		_suspend_node(child)

func _resume_player() -> void:
	for node in _saved_process_modes:
		if is_instance_valid(node):
			node.process_mode = _saved_process_modes[node]
	_saved_process_modes.clear()

func _on_travel_requested(
	destination: ElevatorController.ElevatorDestination,
	elevator: ElevatorController
) -> void:
	# The controller emits ONLY after the closing animation (or already closed).
	if not _transitioning or destination != _pending_destination or elevator != active_elevator:
		return
	_perform_travel.call_deferred(destination, elevator)

func _perform_travel(
	destination: ElevatorController.ElevatorDestination,
	elevator: ElevatorController
) -> void:
	if not _transitioning or elevator != active_elevator or destination != _pending_destination:
		return
	var going_to_market := destination == ElevatorController.ElevatorDestination.MARKET
	var next_number := floor_number if going_to_market else floor_number + 1
	var path := _provider.market_scene_path if going_to_market else _provider.get_floor_path(next_number)
	# Only begin loading/instantiating once the cabin doors are closed.
	var packed := await _load_packed(path)
	var world := _provider.instantiate_market(packed) if going_to_market else _provider.instantiate_floor(packed, next_number)
	if not _validate_world(world, going_to_market):
		if is_instance_valid(world):
			world.free()
		_fail_travel("Destino inválido ou indisponível.")
		return

	# Discard the template's embedded Player before it ever enters the tree.
	var duplicate := world.get_node_or_null("Player")
	if is_instance_valid(duplicate):
		duplicate.free()
	var arrival := _configure_world(world, next_number, going_to_market)

	var interaction := player.get_node_or_null("Components/InteractionComponent") as InteractionComponent
	if is_instance_valid(interaction):
		interaction.clear_target()
	_blackout.show()
	var err := get_tree().change_scene_to_node(world)
	if err != OK:
		world.free()
		_fail_travel("Falha ao carregar destino: %s" % error_string(err))
		return
	await get_tree().scene_changed

	active_world = world
	active_elevator = arrival
	floor_number = next_number
	at_market = going_to_market

	# Same cabin-relative pose (including facing direction). Normalize height
	# to the destination spawn floor so no old vertical velocity carries over.
	var spawn := world.get_node("PlayerSpawn") as Marker3D
	var pose := _cabin_pose
	pose.origin.y = arrival.to_local(spawn.global_position).y
	player.global_transform = arrival.global_transform * pose
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.movement.previous_velocity = Vector3.ZERO
	player.movement.local_velocity = Vector3.ZERO
	player.movement.local_acceleration = Vector3.ZERO
	player.movement.horizontal_speed = 0.0
	player.movement.movement_weight = 0.0
	player.movement.fall_velocity = 0.0
	# Wait for destination tree/physics registration, then release input.
	await get_tree().physics_frame
	_pending_destination = ElevatorController.ElevatorDestination.NONE
	_transitioning = false
	_blackout.hide()
	_resume_player()
	location_changed.emit(floor_number, at_market)
	print("[RunManager] Destino: %s · andar %02d" % ["Mercado" if at_market else "Andar", floor_number])

func _load_packed(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		return null
	var err := ResourceLoader.load_threaded_request(path, "PackedScene")
	if err != OK:
		return null
	while true:
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				return ResourceLoader.load_threaded_get(path) as PackedScene
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				return null
		await get_tree().process_frame
	return null

func _fail_start(world: Node3D, message: String) -> void:
	if is_instance_valid(world):
		world.free()
	if is_instance_valid(player):
		player.free()
	player = null
	_transitioning = false
	_blackout.hide()
	push_error("[RunManager] " + message)
	travel_failed.emit(message)

func _fail_travel(message: String) -> void:
	_pending_destination = ElevatorController.ElevatorDestination.NONE
	_transitioning = false
	_blackout.hide()
	_resume_player()
	if is_instance_valid(active_elevator):
		active_elevator.reopen_after_failed_travel()
	push_warning("[RunManager] " + message)
	travel_failed.emit(message)

func _on_external_scene_changed() -> void:
	# If a future main menu changes scenes outside this manager, don't leave
	# the persistent player alive next to a standalone test or menu.
	if _running and not _transitioning and get_tree().current_scene != active_world:
		if is_instance_valid(player):
			player.queue_free()
		player = null
		active_world = null
		active_elevator = null
		_running = false
		_pending_destination = ElevatorController.ElevatorDestination.NONE
		_saved_process_modes.clear()
