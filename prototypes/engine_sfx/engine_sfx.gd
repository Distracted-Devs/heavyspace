extends Node
## Engine sound prototype. Runs the normal game (title screen first) and stays
## alive across scene changes. Watches every ThrustEffect that enters the tree,
## counts the particles its GPUParticles3D emits per second, and plays the
## engine sound on a "new particle" when no engine sound is already playing.
## The particle rate drives pitch (and so tempo), volume and the gap between
## sounds.

const STREAM := preload("res://resources/audio/sfx/engine/engine_01.wav")
const THRUST_EFFECT := preload("res://scripts/effects/thrust_effect.gd")

@export var bus := &"SFX"

@export_group("Rate")
## Seconds for the rate the sound follows to catch up with the real particle
## rate. 0 follows it instantly.
@export_range(0.0, 3.0, 0.01) var rate_delay := 0.25
## Particles per second treated as "full" rate (1.0). Below this the sound
## scales between its idle and max values. 0 uses the emitter's own maximum.
@export_range(0.0, 500.0, 1.0) var full_rate := 0.0
## Shapes how rate maps to pitch/tempo/volume. 1 is linear, above 1 holds back
## until high rates, below 1 rises early.
@export_range(0.1, 4.0, 0.05) var rate_curve := 1.0

@export_group("Pitch and tempo")
## Pitch scale at idle rate. Pitch scale also sets tempo (2.0 = octave up and
## twice as fast).
@export_range(0.1, 4.0, 0.01) var idle_pitch := 0.8
## Pitch scale at full rate: the maximum.
@export_range(0.1, 4.0, 0.01) var max_pitch := 1.6
## Random pitch shift per sound, ± this many semitones.
@export_range(0.0, 12.0, 0.1) var pitch_variation_semitones := 0.5

@export_group("Spacing")
## Smallest gap between the starts of two sounds at idle rate (seconds).
@export_range(0.0, 2.0, 0.01) var idle_interval := 0.3
## Smallest gap between the starts of two sounds at full rate (seconds).
@export_range(0.0, 2.0, 0.01) var full_interval := 0.0
## Only one engine sound plays at a time. When true, a new particle cuts the
## current sound off (respecting the interval) instead of waiting for it.
@export var restart_if_playing := false

@export_group("Volume")
@export_range(-40.0, 12.0, 0.5) var idle_volume_db := -10.0
@export_range(-40.0, 12.0, 0.5) var full_volume_db := -2.0
## Each sound plays quieter by a random 0 to this many dB.
@export_range(0.0, 24.0, 0.5) var max_attenuation_db := 3.0

@export_group("Debug")
@export var show_readout := true

var _effects: Array = []
var _player: AudioStreamPlayer
var _smoothed := 0.0
var _accumulated := 0.0
var _since_start := INF
var _label: Label
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_player = AudioStreamPlayer.new()
	_player.stream = STREAM
	_player.bus = bus
	add_child(_player)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16, 120)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	get_tree().node_added.connect(_on_node_added)
	_start_game.call_deferred()


func _start_game() -> void:
	# Keep this node alive when the game changes scene.
	get_tree().current_scene = null
	get_tree().change_scene_to_file(
		ProjectSettings.get_setting("application/run/main_scene"))


func _on_node_added(node: Node) -> void:
	if node.get_script() == THRUST_EFFECT:
		_effects.append(node)


func _active_effect() -> Node:
	_effects = _effects.filter(func(e): return is_instance_valid(e))
	for effect in _effects:
		if effect.is_inside_tree() and effect.particles != null:
			return effect
	return null


func _process(delta: float) -> void:
	_since_start += delta
	_label.visible = show_readout
	var effect := _active_effect()
	var rate := 0.0
	var top := 1.0
	if effect != null:
		var p: GPUParticles3D = effect.particles
		var per_second := p.amount * p.speed_scale / maxf(p.lifetime, 0.001)
		top = per_second if full_rate <= 0.0 else full_rate
		if p.emitting and p.is_visible_in_tree():
			rate = per_second * p.amount_ratio
	if rate_delay <= 0.0:
		_smoothed = rate
	else:
		_smoothed = lerpf(_smoothed, rate, 1.0 - exp(-delta / rate_delay))
	var level := pow(clampf(_smoothed / maxf(top, 0.001), 0.0, 1.0), rate_curve)

	# Count the particles the emitter creates; each one may start a sound.
	_accumulated += rate * delta
	var spawned := _accumulated >= 1.0
	_accumulated -= floorf(_accumulated)
	if rate <= 0.0:
		_accumulated = 0.0
	var interval := lerpf(idle_interval, full_interval, level)
	if spawned and _since_start >= interval:
		if not _player.playing or restart_if_playing:
			_play(level)

	if show_readout:
		_label.text = (
			"engine sfx\nparticles/s %.1f (smoothed %.1f / %.1f)\nlevel %.2f"
			+ "\npitch %.2f  interval %.2f s\nplaying %s"
		) % [rate, _smoothed, top, level, _pitch(level), interval,
			_player.playing]


func _pitch(level: float) -> float:
	return lerpf(idle_pitch, max_pitch, level)


func _play(level: float) -> void:
	var semitones := _rng.randf_range(
		-pitch_variation_semitones, pitch_variation_semitones)
	_player.bus = bus
	_player.pitch_scale = maxf(
		_pitch(level) * pow(2.0, semitones / 12.0), 0.01)
	_player.volume_db = (lerpf(idle_volume_db, full_volume_db, level)
		- _rng.randf_range(0.0, max_attenuation_db))
	_player.play()
	_since_start = 0.0
