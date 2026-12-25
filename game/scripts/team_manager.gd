class_name TeamManager
extends Control
## The line-up of one club, a step behind the quick match and the cup's and season's next match, and
## back to them. Pages (Tab): the players (the eleven by formation slot, the bench, the reserves;
## Space on two of them swaps them, ←/→ gives one a job: Team.JOBS) with the picked one's six main figures; the tactics (the four
## Tactic Slots, each a formation) on a pitch; the picked slot's Team Instructions; and every figure
## of the picked player. Every change is saved for the club at once (Lineup). EA's 1-99 ratings are
## shown out of 50.

const SCENE := "res://scenes/team_manager.tscn"
const PORTRAITS := "res://assets/portraits/"
const PAGES := ["Players", "Tactics", "Instructions", "All stats"]
const PLAYERS := 0
const TACTICS := 1
const INSTRUCTIONS := 2
const STATS := 3
const TOP := 92.0
const ROW := 23.0
const CARD := Rect2(660, 96, 580, 564)
const SWAPPING := Color(0.3, 0.8, 1, 0.35)
const MAIN := [["pac", "Pace"], ["sho", "Shooting"], ["pas", "Passing"], ["dri", "Dribbling"], ["def", "Defending"], ["phy", "Physical"]]
## Every figure, in groups: EA stat, name.
const GROUPS := [
	["Physical", [["acceleration", "Acceleration"], ["sprintSpeed", "Speed"], ["agility", "Agility"], ["balance", "Balance"],
		["jumping", "Jumping"], ["stamina", "Stamina"], ["strength", "Strength"]]],
	["Mental", [["aggression", "Aggression"], ["composure", "Composure"], ["reactions", "Reactions"], ["vision", "Vision"],
		["positioning", "Positioning"]]],
	["Attacking", [["finishing", "Finishing"], ["shotPower", "Shot power"], ["longShots", "Long shots"], ["volleys", "Volleys"],
		["curve", "Curve"], ["freeKickAccuracy", "Free kicks"], ["penalties", "Penalties"]]],
	["Technique", [["crossing", "Crossing"], ["shortPassing", "Short passing"], ["longPassing", "Long passing"], ["dribbling", "Dribbling"],
		["ballControl", "Ball control"], ["headingAccuracy", "Heading"]]],
	["Defending", [["interceptions", "Interceptions"], ["defensiveAwareness", "Awareness"], ["standingTackle", "Standing tackle"],
		["slidingTackle", "Sliding tackle"]]],
	["Goalkeeping", [["gkDiving", "Diving"], ["gkHandling", "Handling"], ["gkKicking", "Kicking"], ["gkPositioning", "Positioning"],
		["gkReflexes", "Reflexes"]]],
]
const GROUP_COLUMNS := [[0, 1, 4], [2, 3, 5]]  # GROUPS in the left and right columns
## What each Team Instruction does (Team.INSTRUCTIONS), for who hasn't tried it.
const ABOUT := {
	"mentality": ["Mentality", "How far up the pitch your players stand."],
	"width": ["Width", "How far they spread over the width of the pitch."],
	"line": ["Defensive line", "How far up your defence stands. An offside trap also steps up when they play a ball behind you: a risk."],
	"passing": ["Passing", "Short keeps the ball, direct looks for the man in front."],
	"tempo": ["Tempo", "How long they keep the ball before they do something with it."],
	"pressing": ["Pressing", "High: they chase the ball early. Stand off: they wait for the other side to come."],
	"tackling": ["Tackling", "Hard wins the ball sooner, and gives away more fouls."],
	"shooting": ["Shooting", "On sight: they shoot from further out."],
}

static var side := 0  # whose line-up in a quick match: 0 player 1's club (home), 1 player 2's (away)

