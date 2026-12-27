extends SceneTree
## The referee's judgement on fouls: advantage (the fouled side keeps the ball: play on, the
## card at the next stoppage; the offenders win it: back for the free kick), the late whistle
## (a man fouled behind his back still down when he looks), the warning before the card,
## repeat offenders dealt with harder, the last man's straight red, and the strictness option.
## godot --headless --path game -s res://tests/discipline_test.gd

const AWAY := Vector2(-5000, -5000)

var m: Node
var events := []


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	m.autoplay = true
	root.add_child(m)
	m.event.connect(func(kind, t): events.append("%s:%s" % [kind, t.short]))
	await create_timer(1.6).timeout
	m.chaos_actions.ai_enabled = false  # no specials knocking things about
	var ok: bool = m.chaos
	var c: Vector2 = Pitch.field_rect().get_center()
	var hacker = m.away.players[6]
	var victim = m.home.players[6]
	var mate = m.home.players[7]

	# advantage played: the ball runs on to a teammate, play goes on; the card at the stoppage
	await _play()
	_clear()
	_set_up_foul(hacker, victim, mate, c)
	m._foul(hacker, victim, false)
	hacker.position = AWAY  # out of it: nobody to win it back
	var adv: bool = events.has("advantage:BRU") and m.state == 1
	var meter_in_play: float = hacker.discipline
	await create_timer(m.ADVANTAGE_TIME + 0.3).timeout
	var played: bool = events.has("advantage played:BRU")
	m._award_restart("throw-in", m.home, Vector2(400, 0))
	print("advantage: %s, then %s; meter in play %.0f, after the throw-in %.0f" % [adv, played, meter_in_play, hacker.discipline])
	ok = ok and adv and played and meter_in_play == 0.0 and hacker.discipline > 0.0

	# advantage lost: the offenders win the ball, and he brings it back for the free kick
	await _play()
	_clear()
	_set_up_foul(hacker, victim, mate, c)
	m._foul(hacker, victim, false)
	var thief = m.away.players[7]
	thief.position = m.ball.position
	m.ball.take(thief)
	await physics_frame
	await physics_frame
	var back: bool = events.has("brought back:BRU") and events.has("free kick:BRU") and m.state != 1 \
		and m._restart_taker.team == m.home
	print("advantage lost: %s (%s)" % [back, events])
	ok = ok and back

	# a foul behind his back: he turns, the man is still down: a late whistle
	await _play()
	_clear()
	m.ball.release()
	m.referee.position = c + Vector2(Pitch.m(20.0), 0.0)
	m.referee_gaze = Vector2.RIGHT  # away from the centre spot
	victim.position = c
	m._foul(hacker, victim, false)
	var unseen: bool = events == ["unseen foul:AND"]
	m.referee_gaze = Vector2.LEFT  # back toward him
	await physics_frame
	await physics_frame
	var late: bool = events.has("late whistle:AND") and events.has("free kick:BRU")
	print("unseen %s, then he looks: late whistle %s (%s)" % [unseen, late, events])
	ok = ok and unseen and late

	# ... but not once the man's up again
	await _play()
	_clear()
	m.ball.release()
	m.referee.position = c + Vector2(Pitch.m(20.0), 0.0)
	m.referee_gaze = Vector2.RIGHT
	victim.position = c
	m._foul(hacker, victim, false)
	m._unseen.left = 0.0
	await physics_frame
	m.referee_gaze = Vector2.LEFT
	await physics_frame
	print("looks too late: %s" % [events])
	ok = ok and not events.has("late whistle:AND")

	# called over before the card: the first time past the warning mark, not again until booked
	await _play()
	_clear()
	var rough = m.away.players[8]
	rough.discipline = 50.0
	_seen_foul(rough, victim, c)
	var warned: bool = events.has("ref warning:AND")
	await _play()
	_clear()
	rough.discipline = 50.0
	rough.fouls = 0
	_seen_foul(rough, victim, c)
	print("warned at %.0f: %s; again before a booking: %s" % [50.0 + 30.0, warned, events.has("ref warning:AND")])
	ok = ok and warned and not events.has("ref warning:AND")

	# repeat offenders: each foul called before counts; a booked man fills slower
	var serial = m.away.players[5]
	var gains := []
	for i in 3:
		await _play()
		serial.discipline = 0.0
		serial.yellow = false
		_seen_foul(serial, victim, c)
		gains.append(serial.discipline)
	await _play()
	serial.discipline = 0.0
	serial.yellow = true
	serial.fouls = 0
	_seen_foul(serial, victim, c)
	print("calm referee, fouls from the front: %s; booked, first foul %.1f" % [gains, serial.discipline])
	ok = ok and gains[0] < gains[1] and gains[1] < gains[2] and serial.discipline < 30.0

	# the last man: through on goal, only the keeper to beat; a straight red often, not always
	var goal: Vector2 = m.away.goal_defended()
	var defender = m.away.players[2]
	var striker = m.home.players[9]
	for p in m.away.players:
		if p.role != "G":
			p.position = AWAY  # all of them upfield
	striker.position = goal + (c - goal).normalized() * Pitch.m(25.0)
	defender.position = striker.position + (c - goal).normalized() * Pitch.m(1.0)
	var through: bool = m.last_man(defender, striker)
	var cover = m.away.players[3]
	cover.position = goal + (c - goal).normalized() * Pitch.m(12.0)
	var covered: bool = m.last_man(defender, striker)
	cover.position = AWAY
	var reds := 0
	for i in 200:
		defender.sent_off = false
		defender.yellow = false
		defender.discipline = 0.0
		defender.position = striker.position + (c - goal).normalized() * Pitch.m(1.0)
		_clear()
		m._punish({"by": defender, "victim": striker, "from_behind": true, "spot": striker.position})
		if events.has("last man:AND"):
			reds += 1
	print("through on goal: last man %s, with a covering defender %s; straight red %d of 200" % [through, covered, reds])
	ok = ok and through and not covered and reds > 90 and reds < 150

	# a keeper sent off giving away a penalty: the bench keeper is on his line for it, one
	# forward fewer, before it's taken; and in a shoot-out too, with no substitution left for him
	await _play()
	_clear()
	var fouler = m.away.keeper()
	var before: int = m.away.players.filter(func(p): return not p.sent_off).size()
	m.away.pending.clear()
	m.award_penalty(m.home)
	m.book(fouler, true)
	for i in 5:
		await physics_frame
	var stand_in = m.away.keeper()
	var in_goal: bool = _in_goal(stand_in) and stand_in.entry.position == "GK"
	var men: int = m.away.players.filter(func(p): return not p.sent_off).size()
	print("keeper off for a penalty: %s (%s) in goal %s, %d men of %d, state %d" % [stand_in.display_name, stand_in.entry.position, in_goal, men, before, m.state])
	ok = ok and m.state == 3 and stand_in != fouler and in_goal and men == before - 1
	m.away.subs_left = 0
	m._start_shootout()
	m._state_left = 0.0
	m.book(stand_in, true)
	while m.state != 3 or m._penalty_taker.team != m.home:
		await physics_frame
	await physics_frame
	var outfielder = m.away.keeper()
	print("shoot-out, no substitutions: %s (%s) in goal %s" % [outfielder.display_name, outfielder.entry.position, _in_goal(outfielder)])
	ok = ok and _in_goal(outfielder) and outfielder.entry.position != "GK"
	m.shootout = {}
	m.state = 1

	# referee strictness: the meter fills 0.6x / 1.5x in Chaos; the Classic card odds the same
	var match_script: GDScript = m.get_script()
	var filled := []
	for level in 3:
		match_script.strictness = level
		hacker.discipline = 0.0
		hacker.fouls = 0
		hacker.yellow = false
		hacker.warned = true
		m.ref_mood.clear()
		m.offence(hacker, c, "foul", true)
		filled.append(hacker.discipline)
	match_script.chaos = false
	var yellows := []
	for level in [0, 2]:
		match_script.strictness = level
		var n := 0
		for i in 400:
			hacker.sent_off = false
			hacker.yellow = false
			hacker.fouls = 0
			hacker.position = c
			_clear()
			m._punish({"by": hacker, "victim": victim, "from_behind": false, "spot": c})
			if events.has("yellow card:AND"):
				n += 1
		yellows.append(n)
	match_script.chaos = true
	match_script.strictness = 1
	hacker.sent_off = false
	hacker.yellow = false
	print("strictness: one foul fills the meter %s (lenient, normal, strict); Classic yellows of 400 lenient %d, strict %d" % [filled, yellows[0], yellows[1]])
	ok = ok and is_equal_approx(filled[0], filled[1] * 0.6) and is_equal_approx(filled[2], filled[1] * 1.5) \
		and yellows[1] > yellows[0] * 1.6

	# a second foul with advantage while the first one's is on: both are judged at the stoppage
	var other = m.away.players[4]
	await _play()
	_clear()
	hacker.fouls = 0
	other.fouls = 0
	for by in [hacker, other]:
		_set_up_foul(by, victim, mate, c)
		m._foul(by, victim, false)
	var advantages: int = events.count("advantage:BRU")
	m._award_restart("throw-in", m.home, Vector2(400, 0))
	print("advantage %d times running: fouls judged at the stoppage %d and %d" % [advantages, hacker.fouls, other.fouls])
	ok = ok and advantages == 2 and hacker.fouls == 1 and other.fouls == 1

	# a penalty ends an advantage: that foul is judged now, and not brought back once the keeper has the ball
	await _play()
	_clear()
	hacker.fouls = 0
	_set_up_foul(hacker, victim, mate, c)
	m._foul(hacker, victim, false)
	m.award_penalty(m.home)
	var judged: int = hacker.fouls
	while m.state == 3:
		await physics_frame
	m.ball.stop_at(m.away.keeper().position)
	m.ball.take(m.away.keeper())
	await physics_frame
	await physics_frame
	print("a penalty during an advantage: judged %d, brought back after it %s" % [judged, events.has("brought back:BRU")])
	ok = ok and judged == 1 and not events.has("brought back:BRU")

	# the match ends with a card held back: it's shown, a human's man's too (no time left for "Sorry, ref!")
	var late_man = m.home.players[5]
	match_script.knockout = false
	m.autoplay = false
	for ending in [["full time", 1, 2], ["golden goal", 2, 3], ["shoot-out", 1, 4]]:  # what, the state before it, the half
		_clear()
		m.state = ending[1]
		m.half = ending[2]
		late_man.sent_off = false
		late_man.yellow = false
		late_man.discipline = m.DISCIPLINE_FULL
		m._late_cards.append({"by": late_man, "victim": m.away.players[8], "from_behind": false, "spot": c, "left": 0.0})
		if ending[0] == "golden goal":
			m._full_time("GOLDEN GOAL")
		else:
			m._end_half()
		var shown: Array = events.filter(func(e): return "card:" in e)
		print("%s with a card held back: state %d, %s" % [ending[0], m.state, shown])
		ok = ok and shown.size() == 1 and m.state == (7 if ending[0] == "shoot-out" else 6)

	print("DISCIPLINE TEST PASSED" if ok else "DISCIPLINE TEST FAILED")
	quit(0 if ok else 1)


