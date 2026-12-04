extends GutTest

const CROSSFADE := 0.25

var _was_enabled: bool
var _loop: LoopPlayer


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_loop = LoopPlayer.new()
	_loop.stream = _one_second_of_silence()
	_loop.crossfade_time = CROSSFADE
	_loop.gain = 1.0
	_loop.set_process(false)
	add_child_autofree(_loop)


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


func _power(gains: PackedFloat32Array) -> float:
	var total := 0.0
	for gain in gains:
		total += gain * gain
	return total


func test_start_plays_one_voice() -> void:
	_loop.start()
	assert_true(_loop.is_playing())
	assert_eq(_loop.sounding_count(), 1)


func test_starting_while_playing_does_nothing() -> void:
	_loop.start()
	_loop.advance(0.3)
	_loop.start()
	assert_almost_eq(_loop.position, 0.3, 1e-4)


func test_the_intro_plays_from_the_start_of_the_stream() -> void:
	_loop.loop_start = 0.5
	_loop.play_intro = true
	_loop.start()
	assert_almost_eq(_loop.position, 0.0, 1e-4)


func test_without_the_intro_it_starts_at_the_loop_start() -> void:
	_loop.loop_start = 0.5
	_loop.play_intro = false
	_loop.start()
	assert_almost_eq(_loop.position, 0.5, 1e-4)


func test_the_crossfade_starts_once_the_time_left_reaches_it() -> void:
	_loop.start()
	_loop.advance(0.7)
	assert_eq(_loop.sounding_count(), 1)
	_loop.advance(0.1)
	assert_eq(_loop.sounding_count(), 2)


func test_the_next_voice_starts_at_the_loop_start() -> void:
	_loop.loop_start = 0.2
	_loop.start()
	_loop.advance(0.8)
	assert_almost_eq(_loop.position, 0.2, 1e-4)


func test_a_higher_pitch_crossfades_sooner_in_real_time() -> void:
	_loop.pitch_scale = 2.0
	_loop.start()
	_loop.advance(0.3)
	assert_eq(_loop.sounding_count(), 2)


func test_the_crossfade_keeps_equal_power() -> void:
	_loop.start()
	_loop.advance(0.8)
	for step in 4:
		_loop.advance(0.05)
		assert_almost_eq(_power(_loop.voice_gains()), 1.0, 1e-3)


func test_the_crossfade_ends_with_one_voice() -> void:
	_loop.start()
	_loop.advance(0.8)
	_loop.advance(CROSSFADE + 0.01)
	assert_eq(_loop.sounding_count(), 1)
	assert_true(_loop.is_playing())


func test_gain_scales_every_voice() -> void:
	_loop.start()
	_loop.advance(0.8)
	_loop.advance(0.1)
	_loop.gain = 0.5
	assert_almost_eq(_power(_loop.voice_gains()), 0.25, 1e-3)


func test_stop_silences_both_voices() -> void:
	_loop.start()
	_loop.advance(0.8)
	_loop.stop()
	assert_false(_loop.is_playing())
	assert_eq(_loop.sounding_count(), 0)
	assert_almost_eq(_power(_loop.voice_gains()), 0.0, 1e-6)


func test_starting_without_a_stream_is_reported() -> void:
	_loop.stream = null
	_loop.start()
	assert_push_error("stream must be set")
	assert_false(_loop.is_playing())


func test_a_loop_start_past_the_loop_end_is_reported() -> void:
	_loop.loop_start = 2.0
	_loop.start()
	assert_push_error("loop_start must be before the loop end")
	assert_false(_loop.is_playing())


func test_a_crossfade_longer_than_the_loop_is_reported() -> void:
	_loop.loop_start = 0.9
	_loop.start()
	assert_push_error("crossfade_time must be shorter than the loop")
	assert_false(_loop.is_playing())


func test_bad_values_are_reported_and_ignored() -> void:
	_loop.bus = &"NoSuchBus"
	assert_push_error("bus must exist")
	_loop.volume_db = NAN
	assert_push_error("volume_db must be finite")
	_loop.loop_start = -1.0
	assert_push_error("loop_start must not be negative")
	_loop.loop_end = -1.0
	assert_push_error("loop_end must not be negative")
	_loop.crossfade_time = 0.0
	assert_push_error("crossfade_time must be positive")
	_loop.pitch_scale = 0.0
	assert_push_error("pitch_scale must be positive")
	_loop.gain = 1.5
	assert_push_error("gain must be within [0, 1]")
	_loop.advance(-1.0)
	assert_push_error("delta must not be negative")
	assert_ne(_loop.bus, &"NoSuchBus")
	assert_true(is_finite(_loop.volume_db))
	assert_eq(_loop.crossfade_time, CROSSFADE)
	assert_eq(_loop.pitch_scale, 1.0)
	assert_eq(_loop.gain, 1.0)
