extends SceneTree
## Real names over the made-up players, only on request (WikidataNames, NamesMenu): an answer as
## Wikidata gives it (the names in it invented) goes on the right clubs and lines, the ratings and
## ids stay; a saved season keeps its bans and scorers under the new names; a row of the screen puts the made-up
## ones back; a bad answer changes nothing. No network.
## godot --headless --path game -s res://tests/names_test.gd

const CLUB := "Club Brugge"


func _initialize() -> void:
	var names: GDScript = load("res://scripts/wikidata_names.gd")
	var made_up: GDScript = load("res://scripts/placeholder_squads.gd")
	var save: GDScript = load("res://scripts/save_game.gd")
	var sim: GDScript = load("res://scripts/result_sim.gd")
	names.path = "user://names_test.json"
	save.dir = "user://saves_names_test"
	DirAccess.remove_absolute(names.path)
	var ok := true

	var clubs: Array = load("res://scripts/team.gd").league()
	var query: String = names.query(2026)
	ok = ok and clubs.all(func(d): return d.get("wikidata", "") != "" and ("wd:" + d.wikidata) in query) and "2021" in query
	var before: Dictionary = made_up.all()
	ok = ok and names.status()[0] == 0 and before == made_up.made_up()  # nothing imported: made up
	print("made up to begin with; the query asks for %d clubs" % clubs.size())

	# a season under way: the first forward scored, the keeper is banned
	var keeper: Dictionary = before[CLUB][0]
	var striker: Dictionary = before[CLUB][5]
	var season = load("res://scripts/season.gd").create([CLUB, "Anderlecht", "KRC Genk", "Union"], [CLUB], 8)
	var f: Dictionary = season.next_fixture()
	var side := "home" if f.home == CLUB else "away"
	f.result = {"home": f.home, "away": f.away, "home_goals": int(side == "home"), "away_goals": int(side == "away"), "winner": CLUB,
		"scorers": [{"side": side, "name": striker.name, "minute": 9, "own_goal": false}], "cards": [], "pens": [], "extra_time": false}
	season.bans[CLUB] = {keeper.name: 2}
	save.save(1, season)

	# bad answers change nothing
	for bad in ["", "<html>busy</html>", "[]", '{"results": 3}', '{"results": {"bindings": [3, {"club": 1}]}}']:
		ok = ok and names.import_answer(bad) == 0
	ok = ok and made_up.all() == before
	print("bad answers change nothing: %s" % (made_up.all() == before))

	# two keepers (the second better known), a striker with two positions, one without a line, a
	# namesake, an unknown club, a man without a name in our letters
	var qid: String = clubs.filter(func(d): return d.name == CLUB)[0].wikidata
	var rows := [_row(qid, "Q1", "Testo Doelmans", 3, "Q201330"), _row(qid, "Q2", "Probo Vangbal", 20, "Q201330"),
		_row(qid, "Q3", "Voorbeeld van der Spits", 50, "Q584540"), _row(qid, "Q3", "Voorbeeld van der Spits", 50, "Q280658"),
		_row(qid, "Q4", "Zomaar Iemand", 1, ""), _row(qid, "Q5", "Ander Iemand", 0, ""),
		_row("Q42", "Q6", "Geen Club", 9, ""), _row(qid, "Q7", "Q7", 9, "Q193592")]
	var count: int = names.import_answer(JSON.stringify({"results": {"bindings": rows}}))
	var now: Array = made_up.all()[CLUB]
	var real := now.filter(func(e): return not "(made up)" in e.full_name)
	print("%d names: %s" % [count, real.map(func(e): return "%s %s" % [e.position, e.name])])
	ok = ok and count == 5 and real.size() == 5 and names.status()[0] == 5
	ok = ok and now[0].name == "Vangbal" and now[0].full_name == "Probo Vangbal"
	var strikers := now.filter(func(e): return e.name == "van der Spits")
	ok = ok and strikers.size() == 1 and sim.line(strikers[0]) == "FW"
	ok = ok and now.any(func(e): return e.name == "Iemand" and e.position != "GK") and now.any(func(e): return e.name == "Ander Iemand")
	var only_names := true
	for i in now.size():
		var was: Dictionary = before[CLUB][i].duplicate()
		was.merge({"name": now[i].name, "full_name": now[i].full_name}, true)
		only_names = only_names and was == now[i]
	var others: Dictionary = made_up.all()
	others.erase(CLUB)
	print("only names changed: %s" % only_names)
	ok = ok and only_names and others.keys().all(func(c): return others[c] == before[c])

	# the saved season: the same men under their new names
	var later = save.load_slot(1)
	var scorer_now: String = now[5].name
	print("saved season: banned %s, scorer %s" % [later.unavailable(CLUB), later.scorers().map(func(r): return r.name)])
	ok = ok and later.unavailable(CLUB) == ["Vangbal"] and later.scorers()[0].name == scorer_now

	# with the screen: its last row puts the made-up names back, in the season too
	var menu: Control = load("res://scripts/names_menu.gd").new()
	root.add_child(menu)
	await process_frame
	menu.open()
	ok = ok and "5 names from Wikidata" in menu._text.text
	for code in [KEY_DOWN, KEY_SPACE]:
		var press := InputEventKey.new()
		press.physical_keycode = code
		press.pressed = true
		menu.handle(press)
	later = save.load_slot(1)
	print("after Back to made-up names: made up again %s, banned %s" % [made_up.all() == before, later.unavailable(CLUB)])
	ok = ok and made_up.all() == before and names.status()[0] == 0 and later.unavailable(CLUB) == [keeper.name] \
		and later.scorers()[0].name == striker.name
	ok = ok and menu._list.rows.size() == 1  # nothing to put back any more
	# no network: told so, nothing changed
	menu._fetched(HTTPRequest.RESULT_CANT_RESOLVE, 0, PackedStringArray(), PackedByteArray())
	ok = ok and "No answer" in menu._text.text and made_up.all() == before

	for i in range(1, save.SLOTS + 1):
		save.delete(i)
	DirAccess.remove_absolute(save.dir)
	print("NAMES TEST PASSED" if ok else "NAMES TEST FAILED")
	quit(0 if ok else 1)


func _row(club: String, who: String, name: String, links: int, position: String) -> Dictionary:
	var row := {"club": {"value": "http://www.wikidata.org/entity/" + club}, "p": {"value": "http://www.wikidata.org/entity/" + who},
		"name": {"value": name}, "links": {"value": str(links)}}
	if position != "":
		row.pos = {"value": "http://www.wikidata.org/entity/" + position}
	return row
