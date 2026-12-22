extends SceneTree
## The Controls screen and rebinding (Human.rebind): swaps, what's saved, reading it back,
## binding it, and the screen's keys. Alone, no key sends player 1 a way he didn't choose, whatever was
## swapped. A gamepad works the screen too, but for the new key itself; below the keys are the sound and
## the screen. Saves to its own file, not the player's.
## godot --headless --path game -s res://tests/controls_menu_test.gd
const TEST_SAVE := "user://controls_test.cfg"
var failed := 0


func check(value: bool, message: String) -> void:
	if not value:
		failed += 1
		push_error(message)


func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


## The moves `code` makes for player 1.
func moves(code: Key) -> Array:
	return ["move_up", "move_down", "move_left", "move_right"].filter(func(a): return key(code).is_action(a))


func _initialize() -> void:
	var human = load("res://scripts/human.gd")  # loaded, not named: the autoloads aren't up when a test compiles
	human.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	human._keys = []
	check(human.keys()[0].shoot == [KEY_SPACE] and human.keys()[0].pass == [KEY_X, KEY_K], "No save: the defaults")

	human.rebind(0, "shoot", KEY_J)
	check(human.keys()[0].shoot == [KEY_J], "Shoot on J")
	var cfg := ConfigFile.new()
	check(cfg.load(TEST_SAVE) == OK and cfg.get_value("player1", "shoot") == KEY_J and not cfg.has_section_key("player1", "pass"), "Only the change is saved")
	human.rebind(0, "pass", KEY_J)
	check(human.keys()[0].pass == [KEY_J] and human.keys()[0].shoot == [KEY_X], "J taken: shoot gets pass's old key")
	human.rebind(0, "switch", KEY_K)  # K was pass's second key: pass keeps J
	check(human.keys()[0].switch == [KEY_K] and human.keys()[0].pass == [KEY_J], "A second key moves without a swap")
	human.rebind(0, "special", KEY_UP)  # player 2's up
	check(human.keys()[1].move_up == [KEY_E], "Across players: player 2's up gets E")

	human._keys = []  # read back from the file
	check(human.keys()[0].shoot == [KEY_X] and human.keys()[0].pass == [KEY_J] and human.keys()[1].move_up == [KEY_E], "Read back from the save")
	check(human.keys()[1].shoot == [KEY_ENTER, KEY_KP_ENTER], "Untouched keys keep both defaults")
	human.bind_inputs(2)
	var bound: Array = InputMap.action_get_events("pass").filter(func(e): return e is InputEventKey).map(func(e): return e.physical_keycode)
	check(bound == [KEY_J], "Bound in the match: %s" % [bound])
	check(human.button_name(0, "special", false) == "Up" and human.button_name(1, "pass", false) == "Right Shift", "Prompts show the new keys")

	# alone he has the arrows too, but not the keys player 2 got in a swap
	human.reset_keys()
	human.bind_inputs(1)
	check([KEY_W, KEY_UP, KEY_S, KEY_DOWN, KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT].map(moves) == [["move_up"], ["move_up"], ["move_down"],
		["move_down"], ["move_left"], ["move_left"], ["move_right"], ["move_right"]], "Alone: WASD and the arrows")
	human.rebind(0, "move_up", KEY_DOWN)  # player 2's down gets W
	human.bind_inputs(1)
	check([KEY_W, KEY_DOWN, KEY_UP, KEY_S].map(moves) == [[], ["move_up"], ["move_up"], ["move_down"]],
		"Alone, up on the down arrow: %s" % [[KEY_W, KEY_DOWN, KEY_UP, KEY_S].map(moves)])
	human.bind_inputs(2)
	check(key(KEY_W).is_action("p2_move_down") and moves(KEY_W) == [] and moves(KEY_UP) == [], "Two players: the swap stands")
	human.reset_keys()
	human.rebind(0, "shoot", KEY_LEFT)  # player 2's left gets Space
	human.bind_inputs(1)
	check(moves(KEY_SPACE) == [] and moves(KEY_LEFT) == [] and moves(KEY_A) == ["move_left"], "Alone, shoot on the left arrow: it only shoots")

	# the screen: down to Down, Enter, then the key
	human.reset_keys()
	var menu = load("res://scripts/controls_menu.gd").new()
	root.add_child(menu)
	await process_frame
	menu.open()
	menu.handle(key(KEY_DOWN))
	check(not menu._ask.visible, "Not asking for a key yet")
	menu.handle(key(KEY_ENTER))
	check(menu.waiting and menu._labels[1][1].text.contains("PRESS A KEY"), "Waiting for player 1's down")
	check(menu._ask.is_visible_in_tree() and menu._ask_text.text.contains("PLAYER 1: DOWN") and menu._ask_text.text.contains("keep S"),
		"... and says so large: %s" % menu._ask_text.text)
	menu.handle(key(KEY_G))
	check(not menu._ask.visible, "The message goes once it has the key")
	check(not menu.waiting and human.keys()[0].move_down == [KEY_G] and menu._labels[1][1].text.contains(" G "), "Down on G")
	menu.handle(key(KEY_RIGHT))
	menu.handle(key(KEY_ENTER))
	menu.handle(key(KEY_ESCAPE))
	check(not menu.waiting and not menu._ask.visible and human.keys()[1].move_down == [KEY_DOWN] and menu.visible, "Esc while waiting keeps the key")
	for i in human.ACTIONS.size() - 1:
		menu.handle(key(KEY_DOWN))
	menu.handle(key(KEY_ENTER))
	check(menu.row == human.ACTIONS.size() and human.keys() == human.KEYS, "The row after the keys resets them all")

	# below it the sound (a step each way, or round with Enter) and the screen
	var settings = load("res://scripts/settings.gd")
	menu.handle(key(KEY_DOWN))
	menu.handle(key(KEY_LEFT))
	check(settings.volume == 4 and menu._labels[menu.row][0].text.contains("SOUND: 80%"), "Sound down: %s" % menu._labels[menu.row][0].text)
	menu.handle(key(KEY_RIGHT))
	menu.handle(key(KEY_ENTER))
	check(settings.volume == 4 and menu.player == 1, "Sound up, then down again with Enter; the player column stays")
	menu.handle(key(KEY_RIGHT))
	menu.handle(key(KEY_DOWN))
	menu.handle(pad(JOY_BUTTON_A))
	check(settings.full_screen and menu._labels[menu.row][0].text.contains("SCREEN: FULL"), "Full screen: %s" % menu._labels[menu.row][0].text)
	menu.handle(key(KEY_LEFT))
	check(not settings.full_screen and settings.volume == settings.LOUDEST, "... and back in a window")
	check(menu._labels[-1][0].get_rect().end.y <= menu._pad_text.position.y, "The rows end above the gamepad's line")

	# a gamepad: A asks for the key too, B keeps the old one
	menu.handle(pad(JOY_BUTTON_DPAD_DOWN))
	check(menu.row == 0, "Round to the first key")
	menu.handle(pad(JOY_BUTTON_A))
	check(menu.waiting and menu._ask_text.text.contains("ESC / B"), "Gamepad A asks for the key: %s" % menu._ask_text.text)
	menu.handle(pad(JOY_BUTTON_X))
	check(menu.waiting, "... which a gamepad button can't be")
	menu.handle(pad(JOY_BUTTON_B))
	check(not menu.waiting and menu.visible and human.keys() == human.KEYS, "B keeps the old key")
	check(not menu.handle(key(KEY_ESCAPE)) and not menu.visible, "Esc closes it")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("CONTROLS MENU TEST %s" % ("PASSED" if failed == 0 else "FAILED (%d)" % failed))
	quit(0 if failed == 0 else 1)
