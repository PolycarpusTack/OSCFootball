class_name SettingsMenu
extends Control
## What you set once and not per match, over the title screen and the pause menu, a page each: the
## picture and sound (GameSettings: the match shows new player art at once), the keys (ControlsMenu) and the players' names (NamesMenu: only
## when they're made up, and not halfway a match). Tab (LB/RB) or a click turns the page, Esc / B closes.

signal art_changed

const SAMPLE_SECONDS := 1.6

var mid_match := false  # over the pause menu
var page := 0
var _pages: Array = []  # their names
var _frame := MenuFrame.new()
var _list := MenuList.new()
var _controls := ControlsMenu.new()
var _names := NamesMenu.new()
var _sample := AudioStreamPlayer.new()  # what a volume sounds like, as it's changed
var _sample_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in [_frame, _list, _controls, _names, _sample]:
		add_child(c)
	_list.changed.connect(_change)
	visible = false


func open() -> void:
	_pages = ["Picture and sound", "Controls"] + (["Player names"] if Lineup.made_up() and not mid_match else [])
	visible = true
	_list.pick = 0
	_list.rows = []
	show_page(0)


func show_page(which: int) -> void:
	page = posmod(which, _pages.size())
	_list.visible = page == 0
	for i in 2:
		var over: Control = [_controls, _names][i]
		if page == i + 1:
			over.open()
		else:
			over.visible = false
	refresh()


func refresh() -> void:
	_frame.tabs(_pages, page)
	var first: Array = [["↑/↓", "choose"], ["←/→", "change"]] if page == 0 else [["↑/↓", "choose"], ["←/→", "player"], ["Space", "new key"]] \
		if page == 1 else [["↑/↓", "choose"], ["Space", "go"]]
	_frame.say("Settings", "Kept for every match", first + [["Tab", "other page"], ["Esc", "back"]])
	var rows := [
		MenuList.choice("art", "Player art", Match.PLAYER_ART[Match.player_art()]),
		MenuList.choice("replays", "Replay after a goal", "On" if Match.replays_on else "Off"),
		MenuList.choice("screen", "Screen", "Full screen" if GameSettings.full_screen else "Window"),
	]
	for b: String in GameSettings.BUSES:
		rows.append(MenuList.level(b, "%s volume" % b, GameSettings.volumes[b]))
	rows[3].gap = 24.0  # the sound under the picture
	_list.fill(Vector2(MenuFrame.LEFT, 112), 760.0, rows)


func _change(id: String, step: int) -> void:
	match id:
		"art":
			Match.change_player_art(step)
			art_changed.emit()
		"replays": Match.replays_on = not Match.replays_on
		"screen": GameSettings.toggle_full_screen()
		_:
			GameSettings.set_volume(id, GameSettings.volumes[id] + step * GameSettings.STEP)
			_play_sample(id)
	GameSettings.save()
	refresh()


## A little of what's on `bus_name`; not of the music where it's playing already.
func _play_sample(bus_name: String) -> void:
	if bus_name == "Music" and not mid_match:
		return
	if _sample.playing and _sample.bus == bus_name and bus_name != "Effects":
		_sample_left = SAMPLE_SECONDS
		return
	_sample.bus = GameSettings.bus(bus_name)
	_sample.volume_db = -8.0 if bus_name == "Crowd" else 0.0  # as loud as in the match
	_sample.stream = load("res://brand/title_music.ogg") if bus_name == "Music" else \
		Match._sound(Match.CROWD_SOUND, "crowd") if bus_name == "Crowd" else Match._sound("res://assets/audio/sfx/%s.wav" % Match.SFX.whistle, "whistle")
	_sample.play(60.0 if bus_name == "Music" else 0.0)  # in the thick of it, not the quiet start
	_sample_left = SAMPLE_SECONDS


func _process(delta: float) -> void:
	if _sample_left > 0.0:
		_sample_left -= delta
		if _sample_left <= 0.0:
			_sample.stop()


func close() -> void:
	_sample_left = 0.0
	_sample.stop()
	visible = false


## An event while shown.
func handle(event: InputEvent) -> void:
	if page == 1 and _controls.waiting:  # the next key is the new one, whichever it is
		_controls.handle(event)
		return
	var tab := _frame.tab_clicked(event)
	if tab >= 0:
		show_page(tab)
	elif MenuFrame.is_tab(event):
		show_page(page + 1)
	elif page == 0:
		if not _list.handle(event) and MenuFrame.is_back(event):
			close()
	elif not (_controls if page == 1 else _names).handle(event):
		close()
