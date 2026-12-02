extends GutTest

var _was_enabled: bool
var _absorb: AbsorbEffect
var _sound: SoundPool
var _pickup: PickupSound


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_absorb = add_child_autofree(AbsorbEffect.new())
	_sound = SoundPool.new()
	_sound.stream = _one_second_of_silence()
	_sound.min_interval = 0.0
	add_child_autofree(_sound)
	_pickup = add_child_autofree(PickupSound.new())
	_pickup.absorb_effect = _absorb
	_pickup.sound = _sound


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


func test_each_absorb_plays_the_sound_once() -> void:
	_absorb.absorbed.emit(1.0)
	assert_eq(_sound.playing_count(), 1)
	_absorb.absorbed.emit(1.0)
	assert_eq(_sound.playing_count(), 2)


func test_with_no_sound_an_absorb_is_quiet() -> void:
	_pickup.sound = null
	_absorb.absorbed.emit(1.0)
	assert_eq(_sound.playing_count(), 0)


func test_swapping_the_absorb_effect_stops_listening_to_the_old_one() -> void:
	var other: AbsorbEffect = add_child_autofree(AbsorbEffect.new())
	_pickup.absorb_effect = other
	_absorb.absorbed.emit(1.0)
	assert_eq(_sound.playing_count(), 0)
	other.absorbed.emit(1.0)
	assert_eq(_sound.playing_count(), 1)
