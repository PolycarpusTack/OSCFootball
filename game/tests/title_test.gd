extends SceneTree
## The title screen: the intro plays when the game starts, not each time the title comes back; the
## menu's text isn't left showing behind MOVES and CONTROLS, and a gamepad opens both. Reads its own
## settings file, not the player's.
## godot --headless --path game -s res://tests/title_test.gd

func _initialize() -> void:
	load("res://scripts/settings.gd").path = "user://settings_title_test.cfg"  # there is none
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
	ok = ok and not title._video.visible and title._title.visible and title._prompt.visible and title._music.playing

	for overlay in [title._controls, title._moves]:
		if overlay == title._controls:
			overlay.open()
		else:
			overlay.open("", null, false)
		await process_frame
		var behind: bool = title._prompt.visible or title._mode.visible
		overlay.visible = false
		await process_frame
		print("menu text behind it %s, back after it %s" % [behind, title._prompt.visible and title._mode.visible])
		ok = ok and not behind and title._prompt.visible and title._mode.visible

	# a gamepad: X opens the keys, B closes them; Y the moves
	var opened := []
	for b in [JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_B]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = true
		title._unhandled_input(e)
		opened.append([title._controls.visible, title._moves.visible])
	print("gamepad X, B, Y, B: [controls, moves] open %s" % [opened])
	ok = ok and opened == [[true, false], [false, false], [false, true], [false, false]] and title._prompt.text.contains("C / X")

	print("TITLE TEST PASSED" if ok else "TITLE TEST FAILED")
	quit(0 if ok else 1)
