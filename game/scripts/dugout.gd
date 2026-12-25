class_name Dugout
extends RefCounted
## One side's manager in a manager match (Match.managed): what he can do from the touchline, for
## the human (ManagerBar) and the CPU's side alike. Shouts nudge the team instructions for a
## while; calls ask for a special, done by whoever can as soon as the play suits it; dirty tricks
## are cards, dealt through the match and paid from the energy bar; and there's the row with the
## referee and the other manager. His temper pays for that: full, he's sent to the stands, with no
## shouts, calls or tricks for the rest of the half. Classic football has only the shouts.
## Times are in match minutes, so a longer match has longer ones.

const TABS := {"shouts": "Shouts", "specials": "Specials", "tricks": "Dirty tricks", "tactics": "Tactics", "talk": "Half-time talk"}
const SHOUTS := {  # changes: steps on Team.INSTRUCTIONS
	"push": {"name": "Push up", "does": "Everyone further forward", "changes": {"mentality": 1.0}},
	"hold": {"name": "Hold the lead", "does": "Stay back and take your time", "changes": {"mentality": -1.0, "tempo": -1.0}},
	"wide": {"name": "Get it wide", "does": "Use the whole width, with longer passes", "changes": {"width": 1.0, "passing": 1.0}},
	"middle": {"name": "Through the middle", "does": "Close together, with short passes", "changes": {"width": -1.0, "passing": -1.0}},
	"press": {"name": "Press them", "does": "Two men on the ball, everywhere", "changes": {"pressing": 2.0}},
	"calm": {"name": "Calm down", "does": "Careful tackles: for when the referee is angry", "changes": {"tackling": -1.0}},
}
const SHOUT_LASTS := 15.0
const SHOUT_REST := 10.0  # after it has worn off
const SHOUTS_AT_ONCE := 2  # one more replaces the oldest
const CALLS := {
	"fireball": {"name": "Fireball", "does": "The next man near goal lets fly"},
	"thunder": {"name": "Thunder strike", "does": "The next man near goal hits it with everything"},
	"stepover": {"name": "Stepover", "does": "The next man on the ball freezes his opponent"},
	"cyclone": {"name": "Cyclone scissor", "does": "An overhead kick at the next high ball near goal"},
	"grapple": {"name": "Grapple", "does": "A defender grabs their man on the ball"},
	"keeper": {"name": "Save it!", "does": "The keeper punches the next ball that comes at him"},
}
const TALKS := {
	"kind": {"name": "Kind words", "does": "They rest properly: fresher legs for the second half"},
	"rant": {"name": "Throw the teacups", "does": "They come out pressing and tackling hard. It costs you some temper"},
	"fans": {"name": "Do it for the fans", "does": "A segment of energy, at once"},
}
const KIND_REST := 0.08  # condition
const RANT_LASTS := 15.0
const RANT := {"pressing": 1.0, "tackling": 1.0, "tempo": 0.5}
const CALL_WAITS := 20.0  # seconds of play for the moment to come; nothing's been paid if it doesn't
const CALL_RANGE_M := 28.0  # from goal, for the calls that go at it
const TRICKS := {  # lasts: match minutes, 0 at once. seen: the odds an official notices
	"envelope": {"name": "Brown envelope", "does": "The referee leans your way. The linesman may see it: penalty!", "cost": 50, "lasts": 0.0, "seen": 0.0},
	"theatre": {"name": "Theatre school", "does": "Your players throw themselves down for free kicks", "cost": 25, "lasts": 15.0, "seen": 0.0},
	"armband": {"name": "Captain's word", "does": "The captain calms the referee, from wherever he is", "cost": 25, "lasts": 0.0, "seen": 0.0},
	"giant": {"name": "Secret porridge", "does": "Your best man grows, and wins the ball twice as often", "cost": 50, "lasts": 12.0, "seen": 0.2},
	"potato": {"name": "Hot potato", "does": "The ball burns their feet: 3 seconds each", "cost": 50, "lasts": 8.0, "seen": 0.25},
	"goalie": {"name": "Giant gloves", "does": "Your keeper reaches twice as far", "cost": 50, "lasts": 12.0, "seen": 0.25},
	"banana": {"name": "Banana skin", "does": "Their man on the ball slips", "cost": 25, "lasts": 0.0, "seen": 0.25},
	"lights": {"name": "Lights out", "does": "In the dark the referee sees nothing at all", "cost": 25, "lasts": 5.0, "seen": 0.2},
}
const HAND := 3
const DEAL_EVERY := 15.0
const SEEN_MOOD := 35.0  # the referee's anger over a trick that's seen ...
const SEEN_TEMPER := 25.0  # ... and the manager's own
const QUARRELS := {
	"argue": {"name": "Argue with the ref", "does": "The next foul may go your way. Or he gets angry, and so do you"},
	"wind up": {"name": "Wind up their boss", "does": "He loses his temper. You lose some of yours"},
}
const QUARREL_REST := 8.0
const TEMPER_FULL := 100.0
const TEMPER_COOL := 1.0  # a match minute
const TEMPER_BACK := 40.0  # what's left of it when he's allowed back
const THEATRE_CHANCE := 0.15  # every half second, for a man who can go down
const BANANA_SLIP := 1.3  # seconds
const CPU_LOOK := 2.0  # match minutes between two looks of a CPU manager at what he could do

