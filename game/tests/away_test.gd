extends SceneTree
## An away fixture is played away: in a season my club is the match's away side, player 1 has it
## and the AI manages the home one; it changes shirts when the two clash; the result goes into the
## table the right way round; and out of the season my club is the menus' home club again. Half of
## a season's fixtures are away.
## godot --headless --path game -s res://tests/away_test.gd

const MINE := "Club Brugge"


func _initialize() -> void:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var ok := true
	match_script.half_minutes = 2
	var team_script: GDScript = load("res://scripts/team.gd")
	var my_colour: Color = team_script.from_league(MINE).colour
	# one club whose shirts are like mine, one whose aren't
	var others: Array = team_script.league().map(func(d): return d.name).filter(func(c): return c != MINE)
	var alike: Array = others.filter(func(c): return team_script.from_league(MINE).clashes_with(team_script.from_league(c)))
	var unlike: Array = others.filter(func(c): return not c in alike)
	print("shirts like mine: %s" % [alike])
	ok = ok and not alike.is_empty() and unlike.size() > 1
	for opponent in [unlike[0], alike[0]]:
		var away_season = load("res://scripts/season.gd").create([MINE, unlike[0], alike[0], unlike[1]], [MINE], 5)
		var fixtures: Array = []
		for r in away_season.rounds:
			fixtures.append_array(r.filter(func(g): return MINE in [g.home, g.away]))
		ok = ok and fixtures.filter(func(g): return g.away == MINE).size() * 2 == fixtures.size()
		while away_season.next_fixture().home != opponent:  # to my away match there
			away_season.simulate(away_season.next_fixture())
			away_season.close_round()
		load("res://scripts/season_screen.gd").play_mine(away_season)
		var f: Dictionary = match_script.competition_fixture
		var m: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(m)
		await process_frame
		var my_human = m.human_for(m.away)
		var changed: bool = m.away.colour != my_colour
		var clash: bool = opponent in alike
		print("%s v %s: player 1 has %s, the AI %s; clash %s, my change kit %s" % [m.home.name, m.away.name,
			my_human.team.name if my_human else "nobody", m.cpu.team.name, clash, changed])
		ok = ok and m.home.name == opponent and m.away.name == MINE and m.humans.size() == 1 and my_human != null \
			and my_human.index == 0 and m.human_for(m.home) == null and m.cpu.team == m.home
		ok = ok and changed == clash and not m.away.clashes_with(m.home) \
			and m.home.colour == team_script.from_league(opponent).colour

		# player 1's keys move a man of the away side
		while m.state != 1:
			await physics_frame
		await physics_frame
		var man = my_human.controlled
		Input.action_press("move_up")
		await physics_frame
		await physics_frame
		var obeys: bool = man != null and man.team == m.away and man.wish.y < 0.0
		Input.action_release("move_up")
		print("up on the keyboard moves an away player: %s" % obeys)
		ok = ok and obeys

		# 1-2: an away win, in the fixture's own order
		m.home.score = 1
		m.away.score = 2
		var before: Dictionary = _row(away_season, MINE)
		away_season.finish(f, m.competition_result(f))
		var after: Dictionary = _row(away_season, MINE)
		print("result %s %d-%d %s, winner %s; points %d -> %d" % [f.result.home, f.result.home_goals, f.result.away_goals,
			f.result.away, f.result.winner, before.points, after.points])
		ok = ok and f.result.home == opponent and f.result.home_goals == 1 and f.result.away_goals == 2 \
			and f.result.winner == MINE and after.points == before.points + 3 and after.played == before.played + 1
		m.queue_free()
		await process_frame

		match_script.leave_competition()
		print("after the season: %s v %s" % [match_script.home_club, match_script.away_club])
		ok = ok and match_script.home_club == MINE and match_script.away_club == opponent and not match_script.human_away
	print("AWAY TEST PASSED" if ok else "AWAY TEST FAILED")
	quit(0 if ok else 1)


func _row(season, club: String) -> Dictionary:
	return season.table().filter(func(r): return r.club == club)[0].duplicate()
