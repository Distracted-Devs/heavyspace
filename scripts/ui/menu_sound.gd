class_name MenuSound
extends Node

@export_group("Components")
@export var menu: Node
@export var back_buttons: Array[BaseButton] = []

var sounds: UiSounds

var _hooked := false
var _last_focus: Control
var _quiet_frame := -1


func _enter_tree() -> void:
	if sounds == null:
		sounds = get_node_or_null(^"/root/MenuSfx") as UiSounds


func _ready() -> void:
	if not Contract.require(menu != null, "menu must be set"):
		return
	_hooked = true
	for button in menu.find_children("*", "BaseButton", true, false):
		_hook(button)
	get_tree().node_added.connect(_on_node_added)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _exit_tree() -> void:
	if not _hooked:
		return
	_hooked = false
	get_tree().node_added.disconnect(_on_node_added)
	get_viewport().gui_focus_changed.disconnect(_on_focus_changed)


func went_back() -> void:
	_quiet_frame = Engine.get_process_frames()
	if sounds != null:
		sounds.back()


func _on_node_added(node: Node) -> void:
	if (
		node is BaseButton and is_instance_valid(menu)
		and menu.is_ancestor_of(node)
	):
		_hook(node)


func _hook(button: BaseButton) -> void:
	if button in back_buttons or button.pressed.is_connected(_on_pressed):
		return
	button.pressed.connect(_on_pressed)


func _on_pressed() -> void:
	_quiet_frame = Engine.get_process_frames()
	if sounds != null:
		sounds.select()


func _on_focus_changed(control: Control) -> void:
	var previous := _last_focus
	_last_focus = control if _is_in_menu(control) else null
	if _last_focus == null or not _is_in_menu(previous):
		return
	if not previous.is_visible_in_tree():
		return
	if Engine.get_process_frames() == _quiet_frame:
		return
	if sounds != null:
		sounds.move()


func _is_in_menu(control: Control) -> bool:
	return is_instance_valid(control) and menu.is_ancestor_of(control)
