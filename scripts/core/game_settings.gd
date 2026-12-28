class_name GameSettingsStore
extends Node

signal settings_applied

const FILE_PATH := "user://settings.cfg"
const DISPLAY_KEYS := ["mode", "resolution"]

const ACTION_LABELS := {
	"move_forward": "Andar para frente", "move_backward": "Andar para trás",
	"move_left": "Mover à esquerda", "move_right": "Mover à direita",
	"walk": "Andar devagar", "jump": "Pular", "crouch": "Agachar",
	"shoot": "Atirar / atacar", "aim": "Mirar", "reload": "Recarregar",
	"interact": "Interagir", "drop": "Soltar item",
	"slot_1": "Arma primária", "slot_2": "Arma secundária",
	"slot_3": "Mãos livres", "slot_4": "Item 4", "slot_5": "Item 5",
	"slot_6": "Item 6", "slot_7": "Item 7"
}

var defaults: Dictionary = {}
var values: Dictionary = {}


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_defaults()
	values = defaults.duplicate(true)
	var config := ConfigFile.new()

	if config.load(FILE_PATH) == OK:
		for section in defaults:
			for key in defaults[section]:
				var loaded = config.get_value(section, key, defaults[section][key])
				if typeof(loaded) == typeof(defaults[section][key]):
					values[section][key] = loaded

		_sanitize(values)
		_apply_display(values["video"])
		_apply_runtime()


func _build_defaults() -> void:
	var window := get_tree().root
	var mode := "fullscreen" if window.mode in [
		Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN
	] else "windowed"

	defaults = {
		"video": {
			"mode": mode, "resolution": window.size,
			"vsync": DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
			"fps": Engine.max_fps
		},
		"graphics": {
			"scale": window.scaling_3d_scale,
			"msaa": int(window.msaa_3d),
			"fxaa": window.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA,
			"shadows": window.positional_shadow_atlas_size
		},
		"audio": {},
		"mouse": {"sensitivity": 1.0, "ads_sensitivity": 1.0, "invert_y": false},
		"gameplay": {"fov": 1.0, "head_bob": 1.0, "camera_tilt": 1.0},
		"bindings": {}
	}

	for i in range(AudioServer.bus_count):
		var bus_name := String(AudioServer.get_bus_name(i))
		var volume := 0.0 if AudioServer.is_bus_mute(i) else db_to_linear(AudioServer.get_bus_volume_db(i))
		defaults["audio"][bus_name] = clampf(volume, 0.0, 1.0)

	for action in get_bindable_actions():
		var slots: Array = []
		for event in InputMap.action_get_events(action):
			var binding := encode_input(event)
			if not binding.is_empty():
				slots.append(binding)

		while slots.size() < 2:
			slots.append({})

		defaults["bindings"][String(action)] = slots


# ==================================================
# PUBLIC API
# ==================================================

func snapshot() -> Dictionary:
	return values.duplicate(true)


func get_setting(section: String, key: String, fallback = null):
	return values.get(section, {}).get(key, fallback)


func apply_settings(draft: Dictionary) -> Error:
	var next := draft.duplicate(true)
	_sanitize(next)
	var needs_display_update := display_changed(next)
	values = next

	if needs_display_update:
		_apply_display(values["video"])

	_apply_runtime()
	settings_applied.emit()

	var config := ConfigFile.new()
	for section in values:
		for key in values[section]:
			config.set_value(section, key, values[section][key])

	return config.save(FILE_PATH)


func preview_display(video: Dictionary) -> void:
	_apply_display(video)


func display_changed(draft: Dictionary) -> bool:
	for key in DISPLAY_KEYS:
		if draft["video"][key] != values["video"][key]:
			return true
	return false


func restore_section(draft: Dictionary, section: String) -> void:
	if defaults.has(section):
		draft[section] = defaults[section].duplicate(true)


# ==================================================
# DISPLAY AND GRAPHICS
# ==================================================

