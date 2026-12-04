extends GutTest

const AMOUNT := 20
const LIFETIME := 1.0

var _was_enabled: bool
var _particles: GPUParticles3D
var _sound: SoundPool
var _engine: EngineSound


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_particles = GPUParticles3D.new()
	_particles.amount = AMOUNT
	_particles.lifetime = LIFETIME
	_particles.emitting = true
	add_child_autofree(_particles)
	_sound = SoundPool.new()
	_sound.stream = _one_second_of_silence()
	_sound.max_polyphony = 1
	add_child_autofree(_sound)
	_engine = EngineSound.new()
	_engine.particles = _particles
	_engine.sound = _sound
	_engine.set_process(false)
	add_child_autofree(_engine)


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


func _settle_at(ratio: float) -> void:
	_engine.rate_delay = 0.0
	_particles.amount_ratio = ratio
	_sound.advance(10.0)
	_engine.update(1.0)


func test_the_emission_rate_follows_the_emitter() -> void:
	var full := _engine.emission_rate()
	assert_gt(full, 0.0)
	_particles.amount_ratio = 0.5
	assert_almost_eq(_engine.emission_rate(), full * 0.5, 1e-4)


func test_a_steady_emitter_starts_a_sound() -> void:
	_engine.update(0.5)
	assert_eq(_sound.playing_count(), 1)


func test_a_stopped_emitter_starts_no_sound() -> void:
	_particles.emitting = false
	for i in 10:
		_engine.update(0.5)
	assert_eq(_engine.emission_rate(), 0.0)
	assert_eq(_sound.playing_count(), 0)


func test_a_hidden_emitter_starts_no_sound() -> void:
	_particles.visible = false
	_engine.update(0.5)
	assert_eq(_sound.playing_count(), 0)


func test_only_one_engine_sound_plays_at_a_time() -> void:
	for i in 10:
		_engine.update(0.5)
	assert_eq(_sound.playing_count(), 1)


func test_a_higher_rate_raises_pitch_and_volume_and_shortens_the_gap() -> void:
	_settle_at(0.2)
	var low_level := _engine.level
	var low_pitch := _sound.pitch_scale
	var low_volume := _sound.volume_db
	var low_gap := _sound.min_interval
	_settle_at(1.0)
	assert_gt(_engine.level, low_level)
	assert_gt(_sound.pitch_scale, low_pitch)
	assert_gt(_sound.volume_db, low_volume)
	assert_lt(_sound.min_interval, low_gap)


func test_the_rate_delay_holds_back_the_level() -> void:
	_engine.rate_delay = 1.0
	_engine.update(0.1)
	var delayed := _engine.level
	_engine.rate_delay = 0.0
	_engine.update(0.1)
	assert_gt(delayed, 0.0)
	assert_lt(delayed, _engine.level)


func test_the_level_stays_within_range_above_the_full_rate() -> void:
	_engine.rate_delay = 0.0
	_engine.full_rate = 1.0
	_engine.update(0.5)
	assert_between(_engine.level, 0.0, 1.0)


func test_with_no_sound_it_is_quiet() -> void:
	_engine.sound = null
	_engine.update(0.5)
	assert_eq(_sound.playing_count(), 0)


func test_updating_without_particles_is_reported() -> void:
	_engine.particles = null
	_engine.update(0.5)
	assert_push_error("particles must be set")


func test_a_negative_delta_is_reported() -> void:
	_engine.update(-1.0)
	assert_push_error("delta must not be negative")


func test_bad_settings_are_reported_and_ignored() -> void:
	var before := [
		_engine.rate_delay,
		_engine.full_rate,
		_engine.rate_curve,
		_engine.idle_pitch,
		_engine.max_pitch,
		_engine.idle_interval,
		_engine.full_interval,
		_engine.idle_volume_db,
		_engine.full_volume_db,
	]
	_engine.rate_delay = -1.0
	assert_push_error("rate_delay must not be negative")
	_engine.full_rate = -1.0
	assert_push_error("full_rate must not be negative")
	_engine.rate_curve = 0.0
	assert_push_error("rate_curve must be positive")
	_engine.idle_pitch = 0.0
	assert_push_error("idle_pitch must be positive")
	_engine.max_pitch = -1.0
	assert_push_error("max_pitch must be positive")
	_engine.idle_interval = -1.0
	assert_push_error("idle_interval must not be negative")
	_engine.full_interval = -1.0
	assert_push_error("full_interval must not be negative")
	_engine.idle_volume_db = NAN
	assert_push_error("idle_volume_db must be finite")
	_engine.full_volume_db = INF
	assert_push_error("full_volume_db must be finite")
	var after := [
		_engine.rate_delay,
		_engine.full_rate,
		_engine.rate_curve,
		_engine.idle_pitch,
		_engine.max_pitch,
		_engine.idle_interval,
		_engine.full_interval,
		_engine.idle_volume_db,
		_engine.full_volume_db,
	]
	assert_eq(after, before)
