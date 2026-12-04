extends SceneTree

const WARM_UP := 60
const FRAMES := 600
const DELTA := 1.0 / 60.0

var _particles: GPUParticles3D
var _engine: EngineSound


func _process(_delta: float) -> bool:
	if _engine == null:
		_build()
		return false
	for contracts in [true, false]:
		Contract.enabled = contracts
		_report("contracts %s" % ("on" if contracts else "off"), _run())
	return true


func _build() -> void:
	seed(20)
	_particles = GPUParticles3D.new()
	_particles.amount = 90
	_particles.lifetime = 0.8
	_particles.emitting = true
	root.add_child(_particles)
	var sound := SoundPool.new()
	sound.stream = load("res://resources/audio/sfx/engine/engine_01.wav")
	sound.max_polyphony = 1
	root.add_child(sound)
	_engine = EngineSound.new()
	_engine.particles = _particles
	_engine.sound = sound
	_engine.set_process(false)
	root.add_child(_engine)


func _run() -> PackedFloat64Array:
	var times := PackedFloat64Array()
	for frame in WARM_UP + FRAMES:
		_particles.amount_ratio = 0.5 + 0.5 * sin(frame * 0.05)
		var start := Time.get_ticks_usec()
		_engine.update(DELTA)
		var elapsed := Time.get_ticks_usec() - start
		if frame >= WARM_UP:
			times.append(elapsed / 1000.0)
	return times


func _report(label: String, times: PackedFloat64Array) -> void:
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	for time in sorted:
		total += time
	print(
		"%s: EngineSound.update mean %.4f ms, p95 %.4f ms, worst %.4f ms"
		% [
			label,
			total / sorted.size(),
			sorted[int(sorted.size() * 0.95)],
			sorted[-1],
		]
	)
