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
var _row_pool: Array[ObjectiveRow] = []


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	content.minimum_size_changed.connect(_queue_fit)

	_update_layout()

	# Reuse the preview row as the first runtime row when present.
	for child in objective_list.get_children():
		var row := child as ObjectiveRow
		if row != null:
			_prepare_row(row)
			row.hide()
			_row_pool.append(row)
		else:
			objective_list.remove_child(child)
			child.queue_free()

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

	var visible_count := mini(max_visible_objectives, candidates.size())

	if objective_row_scene == null:
		push_error("ObjectiveHUD: Objective row scene missing.")
		self.hide()
		return

	# Reuse existing rows instead of destroying and recreating controls.
	# In particular, their wrapping widths and minimum sizes stay stable.
	_ensure_row_pool(visible_count)
	visible_count = mini(visible_count, _row_pool.size())

	for index in range(_row_pool.size()):
		var row := _row_pool[index]
		if index < visible_count:
			row.set_entry(candidates[index])
			row.show()
		else:
			row.hide()

	var hidden_count: int = 0

	for index in range(visible_count, candidates.size()):
		var entry := candidates[index]
		if str(entry["state"]) != "completed" and bool(entry.get("counts_toward_total", true)):
			hidden_count += 1

	remaining_label.text = (
		"+ 1 objetivo restante" if hidden_count == 1
		else "+ %d objetivos restantes" % hidden_count
	)

	remaining_label.visible = hidden_count > 0
	objective_list.visible = visible_count > 0
	self.visible = not candidates.is_empty()

	objective_list.queue_sort()
	content.queue_sort()
	_queue_fit()


func _prepare_row(row: ObjectiveRow) -> void:
	# This is a compact tracker, so each objective uses a single line.
	# Trimming long descriptions avoids wrapped text briefly enlarging
	# the minimum size when containers are sorting their children.
	var description := row.get_node_or_null("Description") as Label
	if description != null:
		description.autowrap_mode = TextServer.AUTOWRAP_OFF
		description.max_lines_visible = 1
		description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _ensure_row_pool(count: int) -> void:
	while _row_pool.size() < count:
		var instance := objective_row_scene.instantiate()
		var row := instance as ObjectiveRow
		if row == null:
			instance.free()
			push_error("ObjectiveHUD: Invalid objective row scene.")
			return
		_prepare_row(row)
		row.hide()
		objective_list.add_child(row)
		_row_pool.append(row)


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
	_fit_after_layout.call_deferred()


func _fit_after_layout() -> void:
	# Apply the width before measuring. A deferred sort and the next
	# process frame give Labels and nested Containers time to settle.
	self.size.x = panel_width
	content.size.x = panel_width - 64.0
	await get_tree().process_frame

	if not is_inside_tree():
		return

	_fit_queued = false
	_fit_panel()


func _fit_panel() -> void:
	# Measure only visible controls, not the previous container size.
	# Rows hidden in the pool and the hidden footer contribute nothing.
	var content_height: float = 0.0
	var visible_children: int = 0

	for child in content.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue

		var child_height: float
		if control == objective_list:
			var row_count := 0
			child_height = 0.0
			for row in _row_pool:
				if row.visible:
					child_height += row.get_combined_minimum_size().y
					row_count += 1
			child_height += maxf(0.0, row_count - 1) * objective_list.get_theme_constant("separation")
		else:
			child_height = control.get_combined_minimum_size().y

		content_height += child_height
		visible_children += 1

	content_height += maxf(0.0, visible_children - 1) * content.get_theme_constant("separation")
	content_height = ceilf(content_height)

	content.size.y = content_height
	self.size.y = content.position.y + content_height + BOTTOM_PADDING

	# Match the existing 0.2 skew and keep both gradient textures
	# anchored to the lower-left corner as the panel grows.
	var skew_shift := self.size.y * 0.1

	side.offset_left = -skew_shift + 3.0
	side.offset_right = -skew_shift + 26.5
	bottom.offset_left = -skew_shift - 1.0
	bottom.offset_right = -skew_shift - 12.0
