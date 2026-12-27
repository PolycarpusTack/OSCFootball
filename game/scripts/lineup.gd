class_name Lineup
extends RefCounted
## A club's team sheet: the starting XI, one player per slot of its formation (Team.FORMATIONS),
## and a bench of seven, as EA player ids from data/squads.json, and the Team Instructions. Picked on the team management
## screen, saved per club in user://lineups.json, and handed to the match through Match's static
## vars (the match itself never reads the save, so tests always play the default XI).

const SQUADS := "res://data/squads.json"
const SAVE := "user://lineups.json"
const BENCH := 7

static var path := SAVE  # tests point it elsewhere
## Squad positions that suit a slot almost as well as its own (CM3 rates every player for every
## position; EA gives one position, so this stands in for the rest).
const GOOD_FIT := {
	"GK": [],
	"RB": ["RM", "CB"], "LB": ["LM", "CB"], "CB": ["CDM", "RB", "LB"],
	"RWB": ["RB", "RM", "RW"], "LWB": ["LB", "LM", "LW"],
	"CDM": ["CM", "CB"], "CM": ["CDM", "CAM"], "CAM": ["CM", "ST"],
	"RM": ["RW", "RB", "CM"], "LM": ["LW", "LB", "CM"], "RW": ["RM", "ST"], "LW": ["LM", "ST"],
	"ST": ["CAM", "RW", "LW"],
}


## The Tactic Slots' defaults after the first (the sheet's own): ALL OUT's formation outdoors, and
## the instructions that differ from normal.
const TACTIC_DEFAULTS := [
	{},
	{"instructions": {"mentality": "attacking", "tempo": "fast", "pressing": "high", "shooting": "on sight"}},
	{"instructions": {"mentality": "defensive", "width": "narrow", "line": "deep", "pressing": "stand off", "tempo": "slow"}},
	{"formation": "4-3-3", "instructions": {"mentality": "attacking", "width": "wide", "line": "high", "passing": "direct",
		"tempo": "fast", "pressing": "high", "shooting": "on sight"}},
]


## No data/squads.json: the players are PlaceholderSquads'.
static func made_up() -> bool:
	return not FileAccess.file_exists(SQUADS)


## Every club's squad (data/squads.json); without that file, made-up players.
static func squads() -> Dictionary:
	if made_up():
		return PlaceholderSquads.all()
	var data = JSON.parse_string(FileAccess.get_file_as_string(SQUADS))
	return tell_apart(data) if data is Dictionary else {}


## Players of one club with the same name go by their full names: bans, injuries, goals and cards are
## kept by name. (WikidataNames sees to it for the made-up players.)
static func tell_apart(squads: Dictionary) -> Dictionary:
	for club in squads:
		var count := {}
		for e in squads[club]:
			count[e.name] = count.get(e.name, 0) + 1
		for e in squads[club]:
			if count[e.name] > 1:
				e.name = e.full_name
	return squads


## How well a player listed at `pos` suits a slot played at `slot_pos`, 0..1. Only keepers keep
## goal, and keepers play nowhere else.
static func fit(pos: String, slot_pos: String) -> float:
	if pos == slot_pos:
		return 1.0
	if pos == "GK" or slot_pos == "GK":
		return 0.0
	return 0.85 if pos in GOOD_FIT.get(slot_pos, []) else 0.6


## The sheet a club starts with: for the default formation the squad file's own first eleven
## (data/squads.json lists the best 4-4-2 first), otherwise the best fit slot by slot; the bench
## the best keeper left plus the six best others.
static func auto_pick(squad: Array, formation: String) -> Dictionary:
	var xi: Array = []
	if formation == Team.DEFAULT_FORMATION and squad.size() >= 11:
		for i in 11:
			xi.append(int(squad[i].id))
	else:
		xi = _fill(squad, formation, [])
	return {"xi": xi, "bench": _best_bench(squad, xi)}


## The same eleven moved to the slots of another formation, each to where he fits best.
static func refit(squad: Array, xi: Array, formation: String) -> Array:
	var eleven := squad.filter(func(e): return int(e.id) in xi)
	return _fill(eleven, formation, [])


