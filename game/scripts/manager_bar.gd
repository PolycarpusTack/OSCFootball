class_name ManagerBar
extends Control
## A manager match's controls (Dugout): along the bottom what the manager can do, a tab at a time,
## with what the picked one does under it; top right the speed and both managers' tempers. ←/→
## pick, ↑/↓ the tab, Space does it, and so does its number or a click. - and + are the speed, V
## how it's shown (Match.View), T takes the players over and gives them back. On a gamepad the d-pad
## and A, LB/RB, Y, and Back.

const TOP := 590.0
const LEFT := 24.0
const CARD_H := 58.0
const GAP := 6.0
const PANEL := Rect2(1064, 14, 200, 84)  # top right
const BACK := Color(0.03, 0.05, 0.1, 0.9)
const RED := Color("ff6a4d")

var match_game: Match
var tab := "shouts"
var pick := 0
var _side: Dugout  # the human's
var _cards: Array[Rect2] = []
var _tabs: Array[Rect2] = []


func _init(m: Match) -> void:
	match_game = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side = match_game.dugouts[match_game.humans[0].team]


## Shown while he's on the touchline, and for the half-time talk whoever plays.
func open() -> bool:
	return match_game.state != Match.State.FULL_TIME and (match_game.autoplay or _side.talk_due)


func _process(_delta: float) -> void:
	var tabs := _side.tabs()
	if not tab in tabs:
		tab = tabs[0]
		pick = 0
	pick = clampi(pick, 0, maxi(_side.items(tab).size() - 1, 0))
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if match_game.state == Match.State.FULL_TIME:
		return
	if event is InputEventMouse:
		if open():
			_mouse(event)
		return
	var key: Key = event.physical_keycode if event is InputEventKey and event.pressed else KEY_NONE
	var pad: int = event.button_index if event is InputEventJoypadButton and event.pressed else -1
	var again := event.is_echo()
	if not again and (key == KEY_T or pad == JOY_BUTTON_BACK):
		match_game.take_over(match_game.autoplay)
	elif not open():
		return
	elif key in [KEY_LEFT, KEY_A] or pad == JOY_BUTTON_DPAD_LEFT:
		_move(-1)
	elif key in [KEY_RIGHT, KEY_D] or pad == JOY_BUTTON_DPAD_RIGHT:
		_move(1)
	elif key in [KEY_UP, KEY_W] or pad == JOY_BUTTON_DPAD_UP:
		_turn(-1)
	elif key in [KEY_DOWN, KEY_S] or pad == JOY_BUTTON_DPAD_DOWN:
		_turn(1)
	elif again:
		return
	elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or pad == JOY_BUTTON_A:
		_do(pick)
	elif key >= KEY_1 and key <= KEY_9:
		_do(key - KEY_1)
	elif key in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD] or pad == JOY_BUTTON_RIGHT_SHOULDER:
		_faster(1)
	elif key in [KEY_MINUS, KEY_KP_SUBTRACT] or pad == JOY_BUTTON_LEFT_SHOULDER:
		_faster(-1)
	elif match_game.autoplay and (key == KEY_V or pad == JOY_BUTTON_Y):
		match_game.set_view(_next_view())
	else:
		return
	get_viewport().set_input_as_handled()


func _mouse(event: InputEventMouse) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	for i in _tabs.size():
		if click and _tabs[i].has_point(event.position):
			tab = _side.tabs()[i]
			pick = 0
	for i in _cards.size():
		if _cards[i].has_point(event.position):
			pick = i
			if click:
				_do(i)


func _move(step: int) -> void:
	pick = posmod(pick + step, maxi(_side.items(tab).size(), 1))


func _turn(step: int) -> void:
	var tabs := _side.tabs()
	tab = tabs[posmod(tabs.find(tab) + step, tabs.size())]
	pick = 0


func _next_view() -> Match.View:
	return ((Match.view + 1) % Match.VIEW_NAMES.size()) as Match.View


func _faster(step: int) -> void:
	if match_game.autoplay and not match_game.skimming():
		match_game.set_speed(Match.SPEEDS[clampi(Match.SPEEDS.find(match_game.speed) + step, 0, Match.SPEEDS.size() - 1)])


func _do(i: int) -> void:
	var items := _side.items(tab)
	if i >= items.size():
		return
	pick = i
	if not items[i].ready:
		return
	if tab != "tactics":
		_side.act(items[i].id)
	elif items[i].id in ["subs", "jobs"]:
		match_game._pause.open_subs(items[i].id)
	else:
		match_game.switch_tactic(_side.team, int(items[i].id))


