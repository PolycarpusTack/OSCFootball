class_name CompetitionMenu
extends Control
## Cup and season, on the title screen: a new season, a new cup or a saved one, each a page
## (Tab). What you start goes to its own screen (SeasonScreen, CupScreen), where it's saved in
## the slot chosen here; the choice says what is in that slot now, and Start asks before it replaces
## that. Esc goes back to the title.

const SCENE := "res://scenes/competitions.tscn"
const TITLE := "res://scenes/title.tscn"
const PAGES := ["New season", "New cup", "Load"]
const SEASON := 0
const CUP := 1
const LOAD := 2

static var page := SEASON

var _clubs: Array = Team.league().map(func(d): return d.name)
var _club := 0  # into _clubs
var _size := 1  # into Cup.SIZES
var _half := Match.HALF_LENGTH  # real minutes per half
var _slot := 1
var _asking := false  # Start, and the slot has a save: replace it?
var _saves: Array = SaveGame.list()
var _frame := MenuFrame.new()
var _list := MenuList.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	add_child(_list)
	_list.changed.connect(_change)
	_list.chosen.connect(_choose)
	_club = maxi(0, _clubs.find(Match.home_club))
	_slot = maxi(0, _saves.find({})) + 1  # the first empty one, if any
	_refresh()


func _refresh() -> void:
	var slot := MenuList.choice("slot", "Save in", "Slot %d, %s" % [_slot, "empty" if _saves[_slot - 1].is_empty()
		else "replaces %s" % _saves[_slot - 1].get("club", "a broken save")])
	var club := MenuList.choice("club", "Your club", _clubs[_club])
	var half := MenuList.choice("half", "Half length", "%d min" % _half)
	if _asking:
		_list.fill(_at(), 760.0, [MenuList.go("keep", "No, keep it"),
			MenuList.link("replace", "Yes, replace it", CupScreen.describe(_saves[_slot - 1]))])
		_frame.say("Cup and season", "Slot %d has a save. Replace it?" % _slot, [["↑/↓", "choose"], ["Space", "go"], ["Esc", "keep it"]])
		_frame.tabs([], 0)
		return
	var where: String
	match page:
		SEASON:
			where = "%d clubs, %d rounds. You play your own matches, the others are worked out" % [_clubs.size(), 2 * (_clubs.size() - 1)]
			_list.fill(_at(), 760.0, [MenuList.go("start", "Start the season"), club, half, slot])
		CUP:
			where = "One match a round: lose and you're out"
			_list.fill(_at(), 760.0, [MenuList.go("start", "Start the cup"), club, MenuList.choice("size", "Clubs", str(Cup.SIZES[_size])),
				half, slot])
		LOAD:
			where = "Go on where you stopped"
			_list.fill(_at(), 760.0, range(SaveGame.SLOTS).map(func(i): return MenuList.link(str(i + 1), "Slot %d" % (i + 1), CupScreen.describe(_saves[i]))))
	_frame.say("Cup and season", where, [["↑/↓", "choose"]] + ([["←/→", "change"]] if page != LOAD else [])
		+ [["Space", "go"], ["Tab", "other page"], ["Esc", "back"]])
	_frame.tabs(PAGES, page)


func _at() -> Vector2:
	return Vector2(MenuFrame.LEFT, 112)


func _show_page(which: int) -> void:
	page = which
	_list.pick = 0
	_list.rows = []
	_refresh()


func _change(id: String, step: int) -> void:
	match id:
		"club": _club = posmod(_club + step, _clubs.size())
		"size": _size = posmod(_size + step, Cup.SIZES.size())
		"half": _half = Match.next_half_length(_half, step)
		"slot": _slot = posmod(_slot - 1 + step, SaveGame.SLOTS) + 1
	_refresh()


## Back from the question to the slot row, for another one: the save stays.
func _keep() -> void:
	_asking = false
	_refresh()
	_list.choose_row("slot")
	_refresh()


func _choose(id: String) -> void:
	if id == "keep":
		_keep()
		return
	if id == "start" and not _saves[_slot - 1].is_empty():
		_asking = true
		_refresh()
		_list.choose_row("keep")
		_refresh()
		return
	var scene := ""
	if not id in ["start", "replace"]:
		scene = CupScreen.open_save(int(id))  # an empty slot: nothing happens
	else:
		var c: Competition
		if page == SEASON:
			SeasonScreen.slot = _slot
			c = Season.create(_clubs, [_clubs[_club]], randi())
			scene = SeasonScreen.SCENE
		else:
			CupScreen.slot = _slot
			var others := _clubs.filter(func(o): return o != _clubs[_club])
			others.shuffle()
			c = Cup.create([_clubs[_club]] + others.slice(0, Cup.SIZES[_size] - 1), [_clubs[_club]], randi())
			scene = CupScreen.SCENE
		c.half_minutes = _half
		Match.enter_competition(c)
	if scene != "":
		get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	var tab := _frame.tab_clicked(event)
	if _asking:
		if MenuFrame.is_back(event):
			_keep()
		else:
			_list.handle(event)
	elif tab >= 0:
		_show_page(tab)
	elif MenuFrame.is_tab(event):
		_show_page((page + 1) % PAGES.size())
	elif MenuFrame.is_back(event):
		get_tree().change_scene_to_file(TITLE)
	else:
		_list.handle(event)
