class_name CupScreen
extends CompetitionScreen
## The cup: your next tie (a knockout match, at home or away as drawn, start_tie) and the bracket.
## After a tie the others are simulated (ResultSim) and the next round is drawn. Knocked out, you can
## have the rest played out. Also what the title's Continue and Load use: open_save, last_save.

const SCENE := "res://scenes/cup.tscn"
const BRACKET_TOP := 130.0
const BOTTOM := 650.0

static var slot := 1  # the cup's save slot


func _save() -> void:
	SaveGame.save(slot, Match.competition)


func _pages() -> Array:
	return ["Next match" if not (Match.competition as Cup).done else "The end", "Bracket"]


func _refresh() -> void:
	var cup := Match.competition as Cup
	_clear()
	_list.visible = page == 0
	if page == 0:
		_next(cup)
	else:
		_draw_bracket(cup)
	_frame.say("Cup", cup.last_human_round() if cup.knocked_out() and not cup.done else cup.status(), ([["↑/↓", "choose"], ["Space", "go"]] if page == 0 else []) + [["Tab", "other page"], ["Esc", "title, it's saved"]])
	_frame.tabs(_pages(), page)


func _next(cup: Cup) -> void:
	var at := Vector2(MenuFrame.LEFT, TOP)
	var under := at + Vector2(0, 92)
	if cup.done:
		_label("Cup winners", 20, MenuFrame.GREY, at)
		_label(cup.winner, 34, MenuFrame.GOLD, at + Vector2(0, 24))
		_list.fill(under, 600.0, [MenuList.go("title", "Back to the title")])
	elif cup.knocked_out():
		_label("Knocked out", 20, MenuFrame.GREY, at)
		_label("%s are out of the cup" % ", ".join(cup.humans), 34, Color.WHITE, at + Vector2(0, 24))
		_list.fill(under, 600.0, [MenuList.go("finish", "See who wins it"), MenuList.link("title", "Back to the title")])
	else:
		_next_match(cup, cup.next_fixture(), [MenuList.go("play", "Play"), MenuList.link("lineup", "Line-up", _formation(cup))])
	var y := TOP
	for r in range(cup.rounds.size() - 1, -1, -1):  # the last tie you played
		var mine: Array = cup.rounds[r].filter(func(f): return cup.is_human(f) and not f.result.is_empty())
		if not mine.is_empty():
			y = _say("Your last match", "%s %s %s" % [mine[0].home, score(mine[0].result), mine[0].away], Vector2(RIGHT, y))
			break
	if not cup.done and not cup.knocked_out():
		y = _missing(cup, y)
	var others: Array = cup.current().filter(func(f): return not cup.is_human(f))
	if not others.is_empty():
		_label("The final" if cup.done else "Also in this round", 20, MenuFrame.GREY, Vector2(RIGHT, y))
		_fixtures(cup, others, Vector2(RIGHT, y + 34.0), 520.0)


## One column per round, each tie as two lines (the loser grey, the human's club gold); rounds not
## drawn yet are empty places.
func _draw_bracket(cup: Cup) -> void:
	var columns := int(round(log(cup.clubs.size()) / log(2.0)))
	var width := (1280.0 - 2.0 * MenuFrame.LEFT) / columns
	var big := cup.clubs.size() <= 8
	var line := 30.0 if big else 27.0
	for col in columns:
		var ties := cup.clubs.size() / int(pow(2, col + 1))
		var step := (BOTTOM - BRACKET_TOP) / ties
		var drawn: Array = cup.rounds[col] if col < cup.rounds.size() else []
		var x := MenuFrame.LEFT + col * width
		_label(Cup.ROUND_NAMES.get(ties, ""), 22, MenuFrame.GOLD if col == cup.rounds.size() - 1 and not cup.done else MenuFrame.GREY, Vector2(x, 88))
		for i in ties:
			var y := BRACKET_TOP + step * (i + 0.5) - line
			var panel := ColorRect.new()
			panel.position = Vector2(x, y)
			panel.size = Vector2(width - 24.0, line * 2.0)
			panel.color = MenuFrame.PANEL
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_body.add_child(panel)
			if i >= drawn.size():
				continue
			var f: Dictionary = drawn[i]
			var r: Dictionary = f.result
			for side in ["home", "away"]:
				var club: String = f[side]
				var goals := ""
				if not r.is_empty():
					goals = "%d" % r[side + "_goals"]
					if not r.pens.is_empty():
						goals += " (%d)" % r.pens[0 if side == "home" else 1]
				var colour := MenuFrame.GOLD if club in cup.humans else Color.WHITE
				if not r.is_empty() and r.winner != club:
					colour = colour.darkened(0.4) if club in cup.humans else Color(MenuFrame.GREY, 0.65)
				MenuFrame.cells(_body, Rect2(x, y + (0.0 if side == "home" else line), width - 24.0, line), [{"x": 12.0, "text": club, "colour": colour},
					{"x": width - 116.0, "w": 80.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": goals, "colour": colour}])


func _choose(id: String) -> void:
	var cup := Match.competition as Cup
	match id:
		"play":
			start_tie(cup)
			get_tree().change_scene_to_file(MATCH)
		"finish":
			while not cup.done:
				cup.close_round()
			_save()
			_refresh()
		_: super(id)


## Starts the human's next tie in `cup`: a knockout match, at home or away as drawn.
static func start_tie(cup: Cup) -> void:
	Match.play_fixture(cup, cup.next_fixture(), true)


static func leave_cup() -> void:
	Match.leave_competition()


## The save in `from_slot` becomes the competition being played; the scene that shows it, "" when
## there's nothing to read.
static func open_save(from_slot: int) -> String:
	var saved := SaveGame.load_slot(from_slot)
	if saved == null:
		return ""
	Match.enter_competition(saved)
	if saved is Season:
		SeasonScreen.slot = from_slot
		return SeasonScreen.SCENE
	slot = from_slot
	return SCENE


## The slot saved last, 0 without one to read (the title's Continue).
static func last_save() -> int:
	var saves := SaveGame.list()
	var last := 0
	for i in saves.size():
		if saves[i].has("date") and (last == 0 or saves[i].date > saves[last - 1].date):
			last = i + 1
	return last


## A save slot's line: empty, unreadable, or club, round and date.
static func describe(save: Dictionary) -> String:
	if save.is_empty():
		return "Empty"
	if save.get("unreadable", false):
		return "Can't read this save"
	return "%s, %s   (%s)" % [save.club, save.round, save.date.left(10)]
