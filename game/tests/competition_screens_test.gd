extends SceneTree
## The season's and the cup's screens, by keys: a new one from Cup and season in the slot chosen
## (which says what it replaces), the pages, the line-up from there and back, a match simulated,
## the results round by round, played to the end, loaded again. The line-up shows who can't play,
## saves a swap at once and can be reset; the substitutions ask for one and call it off. A match plays by
## the competition's rules (outdoors, everything normal, the half length picked with it and saved),
## not by the last friendly's, which come back afterwards; Start on a slot in use asks before it
## replaces the save; a season's match left before its end is lost 0-3. A save that fails is told.
## godot --headless --path game -s res://tests/competition_screens_test.gd

const DIR := "user://saves_screens_test"
const SHEETS := "user://lineups_screens_test.json"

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
	await process_frame


func at() -> String:
	return current_scene.scene_file_path.get_file().get_basename()


func pick(id: String) -> void:
	current_scene._list.choose_row(id)
	await key(KEY_SPACE)


func open(scene: String) -> void:
	change_scene_to_file("res://scenes/%s.tscn" % scene)
	await process_frame
	await process_frame


## Every text on the screen.
func texts(node: Node = current_scene) -> String:
	var out := ""
	for l in node.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			out += l.text + "\n"
	return out


func _initialize() -> void:
	var M: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var save: GDScript = load("res://scripts/save_game.gd")
	var lineup: GDScript = load("res://scripts/lineup.gd")
	save.dir = DIR
	lineup.path = SHEETS
	_clean(save)
	M.home_club = "Club Brugge"
	M.players = 2  # left over from a quick match: a competition has one human

	# a new season, in slot 3, which has something in it
	save.save(3, load("res://scripts/cup.gd").create(["Union", "Anderlecht", "KRC Genk", "Antwerp"], ["Union"], 4))
	load("res://scripts/competition_menu.gd").page = 0
	change_scene_to_file("res://scenes/competitions.tscn")
	await process_frame
	await process_frame
	check(current_scene._list.value_of("slot") == "Slot 1, empty", "the first empty slot")
	current_scene._list.choose_row("slot")
	await key(KEY_LEFT)
	check(current_scene._list.value_of("slot") == "Slot 3, replaces Union", current_scene._list.value_of("slot"))
	var union := FileAccess.get_file_as_string(save.path(3))
	var kept := func() -> bool: return at() == "competitions" and M.competition == null and FileAccess.get_file_as_string(save.path(3)) == union
	await pick("start")
	check(kept.call() and "Replace it?" in current_scene._frame.where.text and "Union" in current_scene._list.value_of("replace"),
		"a slot in use: %s" % current_scene._frame.where.text)
	await key(KEY_SPACE)
	check(kept.call() and current_scene._list.picked() == "slot", "Space twice: no, and on the slot")
	await pick("start")
	await key(KEY_DOWN)
	await key(KEY_ESCAPE)
	check(kept.call() and current_scene._list.value_of("start") == "", "Esc: no")
	await pick("start")
	await pick("replace")
	var season = M.competition
	check(at() == "season" and season.humans == ["Club Brugge"] and save.load_slot(3).humans == ["Club Brugge"], "the season, saved in slot 3")
	check("Everybody can" in texts() and "Next match" in texts(), "its next match")

	# the line-up from there: one who's suspended says so; a swap is saved at once
	var squad: Array = lineup.squads()["Club Brugge"]
	season.bans["Club Brugge"] = {squad[3].name: 1}
	season.injuries["Club Brugge"] = {squad[5].name: 2}
	current_scene._refresh()
	check("%s: suspended" % squad[3].name in texts() and "%s: injured, 2 matches" % squad[5].name in texts(), "who can't play")
	await pick("lineup")
	check(at() == "team_manager" and current_scene._club == "Club Brugge" and texts().count("can't play") == 2, "Line-up shows them too")
	check(not ".0" in texts(), "whole numbers on the shirts (JSON gives them back as 1.0)")
	var first: int = current_scene._order[0]
	await key(KEY_SPACE)
	await key(KEY_DOWN)
	await key(KEY_SPACE)
	check(current_scene._order[1] == first and int(lineup.load_saved("Club Brugge").xi[1]) == first, "swapped and saved")
	current_scene._show_page(current_scene.INSTRUCTIONS)
	for id in current_scene.ABOUT:
		current_scene._list.choose_row(id)
		current_scene._refresh()
		await process_frame
		for l in current_scene._dyn.get_children():
			if l.get_global_rect().end.x > 1280.0:
				check(false, "%s runs off the screen" % id)
	current_scene._show_page(current_scene.TACTICS)
	current_scene._list.choose_row("reset")
	await key(KEY_SPACE)
	check(current_scene._order[0] == first and lineup.load_saved("Club Brugge").is_empty(), "reset")
	await key(KEY_ESCAPE)
	check(at() == "season" and M.competition == season, "Esc: back to the season")
	season.bans.clear()
	season.injuries.clear()

	# simulated; the results, the table and the stats say the same
	await pick("simulate")
	var mine: Dictionary = season.rounds[0].filter(func(f): return season.is_human(f))[0]
	var score := "%d – %d" % [mine.result.home_goals, mine.result.away_goals]
	check(season.round == 1 and save.load_slot(3).round == 1 and "Your last match" in texts() and score in texts(), "simulated and saved: %s" % score)
	await key(KEY_TAB)
	check(current_scene.page == 1 and season.clubs.all(func(c): return c in texts()), "the table has every club")
	await key(KEY_TAB)
	check("Round 1\n" in texts() and score in texts(), "the results, on the round just played")
	await key(KEY_RIGHT)
	check("Round 2\n" in texts() and not score in texts().split("Round 2\n")[1].split("\n")[0], "→: the next round")
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	check(current_scene._shown == 0, "← stops at the first")
	await key(KEY_SPACE)
	check(at() == "season" and season.round == 1, "Space does nothing on a page without choices")
	await key(KEY_TAB)
	check(season.scorers()[0].name in texts() and "Nobody yet" in texts(), "the stats: scorers, and nobody rated without a match played")
	while not season.done:
		load("res://scripts/season_screen.gd").simulate_mine(season)
	current_scene._save()
	await key(KEY_TAB)
	check(current_scene._list.picked() == "title" and season.winner in texts() and "Where you ended" in texts(), "the end: %s" % season.winner)
	await key(KEY_SPACE)
	check(at() == "title" and M.competition == null, "back to the title")

	# loaded again; an empty slot does nothing
	change_scene_to_file("res://scenes/competitions.tscn")
	await process_frame
	await process_frame
	current_scene._show_page(2)
	await pick("2")
	check(at() == "competitions", "an empty slot: nothing")
	await pick("3")
	check(at() == "season" and M.competition.done and M.competition.winner == season.winner, "loaded from slot 3")
	await key(KEY_ESCAPE)

	# a cup of 4, knocked out, the rest played out
	load("res://scripts/competition_menu.gd").page = 1
	change_scene_to_file("res://scenes/competitions.tscn")
	await process_frame
	await process_frame
	current_scene._list.choose_row("size")
	await key(KEY_LEFT)
	await pick("start")
	var cup = M.competition
	check(at() == "cup" and cup.clubs.size() == 4 and cup.humans == ["Club Brugge"] and save.load_slot(1) != null, "a cup of 4, in slot 1")
	await key(KEY_TAB)
	check(current_scene.page == 1 and cup.clubs.all(func(c): return c in texts()), "the bracket")
	await key(KEY_TAB)
	var f: Dictionary = cup.next_fixture()
	var winner: String = f.away if f.home == "Club Brugge" else f.home
	var home_won: bool = winner == f.home
	cup.finish(f, {"home": f.home, "away": f.away, "home_goals": 1, "away_goals": 1, "scorers": [], "cards": [], "injuries": [],
		"pens": [5, 4] if home_won else [4, 5], "winner": winner})
	current_scene._refresh()
	check("Knocked out" in texts() and "1 – 1  (%s)" % ("5 – 4" if home_won else "4 – 5") in texts(), "out, on penalties")
	await pick("finish")
	check(cup.done and cup.winner in texts() and save.load_slot(1).done, "the rest played out: %s" % cup.winner)
	await pick("title")
	check(at() == "title" and M.competition == null, "back to the title")

	for kind in ["cup", "season"]:
		await _not_saved(M, save, kind)

	# substitutions: asked for, called off, and the list keeps its place
	M.players = 1
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var menu = load("res://scripts/subs_menu.gd").new(m, [m.home, m.away])
	root.add_child(menu)
	await process_frame
	menu._row = 4
	await key(KEY_SPACE)
	check(menu._picked == 4 and menu._row == menu._xi() and "Who comes on for" in menu._frame.where.text, menu._frame.where.text)
	await key(KEY_ESCAPE)
	check(menu._picked == -1 and not menu.is_queued_for_deletion(), "Esc: nobody after all")
	menu._row = 4
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	check(m.home.pending.size() == 1 and menu._row == 4 and "2 substitutions left" in menu._frame.where.text, menu._frame.where.text)
	await key(KEY_SPACE)
	check(m.home.pending.is_empty(), "Space on him again: called off")
	await key(KEY_TAB)
	check(menu._team() == m.away, "Tab: the other side")
	await key(KEY_ESCAPE)
	check(not is_instance_valid(menu), "Esc: closed")

	for kind in ["cup", "season"]:
		await _rules(M, save, kind)
	_leave_season(M, save, m)

	_clean(save)
	print("COMPETITION SCREENS TEST PASSED" if ok else "COMPETITION SCREENS TEST FAILED")
	quit(0 if ok else 1)


