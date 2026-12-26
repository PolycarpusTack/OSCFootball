extends SceneTree
## The settings: each sound on its own volume (GameSettings' buses), 0 silent, 100 the mix as it was;
## kept on disk and read back, a file that makes no sense ignored; and over the pause menu, where
## the match stays paused, a new key works at once and the names can't change. With the pause
## menu's own rows, by keys and mouse. The quick match's mode and rules and full screen are kept too: a cup's
## rules never are, and a screen opened without the title writes nothing.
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
	await _kept_rules(settings, M)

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


## The rules' rows and the mode, by RulesMenu and QuickMatch, over a relaunch.
func _kept_rules(settings: GDScript, M: GDScript) -> void:
	var shipped: Dictionary = M.rules()
	var rules = load("res://scripts/rules_menu.gd").new()
	root.add_child(rules)
	await process_frame
	var rows := func() -> Array: return (rules._rows(0) + rules._rows(1)).map(func(r): return [r.id, r.value])
	var before: Array = rows.call()
	rules._change("half", 1)
	check(not FileAccess.file_exists(PATH), "nothing written before the file is read")
	rules._change("half", -1)
	settings.load_saved()  # as the title does
	check(M.rules() == shipped and M.chaos and not settings.full_screen, "no file: as shipped")
	for row in before:
		rules._change(row[0], 1)
	var changed: Array = rows.call()
	check(before.size() >= 8 and range(before.size()).all(func(i): return before[i] != changed[i]), "every rule changed: %s" % [changed])
	var kept: Dictionary = M.rules()
	settings.toggle_full_screen()
	settings.save()
	var quick = load("res://scenes/quick_match.tscn").instantiate()
	root.add_child(quick)
	await process_frame
	quick._change("mode", 1)
	check(not M.chaos and _saved("game", "chaos") == false, "Classic, saved")
	quick.free()
	_relaunch(settings, M, shipped)
	settings.load_saved()
	check(rows.call() == changed and M.rules() == kept and settings.full_screen and not M.chaos, "read back: %s" % [M.rules()])

	# in a cup its own rules are on, but the friendly's are what's saved
	var cup = load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KAA Gent", "Union"], ["Club Brugge"], 3)
	M.play_fixture(cup, cup.current()[0], true)
	settings.save()
	check(M.rules() != kept and kept.keys().all(func(k): return _saved("rules", k) == kept[k]), "in a cup the friendly's rules are saved")
	M.leave_competition()

	# nonsense keeps what's there
	_relaunch(settings, M, shipped)
	var cfg := ConfigFile.new()
	for bad in [["rules", "half_minutes", 7], ["rules", "strictness", 99], ["rules", "modifiers", ["hot potato", "flying pigs"]],
			["rules", "fouls", "maybe"], ["game", "chaos", 3], ["game", "full_screen", "yes"]]:
		cfg.set_value(bad[0], bad[1], bad[2])
	cfg.save(PATH)
	settings.load_saved()
	var r: Dictionary = M.rules()
	check(r.half_minutes == M.HALF_LENGTH and r.strictness == 2 and r.modifiers == ["hot potato"] and r.fouls == true and M.chaos and not settings.full_screen,
		"nonsense left out: %s" % [r])
	_relaunch(settings, M, shipped)
	rules.free()
	_clean()


## Everything as shipped and unread, as when the game starts.
func _relaunch(settings: GDScript, M: GDScript, shipped: Dictionary) -> void:
	M.set_rules(shipped)
	M.chaos = true
	if settings.full_screen:
		settings.toggle_full_screen()
	settings._read = false


func _saved(section: String, what: String):
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg.get_value(section, what)


func _clean() -> void:
	for p in [PATH, KEYS_PATH]:
		DirAccess.remove_absolute(p)