var team: Team
var cpu: bool
var hand: Array[String] = []  # TRICKS he holds
var shouting := {}  # shout -> minutes it still works, oldest first
var resting := {}  # shout or row -> minutes before it can be used again
var running := {}  # a trick that lasts -> minutes left
var call_id := ""  # the special he has called for
var call_left := 0.0
var temper := 0.0
var in_stands := false
var favour := false  # he talked the referee round: his side's next foul isn't given
var talk_due := false  # half-time: he still has to say something
var giant: Footballer
var done: Array[String] = []  # everything he did, for tests
var _m: Match
var _next_deal := 0.0
var _half := 1
var _next_look := CPU_LOOK
var _theatre_left := 0.0


func _init(m: Match, t: Team, is_cpu: bool) -> void:
	_m = m
	team = t
	cpu = is_cpu


## Every tick of open play.
func tick(delta: float) -> void:
	var minutes := delta / _m.half_seconds * 45.0
	if _m.half != _half:
		_half = _m.half
		if in_stands:
			in_stands = false
			temper = TEMPER_BACK
	temper = maxf(0.0, temper - TEMPER_COOL * minutes)
	for list: Dictionary in [shouting, resting, running]:
		for id in list.keys():
			list[id] -= minutes
			if list[id] <= 0.0:
				list.erase(id)
				_over(id, list)
	if Match.chaos:
		if _m.minute() >= _next_deal:
			_next_deal += DEAL_EVERY
			deal()
		if call_id != "":
			_carry_out(delta)
		_theatre(delta)
	if cpu and _m.minute() >= _next_look:
		_next_look = _m.minute() + CPU_LOOK
		_cpu_looks()


func _over(id: String, list: Dictionary) -> void:
	if list == shouting:
		resting[id] = SHOUT_REST
		_nudge()
	elif id == "rant":
		_nudge()
	elif list == running and id == "giant" and giant:
		giant.giant = false
		giant = null


## The next card, one he hasn't got; none while his hand is full.
func deal(id := "") -> void:
	var deck := TRICKS.keys().filter(func(c): return not c in hand and (c != "theatre" or Match.fouls_on))
	if hand.size() < HAND and not deck.is_empty():
		hand.append(id if id != "" else deck[randi() % deck.size()])


## The tabs of the bar he has now.
func tabs() -> Array:
	if talk_due:
		return ["talk", "tactics"]
	return ["shouts", "specials", "tricks", "tactics"] if Match.chaos else ["shouts", "tactics"]