## [indoor, half length, offside, fouls, cards, injuries, knockout, strictness, modifiers]
func _rules_now(M: GDScript) -> Array:
	return M.rules().values()


func _rules(M: GDScript, save: GDScript, kind: String) -> void:
	_clean(save)
	var shipped: Dictionary = M.rules()
	var odd := {"indoor": true, "half_minutes": 20, "offside": false, "fouls": false, "cards": false, "injuries": false,
		"knockout": false, "strictness": 2, "modifiers": ["giant players"]}
	M.set_rules(odd)
	load("res://scripts/competition_menu.gd").page = 1 if kind == "cup" else 0
	await open("competitions")
	current_scene._list.choose_row("half")
	await key(KEY_RIGHT)  # 3 to 5 minutes
	await pick("start")
	check(at() == kind and M.competition != null, "%s: an empty slot starts at once" % kind)
	if kind == "cup":
		load("res://scripts/cup_screen.gd").start_tie(M.competition)
	else:
		load("res://scripts/season_screen.gd").play_mine(M.competition)
	check(_rules_now(M) == [false, 5, true, true, true, true, kind == "cup", 1, []], "%s: normal rules, 5 minutes a half: %s" % [kind, _rules_now(M)])
	var saved = save.load_slot(1)
	check(saved != null and saved.half_minutes == 5, "%s: the half length is saved" % kind)
	var old: Dictionary = M.competition.to_dict()
	old.erase("half_minutes")
	check(load("res://scripts/competition.gd").from_dict(old).half_minutes == 3, "%s: a save from before has 3 minutes" % kind)
	M.leave_competition()
	check(M.rules() == odd, "%s: the friendly's rules are back: %s" % [kind, _rules_now(M)])
	M.set_rules(shipped)


