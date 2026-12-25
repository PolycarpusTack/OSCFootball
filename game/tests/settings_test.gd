extends SceneTree
## The settings: each sound on its own volume (GameSettings' buses), 0 silent, 100 the mix as it was;
## kept on disk and read back, a file that makes no sense ignored; and over the pause menu, where
## the match stays paused, a new key works at once and the names can't change. With the pause
## menu's own rows, by keys and mouse.
## godot --headless --path game -s res://tests/settings_test.gd

const PATH := "user://settings_test.cfg"
const KEYS_PATH := "user://controls_settings_test.cfg"

var ok := true


func check(good: bool, what: String) -> void:
	print("%s: %s" % ["ok" if good else "WRONG", what])
	ok = ok and good


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await process_frame


func click(point: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = root.get_final_transform() * point
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await process_frame


func db(bus: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func _initialize() -> void:
	var settings: GDScript = load("res://scripts/game_settings.gd")
	var human: GDScript = load("res://scripts/human.gd")
	var M: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	settings.path = PATH
	human.save_path = KEYS_PATH
	human._keys = []
	_clean()

	# nothing kept yet: the mix as it was
	settings.load_saved()
	check(settings.volumes.values() == [100, 100, 100], "to begin with, everything at 100")
	settings.bus("Crowd")
	check(is_equal_approx(db("Crowd"), 0.0), "100 is the mix as it was: %.1f dB" % db("Crowd"))

	# kept, and read back
	M.set_player_art(2)
	M.replays_on = false
	settings.set_volume("Crowd", 50)
	settings.set_volume("Music", 0)
	settings.set_volume("Effects", 130)
	settings.save()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and settings.volumes.Effects == 100, "0 is silent, over 100 is 100")
	check(is_equal_approx(db("Crowd"), linear_to_db(0.25)), "half way: %.1f dB" % db("Crowd"))
	M.set_player_art(1)
	M.replays_on = true
	for b in settings.BUSES:
		settings.set_volume(b, 100)
	settings._read = false
	settings.load_saved()
	check(settings.volumes == {"Music": 0, "Crowd": 50, "Effects": 100} and M.player_art() == 2 and not M.replays_on,
		"read back: %s, %s, replays %s" % [settings.volumes, M.PLAYER_ART[M.player_art()], M.replays_on])
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("[sound]\ncrowd=\"loud\"\nmusic=-40\n[picture]\nplayer_art=\"Oil paint\"\nreplays=7\n")
	f.close()
	settings.set_volume("Crowd", 80)
	M.set_player_art(1)
	settings._read = false
	settings.load_saved()
	check(settings.volumes.Crowd == 80 and settings.volumes.Music == 0 and M.player_art() == 1 and not M.replays_on,
		"what makes no sense is left alone")
	M.replays_on = true

	# in a match: who plays on which
	M.players = 1
	change_scene_to_file("res://scenes/main.tscn")
	for i in 5:
		await process_frame
	var m = current_scene
	var used := {}
	for k in M.SFX:
		var p: AudioStreamPlayer = m._sfx_players[m._sfx_next]
		m.play_sfx(k)
		used[k] = String(p.bus)
	check(m._crowd.bus == "Crowd" and used.roar == "Crowd" and used.ooh == "Crowd" and used.kick == "Effects" and used.whistle == "Effects",
		"the crowd and its roar on Crowd, the ball and whistle on Effects")

	# the pause menu's settings
	await key(KEY_ESCAPE)
	var menu = m._pause
	check(paused and menu._list.picked() == "resume" and "3 left" == menu._list.value_of("subs"), "paused, on Resume; %s" % menu._list.value_of("subs"))
	check(menu._list.rows[-1].id == "quit" and menu._list.rows[-1].value == "", "Quit to title last")
	menu._list.choose_row("settings")
	await key(KEY_SPACE)
	var screen = menu._settings
	check(screen.visible and not menu._box.visible and screen._pages.size() == 2, "Settings over it, without the players' names")
	screen._list.choose_row("Crowd")
	await key(KEY_LEFT)
	check(settings.volumes.Crowd == 70 and screen._list.value_of("Crowd") == "70%" and screen._sample.playing and screen._sample.bus == "Crowd",
		"the crowd at %s, and heard" % screen._list.value_of("Crowd"))
	for i in 9:
		await key(KEY_LEFT)
	check(screen._list.value_of("Crowd") == "Off", "down to Off, and no further")
	var bar: Rect2 = screen._list._bar(screen._list.rows.filter(func(r): return r.id == "Crowd")[0].rect)
	await click(Vector2(bar.position.x + bar.size.x * 0.6, bar.get_center().y))
	check(settings.volumes.Crowd == 60, "a click on the bar: %d" % settings.volumes.Crowd)
	var cfg := ConfigFile.new()
	check(cfg.load(PATH) == OK and cfg.get_value("sound", "crowd") == 60, "written at once")
	await key(KEY_TAB)
	screen._controls.row = human.ACTIONS.find("shoot")
	await key(KEY_SPACE)
	await key(KEY_TAB)  # any key can be the new one, Tab too
	check(screen.page == 1 and human.keys()[0].shoot == [KEY_TAB], "shoot on Tab")
	await key(KEY_ESCAPE)
	check(not screen.visible and menu._box.visible and paused and not screen._sample.playing, "Esc: back to the pause menu, still paused, quiet")
	var bound: Array = InputMap.action_get_events("shoot").filter(func(e): return e is InputEventKey).map(func(e): return e.physical_keycode)
	check(bound == [KEY_TAB], "the new key works in this match")

	# the mouse, and what a cup says
	await click(menu._list.rows.filter(func(r): return r.id == "moves")[0].rect.get_center())
	check(menu._moves.visible, "a click on Moves")
	await key(KEY_ESCAPE)
	M.competition = load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KRC Genk", "Union"], ["Club Brugge"], 3)
	menu._refresh()
	check(menu._list.value_of("quit") == "This tie is lost", "in a cup, Quit says: %s" % menu._list.value_of("quit"))
	M.competition = null
	await click(menu._list.rows[0].rect.get_center())
	check(not paused and not menu._box.visible, "a click on Resume")

	for b in settings.BUSES:
		settings.set_volume(b, 100)
	_clean()
	print("SETTINGS TEST PASSED" if ok else "SETTINGS TEST FAILED")
	quit(0 if ok else 1)


func _clean() -> void:
	for p in [PATH, KEYS_PATH]:
		DirAccess.remove_absolute(p)
