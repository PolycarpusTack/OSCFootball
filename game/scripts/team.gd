class_name Team
extends RefCounted
## A side in the match: name, kits, formation and its players.

const KIT_SHADER := preload("res://scripts/kit.gdshader")
const NEAR_BLACK := 0.25  # a colour this short (as r, g, b from 0 to 1) is near-black: 1a1a1e is 0.18
const BLACK_LIFT := 0.35  # how much of the shirt's own colour goes into its black stripes in Pixel
const PALETTE := "res://assets/sprites/players/palette.png"  # FIFA 96's: not in the repository
const RENDERED_PALETTE := preload("res://assets/sprites/oscf_rendered/palette.png")  # tools/blender
const LEAGUE := "res://data/league.json"

## Formations, slot by slot: the position on the team sheet, the role (G, D, M, F) and three
## spots as fractions of the pitch, x from own goal line (0) to the opponent's (1), y across
## (slot 1's touchline at 0): where he lines up for a kick-off, and the spot he holds when his
## side has the ball (wide and high) and when it hasn't (narrow and deep); AI.hold_spot shifts
## it with the ball. Slot 0 is the keeper; slots 9 and 10 the two most advanced players (they
## take kick-offs and penalties and attack crosses). Our own numbers, not CM3's tables.
const FORMATIONS := {
	"4-4-2": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.02, 0.50), "attack": Vector2(0.14, 0.50), "defend": Vector2(-0.02, 0.50)},
		{"pos": "RB", "role": "D", "spot": Vector2(0.20, 0.15), "attack": Vector2(0.34, 0.10), "defend": Vector2(0.14, 0.24)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.38), "attack": Vector2(0.27, 0.36), "defend": Vector2(0.13, 0.41)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.62), "attack": Vector2(0.27, 0.64), "defend": Vector2(0.13, 0.59)},
		{"pos": "LB", "role": "D", "spot": Vector2(0.20, 0.85), "attack": Vector2(0.34, 0.90), "defend": Vector2(0.14, 0.76)},
		{"pos": "RM", "role": "M", "spot": Vector2(0.42, 0.15), "attack": Vector2(0.58, 0.10), "defend": Vector2(0.36, 0.24)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.38), "attack": Vector2(0.50, 0.38), "defend": Vector2(0.32, 0.42)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.62), "attack": Vector2(0.50, 0.62), "defend": Vector2(0.32, 0.58)},
		{"pos": "LM", "role": "M", "spot": Vector2(0.42, 0.85), "attack": Vector2(0.58, 0.90), "defend": Vector2(0.36, 0.76)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.60, 0.40), "attack": Vector2(0.74, 0.40), "defend": Vector2(0.52, 0.44)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.60, 0.60), "attack": Vector2(0.74, 0.60), "defend": Vector2(0.52, 0.56)},
	],
	"4-3-3": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.02, 0.50), "attack": Vector2(0.14, 0.50), "defend": Vector2(-0.02, 0.50)},
		{"pos": "RB", "role": "D", "spot": Vector2(0.20, 0.15), "attack": Vector2(0.36, 0.12), "defend": Vector2(0.14, 0.24)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.38), "attack": Vector2(0.27, 0.36), "defend": Vector2(0.13, 0.41)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.62), "attack": Vector2(0.27, 0.64), "defend": Vector2(0.13, 0.59)},
		{"pos": "LB", "role": "D", "spot": Vector2(0.20, 0.85), "attack": Vector2(0.36, 0.88), "defend": Vector2(0.14, 0.76)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.30), "attack": Vector2(0.52, 0.30), "defend": Vector2(0.32, 0.36)},
		{"pos": "CDM", "role": "M", "spot": Vector2(0.30, 0.50), "attack": Vector2(0.40, 0.50), "defend": Vector2(0.25, 0.50)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.70), "attack": Vector2(0.52, 0.70), "defend": Vector2(0.32, 0.64)},
		{"pos": "RW", "role": "F", "spot": Vector2(0.56, 0.15), "attack": Vector2(0.72, 0.10), "defend": Vector2(0.46, 0.22)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.62, 0.50), "attack": Vector2(0.76, 0.50), "defend": Vector2(0.54, 0.50)},
		{"pos": "LW", "role": "F", "spot": Vector2(0.56, 0.85), "attack": Vector2(0.72, 0.90), "defend": Vector2(0.46, 0.78)},
	],
	"4-5-1": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.02, 0.50), "attack": Vector2(0.14, 0.50), "defend": Vector2(-0.02, 0.50)},
		{"pos": "RB", "role": "D", "spot": Vector2(0.20, 0.15), "attack": Vector2(0.32, 0.12), "defend": Vector2(0.13, 0.24)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.38), "attack": Vector2(0.26, 0.36), "defend": Vector2(0.12, 0.41)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.62), "attack": Vector2(0.26, 0.64), "defend": Vector2(0.12, 0.59)},
		{"pos": "LB", "role": "D", "spot": Vector2(0.20, 0.85), "attack": Vector2(0.32, 0.88), "defend": Vector2(0.13, 0.76)},
		{"pos": "RM", "role": "M", "spot": Vector2(0.40, 0.15), "attack": Vector2(0.56, 0.10), "defend": Vector2(0.32, 0.22)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.34, 0.38), "attack": Vector2(0.46, 0.38), "defend": Vector2(0.28, 0.42)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.34, 0.62), "attack": Vector2(0.46, 0.62), "defend": Vector2(0.28, 0.58)},
		{"pos": "LM", "role": "M", "spot": Vector2(0.40, 0.85), "attack": Vector2(0.56, 0.90), "defend": Vector2(0.32, 0.78)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.62, 0.50), "attack": Vector2(0.76, 0.50), "defend": Vector2(0.50, 0.50)},
		{"pos": "CAM", "role": "M", "spot": Vector2(0.48, 0.50), "attack": Vector2(0.62, 0.46), "defend": Vector2(0.40, 0.50)},
	],
	"5-3-2": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.02, 0.50), "attack": Vector2(0.14, 0.50), "defend": Vector2(-0.02, 0.50)},
		{"pos": "RWB", "role": "D", "spot": Vector2(0.24, 0.12), "attack": Vector2(0.48, 0.08), "defend": Vector2(0.16, 0.20)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.32), "attack": Vector2(0.27, 0.30), "defend": Vector2(0.13, 0.36)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.15, 0.50), "attack": Vector2(0.24, 0.50), "defend": Vector2(0.11, 0.50)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.17, 0.68), "attack": Vector2(0.27, 0.70), "defend": Vector2(0.13, 0.64)},
		{"pos": "LWB", "role": "D", "spot": Vector2(0.24, 0.88), "attack": Vector2(0.48, 0.92), "defend": Vector2(0.16, 0.80)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.32), "attack": Vector2(0.50, 0.30), "defend": Vector2(0.32, 0.38)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.36, 0.50), "attack": Vector2(0.46, 0.50), "defend": Vector2(0.30, 0.50)},
		{"pos": "CM", "role": "M", "spot": Vector2(0.38, 0.68), "attack": Vector2(0.50, 0.70), "defend": Vector2(0.32, 0.62)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.60, 0.40), "attack": Vector2(0.74, 0.40), "defend": Vector2(0.52, 0.44)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.60, 0.60), "attack": Vector2(0.74, 0.60), "defend": Vector2(0.52, 0.56)},
	],
}
const DEFAULT_FORMATION := "4-4-2"
## Indoor, five a side (Pitch.indoor): the keeper and four
const INDOOR_FORMATIONS := {
	"1-2-1": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.03, 0.50), "attack": Vector2(0.15, 0.50), "defend": Vector2(-0.01, 0.50)},
		{"pos": "CB", "role": "D", "spot": Vector2(0.22, 0.50), "attack": Vector2(0.38, 0.50), "defend": Vector2(0.14, 0.50)},
		{"pos": "RM", "role": "M", "spot": Vector2(0.42, 0.20), "attack": Vector2(0.62, 0.15), "defend": Vector2(0.30, 0.28)},
		{"pos": "LM", "role": "M", "spot": Vector2(0.42, 0.80), "attack": Vector2(0.62, 0.85), "defend": Vector2(0.30, 0.72)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.62, 0.50), "attack": Vector2(0.80, 0.50), "defend": Vector2(0.48, 0.50)},
	],
	"2-2": [
		{"pos": "GK", "role": "G", "spot": Vector2(0.03, 0.50), "attack": Vector2(0.15, 0.50), "defend": Vector2(-0.01, 0.50)},
		{"pos": "RB", "role": "D", "spot": Vector2(0.22, 0.28), "attack": Vector2(0.40, 0.25), "defend": Vector2(0.14, 0.34)},
		{"pos": "LB", "role": "D", "spot": Vector2(0.22, 0.72), "attack": Vector2(0.40, 0.75), "defend": Vector2(0.14, 0.66)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.56, 0.30), "attack": Vector2(0.78, 0.32), "defend": Vector2(0.44, 0.36)},
		{"pos": "ST", "role": "F", "spot": Vector2(0.56, 0.70), "attack": Vector2(0.78, 0.68), "defend": Vector2(0.44, 0.64)},
	],
}
const INDOOR_FORMATION := "1-2-1"
const CATCH_UP := 0.5  # the catch-up modifier: energy gains x1.5 a goal behind, x2 two or more
## Team Instructions (ADR-003): each one's levels, low to high, "normal" (today's play) in the
## middle. The AI reads them as steps from normal (instruction()); the offside trap is a high
## line that also steps up on a through ball.
## The Tactic Slots (EPIC G), switched in the match on keys 1-4.
const NUDGE_MAX := 1.5  # steps from normal an instruction gets to with a manager's shouts (Dugout)
const TACTICS := ["BALANCED", "ATTACK", "DEFEND", "ALL OUT"]
const INSTRUCTIONS := {
	"mentality": ["defensive", "normal", "attacking"],
	"width": ["narrow", "normal", "wide"],
	"line": ["deep", "normal", "high", "offside trap"],
	"passing": ["short", "normal", "direct"],
	"tempo": ["slow", "normal", "fast"],
	"pressing": ["stand off", "normal", "high"],
	"tackling": ["easy", "normal", "hard"],
	"shooting": ["patient", "normal", "on sight"],
}

