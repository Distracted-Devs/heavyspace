class_name EngineSound
extends Node

@export_group("Components")
@export var particles: GPUParticles3D
@export var sound: SoundPool

@export_group("Rate")
@export_range(0.0, 3.0, 0.01, "or_greater") var rate_delay := 0.1:
	set(value):
		if _not_negative(value, "rate_delay"):
			rate_delay = value
@export_range(0.0, 500.0, 1.0, "or_greater") var full_rate := 0.0:
	set(value):
		if _not_negative(value, "full_rate"):
			full_rate = value
@export_range(0.1, 4.0, 0.05, "or_greater") var rate_curve := 1.0:
	set(value):
		if _positive(value, "rate_curve"):
			rate_curve = value

@export_group("Pitch")
@export_range(0.1, 4.0, 0.01, "or_greater") var idle_pitch := 1.0:
	set(value):
		if _positive(value, "idle_pitch"):
			idle_pitch = value
@export_range(0.1, 4.0, 0.01, "or_greater") var max_pitch := 2.0:
	set(value):
		if _positive(value, "max_pitch"):
			max_pitch = value

@export_group("Spacing")
@export_range(0.0, 2.0, 0.01, "or_greater") var idle_interval := 0.1:
	set(value):
		if _not_negative(value, "idle_interval"):
			idle_interval = value
@export_range(0.0, 2.0, 0.01, "or_greater") var full_interval := 0.0:
	set(value):
		if _not_negative(value, "full_interval"):
			full_interval = value

@export_group("Volume")
@export_range(-40.0, 12.0, 0.5) var idle_volume_db := 0.5:
	set(value):
		if _finite(value, "idle_volume_db"):
			idle_volume_db = value
@export_range(-40.0, 12.0, 0.5) var full_volume_db := 5.0:
	set(value):
		if _finite(value, "full_volume_db"):
			full_volume_db = value

var level := 0.0

var _smoothed_rate := 0.0
var _unspawned := 0.0


func _process(delta: float) -> void:
	update(delta)


func emission_rate() -> float:
	if particles == null:
		return 0.0
	if not particles.emitting or not particles.is_visible_in_tree():
		return 0.0
	return _rate_at(particles.amount_ratio)


func update(delta: float) -> void:
	if not Contract.require(particles != null, "particles must be set"):
		return
	if not Contract.require(delta >= 0.0, "delta must not be negative"):
		return
	var rate := emission_rate()
	if rate_delay <= 0.0:
		_smoothed_rate = rate
	else:
		var blend := 1.0 - exp(-delta / rate_delay)
		_smoothed_rate = lerpf(_smoothed_rate, rate, blend)
	var top := full_rate if full_rate > 0.0 else _rate_at(1.0)
	var fraction := clampf(_smoothed_rate / maxf(top, 1e-4), 0.0, 1.0)
	level = pow(fraction, rate_curve)
	Contract.invariant(
		level >= 0.0 and level <= 1.0,
		"level must be within [0, 1]",
	)
	if rate <= 0.0:
		_unspawned = 0.0
		return
	_unspawned += rate * delta
	if _unspawned < 1.0:
		return
	_unspawned -= floorf(_unspawned)
	_play()


func _play() -> void:
	if sound == null:
		return
	sound.pitch_scale = lerpf(idle_pitch, max_pitch, level)
	sound.volume_db = lerpf(idle_volume_db, full_volume_db, level)
	sound.min_interval = lerpf(idle_interval, full_interval, level)
	sound.play()


func _rate_at(ratio: float) -> float:
	var per_lifetime := particles.amount * ratio * particles.speed_scale
	return per_lifetime / maxf(particles.lifetime, 1e-4)


func _not_negative(value: float, setting: String) -> bool:
	return Contract.require(value >= 0.0, "%s must not be negative" % setting)


func _positive(value: float, setting: String) -> bool:
	return Contract.require(value > 0.0, "%s must be positive" % setting)


func _finite(value: float, setting: String) -> bool:
	return Contract.require(is_finite(value), "%s must be finite" % setting)
