class_name LoopPlayer
extends Node

const MIX_MARGIN := 0.02
const SILENT_DB := -80.0
const VOICE_COUNT := 2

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
@export_range(-40.0, 12.0, 0.5) var volume_db := -20.0:
	set(value):
		if not Contract.require(is_finite(value), "volume_db must be finite"):
			return
		volume_db = value
		_apply()

@export_group("Loop")
@export_range(0.0, 10.0, 0.01, "or_greater") var loop_start := 0.0:
	set(value):
		if _not_negative(value, "loop_start"):
			loop_start = value
@export_range(0.0, 10.0, 0.01, "or_greater") var loop_end := 0.0:
	set(value):
		if _not_negative(value, "loop_end"):
			loop_end = value
@export_range(0.01, 3.0, 0.01, "or_greater") var crossfade_time := 0.5:
	set(value):
		if _positive(value, "crossfade_time"):
			crossfade_time = value
@export var play_intro := true

var gain := 0.0:
	set(value):
		if not Contract.require(
			value >= 0.0 and value <= 1.0,
			"gain must be within [0, 1]",
		):
			return
		gain = value
		_apply()
var pitch_scale := 1.0:
	set(value):
		if _positive(value, "pitch_scale"):
			pitch_scale = value
			_apply()
var position: float:
	get:
		return _positions[_current]

var voices: Array[AudioStreamPlayer] = []

var _positions := PackedFloat64Array([0.0, 0.0])
var _current := 0
var _crossfade := 1.0
var _playing := false
var _started := false


func _ready() -> void:
	for index in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		voice.bus = bus
		add_child(voice)
		voices.append(voice)
	_apply()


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


func is_playing() -> bool:
	return _playing


func sounding_count() -> int:
	if not _playing:
		return 0
	return 1 if _crossfade >= 1.0 else 2


func voice_gains() -> PackedFloat32Array:
	var gains := PackedFloat32Array()
	gains.resize(VOICE_COUNT)
	if not _playing:
		return gains
	gains[_current] = gain * sin(_crossfade * PI * 0.5)
	gains[_outgoing()] = gain * cos(_crossfade * PI * 0.5)
	return gains


func start() -> void:
	if _playing:
		return
	if not Contract.require(stream != null, "stream must be set"):
		return
	var end := _loop_end()
	if not Contract.require(
		loop_start < end,
		"loop_start must be before the loop end",
	):
		return
	if not Contract.require(
		crossfade_time < end - loop_start,
		"crossfade_time must be shorter than the loop",
	):
		return
	_current = 0
	_crossfade = 1.0
	_positions[0] = 0.0 if play_intro else loop_start
	_play_voice(0)
	_playing = true
	_started = true
	_apply()


func stop() -> void:
	for voice in voices:
		voice.stop()
	_playing = false
	_crossfade = 1.0
	_apply()


func advance(delta: float) -> void:
	if not Contract.require(delta >= 0.0, "delta must not be negative"):
		return
	if not _playing:
		return
	var end := _loop_end()
	var step := delta * pitch_scale
	_positions[_current] = minf(_positions[_current] + step, end)
	if _crossfade < 1.0:
		_positions[_outgoing()] = minf(_positions[_outgoing()] + step, end)
		_crossfade = minf(_crossfade + delta / crossfade_time, 1.0)
		if _crossfade >= 1.0:
			voices[_outgoing()].stop()
	elif (end - _positions[_current]) / pitch_scale <= crossfade_time:
		_current = _outgoing()
		_positions[_current] = loop_start
		_play_voice(_current)
		_crossfade = 0.0
	_apply()
	Contract.invariant(
		_positions[0] >= 0.0 and _positions[0] <= end
		and _positions[1] >= 0.0 and _positions[1] <= end,
		"play positions must stay within the loop",
	)


func _play_voice(index: int) -> void:
	var voice := voices[index]
	voice.stream = stream
	voice.play(_positions[index])


func _apply() -> void:
	if voices.is_empty():
		return
	var gains := voice_gains()
	for index in VOICE_COUNT:
		voices[index].pitch_scale = pitch_scale
		voices[index].volume_db = _to_db(gains[index])


func _outgoing() -> int:
	return 1 - _current


func _loop_end() -> float:
	var length := stream.get_length() if stream else 0.0
	if loop_end <= 0.0 or loop_end > length:
		return length
	return loop_end


func _to_db(linear: float) -> float:
	if linear <= 0.0001:
		return SILENT_DB
	return volume_db + linear_to_db(linear)


func _not_negative(value: float, setting: String) -> bool:
	return Contract.require(value >= 0.0, "%s must not be negative" % setting)


func _positive(value: float, setting: String) -> bool:
	return Contract.require(value > 0.0, "%s must be positive" % setting)