func _apply_display(video: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return

	var window := get_tree().root
	var target_mode := Window.MODE_FULLSCREEN if video["mode"] == "fullscreen" else Window.MODE_WINDOWED

	if window.mode != target_mode:
		window.mode = target_mode

	if target_mode == Window.MODE_WINDOWED:
		var requested: Vector2i = video["resolution"]
		if window.size != requested:
			window.size = requested


func _apply_runtime() -> void:
	var window := get_tree().root
	var video: Dictionary = values["video"]
	var graphics: Dictionary = values["graphics"]

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if video["vsync"] else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(video["fps"])

	# Only the main viewport: do not alter the view-model SubViewport.
	window.scaling_3d_scale = float(graphics["scale"])
	window.msaa_3d = int(graphics["msaa"]) as Viewport.MSAA
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if graphics["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	window.positional_shadow_atlas_size = int(graphics["shadows"])
	RenderingServer.directional_shadow_atlas_set_size(int(graphics["shadows"]), true)

	for bus_name in values["audio"]:
		var index := AudioServer.get_bus_index(bus_name)
		if index >= 0:
			var linear := float(values["audio"][bus_name])
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
			AudioServer.set_bus_mute(index, linear <= 0.0)

	_apply_bindings()


# ==================================================
# VALIDATION
# ==================================================

func _sanitize(data: Dictionary) -> void:
	for section in defaults:
		if not data.has(section) or not data[section] is Dictionary:
			data[section] = defaults[section].duplicate(true)
			continue

		for key in defaults[section]:
			if not data[section].has(key) or typeof(data[section][key]) != typeof(defaults[section][key]):
				data[section][key] = defaults[section][key]

	if data["video"]["mode"] not in ["windowed", "fullscreen"]:
		data["video"]["mode"] = defaults["video"]["mode"]

	var resolution: Vector2i = data["video"]["resolution"]
	data["video"]["resolution"] = Vector2i(clampi(resolution.x, 640, 7680), clampi(resolution.y, 360, 4320))
	data["video"]["fps"] = clampi(data["video"]["fps"], 0, 1000)
	data["graphics"]["scale"] = clampf(data["graphics"]["scale"], 0.5, 1.0)
	data["graphics"]["msaa"] = clampi(data["graphics"]["msaa"], 0, 3)

	if data["graphics"]["shadows"] not in [512, 1024, 2048, 4096, 8192]:
		data["graphics"]["shadows"] = 4096

	for key in data["audio"]:
		data["audio"][key] = clampf(float(data["audio"][key]), 0.0, 1.0)

	data["mouse"]["sensitivity"] = clampf(data["mouse"]["sensitivity"], 0.1, 3.0)
	data["mouse"]["ads_sensitivity"] = clampf(data["mouse"]["ads_sensitivity"], 0.1, 2.0)
	data["gameplay"]["fov"] = clampf(data["gameplay"]["fov"], 0.75, 1.25)
	data["gameplay"]["head_bob"] = clampf(data["gameplay"]["head_bob"], 0.0, 1.0)
	data["gameplay"]["camera_tilt"] = clampf(data["gameplay"]["camera_tilt"], 0.0, 1.0)

	for action in defaults["bindings"]:
		var safe_slots: Array = []
		for binding in data["bindings"][action]:
			if binding is Dictionary and (binding.is_empty() or decode_input(binding) != null):
				safe_slots.append(binding)
		while safe_slots.size() < 2:
			safe_slots.append({})
		data["bindings"][action] = safe_slots


# ==================================================
# INPUT MAP
# ==================================================

func get_bindable_actions() -> Array[StringName]:
	var actions: Array[StringName] = []
	for action in ACTION_LABELS:
		if InputMap.has_action(action):
			actions.append(StringName(action))
	return actions


func action_label(action: String) -> String:
	return str(ACTION_LABELS.get(action, action.capitalize()))


func encode_input(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == 0 or key == KEY_ESCAPE:
			return {}

		return {
			"kind": "key", "code": key, "physical": event.physical_keycode != 0,
			"shift": event.shift_pressed and key != KEY_SHIFT,
			"ctrl": event.ctrl_pressed and key != KEY_CTRL,
			"alt": event.alt_pressed and key != KEY_ALT,
			"meta": event.meta_pressed and key != KEY_META
		}

	if event is InputEventMouseButton and event.button_index != 0:
		return {
			"kind": "mouse", "code": int(event.button_index),
			"shift": event.shift_pressed, "ctrl": event.ctrl_pressed,
			"alt": event.alt_pressed, "meta": event.meta_pressed
		}

	return {}


func decode_input(binding: Dictionary) -> InputEvent:
	if binding.is_empty():
		return null

	var code := int(binding.get("code", 0))
	var event: InputEventWithModifiers

	match str(binding.get("kind", "")):
		"key":
			if code <= 0 or code == KEY_ESCAPE:
				return null
			var key := InputEventKey.new()
			if bool(binding.get("physical", true)):
				key.physical_keycode = code as Key
			else:
				key.keycode = code as Key
			event = key
		"mouse":
			if code < 1 or code > 9:
				return null
			var button := InputEventMouseButton.new()
			button.button_index = code as MouseButton
			event = button
		_:
			return null

	event.shift_pressed = bool(binding.get("shift", false))
	event.ctrl_pressed = bool(binding.get("ctrl", false))
	event.alt_pressed = bool(binding.get("alt", false))
	event.meta_pressed = bool(binding.get("meta", false))
	return event


func binding_text(binding: Dictionary) -> String:
	if binding.is_empty():
		return "—"

	var parts: PackedStringArray = []
	if binding.get("ctrl", false): parts.append("Ctrl")
	if binding.get("shift", false): parts.append("Shift")
	if binding.get("alt", false): parts.append("Alt")
	if binding.get("meta", false): parts.append("Meta")

	var code := int(binding.get("code", 0))
	if binding.get("kind") == "mouse":
		var names := {1: "Mouse 1", 2: "Mouse 2", 3: "Mouse 3", 4: "Roda ↑", 5: "Roda ↓"}
		parts.append(str(names.get(code, "Mouse %d" % code)))
	else:
		parts.append(OS.get_keycode_string(code as Key))

	return "+".join(parts)


func find_conflict(bindings: Dictionary, action: String, slot: int, candidate: Dictionary) -> String:
	for other in bindings:
		var slots: Array = bindings[other]
		for i in range(slots.size()):
			if other == action and i == slot:
				continue
			var previous: Dictionary = slots[i]
			if previous.is_empty():
				continue
			# Physical and logical bindings with the same key code also conflict.
			if previous.get("kind") != candidate.get("kind") or previous.get("code") != candidate.get("code"):
				continue
			# Godot actions can match without exact modifiers, so be conservative.
			return str(other)

	return ""


func _apply_bindings() -> void:
	for action in get_bindable_actions():
		var slots: Array = values["bindings"].get(String(action), [])
		Input.action_release(action)

		for event in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)

		for binding in slots:
			if binding is Dictionary:
				var event := decode_input(binding)
				if event != null:
					InputMap.action_add_event(action, event)
