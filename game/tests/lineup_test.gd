extends SceneTree
## Team sheets: the default pick is the squad file's first eleven plus a bench of seven with a
## keeper; moving to another formation keeps the same eleven, keeper in goal; a stale sheet falls
## back to the default; a missing player is replaced and nobody else moves; the team management screen swaps a reserve into the XI and shows every
## page; a sheet handed to the match puts its XI on the pitch. Ratings show out of 50. The
## INSTRUCTIONS page sets the Team Instructions; they're saved with the sheet and the match plays them
## (EPIC C-6).
## godot --headless --path game -s res://tests/lineup_test.gd

func _initialize() -> void:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var lineup = load("res://scripts/lineup.gd")
	var manager_script = load("res://scripts/team_manager.gd")
	var ok := true

	var fifty := [manager_script.fifty(99), manager_script.fifty(76), manager_script.fifty(1)]
	print("99, 76 and 1 out of 50: %s" % [fifty])
	ok = ok and fifty == [50, 38, 1]

	var club: String = match_script.home_club
	var squad: Array = lineup.squads()[club]
	var sheet: Dictionary = lineup.auto_pick(squad, "4-4-2")
	var first_eleven := squad.slice(0, 11).map(func(e): return int(e.id))
	var bench_keepers: int = lineup.entries(squad, sheet.bench).filter(func(e): return e.position == "GK").size()
	var overlap: bool = sheet.bench.any(func(id): return id in sheet.xi)
	print("%s: default XI is the file's first eleven %s, bench of %d with %d keeper, overlap %s" % [
		club, sheet.xi == first_eleven, sheet.bench.size(), bench_keepers, overlap])
	ok = ok and sheet.xi == first_eleven and sheet.bench.size() == 7 and bench_keepers == 1 and not overlap

	# a club's players go by different names (bans, goals and cards are kept by name): two of one name
	# by their full ones, the others as they were
	var namesakes: Dictionary = lineup.tell_apart({"Club": [{"name": "Blokmans", "full_name": "Jan Blokmans"},
		{"name": "Snofel", "full_name": "Bo Snofel"}, {"name": "Blokmans", "full_name": "Piet Blokmans"}]})
	var called: Array = namesakes.Club.map(func(e): return e.name)
	var clubs_with_two := []
	var squads: Dictionary = lineup.squads()
	for club_name in squads:
		var names := {}
		for e in squads[club_name]:
			names[e.name] = true
		if names.size() != squads[club_name].size():
			clubs_with_two.append(club_name)
	print("namesakes: %s; clubs with two of one name: %s" % [called, clubs_with_two])
	ok = ok and called == ["Jan Blokmans", "Snofel", "Piet Blokmans"] and clubs_with_two.is_empty()

	for f in ["4-3-3", "4-5-1", "5-3-2"]:
		var xi: Array = lineup.refit(squad, sheet.xi, f)
		var same := xi.duplicate()
		same.sort()
		var before: Array = sheet.xi.duplicate()
		before.sort()
		var keeper: bool = lineup.entries(squad, [xi[0]])[0].position == "GK"
		print("%s: same eleven %s, keeper in goal %s" % [f, same == before, keeper])
		ok = ok and same == before and keeper

	var stale: Dictionary = lineup.checked(squad, "4-4-2", {"xi": [1, 2, 3], "bench": []})
	print("a stale sheet falls back to the default %s" % (stale.xi == first_eleven))
	ok = ok and stale.xi == first_eleven

	# a man missing (suspended): only he is replaced, by a man off the bench; the rest stay put
	var mine: Array = first_eleven.duplicate()
	# an eleven of my own, not the default one
	mine[1] = int(squad.slice(17).filter(func(e): return e.position != "GK")[0].id)
	mine[9] = first_eleven[10]
	mine[10] = first_eleven[9]
	var my_sheet := {"xi": mine, "bench": lineup._best_bench(squad, mine)}
	ok = ok and lineup.checked(squad, "4-4-2", my_sheet) == my_sheet
	for i in 11:
		var without: Array = squad.filter(func(e): return int(e.id) != mine[i])
		var now: Dictionary = lineup.checked(without, "4-4-2", my_sheet)
		var moved := range(11).filter(func(j): return j != i and now.xi[j] != mine[j])
		var sub: Dictionary = lineup.entries(without, [now.xi[i]])[0]
		var goes_in: bool = int(sub.id) in my_sheet.bench and (sub.position == "GK") == (i == 0)
		var bench_kept: bool = my_sheet.bench.all(func(id): return id in now.bench or id == int(sub.id))
		var whole: bool = _unique(now.xi + now.bench) and now.bench.size() == 7
		if not (moved.is_empty() and goes_in and bench_kept and whole):
			print("slot %d missing: others moved %s, %s off the bench %s, bench kept %s, whole %s" % [i, moved, sub.position,
				goes_in, bench_kept, whole])
			ok = false
	var gone: Array = [mine[0], mine[4], mine[8]] + my_sheet.bench.filter(func(id): return lineup.entries(squad, [id])[0].position == "GK") \
		+ [my_sheet.bench.back()]
	var left: Array = squad.filter(func(e): return not int(e.id) in gone)
	var keeper_left: bool = left.any(func(e): return e.position == "GK")  # else somebody has to
	var patched: Dictionary = lineup.checked(left, "4-4-2", my_sheet)
	var stayed: int = range(11).filter(func(j): return patched.xi[j] == mine[j]).size()
	print("five missing, the sheet's two keepers among them: %d of 11 where they were, %s in goal, bench of %d" % [stayed,
		lineup.entries(left, [patched.xi[0]])[0].position, patched.bench.size()])
	ok = ok and stayed == 8 and (lineup.entries(left, [patched.xi[0]])[0].position == "GK") == keeper_left and patched.bench.size() == 7 \
		and _unique(patched.xi + patched.bench)

	# and so at every club, without its keeper, its right back or its first striker: a keeper for a
	# keeper, and nobody else moves
	var misplaced := []
	var all: Dictionary = lineup.squads()
	for name in all:
		for slot in [0, 1, 9]:
			var usual: Array = lineup.auto_pick(all[name], "4-4-2").xi
			var there: Array = all[name].filter(func(e): return int(e.id) != usual[slot])
			var xi: Array = lineup.checked(there, "4-4-2", {"xi": usual, "bench": []}).xi
			for i in 11:
				if (i != slot and xi[i] != usual[i]) or (i == slot and (xi[i] == usual[i] or (lineup.entries(there, [xi[i]])[0].position == "GK") != (slot == 0))):
					misplaced.append("%s without #%d, slot %d" % [name, slot, i])
	print("a missing man replaced in his slot at all %d clubs: %s %s" % [all.size(), misplaced.is_empty(), misplaced.slice(0, 3)])
	ok = ok and misplaced.is_empty()

	# the screen: swap the first reserve with the right back, then look at every page and view
	lineup.path = "user://lineups_test.json"  # not the player's own sheets
	DirAccess.remove_absolute(lineup.path)
	var screen: Control = manager_script.new()
	root.add_child(screen)
	await process_frame
	var reserve: int = screen._order[18]
	screen._list.pick = 1
	screen._list._choose()
	screen._list.pick = 18
	screen._list._choose()
	var swapped: bool = screen._sheet().xi[1] == reserve and not screen._order[1] in screen._sheet().bench
	screen._show_page(screen.STATS)
	for i in screen._order.size():  # everybody's figures, and round to the first
		screen._list._move(1)
	ok = ok and screen._list.pick == 18
	screen._show_page(screen.TACTICS)
	screen._change("formation", 1)
	screen._change("shape", 1)
	var kept: bool = reserve in screen._sheet().xi and screen._formation == "4-3-3"
	print("screen: reserve swapped into the XI %s, still in it after 4-3-3 %s" % [swapped, kept])
	ok = ok and swapped and kept
	# C-6-AC1: the instructions, on a page of their own: mentality up one, pressing down one
	screen._show_page(screen.INSTRUCTIONS)
	screen._list.choose_row("mentality")
	screen._list._change(1)
	screen._list.choose_row("pressing")
	screen._list._change(-1)
	var picked: Dictionary = screen._sheet()
	print("instructions on the sheet: %s" % [picked.get("instructions")])
	ok = ok and picked.get("instructions", {}).get("mentality") == "attacking" \
		and picked.instructions.pressing == "stand off" and picked.instructions.tempo == "normal"
	# C-6-AC2: saved per club with the sheet, at once
	var saved: Dictionary = lineup.load_saved("Club Brugge")
	DirAccess.remove_absolute(lineup.path)
	lineup.path = lineup.SAVE
	print("saved: %s" % [saved.get("instructions")])
	ok = ok and saved.get("instructions", {}).get("mentality") == "attacking" and saved.get("formation") == "4-3-3" \
		and saved.xi.map(func(id): return int(id)) == picked.xi
	screen.queue_free()

	# the match plays the sheet it is handed
	match_script.home_formation = "4-3-3"
	match_script.home_sheet = picked
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var reserve_name: String = lineup.entries(squad, [reserve])[0].name
	var on_pitch: bool = m.home.players.any(func(p): return p.display_name == reserve_name)
	print("match: %s plays %s; instructions %s" % [reserve_name, on_pitch, m.home.instructions])
	ok = ok and on_pitch and m.home.instructions.mentality == "attacking" and m.home.instructions.pressing == "stand off"
	# a level that isn't one (a hand-edited file) is ignored
	m.home.instruct({"mentality": "all out", "width": "wide", "nonsense": "high"})
	print("odd levels ignored: %s" % [m.home.instructions])
	ok = ok and m.home.instructions.mentality == "attacking" and m.home.instructions.width == "wide" \
		and not m.home.instructions.has("nonsense")
	match_script.home_formation = "4-4-2"
	match_script.home_sheet = {}

	# a season match after a restart: my saved formation and eleven, at home and away; a banned man
	# is replaced, the others keep their places; the AI plays its default
	lineup.path = "user://lineups_test.json"
	var front_three: Array = lineup.refit(squad, mine, "4-3-3")
	lineup.save(club, "4-3-3", {"xi": front_three, "bench": my_sheet.bench})
	var season = load("res://scripts/season.gd").create([club, "Anderlecht", "KRC Genk", "Union"], [club], 8)
	var by_name := func(ids: Array) -> Array: return lineup.entries(squad, ids).map(func(e): return e.name)
	var wanted: Array = by_name.call(front_three)
	var sides := {}
	while sides.size() < 2:
		var f: Dictionary = season.next_fixture()
		var away: bool = f.away == club
		if not away in sides:
			season.bans[club] = {wanted[6]: 1} if away else {}
			match_script.home_formation = "4-4-2"  # as the game starts
			match_script.away_formation = "4-4-2"
			match_script.play_fixture(season, f, false)
			var g: Node = load("res://scenes/main.tscn").instantiate()
			root.add_child(g)
			await process_frame
			var me = g.away if away else g.home
			var names: Array = me.players.map(func(p): return p.display_name)
			var moved: Array = range(11).filter(func(j): return names[j] != wanted[j])
			print("season, %s: %s in %s, the AI in %s; other men in slots %s" % ["away" if away else "home", me.name,
				me.formation, g.opponent(me).formation, moved])
			ok = ok and me.name == club and me.formation == "4-3-3" and g.opponent(me).formation == "4-4-2" \
				and moved == ([6] if away else []) and not (away and wanted[6] in names)
			sides[away] = true
			g.queue_free()
			await process_frame
		season.simulate(f)
		season.close_round()
	# no saved sheet, my keeper banned: the other keeper goes in, the default ten stay where they are
	DirAccess.remove_absolute(lineup.path)
	season.bans[club] = {squad[0].name: 1}
	match_script.play_fixture(season, season.next_fixture(), false)
	var h: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(h)
	await process_frame
	var mine_now = h.away if match_script.human_away else h.home
	var ten: Array = mine_now.players.slice(1).map(func(p): return p.display_name)
	print("no saved sheet, the keeper banned: a %s in goal, the other ten the same %s" % [mine_now.players[0].entry.position,
		ten == squad.slice(1, 11).map(func(e): return e.name)])
	ok = ok and mine_now.players[0].entry.position == "GK" and ten == squad.slice(1, 11).map(func(e): return e.name)
	h.queue_free()
	match_script.leave_competition()
	DirAccess.remove_absolute(lineup.path)
	lineup.path = lineup.SAVE
	match_script.home_formation = "4-4-2"
	match_script.home_sheet = {}

	print("LINEUP TEST PASSED" if ok else "LINEUP TEST FAILED")
	quit(0 if ok else 1)


func _unique(ids: Array) -> bool:
	var seen := {}
	for id in ids:
		seen[id] = true
	return seen.size() == ids.size()
