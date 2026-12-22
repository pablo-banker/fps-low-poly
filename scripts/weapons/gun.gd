class_name Gun
extends Node3D


enum FireMode {
	SINGLE,
	AUTOMATIC
}


signal fired
signal ammo_changed
signal reload_started
signal reload_finished


# ==================================================
# WEAPON INFO
# ==================================================

@export_category("Weapon Info")
@export var weapon_id: StringName
@export var display_name: String


# ==================================================
# WEAPON STATS
# ==================================================

@export_category("Weapon Stats")
@export var damage: float = 25.0


# ==================================================
# FIRE SETTINGS
# ==================================================

@export_category("Fire Settings")
@export var fire_mode: FireMode = FireMode.SINGLE
@export var fire_rate: float = 3.0


# ==================================================
# MAGAZINE
# ==================================================

@export_category("Magazine")
@export var magazine_template: Magazine
@export var starting_magazines: int = 3


# ==================================================
# AUDIO
# ==================================================

@export_category("Audio")
@export var min_pitch: float = 0.95
@export var max_pitch: float = 1.05

@export var shoot_sound: AudioStreamPlayer3D
@export var dry_fire_sound: AudioStreamPlayer3D


# ==================================================
# SHELL EFFECT
# ==================================================

@export_category("Shell Effect")
@export var shell_scene: PackedScene
@export var shell_scale: Vector3 = Vector3.ONE
@export var shell_eject_point: Marker3D


# ==================================================
# DRY FIRE
# ==================================================

@export_category("Dry Fire")
@export var dry_fire_cooldown: float = 0.25


# ==================================================
# VIEW MODEL
# ==================================================

@export_category("ViewModel")

@export var animation_library: StringName

@export var grip_r: Marker3D
@export var grip_l: Marker3D

@export_group("Secondary Grips")

@export var slide_grip: Marker3D
@export var magazine_grip: Marker3D

@export_group("Initial Transform")

@export var init_position: Vector3 = Vector3.ZERO
@export var init_rotation: Vector3 = Vector3.ZERO


# ==================================================
# WEAPON COMPONENTS
# ==================================================

@export_category("Weapon Components")

@export var animation_player: AnimationPlayer
@export var muzzle: Marker3D
@export var recoil_controller: WeaponRecoilController


# ==================================================
# ANIMATED PARTS
# ==================================================

@export_category("Animated Parts")

@export var magazine_mesh: Node3D
@export var slide_mesh: Node3D
@export var trigger_mesh: Node3D
@export var bolt_mesh: Node3D
@export var charging_handle_mesh: Node3D
@export var cylinder_mesh: Node3D
@export var pump_mesh: Node3D


# ==================================================
# INTERNAL STATE
# ==================================================

var view_model: ViewModel

var fire_cooldown: float = 0.0

var is_reloading: bool = false

var weapon_instance: WeaponInstance = WeaponInstance.new()


var current_magazine: Magazine:
	get:
		return weapon_instance.current_magazine

	set(value):
		weapon_instance.current_magazine = value


var magazines: Array[Magazine]:
	get:
		return weapon_instance.magazines


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	setup_magazines()

	if is_instance_valid(animation_player):
		animation_player.animation_finished.connect(
			on_weapon_animation_finished
		)

	apply_slide_state()


func setup_magazines() -> void:
	weapon_instance.initialize(
		magazine_template,
		starting_magazines
	)


func apply_initial_transform() -> void:
	position = init_position
	rotation_degrees = init_rotation


# ==================================================
# UPDATE
# ==================================================

func _process(delta: float) -> void:
	fire_cooldown = maxf(
		fire_cooldown - delta,
		0.0
	)

	if not is_equipped():
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if Input.is_action_just_pressed("reload"):
		reload()

	match fire_mode:

		FireMode.SINGLE:
			if Input.is_action_just_pressed("shoot"):
				shoot()

		FireMode.AUTOMATIC:
			if Input.is_action_pressed("shoot"):
				shoot()


