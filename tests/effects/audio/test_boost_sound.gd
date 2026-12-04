extends GutTest

const SETTLE_STEPS := 40
const SETTLE_DELTA := 0.25

var _was_enabled: bool
var _input: InputComponent
var _fuel: FuelComponent
var _loop: LoopPlayer
var _boost: BoostSound


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_input = InputComponent.new()
	_input.set_physics_process(false)
	add_child_autofree(_input)
	_fuel = FuelComponent.new()
	_fuel.set_physics_process(false)
	add_child_autofree(_fuel)
	_loop = LoopPlayer.new()
	_loop.stream = _one_second_of_silence()
	_loop.set_process(false)
	add_child_autofree(_loop)
	_boost = BoostSound.new()
	_boost.flight_input = _input
	_boost.fuel = _fuel
	_boost.loop = _loop
	_boost.set_process(false)
	add_child_autofree(_boost)


func after_each() -> void:
	Contract.enabled = _was_enabled


func _one_second_of_silence() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(8000)
	wav.data = data
	return wav


func _press(strength: float) -> void:
	_input.thrust_intent = Vector3(0.0, 0.0, -strength)


func _settle() -> void:
	for step in SETTLE_STEPS:
		_boost.update(SETTLE_DELTA)


func _bus_filter() -> AudioEffectLowPassFilter:
	var bus := AudioServer.get_bus_index(_boost.filter_bus)
	for index in AudioServer.get_bus_effect_count(bus):
		var effect := AudioServer.get_bus_effect(bus, index)
		if effect is AudioEffectLowPassFilter:
			return effect
	return null


func test_the_filter_bus_carries_a_low_pass_filter() -> void:
	assert_not_null(_bus_filter())


func test_no_boost_plays_nothing() -> void:
	_boost.update(0.1)
	assert_false(_boost.boosting)
	assert_false(_loop.is_playing())


func test_a_boost_below_the_threshold_plays_nothing() -> void:
	_press(_boost.boost_threshold * 0.5)
	_boost.update(0.1)
	assert_false(_loop.is_playing())


func test_a_boost_starts_the_loop_and_fades_it_in() -> void:
	_press(1.0)
	_boost.update(_boost.fade_in_time * 0.5)
	assert_true(_loop.is_playing())
	assert_almost_eq(_boost.gain, 0.5, 1e-3)
	_boost.update(_boost.fade_in_time)
	assert_eq(_boost.gain, 1.0)
	assert_eq(_loop.gain, _boost.gain)


func test_a_boost_opens_with_a_sweep_up() -> void:
	_press(1.0)
	_boost.update(0.05)
	assert_gt(_boost.cutoff_hz, _boost.release_cutoff_hz)
	assert_lt(_boost.cutoff_hz, _boost.min_cutoff_hz)
	assert_gt(_boost.pitch, _boost.release_pitch)
	assert_lt(_boost.pitch, _boost.min_pitch)


func test_a_full_tank_settles_at_the_minimum() -> void:
	_press(1.0)
	_settle()
	assert_almost_eq(_boost.cutoff_hz, _boost.min_cutoff_hz, 1.0)
	assert_almost_eq(_boost.pitch, _boost.min_pitch, 1e-3)


func test_the_cutoff_and_pitch_rise_as_fuel_is_used() -> void:
	_press(1.0)
	_settle()
	var full_cutoff := _boost.cutoff_hz
	var full_pitch := _boost.pitch
	_fuel.draw(_fuel.tank_size * 0.5)
	_settle()
	assert_gt(_boost.cutoff_hz, full_cutoff)
	assert_gt(_boost.pitch, full_pitch)
	assert_lt(_boost.cutoff_hz, _boost.max_cutoff_hz)
	assert_lt(_boost.pitch, _boost.max_pitch)


func test_the_filter_and_loop_follow_the_sound() -> void:
	_press(1.0)
	_boost.update(0.2)
	assert_almost_eq(_bus_filter().cutoff_hz, _boost.cutoff_hz, 1e-2)
	assert_almost_eq(_bus_filter().resonance, _boost.resonance, 1e-4)
	assert_almost_eq(_loop.pitch_scale, _boost.pitch, 1e-4)


func test_a_release_eases_down_and_fades_out_to_a_stop() -> void:
	_press(1.0)
	_settle()
	var boosted_cutoff := _boost.cutoff_hz
	var boosted_pitch := _boost.pitch
	_press(0.0)
	_boost.update(0.1)
	assert_lt(_boost.cutoff_hz, boosted_cutoff)
	assert_lt(_boost.pitch, boosted_pitch)
	assert_lt(_boost.gain, 1.0)
	assert_true(_loop.is_playing())
	_boost.update(_boost.fade_out_time)
	assert_eq(_boost.gain, 0.0)
	assert_false(_loop.is_playing())


func test_a_boost_while_fading_out_does_not_restart_the_loop() -> void:
	_press(1.0)
	_settle()
	_loop.advance(0.3)
	var position := _loop.position
	_press(0.0)
	_boost.update(_boost.fade_out_time * 0.5)
	_press(1.0)
	_boost.update(0.1)
	assert_true(_loop.is_playing())
	assert_almost_eq(_loop.position, position, 1e-4)


func test_an_empty_tank_ends_the_boost() -> void:
	_press(1.0)
	_boost.update(0.1)
	_fuel.draw(_fuel.tank_size)
	_boost.update(0.1)
	assert_false(_boost.boosting)


func test_the_sound_stays_within_its_settings() -> void:
	_press(1.0)
	for step in SETTLE_STEPS:
		_fuel.draw(_fuel.tank_size / SETTLE_STEPS)
		_boost.update(SETTLE_DELTA)
		assert_between(_boost.gain, 0.0, 1.0)
		assert_between(
			_boost.cutoff_hz,
			_boost.release_cutoff_hz,
			_boost.max_cutoff_hz,
		)
		assert_between(_boost.pitch, _boost.release_pitch, _boost.max_pitch)


func test_without_a_loop_it_does_nothing_quietly() -> void:
	_boost.loop = null
	_press(1.0)
	_boost.update(0.1)
	assert_false(_loop.is_playing())


func test_missing_components_are_reported() -> void:
	_boost.flight_input = null
	_boost.update(0.1)
	assert_push_error("flight_input must be set")
	_boost.flight_input = _input
	_boost.fuel = null
	_boost.update(0.1)
	assert_push_error("fuel must be set")


func test_bad_values_are_reported_and_ignored() -> void:
	var cutoff := _boost.min_cutoff_hz
	var pitch := _boost.max_pitch
	_boost.update(-1.0)
	assert_push_error("delta must not be negative")
	_boost.min_cutoff_hz = 0.0
	assert_push_error("min_cutoff_hz must be positive")
	_boost.max_pitch = -1.0
	assert_push_error("max_pitch must be positive")
	_boost.attack_rate = 0.0
	assert_push_error("attack_rate must be positive")
	_boost.fade_out_time = 0.0
	assert_push_error("fade_out_time must be positive")
	_boost.fuel_curve = 0.0
	assert_push_error("fuel_curve must be positive")
	_boost.resonance = 2.0
	assert_push_error("resonance must be within [0, 1]")
	_boost.boost_threshold = -0.5
	assert_push_error("boost_threshold must be within [0, 1]")
	assert_eq(_boost.min_cutoff_hz, cutoff)
	assert_eq(_boost.max_pitch, pitch)
