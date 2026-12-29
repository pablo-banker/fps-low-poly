class_name ItemUseFeedback
extends Control

@onready var message_label: ThemedLabel = $Panel/Content/Message
@onready var progress_bar: ProgressBar = $Panel/Content/Progress

var _remaining: float = 0.0


func _ready() -> void:
	hide()
	set_process(false)


func show_progress(message: String, ratio: float) -> void:
	message_label.text = message
	progress_bar.show()
	_remaining = 0.0
	set_process(false)
	set_progress(ratio)
	show()


func set_progress(ratio: float) -> void:
	progress_bar.value = clampf(ratio, 0.0, 1.0)


func show_message(message: String) -> void:
	message_label.text = message
	progress_bar.hide()
	_remaining = 1.5
	set_process(true)
	show()


func clear_feedback() -> void:
	hide()
	_remaining = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		clear_feedback()
