extends SceneTree
## A manager match (Match.managed): from the title to the kick-off; the AI plays both sides alike;
## shouts nudge the instructions, two at a time, wear off and rest; a called special waits for its
## moment and is only paid when it's done; dirty tricks cost energy and do what they say; the row
## with the referee and the other manager, and off to the stands; the speed leaves each physics
## step as long as it was; taking the players over and giving them back; the text view follows the commentary. (A whole match, with the half-time talk:
## manager_full_time_test.)
## godot --headless --path game --fixed-fps 60 -s res://tests/manager_match_test.gd

var M: GDScript
var ok := true
var m: Node
var d  # the human's Dugout


func check(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "FAIL", what])
	ok = ok and good


func start(chaos := true) -> void:
	if m:
		m.free()
	M.managed = true
	M.players = 1
	M.chaos = chaos
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	d = m.dugouts[m.home]
	m.dugouts[m.away].cpu = false  # nothing happens but what the test does
	d.hand.clear()


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
	await process_frame
	await physics_frame
	await process_frame


## Runs until `done` says so; false after `seconds` of physics steps.
func until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		await physics_frame
	return done.call()


func give(id: String) -> void:
	d.hand.clear()
	d.hand.append(id)
	m.home.energy = 100.0


func _initialize() -> void:
	M = load("res://scripts/main.gd")
	load("res://scripts/lineup.gd").path = "user://lineups_manager_test.json"  # there is none: not the player's own sheet
	load("res://scripts/game_settings.gd").path = "user://settings_manager_test.cfg"  # nor his settings
	M.replays_on = false
	M.injuries_on = false
	M.modifiers.clear()
	seed(11)
	await _menus()
	await _basics()
	await _shouts()
	await _calls()
	await _tricks()
	await _quarrels()
	await _speed()
	await _take_over()
	await _text()
	print("PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _menus() -> void:
	load("res://scripts/title.gd")._seen = true
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene._choose("manager")
	await process_frame
	await process_frame
	var list = current_scene._list
	check(M.managed and list.value_of("view") == "On the pitch" and list.value_of("players") == "", "title: Manager match, on the pitch")
	current_scene._change("view", 1)
	check(M.view == M.View.TEXT and current_scene._list.value_of("view") == "In words", "or in words")
	current_scene._change("view", 1)
	check(M.view == M.View.HIGHLIGHTS and current_scene._list.value_of("view") == "Highlights only", "or the highlights")
	current_scene._change("view", 1)
	current_scene._choose("go")
	await process_frame
	await process_frame
	check(current_scene.dugouts.size() == 2 and current_scene.autoplay, "Kick off starts a manager match")
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene._choose("match")
	check(not M.managed, "Quick match isn't one")
	await process_frame
	await process_frame
	current_scene.free()


func _basics() -> void:
	start()
	check(not d.cpu and m.home.players.all(func(p): return p.speed_factor == 1.0) and m.away.players.all(func(p): return p.speed_factor == 1.0),
		"both sides run as fast")
	await until(func(): return m.state == 1, 5.0)
	m.home.energy = 100.0
	var before: float = 100.0
	var spent := false
	for i in 60 * 20:
		await physics_frame
		spent = spent or m.home.energy < before
		before = m.home.energy
	check(not spent, "his players leave the energy to the manager")
	check(m.home.players.all(func(p): return not p.controlled), "nobody has a player")


func _shouts() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	check(m.home.instruction("mentality") == 0.0, "quiet: normal")
	check(d.act("push") and m.home.instruction("mentality") >= 0.5 and m.home.instruction("mentality") <= 1.0,
		"Push up: mentality %.2f" % m.home.instruction("mentality"))
	check(m.away.instruction("mentality") == 0.0, "not the other side's")
	check(not d.act("push"), "not twice")
	d.act("press")
	m.home.instructions.pressing = "stand off"
	check(m.home.instruction("pressing") > 0.0, "Press them, even for a side that stands off")
	m.home.instructions.pressing = "high"
	check(m.home.instruction("pressing") <= 1.5, "never further than 1.5 steps")
	d.act("wide")
	check(d.shouting.keys() == ["press", "wide"] and m.home.instruction("mentality") == 0.0, "a third replaces the oldest")
	d.shouting.wide = 0.001
	await until(func(): return not d.shouting.has("wide"), 3.0)
	check(not d.shouting.has("wide") and m.home.instruction("width") == 0.0 and d.why_not("wide").begins_with("Wait"), "it wears off, and has to rest")
	m.home.instructions.line = "offside trap"
	check(m.home.instruction("line") == 2.0, "the offside trap stays one")


func _calls() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	m.home.energy = 10.0
	check(not d.act("fireball"), "no energy, no call")
	m.home.energy = 60.0
	check(d.act("fireball") and m.home.energy >= 60.0, "a call costs nothing yet")
	d.call_left = 0.01
	m.ball.position = m.home.goal_defended() + Vector2(300, 0)
	await until(func(): return d.call_id == "", 1.0)
	check(d.call_id == "" and m.home.energy >= 60.0, "nobody could: still nothing paid")
	m.home.energy = 60.0
	d.act("fireball")
	var p = m.home.players[9]
	var said := []
	m.event.connect(func(kind, _t): said.append(kind))
	p.position = m.home.goal_attacked() - Vector2(m.home.side * 260.0, 0)
	p.velocity = Vector2.ZERO
	for o in m.away.players:
		if o.role != "G":
			o.position = m.away.to_pitch(Vector2(0.7, 0.1))
	m.ball.take(p)
	await until(func(): return "fireball" in said, 3.0)
	check("fireball" in said and m.home.energy < 40.0, "the man near goal does it, and it's paid")


func _tricks() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	var T: Dictionary = load("res://scripts/dugout.gd").TRICKS
	for id in T:
		give(id)
		check(id in ["banana", "armband"] or d.why_not(id) == "", "%s can be played" % id)
	for i in 5:
		d.deal()
	check(d.hand.size() == 3, "never more than three in his hand")
	give("goalie")
	var reach: float = m.keeper_reach(m.home.keeper())
	check(d.act("goalie") and m.home.energy == 50.0 and d.hand.is_empty() and m.keeper_reach(m.home.keeper()) > reach * 1.5, "Giant gloves")
	check(m.keeper_reach(m.away.keeper()) < reach * 1.5, "his own keeper's only")
	give("giant")
	var man = m.home.players[5]
	var his = m.away.players[5]
	var odds := {}
	for q in m.home.players:
		odds[q] = m.steal_rate(q, his)
	d.act("giant")
	man = d.giant
	check(man != null and man.giant and is_equal_approx(m.steal_rate(man, his), odds[man] * 2.0), "Secret porridge: %s wins it twice as often" % man.display_name)
	d.running.giant = 0.001
	await until(func(): return d.giant == null, 3.0)
	check(d.giant == null and not man.giant, "and shrinks again")
	give("lights")
	d.act("lights")
	check(not m.referee_sees(m.referee.position), "Lights out: the referee sees nothing, even next to him")
	await physics_frame
	check(m._dark.visible, "and it's dark")
	d.running.clear()
	check(m.referee_sees(m.referee.position), "light again")
	give("envelope")
	d.act("envelope")
	check(m.bribed.has(m.home), "Brown envelope")
	m.bribed.clear()
	m._bribe_flag.clear()
	give("armband")
	m.ref_mood[m.home] = 0.0
	check(not d.act("armband"), "the captain has nothing to calm")
	m.ref_mood[m.home] = 80.0
	d.act("armband")
	check(m.ref_mood[m.home] <= 40.0 + 35.0, "the captain calms him")
	m.ref_mood[m.home] = 0.0
	give("banana")
	await until(func(): return m.state == 1, 20.0)
	m.ball.take(his)
	check(d.act("banana") and m.ball.holder != his, "Banana skin: he loses it")
	give("potato")
	m.ball.take(his)
	d.act("potato")
	m._potato_left = 0.01
	await until(func(): return m.ball.holder != his, 1.0)
	check(m.ball.holder != his, "Hot potato: it jumps off his foot")
	give("theatre")
	d.act("theatre")
	check(d.running.has("theatre"), "Theatre school")
	M.fouls_on = false
	check(d.why_not("theatre") != "", "but not with the fouls off")
	M.fouls_on = true
	var seen := false  # somebody notices, now and then
	for i in 200:
		d.running.clear()
		d.temper = 0.0
		give("lights")
		d.act("lights")
		seen = seen or d.temper > 0.0
	check(seen and m.ref_mood[m.home] > 0.0, "a trick that's seen angers the referee")


func _quarrels() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	var won := 0
	var lost := 0
	for i in 300:
		d.resting.clear()
		d.temper = 0.0
		d.favour = false
		m.ref_mood[m.home] = 0.0
		d.act("argue")
		won += int(d.favour)
		lost += int(m.ref_mood[m.home] > 0.0)
	check(won > 100 and lost > 80 and won + lost == 300, "arguing: %d times he listens, %d times he's angry" % [won, lost])
	d.favour = true
	var fouls: int = m.stats.counts[m.home].fouls
	m._call_foul(m.home.players[4], m.away.players[9], false)
	check(m.stats.counts[m.home].fouls == fouls and not d.favour and m.state == 1, "the next foul isn't given")
	d.resting.clear()
	d.temper = 0.0
	var other = m.dugouts[m.away]
	d.act("wind up")
	check(d.temper > 0.0 and other.temper > 0.0, "a row heats both managers")
	d.act("push")
	d.temper = 99.0
	d.resting.clear()
	d.act("wind up")
	check(d.in_stands and d.shouting.is_empty() and m.home.instruction("mentality") == 0.0, "sent to the stands, and his shouts with him")
	check(d.why_not("push") == "In the stands" and d.why_not("argue") == "In the stands", "nothing more to say there")
	check(d.items("tactics").any(func(i): return i.ready), "the tactics still work")
	m.half = 2
	await until(func(): return not d.in_stands, 3.0)
	check(not d.in_stands and d.why_not("push") == "", "back for the next half")


func _speed() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	var was: float = m.clock
	await physics_frame
	await physics_frame
	var step: float = (m.clock - was) / 2.0
	await press(KEY_EQUAL)
	await press(KEY_EQUAL)
	check(m.speed == 4 and Engine.time_scale == 4.0 and Engine.physics_ticks_per_second == 240, "+ twice: 4 times as fast")
	await until(func(): return m.state == 1, 20.0)
	await physics_frame
	was = m.clock
	await physics_frame
	check(is_equal_approx(m.clock - was, step) or m.state != 1, "with steps as long as before: %.4f" % (m.clock - was))
	await press(KEY_MINUS)
	check(m.speed == 2, "- : twice")
	m.free()
	m = null
	check(Engine.time_scale == 1.0 and Engine.physics_ticks_per_second == 60, "back to normal after the match")
	var runs := []
	for s in [1, 4]:
		seed(5)
		start()
		m.set_speed(s)
		var at := {}  # physics step of the clock -> where the ball and a striker are
		for i in 60 * 12:
			await physics_frame
			at[roundi(m.clock * 60.0)] = [m.ball.position, m.home.players[9].position]
		runs.append(at)
	var both: Array = runs[0].keys().filter(func(k): return runs[1].has(k))
	check(both.size() > 500 and both.all(func(k): return runs[0][k] == runs[1][k]), "the same match at 1 and at 4 times: %d steps alike" % both.size())


func _take_over() -> void:
	start()
	await until(func(): return m.state == 1, 5.0)
	await press(KEY_EQUAL)
	await press(KEY_T)
	check(not m.autoplay and m.speed == 1 and not m.manager_bar.open(), "T: he plays, at normal speed, the bar gone")
	await until(func(): return m.humans[0].controlled != null, 3.0)
	check(m.humans[0].controlled != null, "with a player of his own")
	await press(KEY_T)
	await physics_frame
	check(m.autoplay and m.humans[0].controlled == null and m.manager_bar.open()
		and m.home.players.all(func(p): return not p.controlled), "T again: back on the touchline")


func _text() -> void:
	M.view = M.View.TEXT
	start()
	await process_frame
	await process_frame
	check(m._match_text.visible and not m._banner.visible, "the match in words")
	m.set_speed(4)
	await until(func(): return m.commentary.log.size() >= 6, 90.0)
	print(m.commentary.log.slice(0, 6))
	check(m.commentary.log.size() >= 6, "the commentary keeps coming")
	await press(KEY_V)
	check(m.skimming(), "V: the highlights (manager_highlights_test)")
	await press(KEY_V)
	await physics_frame
	await process_frame
	check(M.view == M.View.PITCH and m.speed == 1 and not m._match_text.visible and m._banner.visible, "V: the pitch again")
