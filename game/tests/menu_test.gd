extends SceneTree
## The menus from the title to the kick-off, by the keys: every row leads somewhere and Esc one step
## back; a quick match kicks off two screens from the start and with the saved team sheet, though
## the line-up screen was never opened; rules, clubs and settings change what they say; Continue
## opens the save saved last; the mouse works the same rows; the menus' font is the condensed one.
## godot --headless --path game -s res://tests/menu_test.gd

const DIR := "user://saves_menu_test"
const SETTINGS := "user://settings_menu_test.cfg"
const SHEETS := "user://lineups_menu_test.json"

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
	for i in 3:  # a change of scene takes a frame or two
		await process_frame


func at() -> String:
	return current_scene.scene_file_path.get_file().get_basename()


## Down to the row `id` of the current scene's list, with the keys.
func pick(id: String) -> void:
	for i in 12:
		if current_scene._list.picked() == id:
			return
		await key(KEY_DOWN)
	check(false, "no row '%s'" % id)


func _initialize() -> void:
	var M: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var save: GDScript = load("res://scripts/save_game.gd")
	var lineup: GDScript = load("res://scripts/lineup.gd")
	save.dir = DIR
	lineup.path = SHEETS
	load("res://scripts/game_settings.gd").path = SETTINGS
	load("res://scripts/wikidata_names.gd").path = "user://names_menu_test.json"
	_clean(save)
	M.set_player_art(1)
	M.home_club = "Club Brugge"
	M.away_club = "Anderlecht"

	change_scene_to_file("res://scenes/title.tscn")
	for i in 4:
		await process_frame
	check(not current_scene._menu.visible, "the intro first")
	await key(KEY_SPACE)
	var ids: Array = current_scene._list.rows.map(func(r): return r.id)
	check(ids == ["match", "manager", "competitions", "moves", "settings"], "nothing saved: no Continue: %s" % [ids])
	var font: Font = ThemeDB.fallback_font
	check((font.base_font if font is FontVariation else font).resource_path.get_file().begins_with("Tungsten") \
		or font.base_font.resource_path.ends_with("Antonio.ttf"), "the condensed font")

	# the title's own pages and overlays, and back
	await pick("moves")
	await key(KEY_SPACE)
	check(current_scene._moves.visible, "How to play opens the moves")
	await key(KEY_ESCAPE)
	await pick("settings")
	await key(KEY_SPACE)
	check(current_scene._settings.visible and not current_scene._moves.visible, "Settings")
	var replays: bool = M.replays_on
	await key(KEY_DOWN)
	await key(KEY_RIGHT)
	check(M.replays_on != replays and current_scene._settings._list.value_of("replays") == ("Off" if replays else "On"), "replays changed")
	await key(KEY_LEFT)
	await key(KEY_TAB)
	check(current_scene._settings._controls.visible and not current_scene._settings._list.visible, "Tab: the controls")
	if lineup.made_up():  # with data/squads.json there are no names to import, and no page for it
		await key(KEY_TAB)
		check(current_scene._settings._names.visible and not current_scene._settings._controls.visible, "Tab: the players' names")
	else:
		check(current_scene._settings._pages.size() == 2, "no page for the names: they're EA's")
	await key(KEY_TAB)
	check(current_scene._settings._list.visible and not current_scene._settings._names.visible, "Tab: round to the first page")
	await click(current_scene._settings._frame._tab_rects()[1].get_center())
	check(current_scene._settings._controls.visible, "a click on a tab")
	await key(KEY_ESCAPE)
	check(not current_scene._settings.visible and at() == "title", "Esc: back to the title")
	await pick("competitions")
	await key(KEY_SPACE)
	check(at() == "competitions" and current_scene.page == 0, "Cup and season")
	await key(KEY_TAB)
	check(current_scene._list.value_of("size") == "8", "Tab: a new cup")
	await key(KEY_ESCAPE)
	check(at() == "title" and current_scene._menu.visible and current_scene._list.picked() == "competitions", "Esc: the title, on the row that led there, no intro again")

	# the quick match: clubs, mode, rules
	await pick("match")
	await key(KEY_SPACE)
	check(at() == "quick_match" and current_scene._list.picked() == "go", "Quick match, on Kick off")
	await pick("home")
	for i in 40:  # twice round the league
		await key(KEY_RIGHT)
		if M.home_club == M.away_club:
			check(false, "a club against itself")
	check(M.home_club != "Club Brugge", "another club: %s" % M.home_club)
	await pick("mode")
	M.chaos = true
	await key(KEY_RIGHT)
	check(not M.chaos and "Classic" in current_scene._list.value_of("mode"), "Classic football")
	await pick("rules")
	await key(KEY_SPACE)
	check(at() == "rules" and current_scene._frame._tab_rects().is_empty(), "Rules; no Chaos extras in Classic")
	await key(KEY_TAB)
	check(current_scene.page == 0, "Tab goes nowhere then")
	await key(KEY_ESCAPE)
	check(at() == "quick_match" and current_scene._list.picked() == "rules", "Esc: back on Rules")
	await pick("mode")
	await key(KEY_LEFT)
	await pick("rules")
	await key(KEY_SPACE)
	M.half_minutes = 3
	await key(KEY_RIGHT)
	check(M.half_minutes == 5, "half length 3 -> %d min" % M.half_minutes)
	await key(KEY_TAB)
	await key(KEY_SPACE)
	check(M.modifiers == ["giant players"], "a Chaos extra on: %s" % [M.modifiers])
	await key(KEY_ESCAPE)
	check(current_scene._list.value_of("rules") == "5 min, normal referee, 1 extra", "in short: %s" % current_scene._list.value_of("rules"))
	M.modifiers.clear()

	# the line-up, one for each of two players, and back here
	M.players = 2
	current_scene._refresh()
	await pick("lineup_2")
	await key(KEY_SPACE)
	check(at() == "team_manager" and current_scene._club == M.away_club, "Line-up, player 2")
	await key(KEY_ESCAPE)
	check(at() == "quick_match" and current_scene._list.picked() == "lineup_2", "and back on that row")
	await pick("lineup")
	await key(KEY_SPACE)
	check(at() == "team_manager" and current_scene._club == M.home_club, "Line-up, player 1")
	await key(KEY_SPACE)
	await key(KEY_ESCAPE)
	check(at() == "team_manager" and current_scene._picked == -1, "Esc: no swap after all")
	await key(KEY_ESCAPE)
	check(at() == "quick_match", "and back")
	current_scene._list.choose_row("lineup")
	M.players = 1

	# the mouse: a click on a choice, then on the gold button
	var where: Rect2 = current_scene._list.rows.filter(func(r): return r.id == "players")[0].rect
	await click(where.get_center())
	check(M.players == 2, "a click changes the players")
	await click(where.get_center())

	# a season, saved; then Continue has it
	var season = load("res://scripts/season.gd").create(load("res://scripts/team.gd").league().map(func(d): return d.name), ["Union"], 3)
	save.save(2, season)
	await key(KEY_ESCAPE)
	check(at() == "title" and current_scene._list.rows[0].id == "continue" and "Union" in current_scene._list.rows[0].value,
		"Continue on top: %s" % current_scene._list.rows[0].get("value", ""))
	current_scene._list.pick = 0
	await key(KEY_SPACE)
	check(at() == "season" and M.competition != null and M.competition.humans == ["Union"], "Continue opens it")
	await key(KEY_ESCAPE)
	check(M.competition == null, "and Esc leaves it")

	# start to kick-off: two screens, with the sheet saved for the club
	M.home_club = "KRC Genk"
	var squad: Array = lineup.squads()["KRC Genk"]
	var sheet: Dictionary = lineup.auto_pick(squad, "4-3-3")
	lineup.save("KRC Genk", "4-3-3", sheet)
	await pick("match")
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	check(at() == "main", "Quick match, Kick off: the match")
	check(M.home_formation == "4-3-3" and M.home_sheet.get("xi", []).size() == 11 and M.away_sheet.is_empty(), "in the saved %s" % M.home_formation)
	check(current_scene.home.name == "KRC Genk", "%s play" % current_scene.home.name)

	# a list longer than the screen scrolls along with the picked row; what's out of sight can't be clicked
	var list = load("res://scripts/menu_list.gd").new()
	list.fill(Vector2(40, 100), 500.0, range(40).map(func(i): return list.line(str(i), 23.0, [])))
	var in_sight := func() -> Array:
		return list.rows.filter(func(r): return r.shown).map(func(r): return int(r.id))
	check(in_sight.call()[0] == 0 and not 39 in in_sight.call(), "a long list starts at the top: %d rows in sight" % in_sight.call().size())
	list._move(-1)
	check(list.picked() == "39" and 39 in in_sight.call() and not 0 in in_sight.call(), "up from the first: the last, in sight")
	check(list.rows.all(func(r): return not r.shown or (r.rect.position.y >= 99.0 and r.rect.end.y <= 672.0)), "nothing over the title or the keys")
	list._move(1)
	check(list.picked() == "0" and 0 in in_sight.call(), "and back")
	list.free()
	_clean(save)
	print("MENU TEST PASSED" if ok else "MENU TEST FAILED")
	quit(0 if ok else 1)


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


func _clean(save: GDScript) -> void:
	for i in range(1, save.SLOTS + 1):
		save.delete(i)
	for path in [DIR, SHEETS, SETTINGS]:
		if DirAccess.dir_exists_absolute(path) or FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
