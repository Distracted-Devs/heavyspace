class_name UiSounds
extends Node

@export_group("Components")
@export var move_sound: SoundPool
@export var select_sound: SoundPool
@export var back_sound: SoundPool


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func move() -> bool:
	return _play(move_sound)


func select() -> bool:
	return _play(select_sound)


func back() -> bool:
	return _play(back_sound)


func _play(sound: SoundPool) -> bool:
	if sound == null:
		return false
	Contract.invariant(
		sound.can_process(),
		"ui sounds must keep processing while the tree is paused",
	)
	return sound.play()
