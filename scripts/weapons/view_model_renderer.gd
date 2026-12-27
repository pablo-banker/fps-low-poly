class_name ViewModelRenderer
extends TextureRect


# ==================================================
# REFERENCES
# ==================================================

@export_category("References")

@export var world_camera: Camera3D
@export var view_model: Node3D

@onready var render_viewport: SubViewport = $SubViewport
@onready var render_camera: Camera3D = $SubViewport/ViewModelCamera


# ==================================================
# RENDERING
# ==================================================

@export_category("Rendering")

@export_range(1, 20, 1)
var render_layer: int = 20

@export var copy_world_fov: bool = true

@export_range(1.0, 179.0, 1.0)
var view_model_fov: float = 75.0


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	if not is_instance_valid(world_camera) or not is_instance_valid(view_model):
		push_warning("ViewModelRenderer: Missing references.")
		hide()
		set_process(false)
		return

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE

	render_viewport.own_world_3d = false
	render_viewport.world_3d = world_camera.get_world_3d()
	render_viewport.transparent_bg = true
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	texture = render_viewport.get_texture()

	world_camera.set_cull_mask_value(render_layer, false)
	render_camera.cull_mask = 1 << (render_layer - 1)
	render_camera.make_current()

	apply_render_layer(view_model)

	get_tree().node_added.connect(_on_node_added)
	get_viewport().size_changed.connect(update_render_size)
	resized.connect(update_render_size)

	process_priority = 100

	update_render_size()
	sync_camera()


# ==================================================
# CAMERA
# ==================================================

func _process(_delta: float) -> void:
	if is_instance_valid(world_camera):
		sync_camera()


func sync_camera() -> void:
	render_camera.global_transform = world_camera.global_transform
	render_camera.keep_aspect = world_camera.keep_aspect
	render_camera.h_offset = world_camera.h_offset
	render_camera.v_offset = world_camera.v_offset

	render_camera.near = world_camera.near
	render_camera.far = world_camera.far

	render_camera.fov = (
		world_camera.fov if copy_world_fov else view_model_fov
	)


# ==================================================
# VIEWPORT
# ==================================================

func update_render_size() -> void:

	var render_size := Vector2i(
		get_viewport().get_texture().get_size()
	)

	render_viewport.size = Vector2i(
		maxi(2, render_size.x),
		maxi(2, render_size.y)
	)


# ==================================================
# RENDER LAYERS
# ==================================================

func apply_render_layer(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = 1 << (render_layer - 1)

	for child in node.get_children():
		apply_render_layer(child)


func _on_node_added(node: Node) -> void:
	if not is_instance_valid(view_model):
		return

	if not view_model.is_ancestor_of(node):
		return

	if node is GeometryInstance3D:
		node.layers = 1 << (render_layer - 1)
