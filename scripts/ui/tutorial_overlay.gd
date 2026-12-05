class_name TutorialOverlay
extends CanvasLayer

enum Phase {
	WAITING,
	CONTROLS,
	OBJECTIVE,
	DONE,
}

@export_group("Components")
@export var player: Player
@export var lose_controller: LoseController
@export var warp_controller: WarpController
@export var warp_effect: WarpEffect

@export_group("Parts")
@export var training: FlightTraining
@export var panel: Control
@export var header: Label
@export var prompt: InputPrompt
@export var hint: Label
@export var bar: Control

@export_group("Tutorial")
@export_range(0.0, 10.0, 0.1, "or_greater") var objective_linger := 3.0:
	set(value):
		var message := "objective_linger must not be negative"
		if not Contract.require(value >= 0.0, message):
			return
		objective_linger = value
@export var every_run := false
@export_range(0.1, 20.0, 0.1) var fade_speed := 4.0
@export var bar_colour := Color(1.0, 0.3, 0.8)
@export var done_colour := Color(1.0, 0.88, 0.3)

var tutorial: TutorialProgress
var phase := Phase.WAITING

var _mining := false
var _linger := -1.0
var _fade := 0.0


func _enter_tree() -> void:
	if tutorial == null:
		tutorial = RunProgress.tutorial


func _ready() -> void:
	_show(0.0)
	bar.draw.connect(_draw_bar)
	if not Contract.require(
		player != null and lose_controller != null and warp_controller != null,
		"player, lose_controller and warp_controller must be set",
	):
		return
	training.step_started.connect(_on_step_started)
	training.finished.connect(_on_training_finished)
	if warp_effect != null and warp_effect.playing_in:
		warp_effect.finished.connect(begin, CONNECT_ONE_SHOT)
	else:
		begin()


func _process(delta: float) -> void:
	refresh(delta)


func begin() -> void:
	if every_run:
		tutorial.reset()
	match tutorial.next_part():
		TutorialProgress.Part.CONTROLS:
			phase = Phase.CONTROLS
			training.start()
		TutorialProgress.Part.OBJECTIVE:
			_start_objective()
		_:
			phase = Phase.DONE


func refresh(delta: float) -> void:
	if phase == Phase.OBJECTIVE:
		_advance_objective(delta)
	var showing := (
		(phase == Phase.CONTROLS or phase == Phase.OBJECTIVE)
		and not lose_controller.lost and not warp_controller.warping
	)
	_fade = move_toward(_fade, 1.0 if showing else 0.0, delta * fade_speed)
	_show(_fade)
	bar.queue_redraw()


func _on_step_started(index: int) -> void:
	var step := training.steps[index]
	header.text = "CONTROLS %d/%d" % [index + 1, training.steps.size()]
	prompt.keyboard_fallback = step.keyboard_fallback
	prompt.actions = step.actions
	prompt.text = step.title
	hint.visible = false
	bar.visible = true


func _on_training_finished() -> void:
	tutorial.finish(TutorialProgress.Part.CONTROLS)
	_start_objective()


func _start_objective() -> void:
	phase = Phase.OBJECTIVE
	_mining = true
	_linger = -1.0
	header.text = "OBJECTIVE"
	prompt.keyboard_fallback = ""
	prompt.actions = []
	prompt.text = "COLLECT CARGO"
	_say("FILL YOUR CARGO TANK BY FLYING TOWARD SMALL ASTEROIDS", &"HoloText")
	bar.visible = false


func _advance_objective(delta: float) -> void:
	if _mining and player.cargo.stored > 0.0:
		_mining = false
		_linger = objective_linger
		prompt.text = "KEEP GOING"
		_say("FILL THE TANK", &"HoloGold")
	if not _mining:
		_linger -= delta
		if _linger <= 0.0:
			tutorial.finish(TutorialProgress.Part.OBJECTIVE)
			phase = Phase.DONE


func _say(text: String, look: StringName) -> void:
	hint.text = text
	hint.theme_type_variation = look
	hint.visible = true


func _show(alpha: float) -> void:
	panel.modulate.a = alpha


func _draw_bar() -> void:
	var rect := Rect2(Vector2.ZERO, bar.size)
	var filled := clampf(training.progress, 0.0, 1.0)
	bar.draw_rect(rect, Color(0.0, 0.09, 0.12, 0.8))
	bar.draw_rect(
		Rect2(rect.position, Vector2(rect.size.x * filled, rect.size.y)),
		done_colour if filled >= 1.0 else bar_colour,
	)
	bar.draw_rect(rect, Color(0.3, 0.9, 1.0, 0.5), false, 1.0)