## What's on `row` now: [{id, name, does, note, ready, on}]; note is its cost or why it can't be
## done, `on` how much is left of it (0-1) while it works.
func items(row: String) -> Array:
	var out := []
	match row:
		"shouts":
			for id in SHOUTS:
				out.append(_item(id, SHOUTS[id], "", shouting.get(id, 0.0) / SHOUT_LASTS, why_not(id)))
		"specials":
			for id in CALLS:
				out.append(_item(id, CALLS[id], "%d energy" % cost(id), call_left / CALL_WAITS if id == call_id else 0.0, why_not(id)))
		"tricks":
			for id in hand:
				out.append(_item(id, TRICKS[id], "%d energy" % TRICKS[id].cost, 0.0, why_not(id)))
			for id in QUARRELS:
				out.append(_item(id, QUARRELS[id], "", 0.0, why_not(id)))
		"tactics":
			for i in team.tactics.size():
				var why := "In use" if i == team.tactic else "Wait" if team.tactic_left > 0.0 else ""
				out.append(_item(str(i), {"name": Team.TACTICS[i].capitalize(), "does": "%s, from the next stoppage" % team.tactics[i].formation}, "", 0.0, why))
			out.append(_item("subs", {"name": "Substitutions", "does": "Who goes off, who comes on"}, "", 0.0, ""))
			out[-1].note = "%d left" % maxi(team.subs_left - team.pending.size(), 0)
			var told := team.players.filter(func(p): return p.job != "normal" or AI.can_mark(p)).size()
			out.append(_item("jobs", {"name": "Player jobs", "does": "Who gets forward, who stays back, who marks whom"},
				"%d set" % told if told > 0 else "", 0.0, ""))
		"talk":
			for id in TALKS:
				if id != "fans" or Match.chaos:
					out.append(_item(id, TALKS[id], "", 0.0, why_not(id)))
	return out


func _item(id: String, what: Dictionary, note: String, on: float, why: String) -> Dictionary:
	return {"id": id, "name": what.name, "does": what.does, "ready": why == "", "on": on, "note": why if why != "" else note}


## Energy a called special takes.
static func cost(id: String) -> float:
	return Supers.cost(id) if Supers.LIST.has(id) else float(ChaosActions.MOVES["fist" if id == "keeper" else id].cost)


## Why `id` (a shout, call, trick or row) can't be done now, or "".
func why_not(id: String) -> String:
	if TALKS.has(id):
		return "" if talk_due else "At half-time"
	if _m.state in [Match.State.HALF_TIME, Match.State.SHOOTOUT, Match.State.FULL_TIME]:
		return "Not now"
	if in_stands:
		return "In the stands"
	if SHOUTS.has(id):
		return "Working" if shouting.has(id) else "Wait %d min" % ceili(resting[id]) if resting.has(id) else ""
	if not Match.chaos:
		return "Chaos only"
	if QUARRELS.has(id):
		if id == "wind up" and _other().in_stands:
			return "He's in the stands"
		return "Wait %d min" % ceili(resting[id]) if resting.has(id) else ""
	if CALLS.has(id):
		return "Waiting" if id == call_id else "%d energy" % cost(id) if team.energy < cost(id) else ""
	if not id in hand:
		return "Not in your hand"
	if running.has(id):
		return "Still working"
	if team.energy < TRICKS[id].cost:
		return "%d energy" % TRICKS[id].cost
	match id:
		"envelope": return "He has been paid" if _m.bribed.has(team) else ""
		"armband": return "He isn't angry" if _m.ref_mood.get(team, 0.0) <= 0.0 else ""
		"theatre": return "" if Match.fouls_on else "Fouls are off"
		"banana": return "" if _slipper() else "They need the ball"
	return ""


