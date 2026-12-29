class_name ElevatorController
extends Node3D


# ==================================================
# SIGNALS
# ==================================================

signal doors_opened
signal doors_closed
signal travel_requested(destination: ElevatorDestination)


# ==================================================
# ENUMS
# ==================================================

enum ElevatorState {
	CLOSED,
	OPENING,
	OPEN,
	CLOSING
}

enum ElevatorDestination {
	NONE,
	MARKET,
	NEXT_FLOOR
}


# ==================================================
# SETTINGS
# ==================================================

@export_category("Elevator")

@export var travel_unlocked: bool = true

@export var debug_reopen_after_travel: bool = true

@export var market_destination_enabled: bool = true

@export_category("Settings")

@export_range(1, 9999, 1) var floor_number: int = 1

@export_category("Startup")

@export var open_on_start: bool = false

@export_range(0.0, 5.0, 0.1) var startup_delay: float = 1.5

# ==================================================
# REFERENCES
# ==================================================

@onready var animation_player: AnimationPlayer = $AnimationPlayer

@onready var call_button: Interactable = $Interactions/CallButton
@onready var market_button: Interactable = $Interactions/MarketButton
@onready var next_floor_button: Interactable = $Interactions/NextFloorButton

@onready var floor_display: ThemedLabel3D = $Displays/FloorDisplay
@onready var cabin_display: ThemedLabel3D = $Displays/CabinDisplay


# ==================================================
# INTERNAL STATE
# ==================================================

var state: ElevatorState = ElevatorState.CLOSED

var pending_destination: ElevatorDestination = (
	ElevatorDestination.NONE
)

var startup_pending: bool = false

# Optional run manager hook. Standalone scenes keep the old debug behavior.
var travel_validator: Callable
var _travel_committed: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	animation_player.animation_finished.connect(
		_on_animation_finished
	)

	call_button.interacted.connect(_on_call_pressed)
	market_button.interacted.connect(_on_market_pressed)
	next_floor_button.interacted.connect(_on_next_floor_pressed)

	startup_pending = open_on_start

	update_buttons()
	update_displays()

	if open_on_start:
		run_startup_sequence()
		
# ==================================================
# STARTUP
# ==================================================

func run_startup_sequence() -> void:
	await get_tree().create_timer(startup_delay).timeout

	startup_pending = false

	open_doors()

# ==================================================
# DOOR CONTROL
# ==================================================

func open_doors() -> void:
	if state != ElevatorState.CLOSED:
		return

	state = ElevatorState.OPENING

	update_buttons()
	animation_player.play("open")


func close_doors() -> void:
	if state != ElevatorState.OPEN:
		return

	state = ElevatorState.CLOSING

	update_buttons()
	animation_player.play("close")


func is_busy() -> bool:
	return (
		state == ElevatorState.OPENING
		or state == ElevatorState.CLOSING
	)


# ==================================================
# BUTTON CALLBACKS
# ==================================================

func _on_call_pressed(_interactor: Node3D) -> void:
	match state:
		ElevatorState.CLOSED:
			open_doors()

		ElevatorState.OPEN:
			close_doors()


func _on_market_pressed(interactor: Node3D) -> void:
	request_travel(ElevatorDestination.MARKET, interactor)


func _on_next_floor_pressed(interactor: Node3D) -> void:
	request_travel(ElevatorDestination.NEXT_FLOOR, interactor)


# ==================================================
# TRAVEL
# ==================================================

func request_travel(
	destination: ElevatorDestination,
	interactor: Node3D = null
) -> void:
	if destination != ElevatorDestination.MARKET and destination != ElevatorDestination.NEXT_FLOOR:
		return

	if destination == ElevatorDestination.MARKET and not market_destination_enabled:
		return

	if not travel_unlocked or is_busy() or startup_pending or _travel_committed:
		return

	if pending_destination != ElevatorDestination.NONE:
		return

	if travel_validator.is_valid():
		if not bool(travel_validator.call(destination, interactor)):
			return

	pending_destination = destination
	update_buttons()

	if state == ElevatorState.OPEN:
		close_doors()
	else:
		complete_travel()


func complete_travel() -> void:
	if pending_destination == ElevatorDestination.NONE:
		return

	var destination := pending_destination

	pending_destination = ElevatorDestination.NONE
	_travel_committed = travel_validator.is_valid()
	update_buttons()

	print(
		"Elevator destination: ",
		ElevatorDestination.keys()[destination]
	)

	travel_requested.emit(destination)
	
	if debug_reopen_after_travel and not _travel_committed:
		open_doors.call_deferred()


# Called only on a failed managed transition; the old scene stays alive.
func reopen_after_failed_travel() -> void:
	pending_destination = ElevatorDestination.NONE
	_travel_committed = false
	update_buttons()
	if state == ElevatorState.CLOSED:
		open_doors()


func set_travel_unlocked(value: bool) -> void:
	travel_unlocked = value
	update_buttons()


# ==================================================
# BUTTON STATE
# ==================================================

func update_buttons() -> void:
	var available := (
		not is_busy()
		and not startup_pending
		and not _travel_committed
		and pending_destination == ElevatorDestination.NONE
	)

	call_button.set_interaction_enabled(available)

	market_button.set_interaction_enabled(
		available and travel_unlocked and market_destination_enabled
	)

	next_floor_button.set_interaction_enabled(
		available and travel_unlocked
	)

	if state == ElevatorState.OPEN:
		call_button.interaction_text = "FECHAR ELEVADOR"
	else:
		call_button.interaction_text = "CHAMAR ELEVADOR"


# ==================================================
# ANIMATION CALLBACK
# ==================================================

func _on_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		&"open":
			state = ElevatorState.OPEN
			update_buttons()
			doors_opened.emit()

		&"close":
			state = ElevatorState.CLOSED
			update_buttons()
			doors_closed.emit()

			complete_travel()

# ==================================================
# FLOOR DISPLAY
# ==================================================

func set_floor_number(value: int) -> void:
	floor_number = maxi(1, value)
	update_displays()


func update_displays() -> void:
	var display_text := "%02d" % floor_number

	floor_display.text = display_text
	cabin_display.text = display_text
