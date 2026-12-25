class_name RulesMenu
extends Control
## The rules of a quick match, a step behind its screen (QuickMatch) and back to it: a page for the
## match, and in Chaos football one for the Chaos extras (Match.MODIFIERS). ↑/↓ choose, ←/→ change,
## Tab (LB/RB) goes to the other page. Kept in Match's static vars, so also for the next match.

const SCENE := "res://scenes/rules.tscn"
const PAGES := ["Match", "Chaos extras"]
const HALF_LENGTHS := [2, 3, 5, 10, 20, 45]  # real minutes per half

var page := 0
var _frame := MenuFrame.new("Rules", "For every quick match",
	[["↑/↓", "choose"], ["←/→", "change"], ["Esc", "back"]])
var _list := MenuList.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	add_child(_list)
	_list.changed.connect(_change)
	if Match.chaos:
		_frame.say("Rules", "For every quick match", [["↑/↓", "choose"], ["←/→", "change"], ["Tab", "other page"], ["Esc", "back"]])
	_refresh()


## In a few words, for the quick match screen: what most tells matches apart.
static func summary() -> String:
	var words := ["%d min" % Match.half_minutes, "%s referee" % _referee().to_lower()]
	if Pitch.indoor:
		words.insert(0, "Indoor")
	if Match.chaos and not Match.modifiers.is_empty():
		words.append("%d extra%s" % [Match.modifiers.size(), "" if Match.modifiers.size() == 1 else "s"])
	return ", ".join(words)


static func _referee() -> String:
	return Match.STRICTNESS[Match.strictness][0].capitalize()


## The rows of page `of`.
func _rows(of: int) -> Array:
	var on_off := func(on: bool) -> String: return "On" if on else "Off"
	if of == 1:
		return Match.MODIFIERS.map(func(m): return MenuList.choice(m, m[0].to_upper() + m.substr(1), on_off.call(m in Match.modifiers)))
	return [
		MenuList.choice("half", "Half length", "%d min" % Match.half_minutes),
		MenuList.choice("pitch", "Pitch", "Indoor, 5 a side" if Pitch.indoor else "Outdoor, 11 a side"),
		MenuList.choice("referee", "Referee", _referee()),
		MenuList.choice("offside", "Offside", "None indoors" if Pitch.indoor else on_off.call(Match.offside_on)),
		MenuList.choice("fouls", "Fouls", on_off.call(Match.fouls_on)),
		MenuList.choice("cards", "Cards", on_off.call(Match.cards_on)),
		MenuList.choice("injuries", "Injuries", on_off.call(Match.injuries_on)),
		MenuList.choice("draw", "If it's a draw", "Extra time and penalties" if Match.knockout else "It stays a draw"),
	]


func _refresh() -> void:
	_frame.tabs(PAGES if Match.chaos else [], page)
	_list.fill(Vector2(MenuFrame.LEFT, 112), 760.0, _rows(page))


func _change(id: String, step: int) -> void:
	match id:
		"half":
			var i := HALF_LENGTHS.find(Match.half_minutes)
			Match.half_minutes = HALF_LENGTHS[posmod((i if i >= 0 else 1) + step, HALF_LENGTHS.size())]
		"pitch": Pitch.indoor = not Pitch.indoor
		"referee": Match.strictness = posmod(Match.strictness + step, Match.STRICTNESS.size())
		"offside": Match.offside_on = not Match.offside_on
		"fouls": Match.fouls_on = not Match.fouls_on
		"cards": Match.cards_on = not Match.cards_on
		"injuries": Match.injuries_on = not Match.injuries_on
		"draw": Match.knockout = not Match.knockout
		_:
			if id in Match.modifiers:
				Match.modifiers.erase(id)
			else:
				Match.modifiers.append(id)
	_refresh()


func show_page(which: int) -> void:
	if Match.chaos and which != page:
		page = which
		_list.pick = 0
		_list.rows = []  # the other page starts at its first row
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var tab := _frame.tab_clicked(event)
	if tab >= 0:
		show_page(tab)
	elif MenuFrame.is_tab(event):
		show_page(1 - page)
	elif not _list.handle(event) and MenuFrame.is_back(event):
		get_tree().change_scene_to_file(QuickMatch.SCENE)
