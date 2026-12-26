class_name QuickMatch
extends Control
## One match, all on one screen: the two clubs left, and right KICK OFF with the few things that
## differ from match to match. Line-up (TeamManager) and rules (RulesMenu) are a step further and
## come back here; whoever has nothing to change there never sees them. Everything is kept in
## Match's static vars, so the next match starts with the same choices. The same screen starts a
## manager match (Match.managed), with how it's shown in place of who plays.

const SCENE := "res://scenes/quick_match.tscn"
const MATCH := "res://scenes/main.tscn"
const TITLE := "res://scenes/title.tscn"
const CARD := Vector2(276, 424)
const TOP := 112.0
const RIGHT := 700.0

static var start_on := "go"  # the row picked when the screen opens: where you left it for another screen

var _clubs: Array = Team.league()
var _list := MenuList.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(MenuFrame.new("Manager match" if Match.managed else "Quick match",
		"Your team plays by itself, and you run things from the touchline" if Match.managed else "Pick the clubs and play",
		[["↑/↓", "choose"], ["←/→", "change"], ["Space", "go"], ["Esc", "back"]]))
	var versus := UiText.label("v", 34, MenuFrame.GREY, 0)
	versus.position = Vector2(MenuFrame.LEFT + CARD.x, TOP + CARD.y / 2.0 - 20.0)
	versus.size.x = 48.0
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(versus)
	add_child(_list)
	_list.changed.connect(_change)
	_list.chosen.connect(_choose)
	_refresh()
	_list.choose_row(start_on)
	_refresh()


func _refresh() -> void:
	var cards: Array = [0, 1].map(func(i: int) -> Dictionary:
		var rect := Rect2(Vector2(MenuFrame.LEFT + i * (CARD.x + 48.0), TOP), CARD)
		return MenuList.own(["home", "away"][i], rect, _card.bind(i, rect)))
	_list.fill(Vector2(RIGHT, TOP), 1280.0 - RIGHT - MenuFrame.LEFT, cards + [
		MenuList.go("go", "Kick off"),
		MenuList.choice("mode", "Mode", "Chaos football" if Match.chaos else "Classic football"),
		MenuList.choice("view", "Shown", Match.VIEW_NAMES[Match.view]) if Match.managed \
			else MenuList.choice("players", "Players", "1 player" if Match.players == 1 else "2 players"),
	] + _line_ups() + [MenuList.link("rules", "Rules", RulesMenu.summary())])


## The line-up of each club a human plays.
func _line_ups() -> Array:
	return range(Match.players).map(func(i): return MenuList.link("lineup" if i == 0 else "lineup_2",
		"Line-up" if Match.players == 1 else "Line-up, player %d" % (i + 1),
		"Picked for you" if Pitch.indoor else Lineup.formation_of(Lineup.load_saved(_club(i)))))


func _club(i: int) -> String:
	return Match.home_club if i == 0 else Match.away_club


## Club `i`'s card on `parent`: his shirt (or his crest, when it's there), who plays him, his name and
## how strong his eleven is.
func _card(parent: Node, picked: bool, i: int, rect: Rect2) -> void:
	var data: Dictionary = _clubs.filter(func(d): return d.name == _club(i))[0]
	var card := Card.new()
	card.kit = data.kit
	card.picked = picked
	card.position = rect.position
	card.size = rect.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)
	var crest := "res://assets/clubs/%s.png" % data.short
	if ResourceLoader.exists(crest):
		var t := TextureRect.new()
		t.texture = load(crest)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(CARD.x / 2.0 - 90.0, 44)
		t.size = Vector2(180, 180)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(t)
		card.shirt = false
	var who := "You" if i == 0 and Match.players == 1 else "Computer" if Match.players == 1 else "Player %d" % (i + 1)
	for line in [[who, 22, MenuFrame.GREY, 254.0], [data.name, 40, MenuFrame.GOLD if picked else Color.WHITE, 286.0],
			["Strength %d" % strength(i), 22, MenuFrame.GREY, 352.0]]:
		var l := UiText.label(line[0], line[1], line[2], 0)
		l.position = Vector2(10, line[3])
		l.size.x = CARD.x - 20.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(l)


