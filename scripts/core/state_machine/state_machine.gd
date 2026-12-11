extends Node
class_name StateMachine

signal state_changed(
	previous_state: StringName,
	new_state: StringName
)

@export var initial_state: State
@export var debug_enabled: bool = false

var current_state: State
var states: Dictionary = {}


func initialize(actor: Node) -> void:
	states.clear()

	for child in get_children():
		if child is State:
			var state: State = child

			states[state.name] = state

			state.initialize(actor)

			var callback = handle_transition.bind(state)
			if not state.transition_requested.is_connected(callback):
				state.transition_requested.connect(callback)

	if initial_state != null:
		change_state(initial_state.name)


func change_state(state_name: StringName) -> void:
	if not states.has(state_name):
		push_warning("State not found: " + String(state_name))
		return

	var next_state: State = states[state_name]

	if next_state == current_state:
		return

	var previous_name: StringName = &""

	if current_state != null:
		previous_name = current_state.name
		current_state.exit()

	current_state = next_state

	if debug_enabled:
		print(
			"[StateMachine] ",
			previous_name,
			" -> ",
			current_state.name
		)

	state_changed.emit(
		previous_name,
		current_state.name
	)

	current_state.enter()


func handle_transition(
	target_state: StringName,
	requesting_state: State
) -> void:

	if requesting_state != current_state:
		return

	change_state(target_state)


func update(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func post_physics_update(delta: float) -> void:
	if current_state != null:
		current_state.post_physics_update(delta)


func handle_input(event: InputEvent) -> void:
	if current_state != null:
		current_state.handle_input(event)
