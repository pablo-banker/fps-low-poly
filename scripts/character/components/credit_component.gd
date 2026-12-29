class_name CreditComponent
extends Node


# ==================================================
# SIGNALS
# ==================================================

signal balance_changed(balance: int, delta: int)


# ==================================================
# SETTINGS
# ==================================================

@export_range(0, 1000000, 1, "or_greater")
var starting_credits: int = 0


# ==================================================
# STATE
# ==================================================

var _balance: int = 0

var balance: int:
	get:
		return _balance


func _ready() -> void:
	_balance = maxi(0, starting_credits)


# ==================================================
# PUBLIC API
# ==================================================

func add_credits(amount: int) -> bool:
	if amount <= 0:
		return false

	_balance += amount
	balance_changed.emit(_balance, amount)
	return true


func can_afford(amount: int) -> bool:
	return amount >= 0 and _balance >= amount


func try_spend(amount: int) -> bool:
	if not can_afford(amount):
		return false

	if amount == 0:
		return true

	_balance -= amount
	balance_changed.emit(_balance, -amount)
	return true
