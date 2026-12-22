extends SceneTree
## What's kept between launches (Settings): the match options, the player art, the sound and full
## screen, read when the title first opens and saved at each change. A cup's rules are never saved as
## the friendly's, a broken file falls back to what it can't read, and a screen opened without the
## title writes nothing. Saves to its own file, not the player's.
## godot --headless --path game -s res://tests/settings_test.gd
const TEST_SAVE := "user://settings_test.cfg"
var failed := 0


func check(value: bool, message: String) -> void:
	if not value:
		failed += 1
		push_error(message)


func press(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


func _initialize() -> void:
	var settings = load("res://scripts/settings.gd")  # loaded, not named: the autoloads aren't up when a test compiles
	var match_script: GDScript = load("res://scripts/main.gd")  # Match
	settings.path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	var as_shipped: Dictionary = match_script.rules()

	# a screen opened on its own (no title first): nothing written
	var options: Control = load("res://scripts/match_options.gd").new()
	root.add_child(options)
	await process_frame
	options._change(1)  # MODE
	options._change(1)
	check(not FileAccess.file_exists(TEST_SAVE), "Nothing written before the file is read")

	# the title reads it; without one everything stays as shipped
	var title: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	check(match_script.rules() == as_shipped and settings.volume == settings.LOUDEST and not settings.full_screen, "No file: as shipped")

	# every row of the match options is there after a relaunch, and so are the sound and the screen
	var before: Array = options._rows().map(func(r): return r[1])
	for i in options._rows().size():
		if i > 0:  # Chaos stays on, or its modifiers have no rows
			options._row = i
			options._change(1)
	var changed: Array = options._rows().map(func(r): return r[1])
	check(range(1, before.size()).all(func(i): return before[i] != changed[i]), "Every option changed: %s" % [changed])
	settings.change_volume(-1)
	settings.change_volume(-1)
	settings.toggle_full_screen()
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.6) and settings.sound_text() == "SOUND: 60%", "Sound at 60%%: %s" % settings.sound_text())
	_relaunch(settings, match_script, as_shipped)
	check(options._rows().map(func(r): return r[1]) == before, "As shipped again before reading")
	settings.load_saved()
	check(options._rows().map(func(r): return r[1]) == changed, "Read back: %s" % [options._rows()])
	check(settings.volume == 3 and settings.full_screen and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.6), "Sound and screen read back")

	# the title's Chaos / Classic too
	title._show_title()
	title._unhandled_input(press(KEY_RIGHT))
	var cfg := ConfigFile.new()
	check(cfg.load(TEST_SAVE) == OK and cfg.get_value("game", "chaos") == false, "Classic picked on the title is saved")
	match_script.chaos = true

	# off is silent, and once more round is full
	for i in 3:
		settings.change_volume(-1)
	check(AudioServer.is_bus_mute(0) and settings.sound_text() == "SOUND: OFF", "Off is silent")
	settings.change_volume(-1)
	check(not AudioServer.is_bus_mute(0) and settings.volume == settings.LOUDEST, "Round to 100%")

	# in a cup its own rules are on, but the friendly's are what's saved
	var friendly: Dictionary = match_script.rules()
	var cup = load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KAA Gent", "Union"], ["Club Brugge"], 3)
	match_script.play_fixture(cup, cup.current()[0], true)
	settings.save()
	cfg = ConfigFile.new()
	cfg.load(TEST_SAVE)
	check(match_script.rules() != friendly and friendly.keys().all(func(k): return cfg.get_value("rules", k) == friendly[k]), "In a cup the friendly's rules are saved")
	match_script.leave_competition()

	# a file with nonsense in it: those keep what's there
	_relaunch(settings, match_script, as_shipped)
	cfg = ConfigFile.new()
	for bad in [["rules", "half_minutes", 7], ["rules", "strictness", 99], ["rules", "modifiers", ["hot potato", "flying pigs"]],
			["rules", "fouls", "maybe"], ["game", "volume", -4], ["game", "players", 12], ["game", "chaos", 3]]:
		cfg.set_value(bad[0], bad[1], bad[2])
	cfg.save(TEST_SAVE)
	settings.load_saved()
	var r: Dictionary = match_script.rules()
	check(r.half_minutes == 3 and r.strictness == 2 and r.modifiers == ["hot potato"] and r.fouls == true, "Nonsense left out: %s" % [r])
	check(settings.volume == 0 and match_script.player_art() == 2 and match_script.chaos == true, "... and kept in range")

	_relaunch(settings, match_script, as_shipped)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("SETTINGS TEST %s" % ("PASSED" if failed == 0 else "FAILED (%d)" % failed))
	quit(0 if failed == 0 else 1)


## Everything as shipped and unread, as when the game starts.
func _relaunch(settings: GDScript, match_script: GDScript, as_shipped: Dictionary) -> void:
	match_script.set_rules(as_shipped)
	match_script.chaos = true
	match_script.replays_on = true
	match_script.set_player_art(0)
	settings.volume = settings.LOUDEST
	settings.full_screen = false
	settings._read = false
