extends GutTest

const STEP := 1.0 / 60.0

var _was_enabled: bool
var _warp: WarpEffect
var _camera: Camera3D
var _focus: Node3D
var _effect: MotionLinesEffect


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_warp = WarpEffect.new()
	_warp.camera = add_child_autofree(Camera3D.new())
	_warp.mesh = add_child_autofree(Node3D.new())
	_warp.set_process(false)
	add_child_autofree(_warp)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 0.0, 5.0)
	add_child_autofree(_camera)
	_focus = add_child_autofree(Node3D.new())
	_effect = MotionLinesEffect.new()
	_effect.warp_effect = _warp
	_effect.camera = _camera
	_effect.focus = _focus
	_effect.set_process(false)
	add_child_autofree(_effect)


func after_each() -> void:
	Contract.enabled = _was_enabled


func _parameter(parameter: StringName) -> Variant:
	var shader := _effect.rect.material as ShaderMaterial
	return shader.get_shader_parameter(parameter)


func _advance(seconds: float) -> void:
	for step in roundi(seconds / STEP):
		_warp.advance(STEP)
		_effect.update()
		assert_between(_effect.opacity, 0.0, _effect.max_alpha)


func test_hidden_without_a_warp() -> void:
	_effect.update()
	assert_eq(_effect.opacity, 0.0)
	assert_false(_effect.rect.visible)


func test_the_lines_fade_out_over_a_warp_in() -> void:
	_warp.play_in()
	_effect.update()
	assert_almost_eq(_effect.opacity, _effect.max_alpha, 1e-4)
	assert_true(_effect.rect.visible)
	var previous := _effect.opacity
	_advance(0.5)
	assert_lt(_effect.opacity, previous)
	_advance(_warp.warp_duration)
	assert_eq(_effect.opacity, 0.0)
	assert_false(_effect.rect.visible)


func test_the_lines_fade_in_over_a_warp_out() -> void:
	_warp.play()
	_advance(0.5)
	var early := _effect.opacity
	assert_gt(early, 0.0)
	assert_true(_effect.rect.visible)
	_advance(0.5)
	assert_gt(_effect.opacity, early)
	assert_almost_eq(_parameter(&"opacity"), _effect.opacity, 1e-5)


func test_the_shader_and_rect_follow_the_settings() -> void:
	_effect.speed_scale = 8.0
	_effect.clip_position = 0.4
	_effect.colour = Color.RED
	_effect.update()
	assert_almost_eq(_parameter(&"speed_scale"), 8.0, 1e-5)
	assert_almost_eq(_parameter(&"clip_position"), 0.4, 1e-5)
	assert_eq(_effect.rect.color, Color.RED)


func test_the_lines_are_centred_on_the_focus() -> void:
	_warp.play()
	_advance(0.5)
	var centre: Vector2 = _parameter(&"centre")
	assert_almost_eq(centre, Vector2(0.5, 0.5), Vector2.ONE * 1e-3)


func test_the_centre_holds_while_the_focus_is_behind_the_camera() -> void:
	_warp.play()
	_advance(0.5)
	var centre: Vector2 = _parameter(&"centre")
	_focus.position = Vector3(1.0, 0.0, 10.0)
	_effect.update()
	assert_eq(_parameter(&"centre"), centre)


func test_missing_components_are_reported() -> void:
	_effect.focus = null
	_effect.update()
	assert_push_error("warp_effect, camera and focus must be set")


func test_bad_settings_are_reported_and_ignored() -> void:
	var speed_scale := _effect.speed_scale
	var clip_position := _effect.clip_position
	var max_alpha := _effect.max_alpha
	_effect.speed_scale = 0.0
	assert_push_error("speed_scale must be positive")
	_effect.clip_position = 2.0
	assert_push_error("clip_position must be within [0, 1]")
	_effect.max_alpha = -0.5
	assert_push_error("max_alpha must be within [0, 1]")
	assert_eq(_effect.speed_scale, speed_scale)
	assert_eq(_effect.clip_position, clip_position)
	assert_eq(_effect.max_alpha, max_alpha)
