class_name InteractionComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal target_changed(target: Interactable)
signal prompt_changed(text: String)
signal interaction_performed(target: Interactable)


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var player: Player
@export var interaction_raycast: RayCast3D


# ==================================================
# SETTINGS
# ==================================================

@export_category("Interaction")

@export var interaction_action: StringName = &"interact"

@export_range(0.5, 10.0, 0.1)
var interaction_distance: float = 2.5


# ==================================================
# DEBUG
# ==================================================

@export_category("Debug")

@export var debug_enabled: bool = false


# ==================================================
# INTERNAL STATE
# ==================================================

var current_target: Interactable
var current_prompt: String = ""


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	set_physics_process(false)

	initialize.call_deferred()


func initialize() -> void:
	if not is_instance_valid(player):
		push_warning("InteractionComponent: Player missing.")
		return

	if not is_instance_valid(interaction_raycast):
		push_warning("InteractionComponent: RayCast missing.")
		return

	interaction_raycast.add_exception(player)

	interaction_raycast.target_position = Vector3(
		0.0,
		0.0,
		-interaction_distance
	)

	interaction_raycast.enabled = true

	set_physics_process(true)


# ==================================================
# PROCESS
# ==================================================

func _physics_process(_delta: float) -> void:
	if player.is_dead:
		clear_target()
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		clear_target()
		return

	update_target()

	if Input.is_action_just_pressed(interaction_action):
		try_interact()


# ==================================================
# TARGET DETECTION
# ==================================================

func update_target() -> void:
	interaction_raycast.force_raycast_update()

	if not interaction_raycast.is_colliding():
		clear_target()
		return

	var collider = interaction_raycast.get_collider()

	if not is_instance_valid(collider):
		clear_target()
		return

	var target := find_interactable(collider as Node)

	if not is_instance_valid(target):
		clear_target()
		return

	if not target.can_interact(player):
		clear_target()
		return

	set_target(target)


func find_interactable(node: Node) -> Interactable:
	while is_instance_valid(node):

		if node is Interactable:
			return node as Interactable

		node = node.get_parent()

	return null


# ==================================================
# TARGET STATE
# ==================================================

func set_target(target: Interactable) -> void:
	if not is_instance_valid(current_target) \
	or current_target != target:

		current_target = target

		target_changed.emit(current_target)

		if debug_enabled:
			print("Interaction Target: ", target.name)

	update_prompt(
		target.get_interaction_text()
	)


func clear_target() -> void:
	if current_target != null:
		current_target = null

		target_changed.emit(null)

	update_prompt("")


func update_prompt(text: String) -> void:
	if current_prompt == text:
		return

	current_prompt = text

	prompt_changed.emit(current_prompt)


# ==================================================
# INTERACTION
# ==================================================

func try_interact() -> void:
	if player.is_dead:
		return

	if not is_instance_valid(current_target):
		return

	if not current_target.can_interact(player):
		return

	var target := current_target

	target.interact(player)

	if is_instance_valid(target):
		interaction_performed.emit(target)

		if debug_enabled:
			print("Interacted with: ", target.name)

	update_target()
