class_name JobsMenu
extends CanvasLayer
## What each player is told to do in this match (Team.JOBS), from the pause menu and the manager's
## bar: ←/→ change the picked man's job; Space lists the other side, to pick the man he marks
## (Footballer.marking) when they have the ball in your half. Both work at once and only for this
## match: the jobs you start with are on the line-up. Tab shows the other human's side when two
## play. Esc goes back, from the other side's list first.

const TOP := 122.0
const ROW := 34.0

var on_close: Callable  # called when it closes
var _m  # the Match
var _teams: Array = []  # the human sides
var _team_index := 0
var _marker: Footballer = null  # who gets a man to mark: the list is the other side's
var _frame := MenuFrame.new()
var _head := Control.new()  # the columns' names, and what the picked job does
var _list := MenuList.new()


func _init(match_game, teams: Array) -> void:
	_m = match_game
	_teams = teams


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 11
	for c: Control in [_frame, _head, _list]:
		add_child(c)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.chosen.connect(_choose)
	_list.changed.connect(_change)
	_list.moved.connect(func(_id): _refresh())
	_refresh()


func _team() -> Team:
	return _teams[_team_index]


## The outfield players of `t` still on, by slot.
static func men(t: Team) -> Array:
	return t.players.filter(func(p): return p.role != "G" and not p.sent_off)


## The player on row `id` of the list: his number in his side's slots.
func _man(t: Team, id: String) -> Footballer:
	return t.players[int(id)]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouse):
		return
	get_viewport().set_input_as_handled()
	var tab := _frame.tab_clicked(event)
	if tab >= 0 or (MenuFrame.is_tab(event) and _teams.size() > 1):
		_team_index = tab if tab >= 0 else 1 - _team_index
		_marker = null
		_list.pick = 0
		_list.rows = []
		_refresh()
	elif MenuFrame.is_back(event):
		if _marker:
			_back_to(_marker)
		else:
			queue_free()
			if on_close.is_valid():
				on_close.call()
	else:
		_list.handle(event)


func _choose(id: String) -> void:
	if _marker == null:
		_marker = _man(_team(), id)
		_list.rows = []
		_list.pick = 0
		var on := men(_m.opponent(_team())).find(_marker.marking)
		_list.pick = on + 1  # "Nobody" is the first
		_refresh()
		return
	_marker.marking = null if id == "nobody" else _man(_m.opponent(_team()), id)
	_back_to(_marker)


## The own side's list again, on `p`.
func _back_to(p: Footballer) -> void:
	_marker = null
	_list.rows = []
	_list.pick = maxi(men(_team()).find(p), 0)
	_refresh()


func _change(id: String, step: int) -> void:
	var p := _man(_team(), id)
	var all: Array = Team.JOBS.keys()
	p.job = all[posmod(all.find(p.job) + step, all.size())]
	_refresh()


func _refresh() -> void:
	var t := _team()
	var other: Team = _m.opponent(t)
	for c in _head.get_children():
		c.free()
	var columns := [["Position", 14.0], ["Name", 160.0], ["Strength", 430.0]]
	if _marker == null:
		columns.append_array([["Job", 580.0], ["Marks", 860.0]])
		_list.fill(Vector2(MenuFrame.LEFT, TOP), 1200.0, men(t).map(_own_row))
		_say(Team.JOBS[_man(t, _list.picked()).job].does)
		_frame.say("Player jobs", t.name, [["↑/↓", "choose"], ["←/→", "his job"], ["Space", "who he marks"]]
			+ ([["Tab", "other side"]] if _teams.size() > 1 else []) + [["Esc", "back"]])
	else:
		columns.append(["Marked by", 580.0])
		_list.fill(Vector2(MenuFrame.LEFT, TOP), 1200.0,
			[MenuList.line("nobody", ROW, [{"x": 160.0, "w": 260.0, "text": "Nobody", "colour": Color.WHITE}])] + men(other).map(_their_row))
		_say("In your half he stays close to this man when they have the ball.")
		_frame.say("Player jobs", "Who does %s mark?" % _marker.display_name, [["↑/↓", "choose"], ["Space", "mark him"], ["Esc", "back"]])
	MenuFrame.cells(_head, Rect2(MenuFrame.LEFT, TOP - 32.0, 1200, 28), columns.map(func(c): return {"x": c[1], "text": c[0], "colour": MenuFrame.GREY}))
	if _teams.size() > 1:
		_frame.tabs(_teams.map(func(x): return x.name), _team_index)


func _say(text: String) -> void:
	var l := UiText.label(text, 22, Color.WHITE, 0)
	l.position = Vector2(MenuFrame.LEFT + 14.0, TOP + ROW * 11.0 + 24.0)
	_head.add_child(l)


func _own_row(p: Footballer) -> Dictionary:
	var row := MenuList.line(str(_team().players.find(p)), ROW, _player(p) + [
		{"x": 580.0, "w": 240.0, "text": "‹  %s  ›" % Team.JOBS[p.job].name, "colour": MenuFrame.GREY if p.job == "normal" else MenuFrame.GOLD},
		{"x": 860.0, "w": 320.0, "text": p.marking.display_name if AI.can_mark(p) else "Nobody",
			"colour": Color.WHITE if AI.can_mark(p) else MenuFrame.GREY}])
	row.turns = true
	return row


func _their_row(p: Footballer) -> Dictionary:
	var on := men(_team()).filter(func(q): return q.marking == p).map(func(q): return q.display_name)
	return MenuList.line(str(p.team.players.find(p)), ROW, _player(p) + [
		{"x": 580.0, "w": 600.0, "text": ", ".join(on), "colour": MenuFrame.GOLD}])


## Place, number, name and strength (out of 50).
func _player(p: Footballer) -> Array:
	var cells := [{"x": 14.0, "text": Team.slots_of(p.team.formation)[p.team.players.find(p)].pos, "colour": MenuFrame.GREY},
		{"x": 100.0, "w": 40.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": p.number, "colour": MenuFrame.GREY},
		{"x": 160.0, "w": 260.0, "text": p.display_name, "colour": Color.WHITE}]
	if not p.entry.is_empty():
		var o := TeamManager.fifty(p.entry.overall)
		cells.append({"x": 430.0, "text": o, "colour": TeamManager.band(o)})
	return cells
