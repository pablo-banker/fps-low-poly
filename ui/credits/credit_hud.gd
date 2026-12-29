class_name CreditHUD
extends Control


# ==================================================
# REFERENCES AND LAYOUT
# ==================================================

@export_category("References")
@export var credit_component: CreditComponent

@export_category("Layout")
@export var margin := Vector2(32.0, 30.0)

@export_range(0.5, 2.0, 0.05)
var hud_scale: float = 1.0

@export_category("Feedback")
@export_range(0.0, 5.0, 0.1)
var feedback_duration: float = 1.2

const REFERENCE_SIZE := Vector2(1920.0, 1080.0)
const PANEL_SIZE := Vector2(304.0, 80.0)

@onready var panel: Control = $Panel
@onready var balance_label: ThemedLabel = $Panel/Content/Balance
@onready var delta_label: ThemedLabel = $Panel/Content/Labels/Delta

var _wallet: CreditComponent
var _feedback_tween: Tween


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	delta_label.modulate.a = 0.0
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()

	# In Player.tscn the HUD can become ready before Components.
	_resolve_wallet.call_deferred()


func _resolve_wallet() -> void:
	if is_instance_valid(credit_component):
		bind_wallet(credit_component)
		return

	var ancestor: Node = get_parent()
	while ancestor != null:
		var wallet := ancestor.get_node_or_null("Components/CreditComponent") as CreditComponent
		if is_instance_valid(wallet):
			bind_wallet(wallet)
			return
		ancestor = ancestor.get_parent()

	panel.hide()
	push_warning("CreditHUD: CreditComponent not found in Player/Components.")


# ==================================================
# WALLET
# ==================================================

func bind_wallet(wallet: CreditComponent) -> void:
	credit_component = wallet
	if not is_node_ready():
		return

	if is_instance_valid(_wallet) and _wallet.balance_changed.is_connected(_on_balance_changed):
		_wallet.balance_changed.disconnect(_on_balance_changed)

	_wallet = wallet
	_clear_feedback()
	panel.visible = is_instance_valid(_wallet)
	if not is_instance_valid(_wallet):
		return

	_wallet.balance_changed.connect(_on_balance_changed)
	balance_label.text = str(_wallet.balance)


func _on_balance_changed(balance: int, delta: int) -> void:
	balance_label.text = str(balance)
	_clear_feedback()

	if delta == 0 or feedback_duration <= 0.0:
		return

	delta_label.text = "+%d" % delta if delta > 0 else str(delta)
	delta_label.color_source = (
		GamePalette.Source.PRIMARY if delta > 0 else GamePalette.Source.DANGER
	)
	delta_label.custom_color = Color("#32e36a") if delta > 0 else Color("#e24b45")
	delta_label.modulate.a = 1.0

	_feedback_tween = create_tween()
	_feedback_tween.tween_interval(feedback_duration)
	_feedback_tween.tween_property(delta_label, "modulate:a", 0.0, 0.35)


func _clear_feedback() -> void:
	if is_instance_valid(_feedback_tween):
		_feedback_tween.kill()
	delta_label.modulate.a = 0.0


# ==================================================
# RESPONSIVE LAYOUT
# ==================================================

func _update_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := minf(
		viewport_size.x / REFERENCE_SIZE.x,
		viewport_size.y / REFERENCE_SIZE.y
	) * hud_scale

	# Panel is anchored to the top-right; scaled dimensions must be
	# taken into account so the right margin matches ObjectiveHUD.
	panel.scale = Vector2.ONE * factor
	panel.offset_left = -PANEL_SIZE.x * factor - margin.x * factor
	panel.offset_right = panel.offset_left + PANEL_SIZE.x
	panel.offset_top = margin.y * factor
	panel.offset_bottom = panel.offset_top + PANEL_SIZE.y