## Does `id`; false when it can't be done.
func act(id: String) -> bool:
	if why_not(id) != "":
		return false
	done.append(id)
	if TALKS.has(id):
		_talk(id)
	elif SHOUTS.has(id):
		if shouting.size() >= SHOUTS_AT_ONCE:
			var oldest: String = shouting.keys()[0]
			shouting.erase(oldest)
			resting[oldest] = SHOUT_REST
		shouting[id] = SHOUT_LASTS
		_nudge()
		if cpu:  # his own he sees on the bar
			_m.flash("%s: \"%s!\"" % [team.short, SHOUTS[id].name.trim_suffix("!").to_upper()], 1.4)
		_m.event.emit("shout", team)
	elif CALLS.has(id):
		call_id = id
		call_left = CALL_WAITS
		_m.flash("%s CALL: %s" % [team.short, CALLS[id].name.to_upper()], 1.2)
	elif id == "argue":
		_argue()
	elif id == "wind up":
		_wind_up()
	else:
		_play(id)
	return true


## The shouts he has going, summed, for Team.instruction(); half of it for a side that doesn't
## understand him, all of it for a clever one.
func _nudge() -> void:
	var men := team.players.filter(func(p): return p.role != "G" and not p.sent_off)
	var heard := 0.5
	for p in men:
		heard += 0.5 * AI.decisions(p) / men.size()
	team.nudges = {}
	for changes: Dictionary in shouting.keys().map(func(id): return SHOUTS[id].changes) + ([RANT] if running.has("rant") else []):
		for key in changes:
			team.nudges[key] = team.nudges.get(key, 0.0) + changes[key] * heard


## Half-time (Match._end_half): the match waits for the human's talk, a CPU manager says something at once.
func half_time() -> void:
	call_id = ""
	talk_due = true
	if cpu:
		act(["kind", "rant", "fans" if Match.chaos else "kind"][randi() % 3])


func _talk(id: String) -> void:
	talk_due = false
	match id:
		"kind":
			for p in team.players:
				p.condition = minf(1.0, p.condition + KIND_REST)
		"rant":
			running.rant = RANT_LASTS
			_nudge()
			temper += 20.0
		"fans": team.gain(Supers.SEGMENT)
	if not cpu:
		_m.flash(TALKS[id].name.to_upper(), 1.5)
	_m.event.emit("team talk." + id, team)


## The called special, once somebody can do it.
func _carry_out(delta: float) -> void:
	call_left -= delta
	var id := call_id
	var b := _m.ball
	var goal := team.goal_attacked()
	var near := b.position.distance_to(goal) < Pitch.m(CALL_RANGE_M)
	var did := false
	if id in ["fireball", "thunder"]:
		if near and b.holder and b.holder.team == team and b.holder.role != "G":
			did = _m.try_super(b.holder, id, goal + Vector2(0.0, randf_range(-0.7, 0.7) * Match.GOAL_HALF_WIDTH))
	elif id == "keeper":
		if _m.chaos_actions.keeper_threatened(team):
			var k := team.keeper()
			did = _m.chaos_actions.start(k, "fist" if b.z > 12.0 else "palm", b.position - k.position)
	elif id != "cyclone" or near:
		for p in team.players:
			if p.role != "G" and _m.chaos_actions.start(p, id, goal - p.position):
				did = true
				break
	if did:
		call_id = ""
	elif call_left <= 0.0:
		call_id = ""
		_m.flash("NO CHANCE FOR IT: %s" % CALLS[id].name.to_upper(), 1.0)


## `p` is about to shoot (AI): with the super-shot his manager called for, if he did.
func shoot(p: Footballer, target: Vector2) -> bool:
	if not Supers.LIST.has(call_id) or not _m.try_super(p, call_id, target):
		return false
	call_id = ""
	return true


