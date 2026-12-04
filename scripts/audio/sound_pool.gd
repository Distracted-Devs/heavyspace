class_name SoundPool
extends Node

const MIX_MARGIN := 0.02

@export var stream: AudioStream
@export var bus := &"SFX":
	set(value):
		if not Contract.require(
			AudioServer.get_bus_index(value) != -1,
			"bus must exist in the bus layout",
		):
			return
		bus = value
		for voice in voices:
			voice.bus = value

@export_group("Variation")
@export_range(-40.0, 12.0, 0.5) var volume_db := 5.0:
	set(value):
		if not Contract.require(is_finite(value), "volume_db must be finite"):
			return
		volume_db = value
@export_range(0.0, 24.0, 0.5) var max_attenuation_db := 2.0:
	set(value):
		if not _not_negative(value, "max_attenuation_db"):
			return
		max_attenuation_db = value
@export_range(0.0, 12.0, 0.1) var pitch_variation_semitones := 2.0:
	set(value):
		if not _not_negative(value, "pitch_variation_semitones"):
			return
		pitch_variation_semitones = value

@export_range(0.1, 4.0, 0.01, "or_greater") var pitch_scale := 1.0:
	set(value):
		if not Contract.require(value > 0.0, "pitch_scale must be positive"):
			return
		pitch_scale = value

@export_group("Rate")
@export_range(1, 32) var max_polyphony := 5:
	set(value):
		if not Contract.require(value >= 1, "max_polyphony must be at least 1"):
			return
		max_polyphony = value
@export_range(0.0, 1.0, 0.001) var min_interval := 0.05:
	set(value):
		if not _not_negative(value, "min_interval"):
			return
		min_interval = value

var voices: Array[AudioStreamPlayer] = []

var _remaining := PackedFloat64Array()
var _since_last_start := INF
var _started := false


func _process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	if not _started:
		return
	for voice in voices:
		voice.stop()
	# The audio server only releases a stopped playback on its next mix, and
	# never at shutdown, so wait for that mix or the stream leaks at exit.
	var wait := AudioServer.get_time_to_next_mix() + MIX_MARGIN
	OS.delay_usec(int(wait * 1e6))


func advance(delta: float) -> void:
	_since_last_start += delta
	for index in _remaining.size():
		_remaining[index] = maxf(_remaining[index] - delta, 0.0)


func playing_count() -> int:
	var count := 0
	for remaining in _remaining:
		if remaining > 0.0:
			count += 1
	return count


func play() -> bool:
	if not Contract.require(stream != null, "stream must be set"):
		return false
	if _since_last_start < min_interval:
		return false
	if playing_count() >= max_polyphony:
		return false
	var index := _free_voice()
	var voice := voices[index]
	var semitones := randf_range(
		-pitch_variation_semitones,
		pitch_variation_semitones,
	)
	voice.stream = stream
	voice.volume_db = volume_db - randf() * max_attenuation_db
	voice.pitch_scale = pitch_scale * pow(2.0, semitones / 12.0)
	voice.play()
	_remaining[index] = stream.get_length() / voice.pitch_scale
	_since_last_start = 0.0
	_started = true
	Contract.invariant(
		playing_count() <= max_polyphony,
		"no more than max_polyphony sounds may play at once",
	)
	return true


func _free_voice() -> int:
	for index in _remaining.size():
		if _remaining[index] <= 0.0:
			return index
	var voice := AudioStreamPlayer.new()
	voice.bus = bus
	add_child(voice)
	voices.append(voice)
	_remaining.append(0.0)
	return voices.size() - 1


func _not_negative(value: float, setting: String) -> bool:
	return Contract.require(value >= 0.0, "%s must not be negative" % setting)