var _club := ""
var _shirt := Color.WHITE
var _squad: Array = []
var _by_id := {}
var _out: Array = []  # names of who can't play the next match (a season's suspended, the injured)
var _order: Array = []  # player ids: 0-10 the XI by formation slot, then the bench, then reserves
var _formation := Team.DEFAULT_FORMATION
var _page := PLAYERS
var _row := 0  # the picked player
var _picked := -1  # row picked for a swap
var _with_ball := true
var _tactics: Array = []  # the 4 Tactic Slots (Lineup.tactics); the first is the sheet's own
var _slot := 0  # the one shown
var _jobs := {}  # squad id as text -> Team.JOBS key
var _frame := MenuFrame.new()
var _dyn := Control.new()  # what's beside the list, rebuilt on each refresh
var _list := MenuList.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for c: Control in [self, _dyn]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	add_child(_dyn)
	add_child(_list)
	_list.chosen.connect(_choose)
	_list.changed.connect(_change)
	_list.moved.connect(func(_id): _refresh())
	_club = Match.home_club if side == 0 else Match.away_club
	if Match.competition:
		_club = Match.competition.humans[0]
		_out = Match.competition.unavailable(_club)
	for d in Team.league():
		if d.name == _club:
			_shirt = Color(d.kit.shirt)
	_squad = Lineup.squads().get(_club, [])
	for e in _squad:
		_by_id[int(e.id)] = e
	_read()
	_refresh()


## Ratings are EA's 1-99, shown out of 50.
static func fifty(value) -> int:
	return clampi(roundi(float(value) / 2.0), 1, 50)


## Colour for a rating out of 50.
static func band(v: int) -> Color:
	if v >= 40:
		return Color(0.45, 1, 0.45)
	if v >= 30:
		return Color.WHITE
	if v >= 20:
		return Color(0.95, 0.75, 0.35)
	return Color(1, 0.45, 0.4)


func _read() -> void:
	var saved := Lineup.load_saved(_club)
	_formation = Lineup.formation_of(saved)
	var sheet := Lineup.checked(_squad, _formation, saved)
	_order = sheet.xi + sheet.bench
	var rest := _squad.filter(func(e): return not int(e.id) in _order)
	rest.sort_custom(func(a, b): return a.overall > b.overall)
	for e in rest:
		_order.append(int(e.id))
	_tactics = Lineup.tactics(saved, _formation)
	_jobs = Team.checked_jobs(saved.get("jobs"))
	_picked = -1


func _keep() -> void:
	Lineup.save(_club, _formation, _sheet())


func _sheet() -> Dictionary:
	return {"xi": _order.slice(0, 11), "bench": _order.slice(11, 11 + Lineup.BENCH),
		"instructions": _tactics[0].instructions.duplicate(), "tactics": _tactics.duplicate(true),
		"jobs": _jobs.duplicate()}


func _entry(row: int) -> Dictionary:
	return _by_id[int(_order[row])]


func _back() -> void:
	get_tree().change_scene_to_file(QuickMatch.SCENE if Match.competition == null
		else SeasonScreen.SCENE if Match.competition is Season else CupScreen.SCENE)


func _show_page(which: int) -> void:
	_page = which
	_picked = -1
	_list.rows = []
	_list.pick = _row if which in [PLAYERS, STATS] else 0
	_refresh()


func _choose(id: String) -> void:
	if id == "reset":
		Lineup.forget(_club)
		_read()
	elif _picked < 0:
		_picked = int(id)
	else:
		if _picked != int(id):
			var man = _order[_picked]
			_order[_picked] = _order[int(id)]
			_order[int(id)] = man
			_keep()
		_picked = -1
	_refresh()


func _job(e: Dictionary) -> String:
	return _jobs.get(str(int(e.id)), "normal")


func _change(id: String, step: int) -> void:
	if _page == PLAYERS:
		var e := _entry(int(id))
		var all: Array = Team.JOBS.keys()
		_jobs[str(int(e.id))] = all[posmod(all.find(_job(e)) + step, all.size())]
		_jobs = Team.checked_jobs(_jobs)
		_keep()
		_refresh()
		return
	match id:
		"slot": _slot = posmod(_slot + step, _tactics.size())
		"shape": _with_ball = not _with_ball
		"formation":
			var all: Array = Team.FORMATIONS.keys()
			_play(all[posmod(all.find(_tactics[_slot].formation) + step, all.size())])
		_:
			var levels: Array = Team.INSTRUCTIONS[id]
			var now: Dictionary = _tactics[_slot].instructions
			now[id] = levels[posmod(levels.find(now[id]) + step, levels.size())]
			_keep()
	_refresh()


