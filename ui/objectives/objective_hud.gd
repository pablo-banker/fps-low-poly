class_name ObjectiveHUD
extends Control


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")
@export var objective_controller: LevelObjectiveController
@export var objective_row_scene: PackedScene


# ==================================================
# LAYOUT
# ==================================================

@export_category("Layout")

@export var margin: Vector2 = Vector2(32.0, 30.0)

@export_range(320.0, 640.0, 10.0)
var panel_width: float = 440.0

@export_range(0.5, 2.0, 0.05)
var hud_scale: float = 1.0

@export_range(1, 5, 1)
var max_visible_objectives: int = 3

@export_range(0.0, 10.0, 0.25)
var completed_display_duration: float = 2.5

const REFERENCE_SIZE := Vector2(1920.0, 1080.0)
const BOTTOM_PADDING := 15.0


# ==================================================
# NODES
# ==================================================

@onready var content: VBoxContainer = $Container
@onready var title_label: ThemedLabel = $Container/Header/Title
@onready var progress_label: ThemedLabel = $Container/Header/Progress
@onready var objective_list: VBoxContainer = $Container/ObjectiveList
@onready var remaining_label: ThemedLabel = $Container/Remaining

@onready var side: TextureRect = $Border/Side
@onready var bottom: TextureRect = $Border/Bottom


# ==================================================
# INTERNAL STATE
# ==================================================

var _entries: Array[Dictionary] = []
var _states: Dictionary = {}
var _recent_completed: Dictionary = {}
var _completion_serial: int = 0
var _floor_number: int = 1
var _fit_queued: bool = false


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	content.minimum_size_changed.connect(_queue_fit)

	_update_layout()

	# Discard the editor-only example row.
	_clear_rows()

	if not is_instance_valid(objective_controller):
		var parent := get_parent()

		if is_instance_valid(parent):
			objective_controller = parent.get_node_or_null(
				"LevelObjectiveController"
			) as LevelObjectiveController

	if is_instance_valid(objective_controller):
		objective_controller.objectives_changed.connect(_sync_from_controller)
		_sync_from_controller()
	else:
		# Standalone mode: a future level generator can feed the public API.
		_rebuild()


func _sync_from_controller() -> void:
	if not is_instance_valid(objective_controller):
		return

	set_floor_number(objective_controller.get_floor_number())
	set_objectives(objective_controller.get_objective_entries())


# ==================================================
# PUBLIC DATA API
# ==================================================

func set_floor_number(value: int) -> void:
	_floor_number = maxi(1, value)

	if is_node_ready():
		title_label.text = "OBJETIVOS · ANDAR %02d" % _floor_number
		_queue_fit()


# Entry format:
# {
#     "id": &"unique_id",
#     "title": "Objective description",
#     "state": "pending" | "active" | "completed",
#     "current": 0,             # optional
#     "total": 3,               # optional
#     "counts_toward_total": true  # optional
# }
func set_objectives(entries: Array[Dictionary]) -> void:
	var next_entries: Array[Dictionary] = []
	var next_states: Dictionary = {}

	for original in entries:
		var entry := original.duplicate(true)
		var id := StringName(str(entry.get("id", "")))

		if id == &"" or next_states.has(id):
			push_warning("ObjectiveHUD: Missing or duplicate objective id.")
			continue

		var state := str(entry.get("state", "pending"))

		if state not in ["pending", "active", "completed"]:
			state = "pending"

		entry["id"] = id
		entry["state"] = state
		next_entries.append(entry)
		next_states[id] = state

		if state != "completed":
			_recent_completed.erase(id)

		elif _states.has(id) and _states[id] != "completed":
			if is_node_ready() and completed_display_duration > 0.0:
				_show_completed_temporarily(id)

	# Clear timers associated with objectives removed by a new snapshot.
	for id in _recent_completed.keys():
		if not next_states.has(id):
			_recent_completed.erase(id)

	_entries = next_entries
	_states = next_states

	if is_node_ready():
		_rebuild()


