class_name SeasonScreen
extends CompetitionScreen
## The league season: your next match (play it, or have it simulated), the table, the results round
## by round (←/→) and the scorers, cards and best rated. Playing goes through Match.play_fixture;
## the round's other fixtures are simulated first, so their goals come in during it.

const SCENE := "res://scenes/season.tscn"
const COLUMNS := [["", 16, 30], ["Club", 64, 300], ["Played", 380, 80], ["Won", 470, 70], ["Drawn", 550, 70], ["Lost", 630, 70],
	["Goals", 720, 100], ["+/-", 840, 70], ["Points", 930, 90]]  # the table: heading, x, width
const TABLE := 1040.0
const NEXT := 0
const RESULTS := 2
const LIST := 15  # rows in each stats table

static var slot := 1  # the season's save slot

var _shown := 0  # the round on the results page


func _save() -> void:
	var season := Match.competition as Season
	SaveGame.save(slot, season)
	_shown = maxi(0, season.round - 1)  # the last one played


func _pages() -> Array:
	return ["Next match" if not (Match.competition as Season).done else "The end", "Table", "Results", "Stats"]


func _refresh() -> void:
	var season := Match.competition as Season
	_clear()
	_list.visible = page == NEXT
	match page:
		0: _next(season)
		1: _table(season)
		2: _results(season)
		3: _stats(season)
	_frame.say("Season", "Champions: %s" % season.winner if season.done else "Round %d of %d" % [season.round + 1, season.rounds.size()],
		([["↑/↓", "choose"], ["Space", "go"]] if page == NEXT else [["←/→", "other round"]] if page == RESULTS else [])
		+ [["Tab", "other page"], ["Esc", "title, it's saved"]])
	_frame.tabs(_pages(), page)


func _next(season: Season) -> void:
	var club: String = season.humans[0]
	var rows := season.table()
	var place: int = rows.map(func(r): return r.club).find(club)
	if season.done:
		_label("Champions", 20, MenuFrame.GREY, Vector2(MenuFrame.LEFT, TOP))
		_label(season.winner, 34, MenuFrame.GOLD, Vector2(MenuFrame.LEFT, TOP + 24.0))
		_list.fill(Vector2(MenuFrame.LEFT, TOP + 92.0), 600.0, [MenuList.go("title", "Back to the title")])
	else:
		_next_match(season, season.next_fixture(), [MenuList.go("play", "Play"), MenuList.link("lineup", "Line-up", _formation(season)),
			MenuList.link("simulate", "Simulate this match")])
	var y := _say("Where you stand" if not season.done else "Where you ended",
		"%s, %d points\n%s" % [Season.ordinal(place + 1), rows[place].points, _gap(rows, place)], Vector2(RIGHT, TOP))
	if season.round > 0:
		for f in season.rounds[season.round - 1]:
			if season.is_human(f):
				y = _say("Your last match", "%s %s %s" % [f.home, score(f.result), f.away], Vector2(RIGHT, y))
	if not season.done:
		_missing(season, y)


## How far from the club that matters: the leader, or for the leader the one behind him.
static func _gap(rows: Array, place: int) -> String:
	var other: Dictionary = rows[1 if place == 0 else 0]
	var points: int = absi(rows[place].points - other.points)
	if points == 0:
		return "Level with %s" % other.club
	return "%d point%s %s %s" % [points, "" if points == 1 else "s", "ahead of" if place == 0 else "behind", other.club]


## The table, top first; the human's club lit.
func _table(season: Season) -> void:
	var at := Vector2(MenuFrame.LEFT, 88.0)
	var cells := func(texts: Array, colour: Color) -> Array:
		return range(COLUMNS.size()).map(func(c): return {"x": float(COLUMNS[c][1]), "w": float(COLUMNS[c][2]), "text": texts[c], "colour": colour,
			"align": HORIZONTAL_ALIGNMENT_LEFT if c == 1 else HORIZONTAL_ALIGNMENT_RIGHT})
	_row(at, TABLE, cells.call(COLUMNS.map(func(c): return c[0]), MenuFrame.GREY))
	var rows := season.table()
	for i in rows.size():
		var r: Dictionary = rows[i]
		_row(at + Vector2(0, (i + 1) * LINE), TABLE, cells.call([i + 1, r.club, r.played, r.won, r.drawn, r.lost, "%d – %d" % [r.gf, r.ga],
			("+%d" % r.gd) if r.gd > 0 else str(r.gd), r.points], Color.WHITE), r.club in season.humans)


func _results(season: Season) -> void:
	_label("Round %d" % (_shown + 1), 26, MenuFrame.GOLD, Vector2(MenuFrame.LEFT, TOP))
	_fixtures(season, season.rounds[_shown], Vector2(MenuFrame.LEFT, TOP + 52.0))


## The top scorers, the cards and the best rated (from the matches played on the pitch).
func _stats(season: Season) -> void:
	var tables := [
		["Top scorers", season.scorers(), func(r): return str(r.goals)],
		["Cards, yellow / red", season.cards(), func(r): return "%d / %d" % [r.yellow, r.red]],
		["Best rated in your matches", season.ratings(), func(r): return "%.1f" % r.rating],
	]
	for t in tables.size():
		var x := MenuFrame.LEFT + t * 410.0
		_label(tables[t][0], 22, MenuFrame.GOLD, Vector2(x, TOP))
		var rows: Array = tables[t][1]
		if rows.is_empty():
			_label("Nobody yet", 20, MenuFrame.GREY, Vector2(x + 10.0, TOP + 40.0))
		for i in mini(LIST, rows.size()):
			var r: Dictionary = rows[i]
			_row(Vector2(x, TOP + 40.0 + i * LINE), 380.0, [{"x": 10.0, "w": 170.0, "text": r.name},
				{"x": 185.0, "w": 130.0, "text": r.club, "colour": MenuFrame.GREY},
				{"x": 310.0, "w": 60.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": tables[t][2].call(r)}], r.club in season.humans)


func _choose(id: String) -> void:
	var season := Match.competition as Season
	match id:
		"play":
			play_mine(season)
			get_tree().change_scene_to_file(MATCH)
		"simulate":
			simulate_mine(season)
			_save()
			_refresh()
		_: super(id)


func _unhandled_input(event: InputEvent) -> void:
	if page == RESULTS:
		var step := 0
		if event is InputEventKey and event.pressed:
			step = -1 if event.physical_keycode in [KEY_LEFT, KEY_A] else 1 if event.physical_keycode in [KEY_RIGHT, KEY_D] else 0
		elif event is InputEventJoypadButton and event.pressed:
			step = -1 if event.button_index == JOY_BUTTON_DPAD_LEFT else 1 if event.button_index == JOY_BUTTON_DPAD_RIGHT else 0
		if step != 0:
			_shown = clampi(_shown + step, 0, (Match.competition as Season).rounds.size() - 1)
			_refresh()
			return
	super(event)


## The human's fixture simulated, the round closed.
static func simulate_mine(season: Season) -> void:
	season.simulate(season.next_fixture())
	season.close_round()


## The round's other fixtures simulated (their goals come in during the match), then the
## human's set up to play: a league match, so no extra time.
static func play_mine(season: Season) -> void:
	season.simulate_others()
	Match.play_fixture(season, season.next_fixture(), false)
