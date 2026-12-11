class_name WeaponAmmo
extends Control


@export_group("References")

@export var weapon_holder: WeaponHolder
@export var magazine_indicator_scene: PackedScene


@export_group("Shot Animation")

@export var shot_scale: float = 1.08
@export var shot_duration: float = 0.15
@export var shot_border_alpha: float = 0.5


@export_group("Reload Animation")

@export var reload_scale: float = 1.12
@export var reload_duration: float = 0.25


@export_group("Switch Animation")

@export var switch_duration: float = 0.25
@export var switch_start_alpha: float = 0.2


# ==================================================
# REFERENCES
# ==================================================

@onready var border_control: Panel = $Border
@onready var content: Control = $Container

@onready var weapon_name: Label = \
	$Container/Header/Name

@onready var colt_icon: TextureRect = \
	$Container/Header/Icons/Colt

@onready var pistol_icon: TextureRect = \
	$Container/Header/Icons/Pistol

@onready var punch_icon: TextureRect = \
	$Container/Header/Icons/Punch

@onready var footer: Control = \
	$Container/Footer

@onready var current_ammo: Label = \
	$Container/Footer/Ammo/CurrentAmmo

@onready var total_ammo: Label = \
	$Container/Footer/Ammo/TotalAmmo

@onready var magazines_container: HBoxContainer = \
	$Container/Footer/Magazines


# ==================================================
# INTERNAL STATE
# ==================================================

var gun: Gun

var magazine_indicators: Array[MagazineIndicator] = []

var _last_ammo: int = -1
var _last_magazine: Magazine

var _ammo_tween: Tween
var _switch_tween: Tween

var _ammo_base_scale: Vector2
var _ammo_base_modulate: Color
var _border_base_alpha: float


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_ammo_base_scale = current_ammo.scale
	_ammo_base_modulate = current_ammo.modulate
	_border_base_alpha = border_control.modulate.a

	current_ammo.resized.connect(_update_pivot)

	_update_pivot()
	clear_magazines()

	if not is_instance_valid(weapon_holder):
		push_warning("WeaponAmmo: WeaponHolder not assigned.")
		return

	weapon_holder.weapon_changed.connect(
		on_weapon_changed
	)

	on_weapon_changed(weapon_holder.gun, true)


# ==================================================
# WEAPON SWITCH
# ==================================================

func on_weapon_changed(
	new_gun: Gun,
	instant: bool = false
) -> void:

	if is_instance_valid(gun):
		if gun.ammo_changed.is_connected(update_hud):
			gun.ammo_changed.disconnect(update_hud)

	_reset_ammo_animation()

	if _switch_tween != null and _switch_tween.is_valid():
		_switch_tween.kill()

	_switch_tween = null

	gun = new_gun

	_last_ammo = -1
	_last_magazine = null

	# Hide when unarmed
	if not is_instance_valid(gun):
		clear_magazines()
		hide()
		return

	# Show when armed
	show()

	if not gun.ammo_changed.is_connected(update_hud):
		gun.ammo_changed.connect(update_hud)

	footer.modulate.a = 1.0

	weapon_name.text = gun.display_name.to_upper()

	update_weapon_icon()
	update_hud(true)

	if instant:
		content.modulate.a = 1.0
	else:
		animate_weapon_switch()

# ==================================================
# HUD UPDATE
# ==================================================

func update_hud(instant: bool = false) -> void:
	if not is_instance_valid(gun):
		return

	if gun.current_magazine == null:
		return

	var magazine: Magazine = gun.current_magazine
	var ammo: int = magazine.current_ammo

	var reserve_ammo: int = get_reserve_ammo()

	current_ammo.text = "%02d" % ammo
	total_ammo.text = "/ %d" % reserve_ammo

	update_magazines(instant)

	if not instant and _last_ammo >= 0:

		if magazine != _last_magazine:
			animate_reload()

		elif ammo < _last_ammo:
			animate_shot()

		elif ammo > _last_ammo:
			animate_reload()

	_last_ammo = ammo
	_last_magazine = magazine


func get_reserve_ammo() -> int:
	var result: int = 0

	if not is_instance_valid(gun):
		return result

	for magazine in gun.magazines:
		if magazine != null:
			result += magazine.current_ammo

	return result


# ==================================================
# WEAPON ICON
# ==================================================

func update_weapon_icon() -> void:
	colt_icon.hide()
	pistol_icon.hide()
	punch_icon.hide()

	if not is_instance_valid(gun):
		punch_icon.show()
		return

	var weapon = weapon_holder.equipped_weapon

	if weapon == null or weapon.data == null:
		return

	match weapon.data.slot_type:

		WeaponData.SlotType.PRIMARY:
			colt_icon.show()

		WeaponData.SlotType.SECONDARY:
			pistol_icon.show()


