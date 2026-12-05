class_name WarpDistortionEffect
extends CanvasLayer

const SHADER := preload("res://resources/shaders/warp_distortion.gdshader")

@export_group("Components")
@export var warp_effect: WarpEffect
@export var camera: Camera3D
@export var focus: Node3D

@export_group("Distortion")
@export_range(0.1, 1.0, 0.01) var gaussian_sigma := 0.34:
	set(value):
		if not Contract.require(
			value >= 0.1 and value <= 1.0,
			"gaussian_sigma must be within [0.1, 1]",
		):
			return
		gaussian_sigma = value
@export_range(-3.0, 3.0, 0.01) var warp_in_power := 1.2
@export_range(-3.0, 3.0, 0.01) var warp_out_power := 1.2

var rect: ColorRect
var power := 0.0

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
	var full := warp_in_power if warp_effect.playing_in else warp_out_power
	power = full * warp_effect.intensity()
	Contract.invariant(
		absf(power) <= absf(full),
		"power must not exceed the warp's full power",
	)
	rect.visible = power != 0.0
	_shader.set_shader_parameter(&"power", power)
	_shader.set_shader_parameter(&"gaussian_sigma", gaussian_sigma)
	var spot := focus.global_position
	if not camera.is_position_behind(spot):
		var screen := camera.get_viewport().get_visible_rect().size
		var centre := camera.unproject_position(spot) / screen
		_shader.set_shader_parameter(&"centre", centre)
