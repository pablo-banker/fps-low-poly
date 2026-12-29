class_name CreditPickup
extends Interactable


# ==================================================
# SETTINGS
# ==================================================

@export_category("Credits")
@export_range(1, 1000000, 1, "or_greater")
var amount: int = 10


# ==================================================
# STATE
# ==================================================

var _collecting: bool = false


# ==================================================
# INTERACTION
# ==================================================

func can_interact(interactor: Node3D) -> bool:
	return (
		super.can_interact(interactor)
		and not is_queued_for_deletion()
		and amount > 0
		and is_instance_valid(get_credit_component(interactor))
	)


func get_interaction_text() -> String:
	return "COLETAR CRÉDITOS +%d" % amount


func interact(interactor: Node3D) -> void:
	if _collecting or not can_interact(interactor):
		return

	var credits := get_credit_component(interactor)
	_collecting = true

	if not credits.add_credits(amount):
		_collecting = false
		return

	# The guard also prevents another interaction during signal emission.
	super.interact(interactor)

	print("Créditos coletados: +", amount, " | Saldo: ", credits.balance)

	set_interaction_enabled(false)
	queue_free()


# ==================================================
# PLAYER COMPONENT
# ==================================================

func get_credit_component(interactor: Node3D) -> CreditComponent:
	var player := interactor as Player

	if not is_instance_valid(player):
		return null

	if player.is_dead or not player.gameplay_enabled:
		return null

	return player.get_node_or_null("Components/CreditComponent") as CreditComponent
