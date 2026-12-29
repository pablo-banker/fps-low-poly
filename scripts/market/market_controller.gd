class_name MarketController
extends Node

signal purchase_completed(player: Player, product_id: StringName, price: int)

@export var catalog: MarketCatalog

var _purchasing: bool = false


# ==================================================
# PUBLIC API
# ==================================================

func get_wallet(player: Player) -> CreditComponent:
	if not is_instance_valid(player) or player.is_dead or not player.gameplay_enabled:
		return null
	return player.get_node_or_null("Components/CreditComponent") as CreditComponent


func get_purchase_block_reason(player: Player, product_id: StringName) -> String:
	if _purchasing:
		return "Aguarde a conclusão da compra."
	return _validate_purchase(player, product_id)


func purchase(player: Player, product_id: StringName) -> Dictionary:
	if _purchasing:
		return _result(false, "Aguarde a conclusão da compra.")

	var reason := _validate_purchase(player, product_id)
	if not reason.is_empty():
		return _result(false, reason)

	var product := catalog.find_product(product_id)
	var wallet := get_wallet(player)
	# Capture the authoritative resource price; never trust a UI price.
	var price := product.price
	_purchasing = true

	if not wallet.try_spend(price):
		_purchasing = false
		return _result(false, "Créditos insuficientes.")

	if not _deliver(player, product):
		# Deliveries below are synchronous and leave inventory unchanged on failure.
		wallet.add_credits(price)
		_purchasing = false
		return _result(false, "Não foi possível entregar. Créditos devolvidos.")

	purchase_completed.emit(player, product_id, price)
	_purchasing = false
	return _result(true, "Compra realizada: %s." % product.display_name)


# ==================================================
# VALIDATION
# ==================================================

func _validate_purchase(player: Player, product_id: StringName) -> String:
	var wallet := get_wallet(player)
	if wallet == null:
		return "Jogador indisponível."

	if catalog == null:
		return "Catálogo indisponível."

	var product := catalog.find_product(product_id)
	if product == null or not product.enabled or product.price <= 0:
		return "Produto indisponível."

	var delivery_reason := _delivery_block_reason(player, product)
	if not delivery_reason.is_empty():
		return delivery_reason

	if not wallet.can_afford(product.price):
		return "Créditos insuficientes."

	return ""


func _delivery_block_reason(player: Player, product: MarketProduct) -> String:
	match product.kind:
		MarketProduct.Kind.WEAPON:
			if product.weapon_data == null or product.weapon_data.weapon_scene == null:
				return "Arma indisponível."
			if not _valid_magazine(product.magazine_template):
				return "Carregador inicial não configurado."
			if not is_instance_valid(player.inventory):
				return "Inventário indisponível."

			var candidate := WeaponInstance.new()
			candidate.data = product.weapon_data
			if not player.inventory.can_add_weapon(candidate):
				return "O slot desta arma está ocupado."

		MarketProduct.Kind.MAGAZINE:
			if not _valid_magazine(product.magazine_template):
				return "Carregador indisponível."
			var weapon := _find_weapon(player, product.compatible_weapon_id)
			if weapon == null:
				return "Você não possui a arma compatível."
			if is_instance_valid(player.gun) and player.gun.weapon_instance == weapon and player.gun.is_reloading:
				return "Conclua a recarga antes de comprar."
			if not weapon.initialized or weapon.current_magazine == null:
				return "Equipe a arma uma vez antes de comprar."
			if weapon.current_magazine.magazine_type != product.magazine_template.magazine_type:
				return "Carregador incompatível."
			if weapon.current_magazine.capacity != product.magazine_template.capacity:
				return "Carregador incompatível."
			if _magazine_count(weapon) >= product.max_total_magazines and _empty_reserve_index(weapon) < 0:
				return "Limite de carregadores. Nenhuma reserva vazia para trocar."

		MarketProduct.Kind.ITEM:
			if product.item_data == null or product.item_data.view_model_scene == null or product.item_data.world_scene_path.is_empty() or not ResourceLoader.exists(product.item_data.world_scene_path):
				return "Item ainda não integrado."
			if not is_instance_valid(player.item_inventory):
				return "Inventário de itens indisponível."
			if player.item_inventory.is_full():
				return "Inventário de itens cheio."

		_:
			return "Produto indisponível."

	return ""


# ==================================================
# DELIVERY
# ==================================================

func _deliver(player: Player, product: MarketProduct) -> bool:
	# Recheck capacity/compatibility after wallet signals, before mutating.
	if not is_instance_valid(get_wallet(player)) or not _delivery_block_reason(player, product).is_empty():
		return false

	match product.kind:
		MarketProduct.Kind.WEAPON:
			var weapon := WeaponInstance.new()
			weapon.data = product.weapon_data
			# WeaponInstance.initialize() is idempotent; equipping will not duplicate magazines.
			var template := _full_magazine(product.magazine_template)
			weapon.initialize(template, product.initial_magazines)
			return player.inventory.add_weapon(weapon) >= 0

		MarketProduct.Kind.MAGAZINE:
			var weapon := _find_weapon(player, product.compatible_weapon_id)
			var magazine := _full_magazine(product.magazine_template)
			if _magazine_count(weapon) >= product.max_total_magazines:
				var empty_index := _empty_reserve_index(weapon)
				if empty_index < 0:
					return false
				weapon.magazines[empty_index] = magazine
			else:
				weapon.magazines.append(magazine)

			# WeaponAmmo already listens to this signal. Preserve the equipped
			# magazine and each other reserve exactly as they were.
			if is_instance_valid(player.gun) and player.gun.weapon_instance == weapon:
				player.gun.ammo_changed.emit()
			return true

		MarketProduct.Kind.ITEM:
			return player.item_inventory.add_item(product.item_data) >= 0

	return false


func _valid_magazine(template: Magazine) -> bool:
	return template != null and template.capacity > 0 and not template.magazine_type.is_empty()


func _full_magazine(template: Magazine) -> Magazine:
	var result := template.duplicate() as Magazine
	result.current_ammo = result.capacity
	return result


func _find_weapon(player: Player, weapon_id: StringName) -> WeaponInstance:
	if weapon_id == &"" or not is_instance_valid(player.inventory):
		return null
	for weapon in player.inventory.slots:
		if weapon != null and weapon.data != null and weapon.data.weapon_id == weapon_id:
			return weapon
	return null


func _magazine_count(weapon: WeaponInstance) -> int:
	var count := 1 if weapon.current_magazine != null else 0
	for magazine in weapon.magazines:
		if magazine != null:
			count += 1
	return count


func _empty_reserve_index(weapon: WeaponInstance) -> int:
	for i in range(weapon.magazines.size()):
		var magazine := weapon.magazines[i]
		if magazine == null or magazine.is_empty():
			return i
	return -1


func _result(ok: bool, message: String) -> Dictionary:
	return {"ok": ok, "message": message}