func _draw() -> void:
	_draw_status()
	_cards.clear()
	_tabs.clear()
	if not open():
		return
	draw_rect(Rect2(0, TOP, size.x, size.y - TOP), BACK)
	draw_rect(Rect2(0, TOP, size.x, 2), Color(MenuFrame.GOLD, 0.55))
	var x := LEFT
	for id in _side.tabs():
		var text: String = Dugout.TABS[id]
		var w := _width(text, 18) + 24.0
		_tabs.append(Rect2(x, TOP + 4.0, w, 26))
		_text(text, Vector2(x + 12.0, TOP + 23.0), 18, Color.WHITE if id == tab else MenuFrame.GREY)
		if id == tab:
			draw_rect(Rect2(x, TOP + 28.0, w, 3), MenuFrame.GOLD)
		x += w
	if _side.in_stands:
		_text("You've been sent to the stands: tactics only, until the next half", Vector2(x + 24.0, TOP + 23.0), 16, RED)
	var items := _side.items(tab)
	if items.is_empty():
		return
	var w := minf((size.x - LEFT * 2.0 + GAP) / items.size() - GAP, 236.0)
	for i in items.size():
		var card := Rect2(LEFT + i * (w + GAP), TOP + 36.0, w, CARD_H)
		_cards.append(card)
		_card(items[i], card, i)
	var y := TOP + 118.0
	_text(items[pick].does, Vector2(LEFT, y), 17, Color.WHITE)
	var keys := UiText.hint([["Space", "do it"], ["- / +", "speed"]].filter(func(k): return k[1] != "speed" or not match_game.skimming()) + [["V", ["pitch", "text", "highlights only"][_next_view()]], ["T", "play yourself"]])
	_text(keys, Vector2(size.x - LEFT - _width(keys, 15), y), 15, MenuFrame.GREY)


func _card(item: Dictionary, card: Rect2, i: int) -> void:
	var on := i == pick
	draw_rect(card, MenuFrame.PICKED if on else Color(1, 1, 1, 0.07))
	if item.on > 0.0:  # it's working: how much of it is left
		draw_rect(Rect2(card.position, Vector2(card.size.x * item.on, card.size.y)), Color(MenuFrame.GOLD, 0.22))
	if on:
		draw_rect(card, MenuFrame.GOLD, false, 2.0)
	var letters := 19
	var name_: String = "%d  %s" % [i + 1, item.name]
	while letters > 12 and _width(name_, letters) > card.size.x - 20.0:
		letters -= 1
	_text(name_, card.position + Vector2(10, 25), letters, Color.WHITE if item.ready or item.on > 0.0 else Color("8b93a5"))
	_text(item.note, card.position + Vector2(10, 47), 15, Color("8fd8ff") if item.ready else MenuFrame.GOLD if item.on > 0.0 else RED)


## Top right: how fast it goes, and how angry the managers are.
func _draw_status() -> void:
	var m := match_game
	if m.state == Match.State.FULL_TIME:
		return
	if not m.autoplay:
		draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 30)), BACK)
		_text("T: back to the touchline", PANEL.position + Vector2(10, 21), 15, MenuFrame.GREY)
		return
	draw_rect(PANEL if Match.chaos else Rect2(PANEL.position, Vector2(PANEL.size.x, 30)), BACK)
	_text("Highlights only" if m.skimming() else "Speed", PANEL.position + Vector2(10, 21), 16, MenuFrame.GREY)
	for i in Match.SPEEDS.size() if not m.skimming() else 0:
		_text("%d×" % Match.SPEEDS[i], PANEL.position + Vector2(86 + i * 38, 21), 18 if Match.SPEEDS[i] == m.speed else 15,
			MenuFrame.GOLD if Match.SPEEDS[i] == m.speed else MenuFrame.GREY)
	if not Match.chaos:
		return
	for i in 2:
		var d: Dugout = m.dugouts[[m.home, m.away][i]]
		var at := PANEL.position + Vector2(10, 47 + i * 24)
		_text("%s temper" % d.team.short, at, 15, MenuFrame.GREY)
		var bar := Rect2(at + Vector2(92, -10), Vector2(88, 9))
		draw_rect(bar, Color(1, 1, 1, 0.14))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(d.temper / Dugout.TEMPER_FULL, 1.0), bar.size.y)),
			MenuFrame.GOLD.lerp(Color("ff3020"), d.temper / Dugout.TEMPER_FULL))
		if d.in_stands:
			_text("STANDS", at + Vector2(112, 1), 14, Color.WHITE)


func _width(text: String, letters: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x


func _text(text: String, at: Vector2, letters: int, colour: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, colour)
