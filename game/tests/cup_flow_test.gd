extends SceneTree
## A cup tie on the pitch: the bracket starts it (CupScreen.start_tie), the match logs its scorers,
## and at full time its result goes back into the cup, the right way round, and the round closes.
## Leaving a tie before its end loses it: quitting from the pause menu or closing the window; and F1
## (the animation viewer) can't start it again.
## godot --headless --path game -s res://tests/cup_flow_test.gd

func _initialize() -> void:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var screen: GDScript = load("res://scripts/cup_screen.gd")
	var cup = load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KAA Gent", "Union"], ["Club Brugge"], 3)
	var ok := true

	# my saved sheet goes into the tie with its formation, the CPU's side in the default one
	var lineup: GDScript = load("res://scripts/lineup.gd")
	lineup.path = "user://lineups_cup_flow_test.json"  # not the player's own sheets
	var squad: Array = lineup.squads()["Club Brugge"]
	var sheet: Dictionary = lineup.auto_pick(squad, "4-3-3")
	lineup.save("Club Brugge", "4-3-3", sheet)
	match_script.away_formation = "5-3-2"  # left over from a two-player match

	# AC2: the bracket starts my tie: at home or away as drawn, a knockout match, the fixture kept
	match_script.knockout = false
	screen.start_tie(cup)
	var f: Dictionary = match_script.competition_fixture
	var opponent: String = f.away if f.home == "Club Brugge" else f.home
	print("tie: %s v %s; on the pitch %s v %s, knockout %s" % [f.home, f.away, match_script.home_club,
		match_script.away_club, match_script.knockout])
	ok = ok and match_script.competition == cup and match_script.home_club == f.home \
		and match_script.away_club == f.away and match_script.human_away == (f.away == "Club Brugge") and match_script.knockout

	# the match logs a goal: who scored it, and when
	match_script.half_minutes = 2
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m.autoplay = true
	root.add_child(m)
	await process_frame
	var my_side = m.away if match_script.human_away else m.home
	var their_side = m.home if match_script.human_away else m.away
	var lined_up: Array = my_side.players.map(func(p): return int(p.entry.id))
	print("my saved 4-3-3 plays %s, my eleven in its slots %s; theirs %s" % [my_side.formation, lined_up == sheet.xi, their_side.formation])
	ok = ok and my_side.formation == "4-3-3" and lined_up == sheet.xi and their_side.formation == "4-4-2"
	DirAccess.remove_absolute(lineup.path)
	while m.state != 1:
		await physics_frame
	await physics_frame
	var my_team = m.away if match_script.human_away else m.home
	var other_team = m.opponent(my_team)
	ok = ok and my_team.name == "Club Brugge" and m.human_for(my_team) != null and m.human_for(other_team) == null
	var striker = my_team.players[9]
	var c: Vector2 = Pitch.field_rect().get_center()
	for t in [m.home, m.away]:  # everyone out of the way, to the far touchline
		for p in t.players:
			p.position = c + Vector2(-Pitch.m(3.0) * t.side, -Pitch.m(30.0))
			p.velocity = Vector2.ZERO
	m.ball.stop_at(other_team.goal_defended() + Vector2(other_team.side * Pitch.m(3.0), 0.0))
	m.ball.last_touch = striker
	m.ball.kick(Vector2(-other_team.side * 500.0, 0.0), 0.0)
	var waited := 0.0
	while my_team.score == 0 and waited < 5.0:
		await physics_frame
		waited += 1.0 / 60.0
	print("goal: %d - %d, logged %s" % [m.home.score, m.away.score, m.stats.scorers.map(func(s): return [s[0].display_name, s[1]])])
	ok = ok and my_team.score == 1 and other_team.score == 0 and m.stats.scorers.size() == 1 and m.stats.scorers[0][0] == striker

	# AC3: the result, the right way round, also when the clubs are the other way round on the pitch
	var away_tie := {"home": opponent, "away": "Club Brugge", "result": {}}
	var r: Dictionary = m.competition_result(away_tie)
	print("as the away side: %s %d - %d %s, scorers %s, winner %s" % [r.home, r.home_goals, r.away_goals, r.away,
		r.scorers, r.winner])
	ok = ok and r.home_goals == 0 and r.away_goals == 1 and r.scorers.size() == 1 and r.scorers[0].side == "away" \
		and r.winner == "Club Brugge" and r.scorers[0].name == striker.display_name

	# a tie without a winner is refused (a knockout match always has one at full time)
	ok = ok and not cup.record(f, {"home": f.home, "away": f.away, "winner": ""}) and f.result.is_empty()

	# ... recorded in the cup: the round closes, the other tie simulated, the final drawn
	var mine: Dictionary = m.competition_result(f)
	cup.finish(f, mine)
	print("after the tie: %s, round %s" % [cup.rounds[0].map(func(t): return "%s %d-%d %s" % [t.home,
		t.result.home_goals, t.result.away_goals, t.away]), cup.round_name()])
	ok = ok and f.result == mine and cup.round_name() == "Final" and cup.rounds[0].all(func(t): return not t.result.is_empty())
	ok = ok and (cup.current()[0].home == "Club Brugge" or cup.current()[0].away == "Club Brugge")

	match_script.leave_competition()
	ok = ok and match_script.home_club == "Club Brugge"  # the menus have my club on the left again

	# no sheet, or a formation that isn't one any more: the default
	lineup.save("Club Brugge", "2-3-5", sheet)
	screen.start_tie(cup)
	var mine_plays := func() -> String: return match_script.away_formation if match_script.human_away else match_script.home_formation
	var odd: String = mine_plays.call()
	DirAccess.remove_absolute(lineup.path)
	screen.start_tie(cup)
	print("an unknown formation gives %s, no sheet %s" % [odd, mine_plays.call()])
	ok = ok and odd == "4-4-2" and mine_plays.call() == "4-4-2"

	# leaving a tie: 0-3, saved, whichever way he goes and whatever the score; after the final
	# whistle the result stands
	var saves: GDScript = load("res://scripts/save_game.gd")
	saves.dir = "user://saves_cup_flow_test"  # not the player's own saves
	screen.slot = 2
	var left := {}
	for how in ["menu", "window", "after the whistle"]:
		cup = load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KAA Gent", "Union"], ["Club Brugge"], 3)
		saves.save(2, cup)  # as the bracket does
		screen.start_tie(cup)
		var tie: Dictionary = match_script.competition_fixture
		m.home.name = tie.home
		m.away.name = tie.away
		var us = m.away if match_script.human_away else m.home
		var them = m.home if match_script.human_away else m.away
		us.score = 2
		them.score = 1
		m.state = 6 if how == "after the whistle" else 1  # FULL_TIME, PLAY
		if how == "window":
			m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		else:
			m.leave()
		m.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)  # once is enough
		var saved = saves.load_slot(2)
		var kept: Dictionary = saved.rounds[0][cup.rounds[0].find(tie)].result
		left[how] = [int(kept.get("home_goals", -1)), int(kept.get("away_goals", -1))] if tie.home == "Club Brugge" \
			else [int(kept.get("away_goals", -1)), int(kept.get("home_goals", -1))]
		left[how] += [kept.get("winner", ""), saved.knocked_out(), saved.rounds.size()]
		if how == "window":  # out in the semi-final: the bracket says so, though the final is drawn
			var bracket: Node = load("res://scenes/cup.tscn").instantiate()
			root.add_child(bracket)
			var says: Array = bracket.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
			print("the cup's screen: %s; %s" % [bracket._frame.where.text, "Knocked out" in says])
			ok = ok and bracket._frame.where.text == "Semi-finals" and "Knocked out" in says
			bracket.free()
		if how != "after the whistle":
			ok = ok and left[how] == [0, 3, them.name, true, 2] and kept.scorers.is_empty()
		else:
			ok = ok and left[how] == [2, 1, "Club Brugge", false, 2]
	print("leaving a tie at 2-1 [mine, theirs, winner, knocked out, rounds]: %s" % left)
	saves.delete(2)
	DirAccess.remove_absolute(saves.dir)

	# F1 in a tie does nothing (its way back is a new match); in a friendly it opens the viewer
	var f1 := InputEventAction.new()
	f1.action = "anim_viewer"
	f1.pressed = true
	m.state = 1
	screen.start_tie(load("res://scripts/cup.gd").create(["Club Brugge", "Anderlecht", "KAA Gent", "Union"], ["Club Brugge"], 3))
	m._unhandled_input(f1)
	await process_frame
	await process_frame
	var opened := current_scene != null
	match_script.leave_competition()
	m._unhandled_input(f1)
	await process_frame
	await process_frame
	print("F1 opens the viewer: in a tie %s, in a friendly %s" % [opened, current_scene != null])
	ok = ok and not opened and current_scene != null

	print("CUP FLOW TEST PASSED" if ok else "CUP FLOW TEST FAILED")
	quit(0 if ok else 1)
