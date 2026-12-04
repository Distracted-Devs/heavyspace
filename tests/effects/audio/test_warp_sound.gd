extends GutTest

var _was_enabled: bool
var _effect: WarpEffect
var _warp: WarpSound


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_effect = add_child_autofree(WarpEffect.new())
	_warp = WarpSound.new()
	_warp.in_sound = _pool()
	_warp.out_sound = _pool()
	_warp.warp_effect = _effect
	add_child_autofree(_warp)


func after_each() -> void:
	get_tree().paused = false
	Contract.enabled = _was_enabled


func _pool() -> SoundPool:
	var pool := SoundPool.new()
	pool.stream = _silence()
	pool.min_interval = 0.0
	_warp.add_child(pool)
	return pool


func _silence() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(8000)
	wav.data = data
	return wav


func _counts() -> Array[int]:
	return [_warp.in_sound.playing_count(), _warp.out_sound.playing_count()]


func test_a_warp_in_plays_the_in_sound_once() -> void:
	_effect.started.emit(true)
	assert_eq(_counts(), [1, 0] as Array[int])


func test_a_warp_out_plays_the_out_sound_once() -> void:
	_effect.started.emit(false)
	assert_eq(_counts(), [0, 1] as Array[int])


func test_a_missing_pool_is_quiet() -> void:
	var out := _warp.out_sound
	_warp.in_sound = null
	_warp.out_sound = null
	_effect.started.emit(true)
	_effect.started.emit(false)
	assert_eq(out.playing_count(), 0)


func test_swapping_the_effect_stops_listening_to_the_old_one() -> void:
	var other: WarpEffect = add_child_autofree(WarpEffect.new())
	_warp.warp_effect = other
	_effect.started.emit(false)
	assert_eq(_counts(), [0, 0] as Array[int])
	other.started.emit(false)
	assert_eq(_counts(), [0, 1] as Array[int])


func test_it_hears_a_warp_in_started_before_it_is_ready() -> void:
	var level := Node.new()
	var effect := WarpEffect.new()
	effect.camera = Camera3D.new()
	effect.mesh = Node3D.new()
	effect.play_in_on_ready = true
	level.add_child(effect.camera)
	level.add_child(effect.mesh)
	level.add_child(effect)
	var warp := WarpSound.new()
	var sound := SoundPool.new()
	sound.stream = _silence()
	warp.add_child(sound)
	warp.in_sound = sound
	warp.warp_effect = effect
	level.add_child(warp)
	add_child_autofree(level)
	assert_eq(sound.playing_count(), 1)


func test_the_warp_out_keeps_playing_while_paused() -> void:
	_effect.started.emit(false)
	get_tree().paused = true
	assert_true(_warp.out_sound.can_process())
	assert_true(_warp.out_sound.voices[0].can_process())
