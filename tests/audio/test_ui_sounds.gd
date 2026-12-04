extends GutTest

var _was_enabled: bool
var _sounds: UiSounds


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_sounds = UiSounds.new()
	_sounds.move_sound = _pool()
	_sounds.select_sound = _pool()
	_sounds.back_sound = _pool()
	add_child_autofree(_sounds)


func after_each() -> void:
	get_tree().paused = false
	Contract.enabled = _was_enabled


func _pool() -> SoundPool:
	var pool := SoundPool.new()
	pool.stream = _silence()
	pool.min_interval = 0.0
	_sounds.add_child(pool)
	return pool


func _silence() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(4000)
	wav.data = data
	return wav


func _counts() -> Array[int]:
	return [
		_sounds.move_sound.playing_count(),
		_sounds.select_sound.playing_count(),
		_sounds.back_sound.playing_count(),
	]


func test_move_plays_only_the_move_pool() -> void:
	assert_true(_sounds.move())
	assert_eq(_counts(), [1, 0, 0] as Array[int])


func test_select_plays_only_the_select_pool() -> void:
	assert_true(_sounds.select())
	assert_eq(_counts(), [0, 1, 0] as Array[int])


func test_back_plays_only_the_back_pool() -> void:
	assert_true(_sounds.back())
	assert_eq(_counts(), [0, 0, 1] as Array[int])


func test_a_refused_play_is_reported() -> void:
	_sounds.select_sound.min_interval = 1.0
	_sounds.select()
	assert_false(_sounds.select())


func test_a_missing_pool_is_quiet() -> void:
	_sounds.move_sound = null
	_sounds.select_sound = null
	_sounds.back_sound = null
	assert_false(_sounds.move())
	assert_false(_sounds.select())
	assert_false(_sounds.back())


func test_sounds_play_and_free_while_the_tree_is_paused() -> void:
	get_tree().paused = true
	assert_true(_sounds.select())
	assert_true(_sounds.select_sound.can_process())
	assert_true(_sounds.select_sound.voices[0].can_process())
