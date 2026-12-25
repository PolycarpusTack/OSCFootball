class_name PlaceholderSquads
extends RefCounted
## Made-up squads for a copy of the game without data/squads.json (the ratings from EA aren't in
## the repository): the same shape as that file, with invented names and invented ratings. Always
## the same players for the same club, so team sheets and saved seasons keep working. The clubs
## get weaker down the league table (data/league.json), nothing more: no real player's name or
## rating is in here. Whoever plays can put real names on them (WikidataNames); the ratings stay.

## As tools/build_ea_assets.py orders a squad: the best 4-4-2, then the others.
const XI := ["GK", "RB", "CB", "CB", "LB", "RW", "CM", "CM", "LW", "ST", "ST"]
const SUBS := ["GK", "CB", "CDM", "CAM", "RM", "LM", "ST", "RB", "LB", "CM", "CB", "GK"]
const FIRST_ID := 900000000  # far past EA's ids: a sheet saved with the one never fits the other
const TOP := 76  # the first club's average overall, a point less for each place down
const NAME_STARTS := ["Bam", "Blo", "Dro", "Fli", "Glo", "Gru", "Hob", "Kna", "Kwi", "Lum", "Mop",
	"Plo", "Pom", "Sno", "Spro", "Tra", "Wob", "Zip", "Zwo", "Zum"]
const NAME_ENDS := ["belaar", "bert", "blok", "delmans", "dewijn", "fel", "gelhorst", "kedorp", "lewap",
	"mersma", "mink", "nagel", "pelstein", "perdepol", "rikson", "sterveld", "terbos", "vaart", "zelmans", "zwans"]
const SKIN := ["f1c9a5", "e0ac7e", "c68642", "8d5524", "5c3a1e"]
const HAIR := ["1c1410", "2f1d12", "5a3a1c", "8a5a2b", "c9a25a"]

const ATHLETIC := ["acceleration", "sprintSpeed", "agility", "balance", "jumping", "stamina", "strength",
	"aggression", "composure", "reactions"]
const ATTACKING := ["positioning", "finishing", "shotPower", "longShots", "volleys", "penalties", "headingAccuracy"]
const PLAYING := ["vision", "curve", "freeKickAccuracy", "crossing", "shortPassing", "longPassing", "dribbling", "ballControl"]
const DEFENDING := ["interceptions", "defensiveAwareness", "standingTackle", "slidingTackle"]
const KEEPING := ["gkDiving", "gkHandling", "gkKicking", "gkPositioning", "gkReflexes"]
## The six the squad list sums a player up in, each the average of these.
const SUMMED := {"pac": ["acceleration", "sprintSpeed"], "sho": ["finishing", "shotPower", "longShots"],
	"pas": ["shortPassing", "longPassing", "vision"], "dri": ["dribbling", "ballControl", "agility"],
	"def": ["interceptions", "defensiveAwareness", "standingTackle"], "phy": ["strength", "stamina", "aggression"]}
## A line's ratings (ResultSim.LINES) for each of those groups, from his overall.
const PROFILE := {
	"GK": [-14, -55, -40, -50, 0], "DF": [0, -20, -10, 1, -60],
	"MF": [0, -7, 0, -7, -60], "FW": [1, 1, -4, -32, -60],
}


## {club name: [squad entries]} for every club of the league, with the imported names if there are any.
static func all() -> Dictionary:
	return WikidataNames.put_on(made_up())


static func made_up() -> Dictionary:
	var out := {}
	var clubs := Team.league()
	for i in clubs.size():
		out[clubs[i].name] = squad(clubs[i].name, TOP - i)
	return out


static func squad(club: String, level: int) -> Array:
	var rng := RandomNumberGenerator.new()  # its own: the match's random sequence isn't touched
	rng.seed = club.hash()
	var names := {}
	while names.size() < XI.size() + SUBS.size():
		names[NAME_STARTS[rng.randi() % NAME_STARTS.size()] + NAME_ENDS[rng.randi() % NAME_ENDS.size()]] = true
	var first: Array = XI.map(func(pos): return _entry(pos, level + rng.randi_range(-3, 3), rng))
	var others: Array = SUBS.map(func(pos): return _entry(pos, level - 9 + rng.randi_range(-3, 3), rng))
	others.sort_custom(func(a, b): return a.overall > b.overall)
	var out := first + others
	for i in out.size():
		out[i].merge({"id": FIRST_ID + club.hash() % 1000000 * 100 + i, "name": names.keys()[i],
			"full_name": names.keys()[i] + " (made up)", "number": i + 1})
	return out


static func _entry(pos: String, overall: int, rng: RandomNumberGenerator) -> Dictionary:
	var line: String = ResultSim.LINES[pos]
	var stats := {}
	var groups := [ATHLETIC, ATTACKING, PLAYING, DEFENDING, KEEPING]
	for g in groups.size():
		for stat in groups[g]:
			stats[stat] = clampi(overall + PROFILE[line][g] + rng.randi_range(-6, 6), 5, 95)
	for sum in SUMMED:
		stats[sum] = SUMMED[sum].reduce(func(total, stat): return total + stats[stat], 0) / SUMMED[sum].size()
	return {"position": pos, "overall": overall, "stats": stats, "portrait": false,
		"preferred_foot": "left" if pos in ["LB", "LM", "LW"] or rng.randf() < 0.15 else "right",
		"weak_foot": rng.randi_range(2, 4),
		"skill_moves": 1 if line == "GK" else 2 if line == "DF" else rng.randi_range(3, 4),
		"skin": SKIN[rng.randi() % SKIN.size()], "hair": HAIR[rng.randi() % HAIR.size()]}