## The average of club `i`'s eleven, out of 50 as on the team sheet: the saved one for a human, the
## default one for the computer.
func strength(i: int) -> int:
	var squad: Array = Lineup.squads().get(_club(i), [])
	var saved := Lineup.load_saved(_club(i)) if i == 0 or Match.players == 2 else {}
	var eleven := Lineup.entries(squad, Lineup.checked(squad, Lineup.formation_of(saved), saved).xi)
	if eleven.is_empty():
		return 0
	return TeamManager.fifty(eleven.reduce(func(sum, e): return sum + float(e.overall), 0.0) / eleven.size())


func _change(id: String, step: int) -> void:
	match id:
		"home": Match.home_club = _next(Match.home_club, step, Match.away_club)
		"away": Match.away_club = _next(Match.away_club, step, Match.home_club)
		"mode":
			Match.chaos = not Match.chaos
			GameSettings.save()
		"view": Match.view = posmod(Match.view + step, Match.VIEW_NAMES.size()) as Match.View
		"players": Match.players = 3 - Match.players
	_refresh()


## The club `step` further in the league, past the one the other side has.
func _next(club: String, step: int, taken: String) -> String:
	var names := _clubs.map(func(d): return d.name)
	var i := posmod(names.find(club) + step, names.size())
	return names[i] if names[i] != taken else names[posmod(i + step, names.size())]


func _choose(id: String) -> void:
	start_on = id
	match id:
		"go":
			take_sheets()
			get_tree().change_scene_to_file(MATCH)
		"lineup", "lineup_2":
			TeamManager.side = 0 if id == "lineup" else 1
			get_tree().change_scene_to_file(TeamManager.SCENE)
		"rules": get_tree().change_scene_to_file(RulesMenu.SCENE)


## The humans' saved team sheets go into the match, whether or not the line-up screen was opened;
## the computer plays its default one.
static func take_sheets() -> void:
	Match.home_sheet = Lineup.load_saved(Match.home_club)
	Match.home_formation = Lineup.formation_of(Match.home_sheet)
	Match.away_sheet = Lineup.load_saved(Match.away_club) if Match.players == 2 else {}
	Match.away_formation = Lineup.formation_of(Match.away_sheet)


func _unhandled_input(event: InputEvent) -> void:
	if _list.handle(event):
		return
	if MenuFrame.is_back(event):
		start_on = "go"
		get_tree().change_scene_to_file(TITLE)


## The panel behind a club: his colours along the top, and his shirt.
class Card extends Control:
	const SHIRT := [Vector2(-22, 0), Vector2(-60, 14), Vector2(-86, 54), Vector2(-60, 72), Vector2(-46, 56), Vector2(-46, 134),
		Vector2(46, 134), Vector2(46, 56), Vector2(60, 72), Vector2(86, 54), Vector2(60, 14), Vector2(22, 0), Vector2(0, 12)]

	const SCALE := 1.4

	var kit := {}
	var picked := false
	var shirt := true

	func _draw() -> void:
		var one := Color(kit.shirt)
		var two := Color(kit.shirt2)
		draw_rect(Rect2(Vector2.ZERO, size), MenuFrame.PICKED if picked else MenuFrame.PANEL)
		draw_rect(Rect2(0, 0, size.x, 8), one)
		if picked:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), MenuFrame.GOLD, false, 2.0)
			var y := 312.0
			for side: float in [-1.0, 1.0]:  # the arrows: ←/→ change the club
				var x := size.x / 2.0 + side * (size.x / 2.0 - 14.0)
				draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x - side * 14.0, y - 11.0), Vector2(x - side * 14.0, y + 11.0)]), MenuFrame.GOLD)
		if not shirt:
			return
		var at := Vector2(size.x / 2.0, 44)
		var outline := PackedVector2Array(SHIRT.map(func(p): return at + p * SCALE))
		draw_colored_polygon(outline, one)
		if two != one:
			for x: float in [-33.0, -5.0, 23.0]:  # stripes, on the body only
				draw_rect(Rect2(at.x + x * SCALE, at.y + 14.0 * SCALE, 10.0 * SCALE, 120.0 * SCALE), two)
		outline.append(outline[0])
		draw_polyline(outline, Color(1, 1, 1, 0.45), 2.0, true)
