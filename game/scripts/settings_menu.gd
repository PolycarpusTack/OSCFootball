class_name SettingsMenu
extends Control
## What you set once and not per match, over the title screen: how the players look, replays, the
## keys (ControlsMenu) and the players' names (NamesMenu, when they're made up). Esc / B closes.

var _list := MenuList.new()
var _controls := ControlsMenu.new()
var _names := NamesMenu.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(MenuFrame.new("Settings", "For every match", [["↑/↓", "choose"], ["←/→", "change"], ["Space", "open"], ["Esc", "back"]]))
	add_child(_list)
	add_child(_controls)  # these two over it
	add_child(_names)
	_list.changed.connect(_change)
	_list.chosen.connect(func(id): (_controls if id == "controls" else _names).open())
	visible = false


func open() -> void:
	visible = true
	_list.pick = 0
	_list.rows = []
	refresh()


func refresh() -> void:
	var rows := [
		MenuList.choice("art", "Player art", Match.PLAYER_ART[Match.player_art()]),
		MenuList.choice("replays", "Replay after a goal", "On" if Match.replays_on else "Off"),
		MenuList.link("controls", "Controls", "Keyboard"),
	]
	if Lineup.made_up():
		var real: int = WikidataNames.status()[0]
		rows.append(MenuList.link("names", "Player names", "%d real names" % real if real > 0 else "Made up"))
	_list.fill(Vector2(MenuFrame.LEFT, 112), 760.0, rows)


func _change(id: String, step: int) -> void:
	if id == "art":
		Match.change_player_art(step)
	else:
		Match.replays_on = not Match.replays_on
	refresh()


## An event while shown.
func handle(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed)
	for over in [_controls, _names]:
		if over.visible:
			if pressed:
				over.handle(event)
				refresh()
			return
	if not _list.handle(event) and MenuFrame.is_back(event):
		visible = false
