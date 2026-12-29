class_name PauseMenu
extends Control

@onready var pause_page: Control = $PausePage
@onready var settings: SettingsMenu = $SettingsMenu
@onready var exit_confirm: Control = $ExitConfirm
@onready var resume_button: ThemedButton = $PausePage/Menu/Resume

var _paused_by_menu: bool = false
var _previous_mouse_mode: Input.MouseMode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	self.hide()
	settings.hide()
	exit_confirm.hide()
	resume_button.pressed.connect(resume_game)
	$PausePage/Menu/Settings.pressed.connect(_open_settings)
	$PausePage/Menu/Quit.pressed.connect(_open_exit)
	$ExitConfirm/Center/Panel/Content/Buttons/Cancel.pressed.connect(_close_exit)
	$ExitConfirm/Center/Panel/Content/Buttons/Yes.pressed.connect(get_tree().quit)
	settings.back_requested.connect(_close_settings)


func _input(event: InputEvent) -> void:
	# Ignore Escape while another modal (e.g. MarketMenu) owns the pause.
	if get_tree().paused and not _paused_by_menu:
		return

	if _paused_by_menu and settings.visible and settings.handle_capture(event):
		get_viewport().set_input_as_handled()
		return

	if not event.is_action_pressed("ui_cancel") or event.is_echo():
		return

	get_viewport().set_input_as_handled()

	if not _paused_by_menu:
		if not get_tree().paused:
			pause_game()
	elif settings.visible:
		settings.handle_escape()
	elif exit_confirm.visible:
		_close_exit()
	else:
		resume_game()


func pause_game() -> void:
	if _paused_by_menu:
		return
	_previous_mouse_mode = Input.mouse_mode
	_paused_by_menu = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	self.show()
	pause_page.show()
	settings.hide()
	exit_confirm.hide()
	resume_button.grab_focus()


func resume_game() -> void:
	if not _paused_by_menu:
		return
	self.hide()
	_paused_by_menu = false
	Input.mouse_mode = _previous_mouse_mode
	get_tree().paused = false


func _open_settings() -> void:
	pause_page.hide()
	settings.open_settings()


func _close_settings() -> void:
	settings.hide()
	pause_page.show()
	resume_button.grab_focus()


func _open_exit() -> void:
	exit_confirm.show()
	$ExitConfirm/Center/Panel/Content/Buttons/Cancel.grab_focus()


func _close_exit() -> void:
	exit_confirm.hide()
	resume_button.grab_focus()


func _exit_tree() -> void:
	if _paused_by_menu and is_instance_valid(get_tree()):
		Input.mouse_mode = _previous_mouse_mode
		get_tree().paused = false