func show_unarmed() -> void:
	weapon_name.text = "PUNCH"

	current_ammo.text = "00"
	total_ammo.text = "/ 0"

	colt_icon.hide()
	pistol_icon.hide()
	punch_icon.show()

	footer.modulate.a = 0.0

	clear_magazines()


# ==================================================
# MAGAZINES
# ==================================================

func update_magazines(instant: bool = false) -> void:
	if magazine_indicator_scene == null:
		return

	if not is_instance_valid(gun):
		return

	var magazines: Array[Magazine] = []

	if gun.current_magazine != null:
		magazines.append(gun.current_magazine)

	for magazine in gun.magazines:
		if magazine != null:
			magazines.append(magazine)

	# Remove excess indicators
	while magazine_indicators.size() > magazines.size():

		var indicator = magazine_indicators.pop_back()

		magazines_container.remove_child(indicator)
		indicator.queue_free()

	# Update or create indicators
	for i in range(magazines.size()):

		var magazine: Magazine = magazines[i]

		var is_new: bool = (
			i >= magazine_indicators.size()
		)

		var indicator: MagazineIndicator

		if is_new:
			var instance = magazine_indicator_scene.instantiate()

			indicator = instance as MagazineIndicator

			if indicator == null:
				instance.free()
				push_warning("Invalid magazine indicator scene.")
				return

			magazines_container.add_child(indicator)
			magazine_indicators.append(indicator)

		else:
			indicator = magazine_indicators[i]

		indicator.set_equipped(
			i == 0,
			instant or is_new
		)

		indicator.update_ammo(
			magazine.current_ammo,
			magazine.capacity,
			instant or is_new
		)


func clear_magazines() -> void:
	magazine_indicators.clear()

	for child in magazines_container.get_children():
		magazines_container.remove_child(child)
		child.queue_free()


# ==================================================
# SHOT ANIMATION
# ==================================================

func animate_shot() -> void:
	animate_ammo(
		shot_scale,
		shot_duration,
		GamePalette.Source.PRIMARY,
		shot_border_alpha
	)


# ==================================================
# RELOAD ANIMATION
# ==================================================

func animate_reload() -> void:
	animate_ammo(
		reload_scale,
		reload_duration,
		GamePalette.Source.PRIMARY,
		0.7
	)


# ==================================================
# AMMO ANIMATION
# ==================================================

func animate_ammo(
	punch_scale: float,
	duration: float,
	color_source: GamePalette.Source,
	border_alpha: float
) -> void:

	_kill_ammo_tween()

	var flash_color: Color = GamePalette.resolve(
		color_source,
		Color.WHITE
	)

	flash_color.a = _ammo_base_modulate.a

	current_ammo.scale = (
		_ammo_base_scale * punch_scale
	)

	current_ammo.modulate = flash_color

	border_control.modulate.a = (
		_border_base_alpha * border_alpha
	)

	_ammo_tween = create_tween()
	_ammo_tween.set_parallel(true)
	_ammo_tween.set_trans(Tween.TRANS_CUBIC)
	_ammo_tween.set_ease(Tween.EASE_OUT)

	_ammo_tween.tween_property(
		current_ammo,
		"scale",
		_ammo_base_scale,
		duration
	)

	_ammo_tween.tween_property(
		current_ammo,
		"modulate",
		_ammo_base_modulate,
		duration
	)

	_ammo_tween.tween_property(
		border_control,
		"modulate:a",
		_border_base_alpha,
		duration
	)


# ==================================================
# SWITCH ANIMATION
# ==================================================

func animate_weapon_switch() -> void:
	if _switch_tween != null and _switch_tween.is_valid():
		_switch_tween.kill()

	content.modulate.a = switch_start_alpha

	_switch_tween = create_tween()
	_switch_tween.set_trans(Tween.TRANS_CUBIC)
	_switch_tween.set_ease(Tween.EASE_OUT)

	_switch_tween.tween_property(
		content,
		"modulate:a",
		1.0,
		switch_duration
	)


# ==================================================
# HELPERS
# ==================================================

func _update_pivot() -> void:
	current_ammo.pivot_offset = current_ammo.size / 2.0


func _kill_ammo_tween() -> void:
	if _ammo_tween != null and _ammo_tween.is_valid():
		_ammo_tween.kill()

	_ammo_tween = null


func _reset_ammo_animation() -> void:
	_kill_ammo_tween()

	current_ammo.scale = _ammo_base_scale
	current_ammo.modulate = _ammo_base_modulate

	border_control.modulate.a = _border_base_alpha
