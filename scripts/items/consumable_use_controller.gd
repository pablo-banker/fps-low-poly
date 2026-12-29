class_name ConsumableUseController
extends Node

const FEEDBACK_SCENE = preload("res://ui/item_use/item_use_feedback.tscn")

var player: Player
var holder: WeaponHolder
var view_model: ViewModel
var inventory: ItemInventoryComponent
var feedback: ItemUseFeedback

var _item: ItemInstance
var _slot: int = -1
var _animation: StringName = &""
var _duration: float = 0.0
var _revision: int = 0
var _finishing: bool = false


func setup(source_player: Player, source_holder: WeaponHolder) -> void:
	player = source_player
	holder = source_holder
	view_model = holder.view_model
	inventory = player.item_inventory
	view_model.animation_player.animation_finished.connect(_on_animation_finished)
	holder.weapon_changed.connect(_on_equipment_changed)

	var hud := player.get_node_or_null("Head/HUD")
	if is_instance_valid(hud):
		feedback = FEEDBACK_SCENE.instantiate() as ItemUseFeedback
		hud.add_child(feedback)


func is_using() -> bool:
	return _item != null


# True means the input belongs to a consumable, even if its use is blocked.
func try_start() -> bool:
	var item := view_model.equipped_item
	if item == null:
		return false
	var data := item.data as ConsumableItemData
	if data == null:
		return false
	if is_using():
		return true
	if player.is_dead or not player.gameplay_enabled or view_model.is_switching or view_model.is_armed():
		return true
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or get_tree().paused:
		return true
	if not is_instance_valid(player.health):
		return true
	if player.health.is_full_health():
		_show_message("VIDA CHEIA")
		return true
	var slot := holder.equipped_item_slot
	if inventory.get_item(slot) != item:
		return true

	var path := view_model.get_animation_path(data.use_animation)
	if not view_model.animation_player.has_animation(path):
		_show_message("ANIMAÇÃO DE USO INDISPONÍVEL")
		return true
	var anim := view_model.animation_player.get_animation(path)
	if anim.loop_mode != Animation.LOOP_NONE or anim.length <= 0.0:
		_show_message("ANIMAÇÃO DE USO INVÁLIDA")
		return true

	_revision += 1
	_item = item
	_slot = slot
	_animation = path
	_duration = anim.length
	_finishing = false

	if not view_model.start_transition(data.use_animation):
		_clear_state()
		return true
	if is_instance_valid(feedback):
		feedback.show_progress("USANDO " + data.display_name.to_upper(), 0.0)
	return true


# Called by GrabComponent's physics loop, so normal scene pause freezes use.
func tick() -> void:
	if not is_using():
		return
	if not _can_continue():
		cancel(false)
		return
	if _finishing:
		return
	if not view_model.animation_player.is_playing() or view_model.animation_player.current_animation != _animation:
		cancel(true)
		return
	if is_instance_valid(feedback):
		feedback.set_progress(view_model.animation_player.current_animation_position / _duration)


func _can_continue() -> bool:
	return (
		is_using()
		and is_instance_valid(player)
		and player.gameplay_enabled
		and not player.is_dead
		and not view_model.is_switching
		and not view_model.is_armed()
		and view_model.equipped_item == _item
		and holder.equipped_item_slot == _slot
		and inventory.get_item(_slot) == _item
	)


func _on_animation_finished(animation_name: StringName) -> void:
	if not is_using() or _finishing or animation_name != _animation:
		return
	_finishing = true
	_finish.call_deferred(_revision)


func _finish(revision: int) -> void:
	if revision != _revision or not is_using():
		return
	if not _can_continue():
		cancel(false)
		return

	var item := _item
	var slot := _slot
	var data := item.data as ConsumableItemData
	if data == null or not is_instance_valid(player.health):
		cancel(true)
		return
	if player.health.is_full_health():
		_clear_state()
		view_model.apply_idle_pose()
		_show_message("VIDA CHEIA")
		return

	# Clear the use state before inventory signals; the revision invalidates
	# any queued completion. Consume exactly the instance originally equipped.
	_clear_state()
	if inventory.remove_item(slot) != item:
		view_model.apply_idle_pose()
		_show_message("USO CANCELADO")
		return
	var before := player.health.current_health
	player.heal(data.heal_amount)
	var actual := player.health.current_health - before

	if view_model.equipped_item == item and not view_model.is_switching:
		view_model.release_item_visual()
		holder.equip_weapon(null, true)

	_show_message("+%s HP" % str(snappedf(actual, 0.1)))


func cancel(restore_pose: bool = false, notify: bool = true) -> void:
	if not is_using():
		return
	var item := _item
	_clear_state()
	if restore_pose and not player.is_dead and not view_model.is_switching and view_model.equipped_item == item:
		view_model.apply_idle_pose()
	if notify:
		_show_message("USO CANCELADO")
	elif is_instance_valid(feedback):
		feedback.clear_feedback()


func _on_equipment_changed(_gun: Gun) -> void:
	# Never stop a new weapon's equip animation.
	cancel(false)


func _clear_state() -> void:
	_revision += 1
	_item = null
	_slot = -1
	_animation = &""
	_duration = 0.0
	_finishing = false


func _show_message(message: String) -> void:
	if is_instance_valid(feedback):
		feedback.show_message(message)
