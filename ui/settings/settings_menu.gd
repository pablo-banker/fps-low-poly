class_name SettingsMenu
extends Control

signal back_requested

const CATEGORIES := {
	"video": "VÍDEO",
	"graphics": "GRÁFICOS",
	"audio": "ÁUDIO",
	"mouse": "MOUSE",
	"bindings": "TECLADO",
	"gameplay": "GAMEPLAY"
}

const PRESETS := {
	"Baixo": {"scale": 0.7, "msaa": 0, "fxaa": true, "shadows": 1024},
	"Médio": {"scale": 0.85, "msaa": 1, "fxaa": true, "shadows": 2048},
	"Alto": {"scale": 1.0, "msaa": 2, "fxaa": false, "shadows": 4096}
}

@onready var tabs: VBoxContainer = $Layout/Card/Content/Body/Tabs
@onready var category_title: ThemedLabel = $Layout/Card/Content/Body/Main/CategoryTitle
@onready var scroll: ScrollContainer = $Layout/Card/Content/Body/Main/Scroll
@onready var rows: VBoxContainer = $Layout/Card/Content/Body/Main/Scroll/Rows
@onready var status: ThemedLabel = $Layout/Card/Content/Footer/Status
@onready var restore_button: ThemedButton = $Layout/Card/Content/Footer/Restore
@onready var apply_button: ThemedButton = $Layout/Card/Content/Footer/Apply
@onready var back_button: ThemedButton = $Layout/Card/Content/Footer/Back

@onready var overlay: Control = $Confirm
@onready var confirm_title: ThemedLabel = $Confirm/Center/Panel/Content/Title
@onready var confirm_message: ThemedLabel = $Confirm/Center/Panel/Content/Message
@onready var confirm_button: ThemedButton = $Confirm/Center/Panel/Content/Buttons/Confirm
@onready var cancel_button: ThemedButton = $Confirm/Center/Panel/Content/Buttons/Cancel

var store: GameSettingsStore
var draft: Dictionary = {}
var category: String = "video"
var _tab_buttons: Dictionary = {}
var _capture_action: String = ""
var _capture_slot: int = -1
var _capture_button: Button
var _confirm_kind: String = ""
var _seconds_left: int = 0
var _timer: Timer
var _preset_option: OptionButton


func _ready() -> void:
	store = get_node_or_null("/root/GameSettings") as GameSettingsStore
	overlay.hide()
	_timer = Timer.new()
	_timer.wait_time = 1.0
	add_child(_timer)
	_timer.timeout.connect(_on_timer)
	apply_button.pressed.connect(_apply)
	restore_button.pressed.connect(_restore)
	back_button.pressed.connect(request_back)
	confirm_button.pressed.connect(_confirm)
	cancel_button.pressed.connect(_cancel_confirm)

	for key in CATEGORIES:
		var button := _make_button(CATEGORIES[key], Vector2(210, 55))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select_category.bind(key))
		tabs.add_child(button)
		_tab_buttons[key] = button


func open_settings() -> void:
	if not is_instance_valid(store):
		push_error("SettingsMenu: Add game_settings.gd as the GameSettings autoload.")
		status.text = "Gerenciador de configurações ausente."
		apply_button.disabled = true
		restore_button.disabled = true
		show()
		return

	draft = store.snapshot()
	_cancel_capture()
	overlay.hide()
	show()
	_select_category("video")


func _select_category(key: String) -> void:
	if _capture_action != "":
		_cancel_capture()
	category = key
	scroll.scroll_vertical = 0
	_rebuild()


func _rebuild() -> void:
	var previous_scroll := scroll.scroll_vertical
	_preset_option = null
	category_title.text = CATEGORIES[category]

	for key in _tab_buttons:
		var button: ThemedButton = _tab_buttons[key]
		button.normal_source = GamePalette.Source.PRIMARY if key == category else GamePalette.Source.TEXT_SECONDARY
		button.button_pressed = false

	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()

	match category:
		"video": _video_rows()
		"graphics": _graphics_rows()
		"audio": _audio_rows()
		"mouse": _mouse_rows()
		"bindings": _binding_rows()
		"gameplay": _gameplay_rows()

	scroll.set_deferred("scroll_vertical", previous_scroll)
	_refresh_footer()


