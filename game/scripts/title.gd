extends Control
## Boot sequence: the PTE intro video and its end card (any key skips; only the first time), then the
## title screen with the title music and its menu, a list: Continue (the last save, when there is
## one), Quick match, Cup and season (a page of its own: new or load), How to play (MoveList) and
## Settings (SettingsMenu). ↑/↓ and Space, a gamepad or the mouse; Esc / B goes back a page.

const INTRO := "res://brand/intro.ogv"
const INTRO_END := "res://brand/intro_end.png"
const INTRO_END_SECONDS := 3.0  # the end card stays up this long after the video
const TITLE := "res://brand/title.png"
const MUSIC := "res://brand/title_music.ogg"  # "Stadium Breakbeat", cut to end on bar 40 of the loop
const MUSIC_LOOP_FROM := 52.722  # seconds: after the build-up, 160 beats before the end (139.8 BPM)
const HOME := Vector2(MenuFrame.LEFT, 408)  # the list's place, under the title card's letters

static var page := "home"  # or "competitions"; kept, so Esc from a cup's setup comes back to it
static var _seen := false  # the intro has played

var _video := VideoStreamPlayer.new()
var _end_card := TextureRect.new()
var _title := TextureRect.new()
var _menu := Control.new()  # everything over the title card
var _shade := ColorRect.new()  # behind the list on the title card
var _frame := MenuFrame.new()
var _list := MenuList.new()
var _music := AudioStreamPlayer.new()
var _moves := MoveList.new()
var _settings := SettingsMenu.new()
var _pad := false  # the last press was a gamepad's: the moves show its buttons


func _ready() -> void:
	GameSettings.load_saved()
	UiText.apply_font(Match.rendered)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for c: Control in [_video, _end_card, _title]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	_video.expand = true
	_video.stream = load(INTRO)
	_video.finished.connect(_show_end_card)
	_end_card.texture = load(INTRO_END)
	_end_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_end_card.visible = false
	_title.texture = load(TITLE)
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.visible = false
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	add_child(_menu)
	_shade.color = Color(0.02, 0.04, 0.08, 0.86)
	_shade.position = Vector2(0, HOME.y - 16.0)
	_menu.add_child(_shade)
	_menu.add_child(_frame)
	_menu.add_child(_list)
	_list.chosen.connect(_choose)
	var music: AudioStreamOggVorbis = load(MUSIC)
	music.loop = true
	music.loop_offset = MUSIC_LOOP_FROM
	_music.stream = music
	_music.bus = GameSettings.bus("Music")
	_video.bus = GameSettings.bus("Music")
	add_child(_music)
	add_child(_moves)  # last: over everything
	add_child(_settings)
	for c: Control in [self, back, _video, _end_card, _title, _menu, _shade]:  # the mouse is the list's
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _seen:
		_show_title()
	else:
		_seen = true
		_video.play()


func _process(_delta: float) -> void:
	# the 16:9 video fitted to the window
	var w := minf(size.x, size.y * 16.0 / 9.0)
	_video.size = Vector2(w, w * 9.0 / 16.0)
	_video.position = (size - _video.size) / 2.0


func _show_end_card() -> void:
	_video.visible = false
	_end_card.visible = true
	await get_tree().create_timer(INTRO_END_SECONDS).timeout
	if _end_card.visible:  # not skipped meanwhile
		_show_title()


func _show_title() -> void:
	_video.stop()
	_video.visible = false
	_end_card.visible = false
	_title.visible = true
	_menu.visible = true
	_refresh()
	_music.play()


func _refresh() -> void:
	var home := page == "home"
	_frame.bare = home
	_shade.visible = home
	if home:
		var rows := [MenuList.big("match", "Quick match"), MenuList.big("competitions", "Cup and season"),
			MenuList.big("moves", "How to play"), MenuList.big("settings", "Settings")]
		var last := CupScreen.last_save()
		if last > 0:
			var save: Dictionary = SaveGame.list()[last - 1]
			rows.push_front(MenuList.big("continue", "Continue", "%s, %s" % [save.club, save.round.to_lower()]))
		_shade.size = Vector2(560, MenuFrame.FOOT - _shade.position.y)
		_frame.say("", "", [["↑/↓", "choose"], ["Space", "go"]])
		_list.fill(HOME + Vector2(0, 0 if last > 0 else 26), 500.0, rows)
	else:
		var saved := SaveGame.list().filter(func(s): return s.has("date")).size()
		_frame.say("Cup and season", "Start something new or load a save", [["↑/↓", "choose"], ["Space", "go"], ["Esc", "back"]])
		_list.fill(Vector2(MenuFrame.LEFT, 112), 760.0, [MenuList.link("season", "New season", "18 clubs, 34 rounds"),
			MenuList.link("cup", "New cup", "4, 8 or 16 clubs"), MenuList.link("load", "Load", "%d saved" % saved if saved > 0 else "Nothing saved yet")])


func _open_page(which: String) -> void:
	var from := page
	page = which
	_list.pick = 0
	_list.rows = []
	_refresh()
	_list.choose_row(from)  # back on the row that led there
	_refresh()


func _choose(id: String) -> void:
	Match.leave_competition()  # a competition left halfway (pause menu → title) comes back from its save
	match id:
		"competitions": _open_page(id)
		"settings": _settings.open()
		"moves":
			var clubs := Team.league()  # the previews wear the first club's kit
			_moves.open("", Team.from_league(clubs[0].name) if not clubs.is_empty() else null, _pad)
		"continue": _go(CupScreen.open_save(CupScreen.last_save()))
		"match":
			QuickMatch.start_on = "go"
			_go(QuickMatch.SCENE)
		"season": _go(SeasonScreen.SCENE)
		"cup", "load":
			CupScreen.continuing = id == "load"
			_go(CupScreen.SCENE)


func _go(scene: String) -> void:
	if scene != "":
		get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_pad = event is InputEventJoypadButton
	if _settings.visible:
		_settings.handle(event)
	elif _moves.visible:
		if MenuFrame.is_back(event):
			_moves.visible = false
		else:
			_moves.handle(event)
	elif not _menu.visible:
		if pressed or (event is InputEventMouseButton and event.pressed):
			_show_title()
	elif not _list.handle(event) and MenuFrame.is_back(event) and page != "home":
		_open_page("home")