## What one player is told to do (Footballer.job), over the Team Instructions: AI.hold_spot and the
## AI's choice of who chases the ball read it. The keeper has none.
const JOBS := {
	"normal": {"name": "Normal", "does": "He plays his position."},
	"forward": {"name": "Get forward", "does": "Joins every attack and the crosses. Comes back late."},
	"back": {"name": "Stay back", "does": "Stays behind when you attack, and out of their box."},
	"free": {"name": "Free role", "does": "Leaves his place to be near the ball when you have it."},
}

var name: String
var short: String
var side := 1  # +1 attacks toward the right-hand goal, -1 toward the left
var score := 0
var energy := 0.0  # super-shot meter, 0..Supers.MAX_ENERGY
var players: Array[Footballer] = []  # by formation slot (see FORMATIONS)
var formation := DEFAULT_FORMATION
var bench: Array = []  # squad entries (data/squads.json) of the subs still to come on
var subs_left := 3
var pending: Array = []  # substitutions waiting for the next stoppage: [slot, squad entry]
var subbed_off: Array[Footballer] = []  # parked off the pitch like a sent-off player
var colour: Color  # main shirt colour, for the HUD
var outfield_material: ShaderMaterial
var keeper_material: ShaderMaterial
var instructions := {}  # INSTRUCTIONS key -> its level
var nudges := {}  # INSTRUCTIONS key -> steps the manager's shouts add to it
var jobs := {}  # the sheet's: squad id (as text) -> JOBS key; who isn't in it is "normal"
var tactics: Array = []  # the 4 Tactic Slots (TACTICS, Lineup.tactics): {"formation", "instructions"}
var tactic := 0  # the slot being played
var tactic_left := 0.0  # seconds before another slot can be switched to (Match.TACTIC_COOLDOWN)
var pending_formation := ""  # a switched-to slot's formation, taken up at the next stoppage