# ==================================================
# CATEGORY CONTENT
# ==================================================

func _video_rows() -> void:
	var video: Dictionary = draft["video"]
	_add_choice("Modo de tela", ["Janela", "Tela cheia"], ["windowed", "fullscreen"], video["mode"], func(value):
		_set_value("video", "mode", value)
		_rebuild.call_deferred()
	)

	var sizes: Array = [
		Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
		Vector2i(2304, 1296), Vector2i(2560, 1440), Vector2i(2880, 1620),
		Vector2i(3200, 1800), Vector2i(3840, 2160)
	]
	var current: Vector2i = video["resolution"]
	var available: Array = []
	var labels: Array = []
	var screen_size := DisplayServer.screen_get_size()

	for resolution: Vector2i in sizes:
		if screen_size == Vector2i.ZERO or (resolution.x <= screen_size.x and resolution.y <= screen_size.y) or resolution == current:
			available.append(resolution)

	if current not in available:
		available.append(current)

	for resolution: Vector2i in available:
		labels.append("%d × %d" % [resolution.x, resolution.y])

	var res_option := _add_choice("Resolução da janela", labels, available, current, func(value): _set_value("video", "resolution", value))
	res_option.disabled = video["mode"] == "fullscreen"

	_add_check("Sincronização vertical (VSync)", video["vsync"], func(value): _set_value("video", "vsync", value))

	var caps: Array = [0, 30, 60, 90, 120, 144, 165, 240]
	if video["fps"] not in caps:
		caps.append(video["fps"])
	var cap_names: Array = []
	for cap: int in caps:
		cap_names.append("Sem limite" if cap == 0 else "%d FPS" % cap)

	_add_choice("Limite de FPS", cap_names, caps, video["fps"], func(value): _set_value("video", "fps", value))


func _graphics_rows() -> void:
	var graphics: Dictionary = draft["graphics"]
	var selected_preset := "Personalizado"
	for preset in PRESETS:
		if graphics == PRESETS[preset]:
			selected_preset = preset

	_preset_option = _add_choice("Predefinição", ["Personalizado", "Baixo", "Médio", "Alto"], ["Personalizado", "Baixo", "Médio", "Alto"], selected_preset, func(value):
		if PRESETS.has(value):
			draft["graphics"] = PRESETS[value].duplicate(true)
			_rebuild.call_deferred()
	)

	_add_slider("Escala de renderização 3D", 50.0, 100.0, 5.0, float(graphics["scale"]) * 100.0, "%", func(value): _set_value("graphics", "scale", value / 100.0))

	_add_choice("Antialiasing MSAA", ["Desligado", "2×", "4×", "8×"], [0, 1, 2, 3], graphics["msaa"], func(value): _set_value("graphics", "msaa", value))
	_add_check("Antialiasing FXAA", graphics["fxaa"], func(value): _set_value("graphics", "fxaa", value))

	_add_choice("Resolução das sombras", ["Baixa (512)", "Média (1024)", "Alta (2048)", "Muito alta (4096)", "Ultra (8192)"], [512, 1024, 2048, 4096, 8192], graphics["shadows"], func(value): _set_value("graphics", "shadows", value))


func _audio_rows() -> void:
	var names := {"Master": "Volume geral", "Music": "Música", "SFX": "Efeitos sonoros", "Ambience": "Ambiente", "UI": "Interface"}
	for bus in draft["audio"]:
		_add_slider(str(names.get(bus, bus)), 0, 100, 1, float(draft["audio"][bus]) * 100, "%", func(value): _set_value("audio", bus, value / 100.0))


func _mouse_rows() -> void:
	var mouse: Dictionary = draft["mouse"]
	_add_slider("Sensibilidade do mouse", 10, 300, 5, float(mouse["sensitivity"]) * 100, "%", func(value): _set_value("mouse", "sensitivity", value / 100.0))
	_add_slider("Sensibilidade ao mirar (ADS)", 10, 200, 5, float(mouse["ads_sensitivity"]) * 100, "%", func(value): _set_value("mouse", "ads_sensitivity", value / 100.0))
	_add_check("Inverter eixo vertical", mouse["invert_y"], func(value): _set_value("mouse", "invert_y", value))


