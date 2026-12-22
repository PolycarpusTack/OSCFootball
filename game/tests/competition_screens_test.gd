extends SceneTree
## What the cup and the league season have in common, by their own keys: a match plays by the
## competition's rules (outdoors, everything normal, the half length picked on the setup screen and
## saved), not by the last friendly's options, which come back afterwards; T opens my team sheet, with
## who's suspended or injured on it, and comes back; START on a slot in use asks before it replaces
## the save; a season's match left before its end is lost 0-3.
## godot --headless --path game -s res://tests/competition_screens_test.gd

const CLUBS := ["Club Brugge", "Anderlecht", "KRC Genk", "Union"]
const KINDS := ["cup", "season"]

var ok := true
var match_script: GDScript  # Match; the class can't be named here
var saves: GDScript
var lineup: GDScript


func _initialize() -> void:
	match_script = load("res://scripts/main.gd")
	saves = load("res://scripts/save_game.gd")
	lineup = load("res://scripts/lineup.gd")
	saves.dir = "user://saves_competition_screens_test"  # not the player's own saves and sheets
	lineup.path = "user://lineups_competition_screens_test.json"
	for kind in KINDS:
		await _rules(kind)
		await _team_sheet(kind)
		await _slot_in_use(kind)
	await _leave_season()
	_clear()
	DirAccess.remove_absolute(saves.dir)
	DirAccess.remove_absolute(lineup.path)
	print("COMPETITION SCREENS TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)


func _check(good: bool, what: String) -> void:
	print("%s: %s" % ["ok" if good else "NOT OK", what])
	ok = ok and good


## The cup's or season's screen, opened afresh (its setup, unless a competition is on).
func _open(kind: String) -> void:
	change_scene_to_file("res://scenes/%s.tscn" % kind)
	await _changed()


func _changed() -> void:
	await process_frame
	await process_frame


func _press(keys: Array) -> void:
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = true
		current_scene._unhandled_input(e)


func _clear() -> void:
	for i in range(1, saves.SLOTS + 1):
		saves.delete(i)


func _make(kind: String, seed: int) -> Object:
	return load("res://scripts/%s.gd" % kind).create(CLUBS, ["Club Brugge"], seed)


func _play(kind: String) -> void:
	if kind == "cup":
		load("res://scripts/cup_screen.gd").start_tie(match_script.competition)
	else:
		load("res://scripts/season_screen.gd").play_mine(match_script.competition)


## [indoor, half length, offside, fouls, cards, injuries, knockout, strictness, modifiers]
func _options() -> Array:
	return [Pitch.indoor, match_script.half_minutes, match_script.offside_on, match_script.fouls_on, match_script.cards_on,
		match_script.injuries_on, match_script.knockout, match_script.strictness, match_script.modifiers.duplicate()]


func _rules(kind: String) -> void:
	_clear()
	Pitch.indoor = true  # an odd friendly
	match_script.half_minutes = 20
	match_script.offside_on = false
	match_script.fouls_on = false
	match_script.cards_on = false
	match_script.injuries_on = false
	match_script.strictness = 2
	match_script.modifiers.append("giant players")
	var friendly := _options()
	await _open(kind)
	# down to HALF LENGTH, 3 to 5 minutes, and START; the first slot is empty, so no question
	_press(([KEY_DOWN, KEY_DOWN] if kind == "cup" else [KEY_DOWN]) + [KEY_RIGHT, KEY_SPACE])
	_check(match_script.competition != null, "%s: an empty slot starts at once" % kind)
	if match_script.competition == null:
		return
	_play(kind)
	_check(_options() == [false, 5, true, true, true, true, kind == "cup", 1, []], "%s: normal rules, 5 minutes a half: %s" % [kind, _options()])
	var saved = saves.load_slot(1)
	_check(saved != null and saved.half_minutes == 5, "%s: the half length is saved" % kind)
	var old: Dictionary = match_script.competition.to_dict()
	old.erase("half_minutes")
	_check(load("res://scripts/competition.gd").from_dict(old).half_minutes == 3, "%s: a save from before has 3 minutes" % kind)
	match_script.leave_competition()
	_check(_options() == friendly, "%s: the friendly's options are back: %s" % [kind, _options()])
	Pitch.indoor = false
	match_script.half_minutes = 3
	match_script.offside_on = true
	match_script.fouls_on = true
	match_script.cards_on = true
	match_script.injuries_on = true
	match_script.strictness = 1
	match_script.modifiers.clear()


func _team_sheet(kind: String) -> void:
	_clear()
	var squad: Array = lineup.squads()["Club Brugge"]
	var c = _make(kind, 4)
	c.injuries["Club Brugge"] = {squad[1].name: 2}
	if kind == "season":
		c.bans["Club Brugge"] = {squad[0].name: 1}
	match_script.home_club = "Union"  # left over from a friendly
	match_script.enter_competition(c)
	await _open(kind)
	_press([KEY_T])
	await _changed()
	var sheet := current_scene
	_check(sheet.scene_file_path.ends_with("team_manager.tscn") and sheet._club == "Club Brugge", "%s: T opens my team sheet" % kind)
	if not sheet.scene_file_path.ends_with("team_manager.tscn"):
		match_script.leave_competition()
		return
	var said := []
	for row in 3:  # the keeper, the right back, a man who can play
		sheet._row = row
		sheet._refresh()
		var texts: Array = sheet._dyn.get_children().filter(func(n): return n is Label).map(func(l): return l.text)
		said.append(texts.filter(func(t): return t.begins_with("SUSPENDED") or t.begins_with("INJURED")))
		if row == 0:
			_check(texts.filter(func(t): return t.begins_with("OUT ")).size() == (2 if kind == "season" else 1), "%s: OUT in the list" % kind)
	_check(said == [["SUSPENDED FOR THE NEXT MATCH"] if kind == "season" else [], ["INJURED FOR THE NEXT 2 MATCHES"], []],
		"%s: why, on the card: %s" % [kind, said])
	# the first reserve for the right winger, then Enter: back at the bracket or table, and he plays
	sheet._row = 5
	_press([KEY_SPACE])
	sheet._row = 18
	var reserve: int = sheet._order[18]
	_press([KEY_SPACE, KEY_ENTER])
	await _changed()
	_check(current_scene.scene_file_path.ends_with("%s.tscn" % kind) and match_script.competition == c, "%s: Enter comes back" % kind)
	_play(kind)
	_check(int(match_script.home_sheet.xi[5]) == reserve, "%s: the next match has my change" % kind)
	# Esc leaves the sheet as it was
	_press([KEY_T])
	await _changed()
	current_scene._row = 5
	_press([KEY_SPACE])
	current_scene._row = 6
	_press([KEY_SPACE, KEY_ESCAPE])
	await _changed()
	_check(current_scene.scene_file_path.ends_with("%s.tscn" % kind) and int(lineup.load_saved("Club Brugge").xi[5]) == reserve,
		"%s: Esc comes back without it" % kind)
	match_script.leave_competition()


func _slot_in_use(kind: String) -> void:
	_clear()
	for i in saves.SLOTS:
		saves.save(i + 1, _make(KINDS[i % 2], 100 + i))
	var screen: GDScript = load("res://scripts/%s_screen.gd" % kind)
	screen.slot = 2
	var before := FileAccess.get_file_as_string(saves.path(2))
	var kept := func() -> bool:
		return match_script.competition == null and FileAccess.get_file_as_string(saves.path(2)) == before
	await _open(kind)
	_press([KEY_SPACE])
	_check(kept.call(), "%s: START on a slot in use doesn't start: '%s'" % [kind, current_scene._heading.text])
	_press([KEY_SPACE])
	_check(kept.call(), "%s: nor does pressing it twice" % kind)
	_press([KEY_SPACE, KEY_DOWN, KEY_ESCAPE])
	await _changed()
	_check(kept.call() and current_scene.scene_file_path.ends_with("%s.tscn" % kind), "%s: Esc means no, and stays on the setup" % kind)
	_press([KEY_SPACE, KEY_DOWN, KEY_SPACE])
	var saved = saves.load_slot(2)
	_check(match_script.competition != null and saved != null and saved.clubs == match_script.competition.clubs and saved.clubs != CLUBS,
		"%s: yes replaces it" % kind)
	match_script.leave_competition()


func _leave_season() -> void:
	_clear()
	var screen: GDScript = load("res://scripts/season_screen.gd")
	screen.slot = 3
	var m: Node
	for how in ["menu", "window", "after the whistle"]:
		var season = _make("season", 8)
		match_script.enter_competition(season)
		screen.play_mine(season)
		saves.save(3, season)
		var f: Dictionary = match_script.competition_fixture
		if m == null:
			m = load("res://scenes/main.tscn").instantiate()
			m.autoplay = true
			root.add_child(m)
			await process_frame
		m.home.score = 2
		m.away.score = 1
		m.stats.scorers = [[m.home.players[9], 10.0, false]]
		m.stats.cards = [[m.home.players[4], "red", 20.0]]
		m.state = 6 if how == "after the whistle" else 1  # FULL_TIME, PLAY
		if how == "window":
			m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		else:
			m.leave()
		m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)  # once is enough
		var saved = saves.load_slot(3)
		var row: Dictionary = saved.table().filter(func(r): return r.club == "Club Brugge")[0]
		var line := [saved.round, row.won, row.lost, row.gf, row.ga, saved.scorers().any(func(s): return s.name == m.home.players[9].display_name and s.club == "Club Brugge"),
			saved.ratings().size() > 0, saved.unavailable("Club Brugge")]
		var banned := [m.home.players[4].display_name]
		_check(line == ([1, 1, 0, 2, 1, true, true, banned] if how == "after the whistle" else [1, 0, 1, 0, 3, false, false, banned]),
			"a season's match left (%s) [round, won, lost, for, against, my scorer counts, ratings, banned]: %s" % [how, line])
		_check(saved.rounds[0].all(func(g): return not g.result.is_empty()) and not f.result.is_empty(), "the round is closed (%s)" % how)
		match_script.leave_competition()
	m.free()