func _leave_season(M: GDScript, save: GDScript, m: Node) -> void:
	_clean(save)
	var screen: GDScript = load("res://scripts/season_screen.gd")
	screen.slot = 3
	for how in ["menu", "window", "after the whistle"]:
		var season = load("res://scripts/season.gd").create(["Club Brugge", "Anderlecht", "KRC Genk", "Union"], ["Club Brugge"], 8)
		M.enter_competition(season)
		screen.play_mine(season)
		save.save(3, season)
		var f: Dictionary = M.competition_fixture
		m.home.name = f.home
		m.away.name = f.away
		var us = m.away if M.human_away else m.home
		var them = m.home if M.human_away else m.away
		us.score = 2
		them.score = 1
		m.stats.scorers = [[us.players[9], 10.0, false]]
		m.stats.cards = [[us.players[4], "red", 20.0]]
		m.state = 6 if how == "after the whistle" else 1  # FULL_TIME, PLAY
		if how == "window":
			m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		else:
			m.leave()
		m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)  # once is enough
		var saved = save.load_slot(3)
		var row: Dictionary = saved.table().filter(func(r): return r.club == "Club Brugge")[0]
		var line := [saved.round, row.won, row.lost, row.gf, row.ga, saved.scorers().any(func(s): return s.name == us.players[9].display_name and s.club == "Club Brugge"),
			saved.ratings().size() > 0, saved.unavailable("Club Brugge")]
		var banned := [us.players[4].display_name]
		check(line == ([1, 1, 0, 2, 1, true, true, banned] if how == "after the whistle" else [1, 0, 1, 0, 3, false, false, banned]),
			"a season's match left (%s) [round, won, lost, for, against, my scorer counts, ratings, banned]: %s" % [how, line])
		check(saved.rounds[0].all(func(g): return not g.result.is_empty()) and not f.result.is_empty(), "the round is closed (%s)" % how)
		M.leave_competition()


## A full disk: the screen says it isn't saved, in words and at Esc, until a save works.
func _not_saved(M: GDScript, save: GDScript, kind: String) -> void:
	_clean(save)
	var told := func() -> Array: return ["NOT SAVED" in current_scene._frame.where.text, current_scene._frame._keys.back()[1]]
	load("res://scripts/competition_menu.gd").page = 1 if kind == "cup" else 0
	await open("competitions")
	save.fail_writes = true
	await pick("start")
	check(at() == kind and save.load_slot(1) == null and told.call() == [true, "title, not saved"], "%s: a failed save is told: %s" % [kind, told.call()])
	var line: Label = current_scene._frame.where
	check(line.position.x + line.get_minimum_size().x < current_scene._frame._tab_rects()[0].position.x, "%s: clear of the pages' tabs" % kind)
	await key(KEY_TAB)
	check(told.call() == [true, "title, not saved"], "%s: on the next page too" % kind)
	current_scene._show_page(0)
	save.fail_writes = false
	await pick("lineup")
	await key(KEY_ESCAPE)
	check(at() == kind and save.load_slot(1) != null and told.call() == [false, "title, it's saved"], "%s: back from the line-up it's saved: %s" % [kind, told.call()])
	M.leave_competition()


func _clean(save: GDScript) -> void:
	for i in range(1, save.SLOTS + 1):
		save.delete(i)
	for path in [DIR, SHEETS]:
		if DirAccess.dir_exists_absolute(path) or FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
