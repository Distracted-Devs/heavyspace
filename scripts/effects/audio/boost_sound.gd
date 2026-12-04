class_name BoostSound
extends Node

@export_group("Components")
@export var flight_input: InputComponent
@export var fuel: FuelComponent
@export var loop: LoopPlayer
@export var filter_bus := &"Boost":
	set(value):
		filter_bus = value
		_filter = null

@export_group("Boost")
@export_range(0.0, 1.0, 0.01) var boost_threshold := 0.1:
	set(value):
		if _unit(value, "boost_threshold"):
			boost_threshold = value

@export_group("Fade")
@export_range(0.01, 5.0, 0.01, "or_greater") var fade_in_time := 1.0:
	set(value):
		if _positive(value, "fade_in_time"):
			fade_in_time = value
@export_range(0.01, 5.0, 0.01, "or_greater") var fade_out_time := 2.0:
	set(value):
		if _positive(value, "fade_out_time"):
			fade_out_time = value

@export_group("Filter")
@export_range(20.0, 20000.0, 1.0, "exp") var min_cutoff_hz := 400.0:
	set(value):
		if _positive(value, "min_cutoff_hz"):
			min_cutoff_hz = value
@export_range(20.0, 20000.0, 1.0, "exp") var max_cutoff_hz := 8000.0:
	set(value):
		if _positive(value, "max_cutoff_hz"):
			max_cutoff_hz = value
@export_range(20.0, 20000.0, 1.0, "exp") var release_cutoff_hz := 200.0:
	set(value):
		if _positive(value, "release_cutoff_hz"):
			release_cutoff_hz = value
@export_range(0.0, 1.0, 0.01) var resonance := 0.5:
	set(value):
		if _unit(value, "resonance"):
			resonance = value
@export_range(0.1, 4.0, 0.05, "or_greater") var fuel_curve := 1.0:
	set(value):
		if _positive(value, "fuel_curve"):
			fuel_curve = value
@export_range(0.1, 50.0, 0.1, "or_greater") var attack_rate := 4.0:
	set(value):
		if _positive(value, "attack_rate"):
			attack_rate = value
@export_range(0.1, 50.0, 0.1, "or_greater") var release_rate := 3.0:
	set(value):
		if _positive(value, "release_rate"):
			release_rate = value

@export_group("Pitch")
@export_range(0.1, 4.0, 0.01, "or_greater") var min_pitch := 0.9:
	set(value):
		if _positive(value, "min_pitch"):
			min_pitch = value
@export_range(0.1, 4.0, 0.01, "or_greater") var max_pitch := 1.7:
	set(value):
		if _positive(value, "max_pitch"):
			max_pitch = value
@export_range(0.1, 4.0, 0.01, "or_greater") var release_pitch := 0.8:
	set(value):
		if _positive(value, "release_pitch"):
			release_pitch = value
@export_range(0.1, 50.0, 0.1, "or_greater") var pitch_attack_rate := 4.0:
	set(value):
		if _positive(value, "pitch_attack_rate"):
			pitch_attack_rate = value
@export_range(0.1, 50.0, 0.1, "or_greater") var pitch_release_rate := 2.0:
	set(value):
		if _positive(value, "pitch_release_rate"):
			pitch_release_rate = value

var boosting := false
var gain := 0.0
var cutoff_hz := 0.0
var pitch := 0.0
var fuel_used: float:
	get:
		var left := clampf(fuel.fuel / fuel.tank_size, 0.0, 1.0)
		return pow(1.0 - left, fuel_curve)

var _filter: AudioEffectLowPassFilter


func _ready() -> void:
	cutoff_hz = release_cutoff_hz
	pitch = release_pitch


func _process(delta: float) -> void:
	update(delta)


func update(delta: float) -> void:
	if not Contract.require(flight_input != null, "flight_input must be set"):
		return
	if not Contract.require(fuel != null, "fuel must be set"):
		return
	if not Contract.require(delta >= 0.0, "delta must not be negative"):
		return
	boosting = (
		absf(flight_input.thrust_intent.z) > boost_threshold and fuel.fuel > 0.0
	)
	if loop == null:
		return
	if boosting and not loop.is_playing():
		loop.start()
	_ease(delta)
	_fade(delta)
	loop.pitch_scale = pitch
	loop.gain = gain
	var filter := _bus_filter()
	if filter:
		filter.cutoff_hz = cutoff_hz
		filter.resonance = resonance
	Contract.invariant(
		gain >= 0.0 and gain <= 1.0,
		"gain must be within [0, 1]",
	)
	Contract.invariant(
		_within(cutoff_hz, [min_cutoff_hz, max_cutoff_hz, release_cutoff_hz]),
		"cutoff_hz must stay within its settings",
	)
	Contract.invariant(
		_within(pitch, [min_pitch, max_pitch, release_pitch]),
		"pitch must stay within its settings",
	)


func _ease(delta: float) -> void:
	var cutoff_target := release_cutoff_hz
	var pitch_target := release_pitch
	var cutoff_rate := release_rate
	var pitch_rate := pitch_release_rate
	if boosting:
		var used := fuel_used
		cutoff_target = exp(lerpf(log(min_cutoff_hz), log(max_cutoff_hz), used))
		pitch_target = lerpf(min_pitch, max_pitch, used)
		cutoff_rate = attack_rate
		pitch_rate = pitch_attack_rate
	var cutoff_blend := 1.0 - exp(-cutoff_rate * delta)
	cutoff_hz = exp(lerpf(log(cutoff_hz), log(cutoff_target), cutoff_blend))
	pitch = lerpf(pitch, pitch_target, 1.0 - exp(-pitch_rate * delta))


func _fade(delta: float) -> void:
	if boosting:
		gain = minf(gain + delta / fade_in_time, 1.0)
		return
	gain = maxf(gain - delta / fade_out_time, 0.0)
	if gain <= 0.0 and loop.is_playing():
		loop.stop()


func _bus_filter() -> AudioEffectLowPassFilter:
	if _filter:
		return _filter
	var bus := AudioServer.get_bus_index(filter_bus)
	if bus == -1:
		return null
	for index in AudioServer.get_bus_effect_count(bus):
		var effect := AudioServer.get_bus_effect(bus, index)
		if effect is AudioEffectLowPassFilter:
			_filter = effect
			return _filter
	return null


func _within(value: float, settings: Array[float]) -> bool:
	var margin := 1e-4 * maxf(settings.max(), 1.0)
	return value >= settings.min() - margin and value <= settings.max() + margin


func _positive(value: float, setting: String) -> bool:
	return Contract.require(value > 0.0, "%s must be positive" % setting)


func _unit(value: float, setting: String) -> bool:
	return Contract.require(
		value >= 0.0 and value <= 1.0,
		"%s must be within [0, 1]" % setting,
	)
