extends Node
## Prototype: plays a random collect sound whenever the ship finishes absorbing
## a body. Moves itself out of the scene so it survives scene changes, then
## loads the real game from the title screen.

const SOUND_DIR := "res://resources/audio/sfx/collect"
const AbsorbEffectScript := preload("res://scripts/effects/absorb_effect.gd")

@export var volume_db := 0.0
## Each sound plays quieter than volume_db by a random amount up to this.
@export_range(0.0, 24.0, 0.5) var max_attenuation_db := 6.0
## Fixed pitch for every sound: 2.0 is up an octave, 1.0 is as recorded.
@export var pitch_scale := 2.0
## Each sound is shifted from pitch_scale by a random amount up to this many
## semitones, up or down.
@export_range(0.0, 12.0, 0.1) var pitch_variation_semitones := 1.0
## How many collect sounds can play at once: one queue per voice. Each sound
## always plays to the end.
@export var max_polyphony := 8
## How many sounds can wait behind the one playing on each voice. A pickup when
## every queue is full plays nothing.
@export var max_queue_length := 4
## The shortest gap between two collect sounds starting, in seconds. Faster
## pickups wait in the queues.
@export_range(0.0, 1.0, 0.001) var min_interval := 0.08
@export var start_scene := "res://scenes/title/title_screen.tscn"

var _streams: Array[AudioStream] = []
var _voices: Array[AudioStreamPlayer] = []
## Sounds waiting on each voice, parallel to _voices.
var _queues: Array[Array] = []
var _since_last_start := INF


func _ready() -> void:
	for file in DirAccess.get_files_at(SOUND_DIR):
		if not (file.begins_with("collect_") and file.ends_with(".wav")):
			continue
		var path := SOUND_DIR.path_join(file)
		var stream: AudioStream = AudioStreamWAV.load_from_file(
			ProjectSettings.globalize_path(path)
		)
		if stream == null:
			push_error("collect_sfx: couldn't load %s" % path)
			continue
		stream.resource_name = file
		_streams.append(stream)
	get_tree().node_added.connect(_on_node_added)
	_go_persistent.call_deferred()


func _go_persistent() -> void:
	# This node is the current scene, so changing scene would free it. Detach
	# it first so it outlives every scene change.
	get_tree().current_scene = null
	get_tree().change_scene_to_file(start_scene)
	print("collect_sfx: loaded %d sounds" % _streams.size())


func _on_node_added(node: Node) -> void:
	if node.get_script() == AbsorbEffectScript:
		node.absorbed.connect(_on_absorbed)
		print("collect_sfx: hooked up to %s" % node.get_path())


func _on_absorbed(_mass: float) -> void:
	if _streams.is_empty():
		return
	var stream: AudioStream = _streams.pick_random()
	var index := _pick_queue()
	if index == -1:
		print("collect_sfx: every queue full, skipped")
		return
	_queues[index].append(stream)
	_start_next()


## An idle voice first, then a new voice while under max_polyphony, then the
## shortest queue with room. -1 when every queue is full.
func _pick_queue() -> int:
	for index in _voices.size():
		if not _voices[index].playing and _queues[index].is_empty():
			return index
	if _voices.size() < max_polyphony:
		return _add_voice()
	var shortest := -1
	for index in _voices.size():
		var length := _queues[index].size()
		if length < max_queue_length:
			if shortest == -1 or length < _queues[shortest].size():
				shortest = index
	return shortest


func _process(delta: float) -> void:
	_since_last_start += delta
	_start_next()


## Starts one waiting sound on a free voice, if the gap since the last start
## has passed. The longest queue goes first.
func _start_next() -> void:
	if _since_last_start < min_interval:
		return
	var best := -1
	for index in _voices.size():
		if _voices[index].playing or _queues[index].is_empty():
			continue
		if best == -1 or _queues[index].size() > _queues[best].size():
			best = index
	if best != -1:
		_play(best, _queues[best].pop_front())


func _add_voice() -> int:
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	_voices.append(voice)
	_queues.append([])
	return _voices.size() - 1


func _play(index: int, stream: AudioStream) -> void:
	_since_last_start = 0.0
	var voice := _voices[index]
	voice.stream = stream
	voice.volume_db = volume_db - randf() * max_attenuation_db
	var semitones := randf_range(
		-pitch_variation_semitones,
		pitch_variation_semitones,
	)
	voice.pitch_scale = pitch_scale * pow(2.0, semitones / 12.0)
	voice.play()
	print(
		"collect_sfx: played %s on voice %d at %.1f dB, %+.1f semitones"
		% [stream.resource_name, index, voice.volume_db, semitones]
	)
