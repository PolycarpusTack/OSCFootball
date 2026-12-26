class_name PauseMenu
extends CanvasLayer
## Esc (gamepad Start) pauses the match: the whole tree stops (clock, AI, ball, wind-ups)
## while this layer keeps running. Resume on top, in gold; what you'd look up or change under it (the
## substitutions, SubsMenu; the players' jobs, JobsMenu; every move, MoveList; the last 10 s, Replay, stepped; SettingsMenu), each
## over this menu and back to it; apart at the bottom what ends the match. Esc / Start (B) resumes.
## Restart isn't there in a cup tie or a season's match: no second try at a defeat.

const TITLE := "res://scenes/title.tscn"

var _box := Control.new()  # the menu: shown and hidden as one
var _frame := MenuFrame.new()
var _list := MenuList.new()
var _moves := MoveList.new()  # these two over the menu while they're open
var _settings := SettingsMenu.new()
var _pad := false  # the last menu input came from a gamepad
var _subs_open := false  # the substitutions or the jobs (their own layer, their own input) are up


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_frame.clear = true
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	_box.add_child(_frame)
	_box.add_child(_list)
	_list.chosen.connect(_choose)
	_settings.mid_match = true
	_settings.art_changed.connect(func(): get_parent().redraw())
	for c in [_box, _moves, _settings]:
		add_child(c)


func _refresh() -> void:
	var m := get_parent() as Match
	_frame.say("Paused", "%s %d – %d %s, %d minutes" % [m.home.name, m.home.score, m.away.score, m.away.name, int(m.minute())],
		[["↑/↓", "choose"], ["Space", "go"], ["Esc", "resume"]])
	var left: Array = m.humans.map(func(h): return str(maxi(h.team.subs_left - h.team.pending.size(), 0)))
	var rows := [
		MenuList.go("resume", "Resume"),
		MenuList.link("subs", "Substitutions", " / ".join(left) + " left" if not left.is_empty() else ""),
		MenuList.link("jobs", "Player jobs"),
		MenuList.link("moves", "Moves"),
		MenuList.link("replay", "Replay", "Last %d seconds" % int(Replay.SECONDS)),
		MenuList.link("settings", "Settings"),
	]
	var quit := MenuList.link("quit", "Quit to title")
	if Match.competition == null:
		rows.append(MenuList.link("restart", "Restart match"))
	elif m.state != Match.State.FULL_TIME:  # Match.leave
		quit.value = "This %s is lost" % ("tie" if Match.competition is Cup else "match")
	rows.append(quit)
	rows[6].gap = 24.0
	_list.fill(Vector2(MenuFrame.LEFT, 100), 560.0, rows)


## Paused straight into the substitutions (a man badly hurt: Match._injury_subs) or the players' "jobs".
func open_subs(which := "subs") -> void:
	set_paused(true)
	_choose(which)


func set_paused(on: bool) -> void:
	get_tree().paused = on
	_box.visible = on
	_moves.visible = false
	_settings.close()
	_list.pick = 0
	_list.rows = []
	if on:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var press: bool = (event is InputEventKey or event is InputEventJoypadButton) and event.pressed
	if not press and not event is InputEventMouse or get_parent().replay.playing:  # a replay takes the keys
		return
	var once: bool = press and not event.is_echo()
	var toggle: bool = once and ((event is InputEventKey and event.physical_keycode == KEY_ESCAPE) \
		or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START))
	if not get_tree().paused:
		if toggle:
			set_paused(true)
			get_viewport().set_input_as_handled()
		return
	if _subs_open:  # the substitutions screen takes the keys
		return
	get_viewport().set_input_as_handled()
	if press:
		_pad = event is InputEventJoypadButton
	var back := toggle or MenuFrame.is_back(event)
	if _settings.visible:
		_settings.handle(event)
		if not _settings.visible:
			Human.bind_inputs(Match.players)  # the keys may be others now
			_box.visible = true
			_refresh()
	elif _moves.visible:
		if back:
			_moves.visible = false
			_box.visible = true
		else:
			_moves.handle(event)
	elif back:
		set_paused(false)
	elif _box.visible:
		_list.handle(event)


func _choose(id: String) -> void:
	match id:
		"resume":
			set_paused(false)
		"moves":
			_box.visible = false
			_open_moves()
		"replay":  # stepped; Esc comes back here
			_box.visible = false
			get_parent().replay.play(Replay.SECONDS, 0.5, false, func(): _box.visible = true)
		"subs", "jobs":
			var menu = (SubsMenu if id == "subs" else JobsMenu).new(get_parent(), get_parent().humans.map(func(h): return h.team))
			menu.on_close = func():
				_subs_open = false
				_box.visible = true
				_refresh()
			_subs_open = true
			_box.visible = false
			add_sibling(menu)
		"settings":
			_box.visible = false
			_settings.open()
		"restart":
			get_tree().paused = false
			get_tree().reload_current_scene()
		"quit":
			get_parent().leave()
			get_tree().paused = false
			get_tree().change_scene_to_file(TITLE)


## The move list for player 1's controlled player (all lines in autoplay), in his kit.
func _open_moves() -> void:
	var m := get_parent() as Match
	var h: Human = m.humans[0] if m and not m.humans.is_empty() and not m.autoplay else null
	var p := h.controlled if h else null
	_moves.open(p.role if p else "", h.team if h else (m.home if m else null), _pad)
