class_name MotionLinesEffect
extends CanvasLayer

const SHADER := preload("res://resources/shaders/motion_lines.gdshader")

@export_group("Components")
@export var warp_effect: WarpEffect
@export var camera: Camera3D
@export var focus: Node3D

@export_group("Lines")
@export_range(0.1, 50.0, 0.1, "or_greater") var speed_scale := 16.0:
	set(value):
		if not Contract.require(value > 0.0, "speed_scale must be positive"):
			return
		speed_scale = value
@export_range(0.0, 1.0, 0.01) var clip_position := 0.2:
	set(value):
		if _in_unit_range(value, "clip_position"):
			clip_position = value
@export_range(0.0, 1.0, 0.01) var max_alpha := 1.0:
	set(value):
		if _in_unit_range(value, "max_alpha"):
			max_alpha = value
@export var colour := Color(0.8, 0.9, 1.0)

var rect: ColorRect
var opacity := 0.0

var _shader: ShaderMaterial


func _init() -> void:
	layer = -1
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
	opacity = max_alpha * warp_effect.intensity()
	Contract.invariant(
		opacity >= 0.0 and opacity <= max_alpha,
		"opacity must be within [0, max_alpha]",
	)
	rect.visible = opacity > 0.0
	rect.color = colour
	_shader.set_shader_parameter(&"opacity", opacity)
	_shader.set_shader_parameter(&"speed_scale", speed_scale)
	_shader.set_shader_parameter(&"clip_position", clip_position)
	var spot := focus.global_position
	if not camera.is_position_behind(spot):
		var screen := camera.get_viewport().get_visible_rect().size
		var centre := camera.unproject_position(spot) / screen
		_shader.set_shader_parameter(&"centre", centre)


func _in_unit_range(value: float, setting: String) -> bool:
	return Contract.require(
		value >= 0.0 and value <= 1.0,
		"%s must be within [0, 1]" % setting,
	)
