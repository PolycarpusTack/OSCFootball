extends SceneTree
## The result simulator (ResultSim): fixtures nobody plays on the pitch, from the clubs' ratings.
## godot --headless --path game -s res://tests/result_sim_test.gd

func _initialize() -> void:
	var Sim = load("res://scripts/result_sim.gd")  # loaded at run time: see classic_test.gd
	var ok := true
	var squads: Dictionary = load("res://scripts/lineup.gd").squads()
	var rng := RandomNumberGenerator.new()

	# AC1: goals for each side, and a scorer from that club's eleven for every goal
	rng.seed = 1
	var r: Dictionary = Sim.play("Club Brugge", "Anderlecht", false, rng)
	var named := true
	var goals := {"home": 0, "away": 0}
	for s in r.scorers:
		goals[s.side] += 1
		var club: String = r.home if s.side == "home" else r.away
		named = named and squads[club].any(func(e): return e.name == s.name) and s.minute >= 1 and s.minute <= 90
	print("Brugge %d-%d Anderlecht, scorers %s" % [r.home_goals, r.away_goals, r.scorers.map(func(s): return s.name)])
	ok = ok and r.home_goals >= 0 and r.away_goals >= 0 and named \
		and goals.home == r.home_goals and goals.away == r.away_goals

	# AC2: the stronger club (Brugge, 76 against Lommel's 66) wins more, total goals 2.0 .. 3.5, on 3 seeds
	for seed in [11, 22, 33]:
		rng.seed = seed
		var won := 0
		var lost := 0
		var total := 0
		for i in 1000:
			var home := i % 2 == 0  # half at home, half away
			var res: Dictionary = Sim.play("Club Brugge" if home else "Lommel SK", "Lommel SK" if home else "Club Brugge", false, rng)
			var brugge: int = res.home_goals if home else res.away_goals
			var lommel: int = res.away_goals if home else res.home_goals
			won += int(brugge > lommel)
			lost += int(brugge < lommel)
			total += res.home_goals + res.away_goals
		var mean := total / 1000.0
		print("seed %d: Brugge won %d, lost %d, %.2f goals a match" % [seed, won, lost, mean])
		ok = ok and won > lost * 2 and mean >= 2.0 and mean <= 3.5

	# home advantage: two equal sides, the home side wins more
	rng.seed = 5
	var hw := 0
	var aw := 0
	for i in 2000:
		var res: Dictionary = Sim.play("KV Mechelen", "KV Mechelen", false, rng)
		hw += int(res.home_goals > res.away_goals)
		aw += int(res.home_goals < res.away_goals)
	print("equal sides: home won %d, away won %d" % [hw, aw])
	ok = ok and hw > aw

	# AC3: a knockout fixture never ends level: extra time, then a shoot-out
	rng.seed = 7
	var level_seen := 0
	var never_drawn := true
	for i in 400:
		var res: Dictionary = Sim.play("Charleroi", "Standard", true, rng)
		if res.extra_time:
			level_seen += 1
		never_drawn = never_drawn and res.winner in ["Charleroi", "Standard"]
		if not res.pens.is_empty():
			never_drawn = never_drawn and res.pens[0] != res.pens[1] and res.home_goals == res.away_goals
	print("knockout: %d of 400 went to extra time, always a winner: %s" % [level_seen, never_drawn])
	ok = ok and never_drawn and level_seen > 0

	# AC4: an unknown club fails loudly, with an empty result
	var bad: Dictionary = Sim.play("Nowhere FC", "Anderlecht", false, rng)
	print("unknown club: %s" % bad)
	ok = ok and bad.is_empty()

	# AC5: the same seed gives the same result
	rng.seed = 99
	var a: Dictionary = Sim.play("Union", "KRC Genk", true, rng)
	rng.seed = 99
	var b: Dictionary = Sim.play("Union", "KRC Genk", true, rng)
	print("same seed, same result: %s" % (a == b))
	ok = ok and a == b

	# the human's match simulated in a season: with the line-up he saved, its formation too, and a
	# banned man's place is the only one that changes hands
	var lineup: GDScript = load("res://scripts/lineup.gd")
	lineup.path = "user://lineups_result_sim_test.json"
	DirAccess.remove_absolute(lineup.path)
	var squad: Array = lineup.squads()["Club Brugge"]
	var mine: Dictionary = lineup.auto_pick(squad.filter(func(e): return e.position == "GK" or squad.find(e) > 5), "4-3-3")
	lineup.save("Club Brugge", "4-3-3", mine)
	var sheet: Dictionary = lineup.load_saved("Club Brugge")
	var ids := func(xi: Array) -> Array: return xi.map(func(e): return int(e.id))
	var picked: Array = Sim.eleven(squad, sheet)
	var one_out: Array = Sim.eleven(squad, sheet, [picked[4].name])
	var changed := range(11).filter(func(i): return one_out[i] != picked[i])
	var default_out: Array = Sim.eleven(squad, {}, [squad[4].name])
	var default_changed := range(11).filter(func(i): return default_out[i] != squad[i])
	print("saved line-up played: %s; a man out: places %s change (default eleven: %s)" % [ids.call(picked) == mine.xi, changed, default_changed])
	ok = ok and ids.call(picked) == mine.xi and changed == [4] and default_changed == [4]
	var season = load("res://scripts/season.gd").create(load("res://scripts/team.gd").league().map(func(d): return d.name), ["Club Brugge"], 8)
	var names := picked.map(func(e): return e.name)
	var strangers := []
	var seen := 0
	while not season.done:
		season.bans.clear()
		season.injuries.clear()
		var f: Dictionary = season.next_fixture()
		season.simulate(f)
		for g in f.result.scorers + f.result.cards:
			if f.result[g.side] == "Club Brugge":
				seen += 1
				if not g.name in names:
					strangers.append(g.name)
		season.close_round()
	DirAccess.remove_absolute(lineup.path)
	lineup.path = lineup.SAVE
	print("a season simulated: %d goals and cards, by men not in it: %s" % [seen, strangers])
	ok = ok and seen > 20 and strangers.is_empty()

	print("RESULT SIM TEST PASSED" if ok else "RESULT SIM TEST FAILED")
	quit(0 if ok else 1)
