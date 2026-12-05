class_name ChromaticAberrationEffect
extends CanvasLayer

const SHADER := preload("res://resources/shaders/chromatic_aberration.gdshader")

@export_group("Components")
@export var warp_effect: WarpEffect
@export var camera: Camera3D
@export var focus: Node3D

@export_group("Aberration")
@export_range(0.0, 0.1, 0.001, "or_greater") var max_amount := 0.015:
	set(value):
		var message := "max_amount must not be negative"
		if not Contract.require(value >= 0.0, message):
			return
		max_amount = value

var rect: ColorRect
var amount := 0.0

var _shader: ShaderMaterial


func _init() -> void:
	layer = -1
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	_shader = ShaderMaterial.new()
	_shader.shader = SHADER
	rect.material = _shader
	add_child(rect)


func _process(_delta: float) -> void:
	update()


func update() -> void:
	if not Contract.require(
		warp_effect != null and camera != null and focus != null,
		"warp_effect, camera and focus must be set",
	):
		return
	amount = max_amount * warp_effect.intensity()
	Contract.invariant(
		amount >= 0.0 and amount <= max_amount,
		"amount must be within [0, max_amount]",
	)
	rect.visible = amount > 0.0
	_shader.set_shader_parameter(&"amount", amount)
	var spot := focus.global_position
	if not camera.is_position_behind(spot):
		var screen := camera.get_viewport().get_visible_rect().size
		var centre := camera.unproject_position(spot) / screen
		_shader.set_shader_parameter(&"centre", centre)
