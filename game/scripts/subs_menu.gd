class_name SubsMenu
extends CanvasLayer
## Substitutions, from the pause menu: the players on the pitch with how fresh they are and how they
## play, then the bench. Space on a player, then Space on a sub: he comes on at the next stoppage
## (Match.request_sub). Space on a player who is to go off calls it off. Tab shows the other
## human's side when two play. Esc drops a half-made choice, then goes back to the pause menu.
## Ratings out of 50, as on the line-up.

const TOP := 122.0
const ROW := 28.0
const GREEN := Color(0.45, 1, 0.45)
const BLUE := Color(0.4, 0.9, 1)

var on_close: Callable  # called when it closes
var _m  # the Match
var _teams: Array = []  # the human sides
var _team_index := 0
var _row: int:  # of the list: the players on the pitch by slot, then the bench
	get: return _list.pick
	set(value): _list.pick = value
var _picked := -1  # slot picked to go off
var _frame := MenuFrame.new()
var _head := Control.new()  # the columns' names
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
	_list.chosen.connect(func(_id): _select())
	_refresh()


func _team() -> Team:
	return _teams[_team_index]


## Players on the pitch side: eleven, or five indoors.
func _xi() -> int:
	return _team().players.size()


func _rows() -> int:
	return _xi() + _team().bench.size()


## The pending substitution for `slot`, or [].
func _pending(slot: int) -> Array:
	for s in _team().pending:
		if s[0] == slot:
			return s
	return []


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouse):
		return
	get_viewport().set_input_as_handled()
	var tab := _frame.tab_clicked(event)
	if tab >= 0 or (MenuFrame.is_tab(event) and _teams.size() > 1):
		_show_team(tab if tab >= 0 else 1 - _team_index)
	elif MenuFrame.is_back(event):
		if _picked >= 0:
			_picked = -1
			_refresh()
		else:
			_close()
	else:
		_list.handle(event)


func _select() -> void:
	var t := _team()
	if _row < _xi():
		if not _pending(_row).is_empty():
			t.pending.erase(_pending(_row))
			_picked = -1
		else:
			_picked = -1 if _picked == _row or t.players[_row].sent_off or t.subs_left <= t.pending.size() else _row
		if _picked >= 0 and t.bench.size() > 0:
			_row = _xi()  # straight down to the bench
	elif _picked >= 0:
		if _m.request_sub(t, _picked, t.bench[_row - _xi()]):
			_row = _picked
		_picked = -1
	_refresh()


func _show_team(which: int) -> void:
	_team_index = which
	_row = 0
	_picked = -1
	_refresh()


func _close() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()


func _refresh() -> void:
	var t := _team()
	var left := t.subs_left - t.pending.size()
	for c in _head.get_children():
		c.free()
	MenuFrame.cells(_head, Rect2(MenuFrame.LEFT, TOP - 32.0, 1200, ROW), [["Position", 14.0], ["Name", 160.0], ["Strength", 430.0], ["Stamina", 540.0],
		["Condition", 650.0], ["Rating", 870.0]].map(func(c): return {"x": c[1], "text": c[0], "colour": MenuFrame.GREY}))
	var rows := range(_rows()).map(func(r): return _pitch_row(t.players[r], r) if r < _xi() else _bench_row(t.bench[r - _xi()], r))
	if rows.size() > _xi():
		rows[_xi()].gap = 14.0
	_list.fill(Vector2(MenuFrame.LEFT, TOP), 1200.0, rows)
	var what := "%s, %s" % [t.name, "no substitutions left" if left == 0 else "%d substitution%s left" % [left, "" if left == 1 else "s"]]
	if _picked >= 0:
		what = "Who comes on for %s?" % t.players[_picked].display_name
	elif not t.pending.is_empty():
		what += ". They come on when the ball goes out of play"
	_frame.say("Substitutions", what, [["↑/↓", "choose"], ["Space", "comes on" if _picked >= 0 else "goes off, or call it off"]]
		+ ([["Tab", "other side"]] if _teams.size() > 1 else []) + [["Esc", "back"]])
	if _teams.size() > 1:
		_frame.tabs(_teams.map(func(x): return x.name), _team_index)


func _pitch_row(p: Footballer, slot: int) -> Dictionary:
	var cells := _player(p.entry, Team.slots_of(_team().formation)[slot].pos, p.number, p.display_name,
		MenuFrame.GREY if p.sent_off else Color.WHITE)
	if p.sent_off:
		cells.append({"x": 650.0, "text": "Sent off", "colour": CompetitionScreen.RED})
	else:
		var fresh := GREEN if p.condition >= 0.75 else Color(0.95, 0.75, 0.35) if p.condition >= 0.5 else CompetitionScreen.RED
		var r: float = _m.stats.rating(p)
		cells.append_array([{"x": 650.0, "w": 120.0, "level": p.condition, "colour": fresh},
			{"x": 780.0, "text": "%d%%" % roundi(p.condition * 100.0), "colour": fresh},
			{"x": 870.0, "text": "%.1f" % r, "colour": GREEN if r >= 7.0 else Color.WHITE if r >= 6.0 else CompetitionScreen.RED}])
		if p.yellow:
			cells.append({"x": 930.0, "text": "Booked", "colour": MenuFrame.GOLD})
		var s := _pending(slot)
		if not s.is_empty():
			cells.append({"x": 1010.0, "w": 180.0, "text": "%s on" % s[1].name, "colour": BLUE})
	return MenuList.line(str(slot), ROW, cells, TeamManager.SWAPPING if slot == _picked else Color.TRANSPARENT)


func _bench_row(e: Dictionary, row: int) -> Dictionary:
	var coming := _team().pending.any(func(s): return s[1] == e)
	var cells := _player(e, "Sub", e.number, e.name, BLUE if coming else Color.WHITE)
	cells.append({"x": 650.0, "text": "Coming on" if coming else "Fresh", "colour": BLUE if coming else GREEN})
	return MenuList.line(str(row), ROW, cells)


## Place, number, name, and from the squad entry his own position, strength and stamina.
func _player(e: Dictionary, place: String, number: int, who: String, colour: Color) -> Array:
	var cells := [{"x": 14.0, "text": place, "colour": MenuFrame.GREY},
		{"x": 100.0, "w": 40.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": number, "colour": MenuFrame.GREY},
		{"x": 160.0, "w": 200.0, "text": who, "colour": colour}, {"x": 365.0, "text": e.get("position", ""), "colour": MenuFrame.GREY}]
	if not e.is_empty():
		var o := TeamManager.fifty(e.overall)
		var stamina := TeamManager.fifty(e.stats.get("stamina", 1))
		cells.append_array([{"x": 430.0, "text": o, "colour": TeamManager.band(o)}, {"x": 540.0, "text": stamina, "colour": TeamManager.band(stamina)}])
	return cells
