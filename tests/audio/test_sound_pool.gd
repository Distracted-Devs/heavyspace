extends GutTest

const LENGTH := 0.5
const MIX_RATE := 8000

var _was_enabled: bool
var _pool: SoundPool


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_pool = SoundPool.new()
	_pool.stream = _silence(LENGTH)
	add_child_autofree(_pool)


func after_each() -> void:
	Contract.enabled = _was_enabled


func _silence(seconds: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = MIX_RATE
	var data := PackedByteArray()
	data.resize(int(seconds * MIX_RATE))
	wav.data = data
	return wav


func _longest_voice_length() -> float:
	var pitch_low := pow(2.0, -_pool.pitch_variation_semitones / 12.0)
	return LENGTH / pitch_low


func test_a_play_starts_a_voice() -> void:
	assert_true(_pool.play())
	assert_eq(_pool.playing_count(), 1)
	assert_true(_pool.voices[0].playing)


func test_a_play_inside_the_interval_is_refused() -> void:
	_pool.min_interval = 0.1
	_pool.play()
	_pool.advance(0.05)
	assert_false(_pool.play())
	assert_eq(_pool.playing_count(), 1)


func test_a_play_after_the_interval_is_allowed() -> void:
	_pool.min_interval = 0.1
	_pool.play()
	_pool.advance(0.1)
	assert_true(_pool.play())
	assert_eq(_pool.playing_count(), 2)


func test_a_full_pool_refuses_without_cutting_a_sound_off() -> void:
	_pool.max_polyphony = 2
	_pool.min_interval = 0.0
	_pool.play()
	_pool.play()
	assert_false(_pool.play())
	assert_eq(_pool.playing_count(), 2)
	assert_eq(_pool.voices.size(), 2)


func test_a_voice_frees_up_when_its_sound_ends() -> void:
	_pool.max_polyphony = 1
	_pool.min_interval = 0.0
	_pool.play()
	_pool.advance(_longest_voice_length())
	assert_eq(_pool.playing_count(), 0)
	assert_true(_pool.play())
	assert_eq(_pool.voices.size(), 1)


func test_a_voice_stays_busy_for_its_sound_at_its_pitch() -> void:
	_pool.play()
	var duration := LENGTH / _pool.voices[0].pitch_scale
	_pool.advance(duration * 0.99)
	assert_eq(_pool.playing_count(), 1)
	_pool.advance(duration * 0.02)
	assert_eq(_pool.playing_count(), 0)


func test_level_and_pitch_stay_in_range() -> void:
	_pool.max_polyphony = 32
	_pool.min_interval = 0.0
	var top := _pool.volume_db
	var bottom := top - _pool.max_attenuation_db
	var highest := pow(2.0, _pool.pitch_variation_semitones / 12.0)
	for i in 32:
		_pool.play()
	for voice in _pool.voices:
		assert_between(voice.volume_db, bottom, top)
		assert_between(voice.pitch_scale, 1.0 / highest, highest)


func test_pitch_varies_around_the_base_pitch() -> void:
	_pool.max_polyphony = 32
	_pool.min_interval = 0.0
	_pool.pitch_scale = 1.7
	var highest := pow(2.0, _pool.pitch_variation_semitones / 12.0)
	for i in 32:
		_pool.play()
	for voice in _pool.voices:
		assert_between(
			voice.pitch_scale,
			_pool.pitch_scale / highest,
			_pool.pitch_scale * highest,
		)


func test_a_higher_base_pitch_frees_the_voice_sooner() -> void:
	_pool.pitch_scale = 2.0
	_pool.play()
	var duration := LENGTH / _pool.voices[0].pitch_scale
	assert_lt(duration, LENGTH)
	_pool.advance(duration * 0.99)
	assert_eq(_pool.playing_count(), 1)
	_pool.advance(duration * 0.02)
	assert_eq(_pool.playing_count(), 0)


func test_a_non_positive_base_pitch_is_reported_and_ignored() -> void:
	var pitch := _pool.pitch_scale
	_pool.pitch_scale = 0.0
	assert_push_error("pitch_scale must be positive")
	assert_eq(_pool.pitch_scale, pitch)


func test_it_plays_on_its_bus() -> void:
	_pool.play()
	assert_eq(_pool.voices[0].bus, _pool.bus)


func test_playing_without_a_stream_is_reported() -> void:
	_pool.stream = null
	assert_false(_pool.play())
	assert_push_error("stream must be set")
	assert_eq(_pool.playing_count(), 0)


func test_an_unknown_bus_is_reported_and_ignored() -> void:
	var bus := _pool.bus
	_pool.bus = &"NoSuchBus"
	assert_push_error("bus must exist")
	assert_eq(_pool.bus, bus)


func test_bad_settings_are_reported_and_ignored() -> void:
	var volume := _pool.volume_db
	var attenuation := _pool.max_attenuation_db
	var variation := _pool.pitch_variation_semitones
	var polyphony := _pool.max_polyphony
	var interval := _pool.min_interval
	_pool.volume_db = NAN
	assert_push_error("volume_db must be finite")
	_pool.max_attenuation_db = -1.0
	assert_push_error("max_attenuation_db must not be negative")
	_pool.pitch_variation_semitones = -1.0
	assert_push_error("pitch_variation_semitones must not be negative")
	_pool.max_polyphony = 0
	assert_push_error("max_polyphony must be at least 1")
	_pool.min_interval = -1.0
	assert_push_error("min_interval must not be negative")
	assert_eq(_pool.volume_db, volume)
	assert_eq(_pool.max_attenuation_db, attenuation)
	assert_eq(_pool.pitch_variation_semitones, variation)
	assert_eq(_pool.max_polyphony, polyphony)
	assert_eq(_pool.min_interval, interval)
