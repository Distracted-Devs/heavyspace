class_name PickupSound
extends Node

@export_group("Components")
@export var absorb_effect: AbsorbEffect:
	set(value):
		if absorb_effect != null:
			absorb_effect.absorbed.disconnect(_on_absorbed)
		absorb_effect = value
		if absorb_effect != null:
			absorb_effect.absorbed.connect(_on_absorbed)
@export var sound: SoundPool


func _on_absorbed(_mass: float) -> void:
	if sound != null:
		sound.play()