## `sheet` checked against the squad: as given when every id is there. Players who aren't
## (suspended, injured, or gone in a newer squads.json) are replaced one for one, everybody else
## stays in his slot: on the pitch by the man who suits the slot best, from the bench when it has
## one for it; on the bench by the best of the rest. A sheet that isn't one, or of which nobody
## is left, gives a fresh auto_pick.
static func checked(squad: Array, formation: String, sheet: Dictionary) -> Dictionary:
	var by_id := {}
	for e in squad:
		by_id[int(e.id)] = e
	var xi: Array = sheet.get("xi", []).map(func(id): return int(id))
	var bench: Array = sheet.get("bench", []).map(func(id): return int(id))
	var unique := {}
	for id in xi + bench:
		unique[id] = true
	if xi.size() != 11 or bench.size() > BENCH or unique.size() != xi.size() + bench.size() \
			or not xi.any(func(id): return by_id.has(id)):
		return auto_pick(squad, formation)
	var slots: Array = Team.slots_of(formation)
	var places := bench.size()
	bench = bench.filter(func(id): return by_id.has(id))
	for i in xi.size():
		if by_id.has(xi[i]):
			continue
		var pos: String = slots[i].pos
		var reserves := squad.filter(func(e): return not int(e.id) in xi)
		var man := _best_for(reserves.filter(func(e): return int(e.id) in bench), pos)
		if man.is_empty():  # nobody on the bench can play there: a keeper
			man = _best_for(reserves, pos)
		if man.is_empty():  # no keeper left at all: the reserve who's missed least
			for e in reserves:
				if man.is_empty() or e.overall < man.overall:
					man = e
		if man.is_empty():
			return auto_pick(squad, formation)
		xi[i] = int(man.id)
		bench.erase(xi[i])
	var rest := _best_bench(squad.filter(func(e): return not int(e.id) in bench), xi)
	if bench.any(func(id): return by_id[id].position == "GK"):  # one keeper on the bench will do
		rest = rest.filter(func(id): return by_id[id].position != "GK")
	bench.append_array(rest.slice(0, maxi(0, places - bench.size())))
	return {"xi": xi, "bench": bench}


## The one of `men` who suits a slot at `pos` best (overall rating times fit); {} when none can.
static func _best_for(men: Array, pos: String) -> Dictionary:
	var best := {}
	var best_score := 0.0
	for e in men:
		var score: float = float(e.overall) * fit(e.position, pos)
		if score > best_score:
			best = e
			best_score = score
	return best


## The formation saved with a sheet, or the default one when it has none (or not one there is).
static func formation_of(sheet: Dictionary) -> String:
	var f := str(sheet.get("formation", ""))
	return f if Team.FORMATIONS.has(f) else Team.DEFAULT_FORMATION


## The squad entries for `ids`, in that order.
static func entries(squad: Array, ids: Array) -> Array:
	var by_id := {}
	for e in squad:
		by_id[int(e.id)] = e
	return ids.map(func(id): return by_id[int(id)])


## The sheet's 4 Tactic Slots (Team.TACTICS), checked: {"formation", "instructions"} each. The
## first is the sheet's own `formation` and instructions; the others as saved, or their defaults
## (TACTIC_DEFAULTS) where missing or not valid. A formation must be of the same kind as
## `formation` (outdoor or indoor).
static func tactics(sheet: Dictionary, formation: String) -> Array:
	var kind: Dictionary = Team.FORMATIONS if Team.FORMATIONS.has(formation) else Team.INDOOR_FORMATIONS
	var saved: Array = sheet.get("tactics", []) if sheet.get("tactics") is Array else []
	var out := []
	for i in Team.TACTICS.size():
		var given: Dictionary = saved[i] if i < saved.size() and saved[i] is Dictionary else {}
		var fallback: Dictionary = TACTIC_DEFAULTS[i]
		var f: String = str(given.get("formation", ""))
		if not kind.has(f):
			f = fallback.get("formation", formation) if kind.has(fallback.get("formation", "")) else formation
		var levels = sheet.get("instructions", {}) if i == 0 else given.get("instructions", fallback.get("instructions", {}))
		out.append({"formation": formation if i == 0 else f,
			"instructions": Team.checked_instructions(levels if levels is Dictionary else {})})
	return out


## The saved sheet for `club`: {"formation", "xi", "bench"}, or {} when there is none.
static func load_saved(club: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get(club, {}) if data is Dictionary else {}


static func save(club: String, formation: String, sheet: Dictionary) -> void:
	var data := {}
	if FileAccess.file_exists(path):
		var old = JSON.parse_string(FileAccess.get_file_as_string(path))
		if old is Dictionary:
			data = old
	data[club] = {"formation": formation, "xi": sheet.xi, "bench": sheet.bench, "instructions": sheet.get("instructions", {}),
		"tactics": sheet.get("tactics", []), "jobs": sheet.get("jobs", {})}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))


## No sheet for `club` any more: the default one.
static func forget(club: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.erase(club):
		FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data, "\t"))


## Slot by slot (keeper first, then in slot order), the unused player who suits it best:
## overall rating times fit.
static func _fill(squad: Array, formation: String, taken: Array) -> Array:
	var used := taken.duplicate()
	var xi: Array = []
	for slot in Team.slots_of(formation):
		var best = null
		var best_score := -1.0
		for e in squad:
			if int(e.id) in used:
				continue
			var score: float = float(e.overall) * fit(e.position, slot.pos)
			if score > best_score:
				best = e
				best_score = score
		if best == null:
			break
		xi.append(int(best.id))
		used.append(int(best.id))
	return xi


static func _best_bench(squad: Array, xi: Array) -> Array:
	var rest := squad.filter(func(e): return not int(e.id) in xi)
	rest.sort_custom(func(a, b): return a.overall > b.overall)
	var bench: Array = []
	for e in rest:
		if e.position == "GK":
			bench.append(int(e.id))
			break
	for e in rest:
		if bench.size() >= BENCH:
			break
		if e.position != "GK" and not int(e.id) in bench:
			bench.append(int(e.id))
	return bench
