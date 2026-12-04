class_name WarpSound
extends Node

@export_group("Components")
@export var warp_effect: WarpEffect:
	set(value):
		if warp_effect != null:
			warp_effect.started.disconnect(_on_started)
		warp_effect = value
		if warp_effect != null:
			warp_effect.started.connect(_on_started)
@export var in_sound: SoundPool
@export var out_sound: SoundPool


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _on_started(inward: bool) -> void:
	var sound := in_sound if inward else out_sound
	if sound != null:
		sound.play()
