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


static func squads() -> Dictionary:
	if not FileAccess.file_exists(SQUADS):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(SQUADS))
	return data if data is Dictionary else {}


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
## the best keeper left plus the six best others. `out`: the names of players who can't play
## (suspended, injured).
static func auto_pick(squad: Array, formation: String, out := []) -> Dictionary:
	var can_play := squad.filter(func(e): return not e.name in out)
	var xi: Array = []
	if formation == Team.DEFAULT_FORMATION and squad.size() >= 11:
		for i in 11:
			xi.append(int(squad[i].id))
		xi = _replace(squad, formation, xi, [], out)
	else:
		xi = _fill(can_play, formation, [])
	return {"xi": xi, "bench": _best_bench(can_play, xi)}


## The same eleven moved to the slots of another formation, each to where he fits best.
static func refit(squad: Array, xi: Array, formation: String) -> Array:
	var eleven := squad.filter(func(e): return int(e.id) in xi)
	return _fill(eleven, formation, [])


## `sheet` checked against the squad (it may be from an older squads.json): the XI and bench as
## given when every id is still there, else a fresh auto_pick. The players named in `out` can't
## play: each is replaced in his own slot, and the bench filled up again.
static func checked(squad: Array, formation: String, sheet: Dictionary, out := []) -> Dictionary:
	var ids := squad.map(func(e): return int(e.id))
	var xi: Array = sheet.get("xi", [])
	var bench: Array = sheet.get("bench", [])
	var all := xi + bench
	var unique := {}
	for id in all:
		unique[int(id)] = true
	if xi.size() != 11 or bench.size() > BENCH or unique.size() != all.size() \
			or not all.all(func(id): return int(id) in ids):
		return auto_pick(squad, formation, out)
	xi = xi.map(func(id): return int(id))
	bench = bench.map(func(id): return int(id))
	if out.is_empty():
		return {"xi": xi, "bench": bench}
	var can_play := squad.filter(func(e): return not e.name in out)
	xi = _replace(squad, formation, xi, bench, out)
	var left: Array = can_play.map(func(e): return int(e.id)).filter(func(id): return id in bench and not id in xi)
	var keeper: bool = entries(squad, left).any(func(e): return e.position == "GK")
	for e in entries(squad, _best_bench(can_play, xi + left)):
		if left.size() < bench.size() and not (keeper and e.position == "GK"):
			left.append(int(e.id))
	return {"xi": xi, "bench": left}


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
		"tactics": sheet.get("tactics", [])}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))


## Slot by slot (keeper first, then in slot order), the unused player who suits it best:
## overall rating times fit.
static func _fill(squad: Array, formation: String, taken: Array) -> Array:
	var used := taken.duplicate()
	var xi: Array = []
	for slot in Team.slots_of(formation):
		var best = _best_for(squad, slot.pos, used)
		if best == null:
			break
		xi.append(int(best.id))
		used.append(int(best.id))
	return xi


## The squad entry not in `used` who suits a slot at `pos` best, or null when they're all used.
static func _best_for(squad: Array, pos: String, used: Array) -> Variant:
	var best = null
	var best_score := -1.0
	for e in squad:
		if int(e.id) in used:
			continue
		var score: float = float(e.overall) * fit(e.position, pos)
		if score > best_score:
			best = e
			best_score = score
	return best


## `xi` with the men named in `out` replaced in their own slots, so the others keep theirs: by the
## best for the slot on the `bench`, or with nobody there for it (a keeper), in the squad.
static func _replace(squad: Array, formation: String, xi: Array, bench: Array, out: Array) -> Array:
	var can_play := squad.filter(func(e): return not e.name in out)
	var on_bench := can_play.filter(func(e): return int(e.id) in bench)
	var men := entries(squad, xi)
	var slots: Array = Team.slots_of(formation)
	var picked := xi.duplicate()
	for i in picked.size():
		if not men[i].name in out:
			continue
		var best = _best_for(on_bench, slots[i].pos, picked)
		if best == null or fit(best.position, slots[i].pos) == 0.0:
			best = _best_for(can_play, slots[i].pos, picked)
		if best:
			picked[i] = int(best.id)
	return picked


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