# ==================================================
# EQUIPPED STATE
# ==================================================

func is_equipped() -> bool:
	if not is_instance_valid(view_model):
		return false

	return view_model.get_gun() == self


func can_use_weapon() -> bool:
	if not is_instance_valid(view_model):
		return false

	if view_model.is_switching:
		return false

	if view_model.get_gun() != self:
		return false

	return true


# ==================================================
# EMPTY STATE
# ==================================================

func is_empty() -> bool:
	if current_magazine == null:
		return true

	return current_magazine.current_ammo <= 0


# ==================================================
# SHOOT
# ==================================================

func shoot() -> void:
	if not can_use_weapon():
		return

	if not is_equipped():
		return

	if is_reloading:
		return

	if fire_cooldown > 0.0:
		return

	if fire_rate <= 0.0:
		return

	if current_magazine == null:
		return

	if not current_magazine.consume_ammo():
		if Input.is_action_just_pressed("shoot"):
			play_dry_fire()

		return

	fire_cooldown = 1.0 / fire_rate

	play_shoot_animation()
	play_shoot_sound()
	play_muzzle_flash()
	spawn_shell()

	fired.emit()
	ammo_changed.emit()

	print_ammo()


# ==================================================
# SHOOT ANIMATION
# ==================================================

func play_shoot_animation() -> void:
	if not is_instance_valid(animation_player):
		return

	if not animation_player.has_animation(&"shoot"):

		if is_empty():
			apply_empty_slide.call_deferred()

		return

	animation_player.stop()
	animation_player.play(&"shoot")


# ==================================================
# WEAPON ANIMATIONS
# ==================================================

func play_weapon_animation(
	animation_name: StringName
) -> bool:

	if not is_instance_valid(animation_player):
		return false

	if not animation_player.has_animation(animation_name):
		return false

	var animation: Animation = (
		animation_player.get_animation(animation_name)
	)

	if animation.loop_mode != Animation.LOOP_NONE:
		push_warning(
			"Weapon animation cannot loop: "
			+ str(animation_name)
		)
		return false

	animation_player.stop(true)

	animation_player.play(
		animation_name,
		0.0
	)

	return true


# ==================================================
# WEAPON POSES
# ==================================================

func apply_weapon_pose(
	animation_name: StringName
) -> void:

	if not is_instance_valid(animation_player):
		return

	if not animation_player.has_animation(animation_name):
		return

	var animation: Animation = (
		animation_player.get_animation(animation_name)
	)

	animation_player.stop(true)

	animation_player.play(
		animation_name,
		0.0
	)

	# Apply the final frame without playing audio.

	animation_player.seek(
		animation.length,
		true,
		true
	)

	animation_player.pause()


# ==================================================
# SLIDE STATE
# ==================================================

func apply_slide_state() -> void:
	if is_empty():
		apply_weapon_pose(&"slide_empty")

	else:
		apply_weapon_pose(&"slide_closed")


func apply_empty_slide() -> void:
	if not is_equipped():
		return

	if is_reloading:
		return

	if view_model.is_switching:
		return

	if not is_empty():
		return

	if not is_instance_valid(animation_player):
		return

	if animation_player.current_animation == &"slide_empty":
		return

	play_weapon_animation(&"slide_empty")


# ==================================================
# WEAPON ANIMATION EVENTS
# ==================================================

func on_weapon_animation_finished(
	animation_name: StringName
) -> void:

	if animation_name != &"shoot":
		return

	if is_empty():
		apply_empty_slide.call_deferred()


# ==================================================
# SHOOT SOUND
# ==================================================

func play_shoot_sound() -> void:
	if not is_instance_valid(shoot_sound):
		return

	shoot_sound.pitch_scale = randf_range(
		min_pitch,
		max_pitch
	)

	shoot_sound.play()


# ==================================================
# MUZZLE FLASH
# ==================================================

