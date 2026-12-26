extends SceneTree
## The title screen: the intro plays when the game starts, not each time the title comes back; the
## menu's rows aren't left showing behind the moves and the settings, and a gamepad opens both.
## Reads its own settings file, not the player's.
## godot --headless --path game -s res://tests/title_test.gd

func _initialize() -> void:
	load("res://scripts/game_settings.gd").path = "user://settings_title_test.cfg"  # there is none
	var scene: PackedScene = load("res://scenes/title.tscn")
	var ok := true
	var title: Node = scene.instantiate()
	root.add_child(title)
	await process_frame
	print("at the start: intro %s, title %s" % [title._video.visible, title._title.visible])
	ok = ok and title._video.visible and not title._title.visible
	title.queue_free()
	await process_frame

	title = scene.instantiate()  # back from a menu or a match
	root.add_child(title)
	await process_frame
	print("back at it: intro %s, title %s, music %s" % [title._video.visible, title._title.visible, title._music.playing])
	ok = ok and not title._video.visible and title._title.visible and title._menu.visible and title._music.playing

	# a gamepad: down to a row, A opens it over the menu, B closes it
	var opened := []
	for id in ["moves", "settings"]:
		while title._list.picked() != id:
			title._unhandled_input(_pad(JOY_BUTTON_DPAD_DOWN))
		for b in [JOY_BUTTON_A, JOY_BUTTON_B]:
			title._unhandled_input(_pad(b))
			await process_frame
			opened.append([title._moves.visible, title._settings.visible, _covered(title, title._moves if id == "moves" else title._settings)])
	print("gamepad A, B on How to play and Settings: [moves, settings, covers the menu] %s" % [opened])
	ok = ok and opened == [[true, false, true], [false, false, false], [false, true, true], [false, false, false]]

	print("TITLE TEST PASSED" if ok else "TITLE TEST FAILED")
	quit(0 if ok else 1)


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


## Whether `overlay` is over the title's menu, its solid ground the whole screen's.
func _covered(title: Node, overlay: Control) -> bool:
	return overlay.is_visible_in_tree() and overlay.get_index() > title._menu.get_index() \
		and overlay.find_children("*", "Control", true, false).any(func(c): return c is MenuFrame and not c.clear and not c.bare)
