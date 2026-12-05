extends GutTest

const STEP := 1.0 / 60.0

var _was_enabled: bool
var _warp: WarpEffect
var _camera: Camera3D
var _focus: Node3D
var _effect: ChromaticAberrationEffect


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
	_effect = ChromaticAberrationEffect.new()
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
		assert_between(_effect.amount, 0.0, _effect.max_amount)


func test_hidden_without_a_warp() -> void:
	_effect.update()
	assert_eq(_effect.amount, 0.0)
	assert_false(_effect.rect.visible)


func test_a_warp_in_eases_from_full_to_nothing() -> void:
	_warp.play_in()
	_effect.update()
	assert_almost_eq(_effect.amount, _effect.max_amount, 1e-6)
	assert_true(_effect.rect.visible)
	assert_almost_eq(_parameter(&"amount"), _effect.amount, 1e-6)
	var previous := _effect.amount
	_advance(_warp.warp_duration * 0.3)
	assert_lt(_effect.amount, previous)
	assert_gt(_effect.amount, 0.0)
	_advance(_warp.warp_duration)
	assert_eq(_effect.amount, 0.0)
	assert_false(_effect.rect.visible)


func test_a_warp_out_builds_up() -> void:
	_warp.play()
	_advance(_warp.warp_duration * 0.3)
	var early := _effect.amount
	assert_gt(early, 0.0)
	assert_true(_effect.rect.visible)
	_advance(_warp.warp_duration * 0.3)
	assert_gt(_effect.amount, early)
	assert_almost_eq(_parameter(&"amount"), _effect.amount, 1e-6)


func test_the_split_is_centred_on_the_focus() -> void:
	_warp.play()
	_advance(_warp.warp_duration * 0.3)
	var centre: Vector2 = _parameter(&"centre")
	assert_almost_eq(centre, Vector2(0.5, 0.5), Vector2.ONE * 1e-3)


func test_the_centre_holds_while_the_focus_is_behind_the_camera() -> void:
	_warp.play()
	_advance(_warp.warp_duration * 0.3)
	var centre: Vector2 = _parameter(&"centre")
	_focus.position = Vector3(1.0, 0.0, 10.0)
	_effect.update()
	assert_eq(_parameter(&"centre"), centre)


func test_missing_components_are_reported() -> void:
	_effect.focus = null
	_effect.update()
	assert_push_error("warp_effect, camera and focus must be set")


func test_bad_settings_are_reported_and_ignored() -> void:
	var max_amount := _effect.max_amount
	_effect.max_amount = -0.1
	assert_push_error("max_amount must not be negative")
	assert_eq(_effect.max_amount, max_amount)