## The shown slot's formation: `f` from now on. The first slot's is what the eleven line up in; for
## another they are lined up when it's switched to.
func _play(f: String) -> void:
	_tactics[_slot].formation = f
	if _slot == 0:
		var xi := Lineup.refit(_squad, _order.slice(0, 11), f)
		_formation = f
		for i in 11:
			_order[i] = xi[i]
	_keep()


func _unhandled_input(event: InputEvent) -> void:
	var tab := _frame.tab_clicked(event)
	if tab >= 0:
		_show_page(tab)
	elif MenuFrame.is_tab(event):
		_show_page((_page + 1) % PAGES.size())
	elif MenuFrame.is_back(event):
		if _picked >= 0:  # one step back: nobody to swap after all
			_picked = -1
			_refresh()
		else:
			_back()
	else:
		_list.handle(event)


func _refresh() -> void:
	for c in _dyn.get_children():
		c.free()
	var men := _page in [PLAYERS, STATS]
	if men:
		_list.fill(Vector2(MenuFrame.LEFT, TOP), 590.0, range(_order.size()).map(_line))
		_row = _list.pick
		if _page == PLAYERS:
			_card(_entry(_row), _row)
		else:
			_all_stats(_entry(_row))
	elif _page == TACTICS:
		_tactics_page()
	else:
		_instructions_page()
	_frame.say("Line-up", _club, [["↑/↓", "choose"], ["Space", "swap with..." if _picked < 0 else "swap with this one"] if men else ["←/→", "change"]]
		+ ([["←/→", "his job"]] if _page == PLAYERS else []) + [["Tab", "other page"], ["Esc", "back" if _picked < 0 else "don't swap"]])
	_frame.tabs(PAGES, _page)