## `victim` on the ball at `at` facing their goal, `mate` 3 m ahead of him, the rest of both
## sides out of the way; the referee next to it, calm.
func _set_up_foul(hacker, victim, mate, at: Vector2) -> void:
	for t in [m.home, m.away]:
		for p in t.players:
			if p.role != "G" and p != hacker and p != victim:
				p.position = AWAY
	victim.position = at
	victim.facing = root.get_node("Anims").facing_from(Vector2(m.home.side, 0.0))
	mate.position = at + Vector2(m.home.side * Pitch.m(3.0), 0.0)
	hacker.position = at - Vector2(m.home.side * Pitch.m(1.0), 0.0)
	hacker.discipline = 0.0
	m.ball.stop_at(victim.feet_front())
	m.ball.take(victim)
	m.referee.position = at + Vector2(0.0, Pitch.m(4.0))
	m.ref_mood.clear()


## A foul the referee sees, with no advantage to play.
func _seen_foul(by, victim, at: Vector2) -> void:
	m.ball.release()
	m.ref_mood.clear()
	m.referee.position = at + Vector2(0.0, Pitch.m(4.0))
	victim.position = at
	m._foul(by, victim, false)


## On the pitch, on his goal line, in the keeper's role.
func _in_goal(p) -> bool:
	return not p.sent_off and p.visible and p.role == "G" and p.position.distance_to(p.team.goal_defended()) < Pitch.m(2.0)


func _clear() -> void:
	events.clear()
	m._late_cards.clear()
	m._advantage = {}
	m._unseen = {}


func _play() -> void:
	while m.state != 1:
		await physics_frame
	await physics_frame