func _init(team_name: String, abbreviation: String, kit: Dictionary, keeper_kit: Dictionary) -> void:
	name = team_name
	short = abbreviation
	colour = kit.shirt
	outfield_material = make_material(kit)
	keeper_material = make_material(keeper_kit)
	for key in INSTRUCTIONS:
		instructions[key] = "normal"


static func make_material(kit: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KIT_SHADER
	m.set_shader_parameter("palette", load(PALETTE) if ResourceLoader.exists(PALETTE) else RENDERED_PALETTE)
	for part in kit:
		var c: Color = kit[part]
		m.set_shader_parameter(part, Vector3(c.r, c.g, c.b))
	return m


## `kit` for our own RGBA art (Anims.own_art): the kit shader recolours the OSCF kit it's
## drawn in. The keeper's art keeps its white, his gloves.
static func own_art_material(kit: ShaderMaterial, keeper: bool) -> ShaderMaterial:
	var m := kit.duplicate() as ShaderMaterial
	m.set_shader_parameter("own_art", true)
	m.set_shader_parameter("white_is_kit", not keeper)
	return m


## `kit` for FIFA 96's frames, which draw the sleeves and sides in the shirt's second colour. A
## near-black one there (Club Brugge, Cercle, Charleroi) makes the whole man look black, like the
## referee: the club's own colour goes there instead, and the black, lifted, on the chest. Any other
## kit as it is.
static func pixel_material(kit: ShaderMaterial) -> ShaderMaterial:
	var main: Vector3 = kit.get_shader_parameter("shirt")
	var second: Vector3 = kit.get_shader_parameter("shirt2")
	if second.length() > NEAR_BLACK or main.length() <= NEAR_BLACK:
		return kit
	var m := kit.duplicate() as ShaderMaterial
	m.set_shader_parameter("shirt", second.lerp(main, BLACK_LIFT))
	m.set_shader_parameter("shirt2", main)
	return m


## `kit` for the Rendered player art (Anims.rendered): the same kit through its own palette.
static func rendered_material(kit: ShaderMaterial) -> ShaderMaterial:
	var m := kit.duplicate() as ShaderMaterial
	m.set_shader_parameter("palette", RENDERED_PALETTE)
	return m


## Sets the instructions in `levels` (a saved team sheet's); keys or levels that aren't ones are
## left alone.
func instruct(levels: Dictionary) -> void:
	for key in INSTRUCTIONS:
		if levels.get(key) in INSTRUCTIONS[key]:
			instructions[key] = levels[key]


## `levels` with every instruction: the valid levels kept, the rest "normal" (a sheet from the
## save, a hand-edited file).
static func checked_instructions(levels: Dictionary) -> Dictionary:
	var out := {}
	for key in INSTRUCTIONS:
		out[key] = levels[key] if levels.get(key) in INSTRUCTIONS[key] else "normal"
	return out


## `given` (a saved sheet's) with only the real jobs in it.
static func checked_jobs(given) -> Dictionary:
	var out := {}
	if given is Dictionary:
		for id in given:
			if given[id] in JOBS and given[id] != "normal":
				out[str(id)] = given[id]
	return out


## How far `key` is set from normal: -1, 0 or +1 (the offside trap +2), and what a manager shouts.
func instruction(key: String) -> float:
	var level: int = INSTRUCTIONS[key].find(instructions[key]) - INSTRUCTIONS[key].find("normal")
	if not nudges.has(key):
		return level
	return clampf(level + nudges[key], -NUDGE_MAX, maxf(level, NUDGE_MAX))


## Pitch position (pixels) for a formation spot, seen from this team's end.
func to_pitch(spot: Vector2) -> Vector2:
	var field := Pitch.field_rect()
	var x := spot.x if side > 0 else 1.0 - spot.x
	var y := 1.0 - spot.y if side > 0 else spot.y  # spot y 0 is the right flank, whichever way the side attacks
	return Vector2(x * field.size.x, y * field.size.y)


func goal_attacked() -> Vector2:
	var field := Pitch.field_rect()
	return Vector2(field.size.x if side > 0 else 0.0, field.size.y / 2.0)


func goal_defended() -> Vector2:
	var field := Pitch.field_rect()
	return Vector2(0.0 if side > 0 else field.size.x, field.size.y / 2.0)


func gain(amount: float) -> void:
	if not Match.chaos:  # Classic Football has no energy bar
		return
	if amount > 0.0 and Match.modifier("catch-up") and not players.is_empty():
		amount *= 1.0 + CATCH_UP * clampi(players[0].opponents.score - score, 0, 2)
	energy = clampf(energy + amount, 0.0, Supers.MAX_ENERGY)


## The slots of `formation`, outdoor or indoor.
static func slots_of(formation: String) -> Array:
	return FORMATIONS[formation] if FORMATIONS.has(formation) else INDOOR_FORMATIONS[formation]


## Who takes kick-offs and penalties: the number 10 slot (indoors the last), or another
## outfield player if he's been sent off.
func taker() -> Footballer:
	var first := players[mini(9, players.size() - 1)]
	if not first.sent_off:
		return first
	for p in players:
		if p.role != "G" and not p.sent_off:
			return p
	return first


func keeper() -> Footballer:
	return players[0]


## The league's clubs in table order, as in data/league.json.
static func league() -> Array:
	var data = JSON.parse_string(FileAccess.get_file_as_string(LEAGUE))
	return data.teams if data is Dictionary else []


## A club from data/league.json by name.
static func from_league(club: String) -> Team:
	for d in league():
		if d.name == club:
			var kit := {"boots": Color("111111")}
			for part in d.kit:
				kit[part] = Color(d.kit[part])
			var keeper := Color(d.keeper)
			return Team.new(d.name, d.short, kit,
				{"shirt": keeper, "shirt2": keeper, "shorts": Color("1a1a1e"), "socks": keeper, "boots": Color("111111")})
	push_error("no club %s in %s" % [club, LEAGUE])
	return null


## Shirts too alike to tell apart on the pitch?
func clashes_with(other: Team) -> bool:
	return Vector3(colour.r, colour.g, colour.b).distance_to(Vector3(other.colour.r, other.colour.g, other.colour.b)) < 0.35


## Switch to a plain change kit (not the club's real away kit) that contrasts with `other`.
func wear_change_kit(other: Team) -> void:
	var light := other.colour.get_luminance() > 0.5
	var main := Color("1a1a1e") if light else Color("f2f2f2")
	var trim := Color("f2f2f2") if light else Color("1a1a1e")
	colour = main
	outfield_material = make_material({"shirt": main, "shirt2": main, "shorts": trim, "socks": main, "boots": Color("111111")})