func _line(r: int) -> Dictionary:
	var e := _entry(r)
	var tag := "Sub" if r < 11 + Lineup.BENCH else ""
	var colour := MenuFrame.GREY
	if r < 11:
		tag = Team.FORMATIONS[_formation][r].pos
		colour = _fit_colour(Lineup.fit(e.position, tag))
	var out: bool = e.name in _out
	var job := _job(e)
	var name_colour: Color = CompetitionScreen.RED if out else Color.WHITE if r < 11 + Lineup.BENCH else MenuFrame.GREY
	var row := MenuList.line(str(r), ROW, [{"x": 14.0, "text": tag, "colour": colour},
		{"x": 66.0, "w": 30.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": int(e.number), "colour": MenuFrame.GREY},
		{"x": 112.0, "w": 240.0, "text": e.name, "colour": name_colour},
		{"x": 360.0, "text": e.position, "colour": MenuFrame.GREY},
		{"x": 420.0, "text": "can't play" if out else Team.JOBS[job].name if job != "normal" else "",
			"colour": CompetitionScreen.RED if out else MenuFrame.GOLD},
		{"x": 530.0, "w": 44.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": fifty(e.overall), "colour": band(fifty(e.overall))}],
		SWAPPING if r == _picked else Color.TRANSPARENT)
	row.turns = _page == PLAYERS and e.position != "GK"
	if r == 11 or r == 11 + Lineup.BENCH:
		row.gap = 12.0
	return row


static func _fit_colour(f: float) -> Color:
	return Color(0.45, 1, 0.45) if f >= 1.0 else Color.WHITE if f >= 0.8 else Color(1, 0.45, 0.4)


func _label(text: String, letters: int, colour: Color, at: Vector2, width := 0.0) -> void:
	var l := UiText.label(text, letters, colour, 0) if width == 0.0 else UiText.paragraph(text, letters, colour, width)
	l.position = at
	_dyn.add_child(l)


func _panel(rect: Rect2) -> void:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = MenuFrame.PANEL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dyn.add_child(r)


## A figure: its name, a bar and the number out of 50.
func _figure(name_: String, value, at: Vector2, width: float, height: float) -> void:
	var v := fifty(value)
	MenuFrame.cells(_dyn, Rect2(at, Vector2(width, height)), [{"x": 0.0, "text": name_, "colour": MenuFrame.GREY},
		{"x": width * 0.52, "w": width * 0.33, "level": v / 50.0, "colour": band(v)},
		{"x": width - 40.0, "w": 40.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": v, "colour": band(v)}])


## The picked player: who he is, whether his place suits him, and what matters most.
func _card(e: Dictionary, row: int) -> void:
	_panel(CARD)
	var x := CARD.position.x + 28.0
	var y := CARD.position.y + 20.0
	var path := PORTRAITS + ("%d.png" % int(e.id) if e.get("portrait", false) else "unknown.png")
	var text := x
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(x, y + 6.0)
		t.size = Vector2(96, 96)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dyn.add_child(t)
		text += 116.0
	var o := fifty(e.overall)
	_label(e.name, 34, Color.WHITE, Vector2(text, y))
	MenuFrame.cells(_dyn, Rect2(CARD.end.x - 128.0, y, 100, 50), [{"x": 0.0, "w": 100.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "text": "out of 50", "colour": MenuFrame.GREY}])
	_label(str(o), 44, band(o), Vector2(CARD.end.x - 72.0, y + 34.0))
	var place := "Reserve: can't come on in this match"
	var colour := MenuFrame.GREY
	if e.name in _out:
		place = "Can't play the next match: somebody takes his place"
		colour = CompetitionScreen.RED
	elif row < 11:
		var slot: String = Team.FORMATIONS[_formation][row].pos
		var f := Lineup.fit(e.position, slot)
		place = "Plays %s, %s" % [slot, "his own position" if f >= 1.0 else "which he can do" if f >= 0.8 else "but he's a %s" % e.position]
		colour = _fit_colour(f)
	elif row < 11 + Lineup.BENCH:
		place = "On the bench"
	_label(place, 22, colour, Vector2(text, y + 50.0))
	_label("%s foot, weak foot %d/5, skill moves %d/5" % [str(e.preferred_foot).capitalize(), e.weak_foot, e.skill_moves], 18, MenuFrame.GREY,
		Vector2(text, y + 84.0))
	var figures: Array = GROUPS[5][1] if e.position == "GK" else MAIN
	for i in figures.size():
		_figure(figures[i][1], e.stats.get(figures[i][0], 1), Vector2(x, y + 150.0 + i * 56.0), CARD.size.x - 56.0, 44.0)
	if e.position != "GK":
		var job: Dictionary = Team.JOBS[_job(e)]
		_label("Job: %s" % job.name, 20, MenuFrame.GOLD, Vector2(x, y + 484.0))
		_label(job.does, 18, MenuFrame.GREY, Vector2(x, y + 510.0))


func _all_stats(e: Dictionary) -> void:
	_panel(CARD)
	for c in GROUP_COLUMNS.size():
		var at := CARD.position + Vector2(20.0 + c * 282.0, 6.0)
		for g in GROUP_COLUMNS[c]:
			_label(GROUPS[g][0], 18, MenuFrame.GOLD, at)
			at.y += 27.0
			for s in GROUPS[g][1]:
				_figure(s[1], e.stats.get(s[0], 1), at, 258.0, 24.0)
				at.y += 24.0
			at.y += 8.0


func _slot_row() -> Dictionary:
	return MenuList.choice("slot", "Tactic", "%d  %s" % [_slot + 1, Team.TACTICS[_slot].to_lower().capitalize()])


func _tactics_page() -> void:
	var formation: String = _tactics[_slot].formation
	_list.fill(Vector2(MenuFrame.LEFT, 112), 480.0, [_slot_row(), MenuList.choice("formation", "Formation", formation),
		MenuList.choice("shape", "Show", "With the ball" if _with_ball else "Without the ball"),
		MenuList.link("reset", "Reset this line-up", "Players and tactics")])
	_label("You kick off in tactic 1. In the match, keys 1 to 4 switch between them.", 20, MenuFrame.GREY, Vector2(MenuFrame.LEFT, 380), 480.0)
	var view := PitchView.new()
	view.position = Vector2(560, 112)
	view.size = Vector2(680, 510)
	view.shirt = _shirt
	var slots: Array = Team.FORMATIONS[formation]
	var xi: Array = _order.slice(0, 11) if formation == _formation else Lineup.refit(_squad, _order.slice(0, 11), formation)
	for i in 11:
		var e: Dictionary = _by_id[int(xi[i])]
		view.players.append({
			"at": slots[i].attack if _with_ball else slots[i].defend,
			"ghost": slots[i].defend if _with_ball else slots[i].attack,
			"pos": slots[i].pos, "number": e.number, "name": e.name,
		})
	_dyn.add_child(view)


func _instructions_page() -> void:
	var rows := [_slot_row()]
	for key in ABOUT:
		rows.append(MenuList.choice(key, ABOUT[key][0], str(_tactics[_slot].instructions[key]).capitalize()))
	_list.fill(Vector2(MenuFrame.LEFT, 100), 640.0, rows)
	var id := _list.picked()
	_label(ABOUT[id][0] if ABOUT.has(id) else "Tactic", 26, Color.WHITE, Vector2(740, 108))
	_label(ABOUT[id][1] if ABOUT.has(id) else "Each of the four tactics has its own instructions. In the match, keys 1 to 4 switch between them.",
		22, MenuFrame.GREY, Vector2(740, 148), 480.0)


## The pitch from the side, own goal on the left, with the XI on its formation spots; the other
## phase's spots as faint rings.
class PitchView extends Control:
	var players: Array = []
	var shirt := Color.WHITE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		for i in 12:  # mown stripes
			draw_rect(Rect2(w * i / 12.0, 0, w / 12.0, h), Color("2e7d32") if i % 2 == 0 else Color("348a38"))
		var line := Color(1, 1, 1, 0.75)
		var m := func(metres: float) -> float: return metres / Pitch.LENGTH_M * w
		var across := func(metres: float) -> float: return metres / 68.0 * h
		draw_rect(Rect2(0, 0, w, h), line, false, 2.0)
		draw_line(Vector2(w / 2, 0), Vector2(w / 2, h), line, 2.0)
		draw_arc(Vector2(w / 2, h / 2), m.call(9.15), 0, TAU, 48, line, 2.0)
		for end in [0.0, w]:
			var dir := 1.0 if end == 0.0 else -1.0
			var box_w: float = m.call(16.5)
			var box_h: float = across.call(40.3)
			var six_w: float = m.call(5.5)
			var six_h: float = across.call(18.3)
			draw_rect(Rect2(end if dir > 0 else end - box_w, (h - box_h) / 2, box_w, box_h), line, false, 2.0)
			draw_rect(Rect2(end if dir > 0 else end - six_w, (h - six_h) / 2, six_w, six_h), line, false, 2.0)
		var font := ThemeDB.fallback_font
		for p in players:
			var g := _at(p.ghost)
			draw_arc(g, 9, 0, TAU, 20, Color(1, 1, 1, 0.35), 1.5)
			draw_line(g, _at(p.at), Color(1, 1, 1, 0.18), 1.0)
		for p in players:
			var c := _at(p.at)
			draw_circle(c, 15, Color.BLACK)
			draw_circle(c, 13, shirt)
			var ink := Color.BLACK if shirt.get_luminance() > 0.55 else Color.WHITE
			draw_string(font, c + Vector2(-20, 6), "%d" % p.number, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, ink)
			draw_string_outline(font, c + Vector2(-60, -19), p.pos, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, 4, Color.BLACK)
			draw_string(font, c + Vector2(-60, -19), p.pos, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(1, 0.85, 0.2))
			draw_string_outline(font, c + Vector2(-70, 34), p.name, HORIZONTAL_ALIGNMENT_CENTER, 140, 17, 4, Color.BLACK)
			draw_string(font, c + Vector2(-70, 34), p.name, HORIZONTAL_ALIGNMENT_CENTER, 140, 17, Color.WHITE)

	## A formation spot on this drawing: attacking to the right, so the right flank is at the bottom.
	func _at(spot: Vector2) -> Vector2:
		return Vector2(clampf(spot.x, 0.02, 0.98) * size.x, (1.0 - spot.y) * size.y)