# ==================================================
# COMPLETION FEEDBACK
# ==================================================

func _show_completed_temporarily(id: StringName) -> void:
	_completion_serial += 1
	var serial := _completion_serial
	_recent_completed[id] = serial

	# A serial protects a newly reused ID against an older timer.
	get_tree().create_timer(
		completed_display_duration,
		false
	).timeout.connect(
		_expire_completed.bind(id, serial)
	)


func _expire_completed(id: StringName, serial: int) -> void:
	if int(_recent_completed.get(id, -1)) != serial:
		return

	_recent_completed.erase(id)
	_rebuild()


# ==================================================
# RENDER ENTRIES
# ==================================================

func _rebuild() -> void:
	title_label.text = "OBJETIVOS · ANDAR %02d" % _floor_number

	var completed: int = 0
	var required: int = 0
	var active: Array[Dictionary] = []
	var recent: Array[Dictionary] = []
	var pending: Array[Dictionary] = []

	for entry in _entries:
		var state := str(entry["state"])

		if bool(entry.get("counts_toward_total", true)):
			required += 1
			if state == "completed":
				completed += 1

		match state:
			"active":
				active.append(entry)

			"completed":
				if _recent_completed.has(entry["id"]):
					recent.append(entry)

			_:
				pending.append(entry)

	progress_label.text = "%d/%d" % [completed, required]
	progress_label.visible = required > 0

	# Prioritize available actions, then recent completions, then
	# locked/pending steps, while preserving order in each group.
	var candidates: Array[Dictionary] = []
	candidates.append_array(active)
	candidates.append_array(recent)
	candidates.append_array(pending)

	_clear_rows()

	var visible_count := mini(max_visible_objectives, candidates.size())

	if objective_row_scene == null:
		push_error("ObjectiveHUD: Objective row scene missing.")
		self.hide()
		return

	for index in range(visible_count):
		var row := objective_row_scene.instantiate() as ObjectiveRow

		if row == null:
			continue

		objective_list.add_child(row)
		row.set_entry(candidates[index])

	var hidden_count: int = 0

	for index in range(visible_count, candidates.size()):
		if str(candidates[index]["state"]) != "completed":
			hidden_count += 1

	remaining_label.text = (
		"+ 1 objetivo restante" if hidden_count == 1
		else "+ %d objetivos restantes" % hidden_count
	)

	remaining_label.visible = hidden_count > 0
	self.visible = not candidates.is_empty()

	_queue_fit()


func _clear_rows() -> void:
	for child in objective_list.get_children():
		objective_list.remove_child(child)
		child.queue_free()


# ==================================================
# RESPONSIVE LAYOUT
# ==================================================

func _update_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size

	var resolution_scale := minf(
		viewport_size.x / REFERENCE_SIZE.x,
		viewport_size.y / REFERENCE_SIZE.y
	)

	self.position = margin * resolution_scale
	self.scale = Vector2.ONE * resolution_scale * hud_scale

	_queue_fit()


func _queue_fit() -> void:
	if _fit_queued:
		return

	_fit_queued = true
	_fit_panel.call_deferred()


func _fit_panel() -> void:
	_fit_queued = false

	# The VBox controls the height. The background and clipped border
	# follow the panel's size through their full-rect anchors.
	self.size.x = panel_width
	content.size.x = panel_width - 64.0

	var content_height := content.get_combined_minimum_size().y
	content.size.y = content_height
	self.size.y = content.position.y + content_height + BOTTOM_PADDING

	# Match the existing 0.2 skew and keep both gradient textures
	# anchored to the lower-left corner as the panel grows.
	var skew_shift := self.size.y * 0.1

	side.offset_left = -skew_shift + 3.0
	side.offset_right = -skew_shift + 26.5
	bottom.offset_left = -skew_shift - 1.0
	bottom.offset_right = -skew_shift - 12.0
