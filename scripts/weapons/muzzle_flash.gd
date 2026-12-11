extends Marker3D

@export var light_duration: float = 0.04

@onready var flash: GPUParticles3D = $Flash
@onready var flash_light: OmniLight3D = $FlashLight

var light_remaining: float = 0.0


func _ready() -> void:
	flash.emitting = false
	flash_light.visible = false


func _process(delta: float) -> void:
	if light_remaining > 0.0:
		light_remaining -= delta

		if light_remaining <= 0.0:
			flash_light.visible = false


func play() -> void:
	flash.restart()
	flash.emitting = true

	flash_light.visible = true
	light_remaining = light_duration
