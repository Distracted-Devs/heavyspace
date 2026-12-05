extends GutTest

const STEP := 1.0 / 60.0

var _was_enabled: bool
var _warp: WarpEffect
var _camera: Camera3D
var _focus: Node3D
var _effect: WarpDistortionEffect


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
	_effect = WarpDistortionEffect.new()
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


func _advance(seconds: float, full: float) -> void:
	for step in roundi(seconds / STEP):
		_warp.advance(STEP)
		_effect.update()
		assert_between(absf(_effect.power), 0.0, absf(full))


func test_hidden_without_a_warp() -> void:
	_effect.update()
	assert_eq(_effect.power, 0.0)
	assert_false(_effect.rect.visible)


func test_a_warp_in_eases_from_full_power_to_normal() -> void:
	_effect.warp_in_power = 1.5
	_warp.play_in()
	_effect.update()
	assert_almost_eq(_effect.power, 1.5, 1e-4)
	assert_true(_effect.rect.visible)
	assert_almost_eq(_parameter(&"power"), _effect.power, 1e-5)
	var previous := _effect.power
	_advance(_warp.warp_duration * 0.3, 1.5)
	assert_lt(_effect.power, previous)
	assert_gt(_effect.power, 0.0)
	_advance(_warp.warp_duration, 1.5)
	assert_eq(_effect.power, 0.0)
	assert_false(_effect.rect.visible)


func test_a_warp_out_eases_from_normal_to_full_power() -> void:
	_effect.warp_out_power = 1.5
	_warp.play()
	_advance(_warp.warp_duration * 0.3, 1.5)
	var early := _effect.power
	assert_gt(early, 0.0)
	assert_true(_effect.rect.visible)
	_advance(_warp.warp_duration * 0.3, 1.5)
	assert_gt(_effect.power, early)
	assert_almost_eq(_parameter(&"power"), _effect.power, 1e-5)


func test_each_direction_keeps_its_own_sign() -> void:
	_effect.warp_in_power = -0.8
	_effect.warp_out_power = 1.5
	_warp.play_in()
	_advance(_warp.warp_duration * 0.3, -0.8)
	assert_lt(_effect.power, 0.0)
	_advance(_warp.warp_duration, -0.8)
	_warp.play()
	_advance(_warp.warp_duration * 0.3, 1.5)
	assert_gt(_effect.power, 0.0)


func test_the_shader_follows_the_sigma() -> void:
	_effect.gaussian_sigma = 0.5
	_effect.update()
	assert_almost_eq(_parameter(&"gaussian_sigma"), 0.5, 1e-5)


func test_the_distortion_is_centred_on_the_focus() -> void:
	_warp.play()
	_advance(_warp.warp_duration * 0.3, _effect.warp_out_power)
	var centre: Vector2 = _parameter(&"centre")
	assert_almost_eq(centre, Vector2(0.5, 0.5), Vector2.ONE * 1e-3)


func test_the_centre_holds_while_the_focus_is_behind_the_camera() -> void:
	_warp.play()
	_advance(_warp.warp_duration * 0.3, _effect.warp_out_power)
	var centre: Vector2 = _parameter(&"centre")
	_focus.position = Vector3(1.0, 0.0, 10.0)
	_effect.update()
	assert_eq(_parameter(&"centre"), centre)


func test_missing_components_are_reported() -> void:
	_effect.focus = null
	_effect.update()
	assert_push_error("warp_effect, camera and focus must be set")


func test_bad_settings_are_reported_and_ignored() -> void:
	var sigma := _effect.gaussian_sigma
	_effect.gaussian_sigma = 2.0
	assert_push_error("gaussian_sigma must be within [0.1, 1]")
	assert_eq(_effect.gaussian_sigma, sigma)
