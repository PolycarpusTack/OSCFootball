class_name CompetitionScreen
extends Control
## What the season's and the cup's screens have in common: pages (Tab), the first your next match
## with one gold button, how you stand and who can't play. At full time the match hands its result
## back (Competition.finish, from Match._leave_full_time) and the screen shows the next round.
## Saved every time it shows, and when a match is left before its end, which loses it (Match.leave).
## A save that fails is told. Esc goes back to the title.

const TITLE := "res://scenes/title.tscn"
const MATCH := "res://scenes/main.tscn"
const TOP := 100.0
const LINE := 30.0  # a table's row
const RIGHT := 720.0  # the first page's second column
const RED := Color(1, 0.5, 0.45)

var page := 0
var _saved := true  # the last _save() worked
var _body := Control.new()  # everything but the list, rebuilt on each refresh
var _frame := MenuFrame.new()
var _list := MenuList.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for c: Control in [self, _body]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	add_child(_body)
	add_child(_list)
	_list.chosen.connect(_choose)
	_save()
	_refresh()


## The screen's own part.
func _save() -> void:
	pass


func _pages() -> Array:
	return []


func _refresh() -> void:
	pass


func _choose(id: String) -> void:
	match id:
		"title": _leave()
		"lineup": get_tree().change_scene_to_file(TeamManager.SCENE)


## The screen's name, where you are (or, in red, that it couldn't be saved) and the keys that work
## here, `keys` the page's own.
func _head(name_: String, where: String, keys: Array) -> void:
	if not _saved:
		where = "NOT SAVED: is the disk full? The slot hasn't changed. It tries again when this screen opens"
	_frame.say(name_, where, keys + [["Tab", "other page"], ["Esc", "title, it's saved" if _saved else "title, not saved"]])
	_frame.where.add_theme_color_override("font_color", MenuFrame.GREY if _saved else RED)


func _show_page(which: int) -> void:
	page = which
	_list.pick = 0
	_list.rows = []
	_refresh()


func _clear() -> void:
	for c in _body.get_children():
		c.free()


func _leave() -> void:
	Match.leave_competition()
	get_tree().change_scene_to_file(TITLE)


func _unhandled_input(event: InputEvent) -> void:
	var tab := _frame.tab_clicked(event)
	if tab >= 0:
		_show_page(tab)
	elif MenuFrame.is_tab(event):
		_show_page((page + 1) % _pages().size())
	elif MenuFrame.is_back(event):
		_leave()
	elif _list.visible:
		_list.handle(event)


func _label(text: String, letters: int, colour: Color, at: Vector2, width := 0.0) -> Label:
	var l := UiText.label(text, letters, colour, 0) if width == 0.0 else UiText.paragraph(text, letters, colour, width)
	l.position = at
	_body.add_child(l)
	return l


## A small grey heading with a line of its own under it; the height under both.
func _say(heading: String, text: String, at: Vector2, letters := 26, colour := Color.WHITE) -> float:
	_label(heading, 20, MenuFrame.GREY, at)
	var l := _label(text, letters, colour, at + Vector2(0, 28), 1280.0 - at.x - MenuFrame.LEFT)
	return at.y + 28.0 + l.get_minimum_size().y + 22.0


## A table's row, the human's lit.
func _row(at: Vector2, width: float, cells: Array, mine := false) -> void:
	if mine:
		var back := ColorRect.new()
		back.position = at
		back.size = Vector2(width, LINE)
		back.color = MenuFrame.PICKED
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(back)
	MenuFrame.cells(_body, Rect2(at, Vector2(width, LINE)), cells)


## The next match on the left (`rows` under it: the list), who can't play at `y` on the right.
func _next_match(c: Competition, f: Dictionary, rows: Array) -> void:
	_label("Next match, %s" % ("at home" if f.home in c.humans else "away"), 20, MenuFrame.GREY, Vector2(MenuFrame.LEFT, TOP))
	_label("%s v %s" % [f.home, f.away], 34, Color.WHITE, Vector2(MenuFrame.LEFT, TOP + 24.0))
	_list.fill(Vector2(MenuFrame.LEFT, TOP + 92.0), 600.0, rows)


func _formation(c: Competition) -> String:
	return Lineup.formation_of(Lineup.load_saved(c.humans[0]))


## Who misses the next match, and why.
func _missing(c: Competition, y: float) -> float:
	var club: String = c.humans[0]
	var bans: Dictionary = c.bans.get(club, {}) if c is Season else {}
	var hurt: Dictionary = c.injuries.get(club, {})
	var lines := c.unavailable(club).map(func(n: String) -> String:
		var why := []
		if bans.has(n):
			why.append("suspended")
		if hurt.has(n):
			why.append("injured, %d match%s" % [hurt[n], "" if hurt[n] == 1 else "es"])
		return "%s: %s" % [n, " and ".join(why)])
	return _say("Who can't play", "\n".join(lines) if not lines.is_empty() else "Everybody can", Vector2(RIGHT, y), 22,
		RED if not lines.is_empty() else Color.WHITE)


static func score(r: Dictionary) -> String:
	if r.is_empty():
		return "v"
	var pens: Array = r.get("pens", [])
	return "%d – %d%s" % [r.home_goals, r.away_goals, "" if pens.is_empty() else "  (%d – %d)" % [pens[0], pens[1]]]


## Fixtures under each other, home club, score, away club.
func _fixtures(c: Competition, fixtures: Array, at: Vector2, width := 700.0) -> void:
	for i in fixtures.size():
		var f: Dictionary = fixtures[i]
		var r: Dictionary = f.result
		var won := func(club: String, goals: String, other: String) -> Color:
			return Color.WHITE if r.is_empty() or r.get("winner", "") == club or (r.get("winner", "") == "" and r[goals] >= r[other]) else MenuFrame.GREY
		var side := width / 2.0 - 70.0
		_row(at + Vector2(0, i * (LINE + 4.0)), width, [
			{"x": 0.0, "w": side, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": f.home, "colour": won.call(f.home, "home_goals", "away_goals")},
			{"x": side, "w": 140.0, "align": HORIZONTAL_ALIGNMENT_CENTER, "text": score(r)},
			{"x": side + 140.0, "text": f.away, "colour": won.call(f.away, "away_goals", "home_goals")}], c.is_human(f))
