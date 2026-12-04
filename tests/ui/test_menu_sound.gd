extends GutTest


class CountingSounds:
	extends UiSounds

	var moves := 0
	var selects := 0
	var backs := 0


	func move() -> bool:
		moves += 1
		return true


	func select() -> bool:
		selects += 1
		return true


	func back() -> bool:
		backs += 1
		return true


var _was_enabled: bool
var _sounds: CountingSounds
var _menu: Control
var _first: Button
var _second: Button
var _back: Button
var _menu_sound: MenuSound


func before_each() -> void:
	_was_enabled = Contract.enabled
	Contract.enabled = true
	_sounds = add_child_autofree(CountingSounds.new())
	_menu = add_child_autofree(VBoxContainer.new())
	_first = _add_button()
	_second = _add_button()
	_back = _add_button()
	_menu_sound = _make_menu_sound(_menu)
	add_child_autofree(_menu_sound)


func after_each() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	Contract.enabled = _was_enabled


func _add_button() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_ALL
	_menu.add_child(button)
	return button


func _make_menu_sound(menu: Node) -> MenuSound:
	var menu_sound := MenuSound.new()
	menu_sound.sounds = _sounds
	menu_sound.menu = menu
	menu_sound.back_buttons = [_back]
	return menu_sound


func test_a_press_plays_select() -> void:
	_first.pressed.emit()
	assert_eq(_sounds.selects, 1)


func test_a_back_button_does_not_play_select() -> void:
	_back.pressed.emit()
	assert_eq(_sounds.selects, 0)


func test_a_button_added_later_plays_select() -> void:
	var later := _add_button()
	later.pressed.emit()
	assert_eq(_sounds.selects, 1)


func test_moving_focus_between_visible_buttons_plays_move() -> void:
	_first.grab_focus()
	_second.grab_focus()
	assert_eq(_sounds.moves, 1)


func test_a_menus_first_focus_is_silent() -> void:
	_first.grab_focus()
	assert_eq(_sounds.moves, 0)


func test_focus_from_a_hidden_control_is_silent() -> void:
	_first.grab_focus()
	_first.visible = false
	_second.grab_focus()
	assert_eq(_sounds.moves, 0)


func test_a_focus_change_in_the_same_frame_as_a_press_is_silent() -> void:
	_first.grab_focus()
	_first.pressed.emit()
	_second.grab_focus()
	assert_eq(_sounds.moves, 0)


func test_a_focus_change_in_the_same_frame_as_a_back_is_silent() -> void:
	_first.grab_focus()
	_menu_sound.went_back()
	_second.grab_focus()
	assert_eq(_sounds.moves, 0)


func test_focus_moving_outside_the_menu_is_silent() -> void:
	var outside: Button = add_child_autofree(Button.new())
	_first.grab_focus()
	outside.grab_focus()
	assert_eq(_sounds.moves, 0)


func test_went_back_plays_back() -> void:
	_menu_sound.went_back()
	assert_eq(_sounds.backs, 1)


func test_with_no_sounds_it_is_quiet() -> void:
	_menu_sound.sounds = null
	_first.grab_focus()
	_second.grab_focus()
	_first.pressed.emit()
	_menu_sound.went_back()
	assert_eq([_sounds.moves, _sounds.selects, _sounds.backs], [0, 0, 0])


func test_a_missing_menu_is_reported() -> void:
	_menu_sound.free()
	var orphan: MenuSound = add_child_autofree(_make_menu_sound(null))
	assert_push_error("menu must be set")
	_first.grab_focus()
	_second.grab_focus()
	_first.pressed.emit()
	assert_eq([_sounds.moves, _sounds.selects], [0, 0])
	assert_not_null(orphan)