func _gameplay_rows() -> void:
	var gameplay: Dictionary = draft["gameplay"]
	_add_slider("Campo de visão (FOV)", 75, 125, 5, float(gameplay["fov"]) * 100, "%", func(value): _set_value("gameplay", "fov", value / 100.0))
	_add_slider("Movimento vertical da câmera", 0, 100, 5, float(gameplay["head_bob"]) * 100, "%", func(value): _set_value("gameplay", "head_bob", value / 100.0))
	_add_slider("Inclinação lateral da câmera", 0, 100, 5, float(gameplay["camera_tilt"]) * 100, "%", func(value): _set_value("gameplay", "camera_tilt", value / 100.0))


func _binding_rows() -> void:
	for action in store.get_bindable_actions():
		var key := String(action)
		var row := _row(store.action_label(key))
		var slots: Array = draft["bindings"][key]

		for index in range(2):
			var button := _make_button(store.binding_text(slots[index]), Vector2(135, 42))
			button.pressed.connect(_begin_capture.bind(key, index, button))
			row.add_child(button)

			var clear := _make_button("×", Vector2(36, 42))
			clear.tooltip_text = "Remover atalho"
			clear.pressed.connect(_clear_binding.bind(key, index))
			row.add_child(clear)


# ==================================================
# INPUT REMAPPING
# ==================================================

func _begin_capture(action: String, slot: int, button: Button) -> void:
	_cancel_capture()
	_capture_action = action
	_capture_slot = slot
	_capture_button = button
	button.text = "PRESSIONE..."
	status.text = "Pressione uma tecla ou botão do mouse • Esc cancela"


func handle_capture(event: InputEvent) -> bool:
	if _capture_action == "":
		return false

	if event.is_action_pressed("ui_cancel"):
		_cancel_capture()
		return true

	if not (event is InputEventKey or event is InputEventMouseButton):
		return false

	if not event.is_pressed() or event.is_echo():
		return true

	var binding := store.encode_input(event)
	if binding.is_empty():
		return true

	var conflict := store.find_conflict(draft["bindings"], _capture_action, _capture_slot, binding)

	if conflict != "":
		status.text = "Atalho em uso: " + store.action_label(conflict)
		return true

	draft["bindings"][_capture_action][_capture_slot] = binding
	_cancel_capture()
	_rebuild.call_deferred()
	return true


func _clear_binding(action: String, slot: int) -> void:
	draft["bindings"][action][slot] = {}
	_cancel_capture()
	_rebuild.call_deferred()


func _cancel_capture() -> void:
	if is_instance_valid(_capture_button) and _capture_action != "":
		_capture_button.text = store.binding_text(draft["bindings"][_capture_action][_capture_slot])
	_capture_action = ""
	_capture_slot = -1
	_capture_button = null
	_refresh_footer()


# ==================================================
# APPLY / RESTORE / CONFIRMATION
# ==================================================

func _set_value(section: String, key: String, value: Variant) -> void:
	draft[section][key] = value
	if section == "graphics" and is_instance_valid(_preset_option):
		var preset_index := 0
		var index := 1
		for preset in PRESETS:
			if draft["graphics"] == PRESETS[preset]:
				preset_index = index
			index += 1
		_preset_option.select(preset_index)
	_refresh_footer()


func _refresh_footer() -> void:
	if not is_instance_valid(store) or draft.is_empty():
		return
	var dirty := draft != store.values
	apply_button.disabled = not dirty
	status.text = "Alterações pendentes" if dirty else "Configurações salvas"


func _restore() -> void:
	_cancel_capture()
	store.restore_section(draft, category)
	_rebuild()


func _apply() -> void:
	_cancel_capture()

	if store.display_changed(draft):
		_seconds_left = 12
		_show_dialog("display", "MANTER ALTERAÇÕES?", "A resolução anterior será restaurada em 12 segundos.")
		store.preview_display(draft["video"])
		_timer.start()
	else:
		_commit()


func _commit() -> void:
	var error := store.apply_settings(draft)
	draft = store.snapshot()
	_rebuild()
	if error != OK:
		status.text = "Aplicado, mas não foi possível salvar."