func play_muzzle_flash() -> void:
	if not is_instance_valid(muzzle):
		return

	if muzzle.has_method("play"):
		muzzle.call("play")


# ==================================================
# SHELL EFFECT
# ==================================================

func spawn_shell() -> void:
	if shell_scene == null:
		return

	if not is_instance_valid(shell_eject_point):
		return

	var shell = shell_scene.instantiate()

	get_tree().current_scene.add_child(shell)

	shell.global_transform = (
		shell_eject_point.global_transform
	)

	shell.scale = shell_scale

	shell.linear_velocity = Vector3(
		randf_range(-1.0, 1.0),
		randf_range(1.0, 2.0),
		randf_range(-1.0, 1.0)
	)

	shell.angular_velocity = Vector3(
		randf_range(-8.0, 8.0),
		randf_range(-8.0, 8.0),
		randf_range(-8.0, 8.0)
	)


# ==================================================
# DRY FIRE
# ==================================================

func play_dry_fire() -> void:
	fire_cooldown = dry_fire_cooldown

	if not is_instance_valid(dry_fire_sound):
		return

	dry_fire_sound.pitch_scale = randf_range(
		min_pitch,
		max_pitch
	)

	dry_fire_sound.play()


# ==================================================
# MAGAZINE SELECTION
# ==================================================

func get_best_magazine_index() -> int:
	if current_magazine == null:
		return -1

	var best_index: int = -1
	var highest_ammo: int = 0

	for i in range(magazines.size()):
		var magazine = magazines[i]

		if magazine == null:
			continue

		if magazine.magazine_type != current_magazine.magazine_type:
			continue

		if magazine.current_ammo > highest_ammo:
			highest_ammo = magazine.current_ammo
			best_index = i

	return best_index


# ==================================================
# RELOAD
# ==================================================

func reload() -> void:
	if not can_use_weapon():
		return

	if not is_equipped():
		return

	if is_reloading:
		return

	if current_magazine == null:
		return

	if current_magazine.is_full():
		return

	if not view_model.has_animation(&"reload"):
		return

	var index: int = get_best_magazine_index()

	if index == -1:
		return

	if magazines[index].current_ammo <= current_magazine.current_ammo:
		return

	is_reloading = true
	reload_started.emit()

	# Stop internal weapon animation.

	if is_instance_valid(animation_player):
		animation_player.stop(true)

	# Close the slide before reloading.
	# This animation is optional.

	if is_empty():
		if play_weapon_animation(&"slide_closed"):
			await animation_player.animation_finished

	# Play the ViewModel reload animation.

	view_model.play_animation(&"reload")

	await view_model.animation_player.animation_finished

	# Swap magazines while preserving ammunition.

	var old_magazine = current_magazine

	current_magazine = magazines[index]
	magazines[index] = old_magazine

	is_reloading = false

	# Restore idle and synchronize weapon state.

	view_model.apply_idle_pose()

	apply_slide_state()

	reload_finished.emit()
	ammo_changed.emit()

	print_ammo()


# ==================================================
# RECOIL
# ==================================================

func get_shot_offset(
	horizontal_speed: float,
	is_grounded: bool,
	is_crouching: bool,
	aim_weight: float
) -> Vector2:

	if not is_instance_valid(recoil_controller):
		return Vector2.ZERO

	return recoil_controller.register_shot(
		horizontal_speed,
		is_grounded,
		is_crouching,
		aim_weight
	)


# ==================================================
# DEBUG
# ==================================================

func print_ammo() -> void:
	print("------------------------")

	print("Weapon: ", display_name)

	if current_magazine != null:
		print(
			"Current Magazine: ",
			current_magazine.current_ammo,
			"/",
			current_magazine.capacity
		)

	for i in range(magazines.size()):
		var magazine = magazines[i]

		print(
			"Magazine ", i + 1, ": ",
			magazine.current_ammo,
			"/",
			magazine.capacity
		)
