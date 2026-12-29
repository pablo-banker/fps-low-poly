class_name MarketMenu
extends CanvasLayer

@onready var panel_root: Control = $Root
@onready var balance_label: ThemedLabel = $Root/Center/Panel/Content/Header/Balance
@onready var product_list: VBoxContainer = $Root/Center/Panel/Content/Body/List/Scroll/Products
@onready var category_label: ThemedLabel = $Root/Center/Panel/Content/Body/Detail/Category
@onready var product_name: ThemedLabel = $Root/Center/Panel/Content/Body/Detail/ProductName
@onready var description: ThemedLabel = $Root/Center/Panel/Content/Body/Detail/Description
@onready var price_label: ThemedLabel = $Root/Center/Panel/Content/Body/Detail/Price
@onready var availability: ThemedLabel = $Root/Center/Panel/Content/Body/Detail/Availability
@onready var buy_button: ThemedButton = $Root/Center/Panel/Content/Body/Detail/Buy
@onready var feedback: ThemedLabel = $Root/Center/Panel/Content/Footer/Feedback
@onready var close_button: ThemedButton = $Root/Center/Panel/Content/Footer/Close

var _market: MarketController
var _player: Player
var _wallet: CreditComponent
var _selected_id: StringName = &""
var _buttons: Dictionary = {}
var _owns_pause: bool = false
var _old_mouse_mode: Input.MouseMode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel_root.hide()
	buy_button.pressed.connect(_buy_selected)
	close_button.pressed.connect(close_market)


func can_open() -> bool:
	return is_node_ready() and not _owns_pause and not get_tree().paused


func open_market(market: MarketController, player: Player) -> bool:
	if not can_open() or not is_instance_valid(market):
		return false

	var wallet := market.get_wallet(player)
	if not is_instance_valid(wallet):
		return false

	_market = market
	_player = player
	_wallet = wallet
	_wallet.balance_changed.connect(_on_balance_changed)
	_player.tree_exiting.connect(close_market, CONNECT_ONE_SHOT)

	_old_mouse_mode = Input.mouse_mode
	_owns_pause = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	feedback.text = ""
	_rebuild_products()
	_refresh()
	panel_root.show()

	if _buttons.has(_selected_id):
		(_buttons[_selected_id] as Button).grab_focus()
	else:
		close_button.grab_focus()
	return true


func close_market() -> void:
	if not _owns_pause:
		return

	_owns_pause = false
	if is_instance_valid(panel_root):
		panel_root.hide()

	_disconnect_session()
	if is_inside_tree():
		Input.mouse_mode = _old_mouse_mode
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not _owns_pause:
		return
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close_market()


func _exit_tree() -> void:
	close_market()


# ==================================================
# CATALOG
# ==================================================

func _rebuild_products() -> void:
	for child in product_list.get_children():
		product_list.remove_child(child)
		child.queue_free()

	_buttons.clear()
	_selected_id = &""

	if not is_instance_valid(_market) or _market.catalog == null:
		return

	var group := ButtonGroup.new()
	group.allow_unpress = false

	for product in _market.catalog.products:
		if product == null or not product.enabled:
			continue
		if _market.catalog.find_product(product.product_id) != product:
			continue

		var button := ThemedButton.new()
		button.text = "%s   ·   %d CR" % [product.display_name, product.price]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 65)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 26)
		button.toggle_mode = true
		button.button_group = group
		button.icon = product.icon
		button.pressed.connect(_select.bind(product.product_id))
		product_list.add_child(button)
		_buttons[product.product_id] = button

		if _selected_id == &"":
			_selected_id = product.product_id

	if _buttons.has(_selected_id):
		(_buttons[_selected_id] as Button).set_pressed_no_signal(true)


func _select(product_id: StringName) -> void:
	_selected_id = product_id
	feedback.text = ""
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(_wallet) or not is_instance_valid(_market):
		return

	balance_label.text = "CRÉDITOS  %d" % _wallet.balance
	var product: MarketProduct
	if _market.catalog != null:
		product = _market.catalog.find_product(_selected_id)

	if product == null:
		category_label.text = ""
		product_name.text = "Nenhum produto disponível"
		description.text = ""
		price_label.text = ""
		availability.text = ""
		buy_button.disabled = true
		return

	category_label.text = product.get_category()
	product_name.text = product.display_name
	description.text = product.description
	price_label.text = "%d CR" % product.price
	var reason := _market.get_purchase_block_reason(_player, product.product_id)
	availability.text = "Disponível para compra" if reason.is_empty() else reason
	availability.color_source = GamePalette.Source.PRIMARY if reason.is_empty() else GamePalette.Source.WARNING
	buy_button.text = "COMPRAR · %d CR" % product.price
	buy_button.disabled = not reason.is_empty()


func _buy_selected() -> void:
	if not _owns_pause or not is_instance_valid(_market):
		return
	var result := _market.purchase(_player, _selected_id)
	feedback.text = str(result.get("message", ""))
	feedback.color_source = GamePalette.Source.PRIMARY if bool(result.get("ok", false)) else GamePalette.Source.DANGER
	_refresh()


func _on_balance_changed(_balance: int, _delta: int) -> void:
	_refresh()


func _disconnect_session() -> void:
	if is_instance_valid(_wallet) and _wallet.balance_changed.is_connected(_on_balance_changed):
		_wallet.balance_changed.disconnect(_on_balance_changed)
	if is_instance_valid(_player) and _player.tree_exiting.is_connected(close_market):
		_player.tree_exiting.disconnect(close_market)
	_market = null
	_player = null
	_wallet = null