func request_back() -> void:
	_cancel_capture()
	if is_instance_valid(store) and not draft.is_empty() and draft != store.values:
		_show_dialog("discard", "DESCARTAR ALTERAÇÕES?", "As alterações não aplicadas serão perdidas.")
	else:
		back_requested.emit()


func handle_escape() -> void:
	if _capture_action != "":
		_cancel_capture()
	elif _confirm_kind != "":
		_cancel_confirm()
	else:
		request_back()


func _show_dialog(kind: String, title: String, message: String) -> void:
	_confirm_kind = kind
	confirm_title.text = title
	confirm_message.text = message
	confirm_button.text = "MANTER" if kind == "display" else "DESCARTAR"
	cancel_button.text = "REVERTER" if kind == "display" else "VOLTAR"
	overlay.show()
	cancel_button.grab_focus()


func _on_timer() -> void:
	_seconds_left -= 1
	if _seconds_left <= 0:
		_cancel_confirm()
	else:
		confirm_message.text = "A resolução anterior será restaurada em %d segundos." % _seconds_left


func _confirm() -> void:
	var kind := _confirm_kind
	_timer.stop()
	_confirm_kind = ""
	overlay.hide()
	if kind == "display":
		_commit()
	elif kind == "discard":
		draft = store.snapshot()
		back_requested.emit()


func _cancel_confirm() -> void:
	var kind := _confirm_kind
	_timer.stop()
	_confirm_kind = ""
	overlay.hide()
	if kind == "display":
		store.preview_display(store.values["video"])
		for key in GameSettingsStore.DISPLAY_KEYS:
			draft["video"][key] = store.values["video"][key]
		_rebuild()
		status.text = "Modo de tela restaurado."


# ==================================================
# REUSABLE THEMED CONTROLS
# ==================================================

func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 64
	row.add_theme_constant_override("separation", 12)
	var label := _make_label(title, 27)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	rows.add_child(row)
	return row


func _make_label(value: String, font_size: int) -> ThemedLabel:
	var label := ThemedLabel.new()
	label.text = value
	label.typeface_source = GameFont.Source.PRIMARY_SEMIBOLD
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_button(value: String, minimum: Vector2) -> ThemedButton:
	var button := ThemedButton.new()
	button.text = value
	button.custom_minimum_size = minimum
	button.typeface_source = GameFont.Source.PRIMARY_SEMIBOLD
	button.add_theme_font_size_override("font_size", 25)
	return button


func _add_choice(title: String, labels: Array, choices: Array, current: Variant, callback: Callable) -> ThemedOptionButton:
	var row := _row(title)
	var button := ThemedOptionButton.new()
	button.custom_minimum_size = Vector2(300, 48)
	button.typeface_source = GameFont.Source.PRIMARY_SEMIBOLD
	button.add_theme_font_size_override("font_size", 25)

	for label in labels:
		button.add_item(str(label))

	button.select(maxi(0, choices.find(current)))
	button.item_selected.connect(func(index: int): callback.call(choices[index]))
	row.add_child(button)
	return button


func _add_slider(title: String, minimum: float, maximum: float, step: float, current: float, suffix: String, callback: Callable) -> void:
	var row := _row(title)
	var slider := ThemedHSlider.new()
	slider.custom_minimum_size = Vector2(240, 42)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = current
	var amount := _make_label("%d%s" % [roundi(slider.value), suffix], 25)
	amount.custom_minimum_size = Vector2(70, 0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slider.value_changed.connect(func(value: float):
		amount.text = "%d%s" % [roundi(value), suffix]
		callback.call(value)
	)
	row.add_child(slider)
	row.add_child(amount)


func _add_check(title: String, current: bool, callback: Callable) -> void:
	var row := _row(title)
	var check := ThemedCheckBox.new()
	check.custom_minimum_size = Vector2(300, 45)
	check.typeface_source = GameFont.Source.PRIMARY_SEMIBOLD
	check.add_theme_font_size_override("font_size", 25)
	check.button_pressed = current
	check.text = "Ativado" if current else "Desativado"
	check.toggled.connect(func(value: bool):
		check.text = "Ativado" if value else "Desativado"
		callback.call(value)
	)
	row.add_child(check)


func _exit_tree() -> void:
	if _confirm_kind == "display" and is_instance_valid(store) and store.is_inside_tree():
		store.preview_display(store.values["video"])