func _play(id: String) -> void:
	var trick: Dictionary = TRICKS[id]
	hand.erase(id)
	team.energy -= trick.cost
	_m.flash("%s\n%s" % [team.short, trick.name.to_upper()], 1.6)
	if trick.lasts > 0.0:
		running[id] = trick.lasts
	var who: Footballer = null
	match id:
		"envelope": _m.bribe(team)
		"armband": _m.calm_referee(team)
		"giant":
			for p in team.players:
				if p.role != "G" and not p.sent_off and (who == null or p.entry.get("overall", 0) > who.entry.get("overall", 0)):
					who = p
			giant = who
			if giant:
				giant.giant = true
		"goalie": who = team.keeper()
		"banana":
			who = _slipper()
			if _m.chaos_actions.stun(who, BANANA_SLIP) and _m.ball.holder == who:
				_m.ball.release()
	var kind := "trick." + id
	_m.detail = {"kind": kind, "p1": who} if who else {}
	_m.event.emit(kind, team)
	if randf() < trick.seen:
		_m.ref_mood[team] = minf(Match.MOOD_FULL, _m.ref_mood.get(team, 0.0) + SEEN_MOOD)
		_m.flash("%s\nTHE LINESMAN SAW THAT!" % trick.name.to_upper(), 1.8)
		_m.event.emit("trick seen", team)
		_heat(SEEN_TEMPER)


## Their man on the ball, for the banana skin.
func _slipper() -> Footballer:
	var h := _m.ball.holder
	return h if h and _m.state == Match.State.PLAY and h.team != team and h.role != "G" else null


## Theatre school: whoever has the ball near an opponent, in their half, goes down now and then.
func _theatre(delta: float) -> void:
	if not running.has("theatre"):
		return
	_theatre_left -= delta
	if _theatre_left > 0.0:
		return
	_theatre_left = 0.5
	var p := _m.ball.holder
	if p and p.team == team and p.role != "G" and _m.referee_sees(p.position) \
			and (p.position.x - Pitch.field_rect().get_center().x) * team.side > 0.0 and randf() < THEATRE_CHANCE:
		_m.chaos_actions.start(p, "dive", Vector2.ZERO, true)


func _argue() -> void:
	resting.argue = QUARREL_REST
	if randf() < argue_odds():
		favour = true
		_m.flash("THE REF LISTENS TO %s" % team.short, 1.6)
		_m.event.emit("manager argues", team)
		_heat(15.0)
	else:
		_m.ref_mood[team] = minf(Match.MOOD_FULL, _m.ref_mood.get(team, 0.0) + Match.DISSENT)
		_m.flash("THE REF HAS HEARD ENOUGH FROM %s" % team.short, 1.6)
		_m.event.emit("manager argues.lost", team)
		_heat(35.0)


## The angrier the referee already is, the less he listens.
func argue_odds() -> float:
	return 0.55 * (1.0 - 0.8 * _m.ref_mood.get(team, 0.0) / Match.MOOD_FULL)


func _wind_up() -> void:
	resting["wind up"] = QUARREL_REST
	_m.flash("%s AND %s:\nROW ON THE TOUCHLINE!" % [team.short, _other().team.short], 1.8)
	_m.event.emit("managers row", team)
	_heat(randf_range(10.0, 30.0))
	_other()._heat(randf_range(20.0, 45.0))


func _heat(amount: float) -> void:
	temper += amount
	if temper < TEMPER_FULL or in_stands:
		return
	temper = TEMPER_FULL
	in_stands = true
	favour = false
	call_id = ""
	shouting.clear()
	_nudge()
	_m.play_sfx("whistle")
	_m.flash("%s MANAGER\nSENT TO THE STANDS!" % team.short, 2.5)
	_m.event.emit("manager sent off", team)


func _other() -> Dugout:
	return _m.dugouts[_m.opponent(team)]


## The CPU's manager: pushes up when behind late on, holds a late lead, plays a card when he can
## pay for it and it's any use, and sometimes just has a go at somebody.
func _cpu_looks() -> void:
	var lead: int = team.score - _m.opponent(team).score
	if _m.minute() >= 70.0 and lead < 0:
		act("push")
	elif _m.minute() >= 80.0 and lead > 0:
		act("hold")
	if not Match.chaos:
		return
	for id in hand.duplicate():
		var useful: bool = _m.ref_mood.get(team, 0.0) > 50.0 if id == "armband" else true
		if useful and randf() < 0.35 and act(id):
			return
	if randf() < 0.06:
		act("argue")
	elif randf() < 0.06:
		act("wind up")
