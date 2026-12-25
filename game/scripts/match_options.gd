extends Control
## Match options, between the team sheet and kick-off: Up / Down (W / S, d-pad) picks a row,
## Left / Right (A / D) changes it, Space / Enter / Start kicks off, Esc goes back. The
## choices live in Match's static vars, so they're kept for the next match.

const MATCH := "res://scenes/main.tscn"
const TEAM_MANAGER := "res://scenes/team_manager.tscn"
const HALF_LENGTHS := [2, 3, 5, 10, 20, 45]  # real minutes per half
const TOP := 130.0
const ROW := 47.0
const ROWS := 11  # the rows before the Chaos modifiers, shown in Chaos Football only

var _row := 0
var _page := Control.new()  # the rows, rebuilt on each refresh


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(MenuFrame.new("MATCH OPTIONS", "%s v %s" % [Match.home_club, Match.away_club],
		[["↑/↓", "choose"], ["←/→", "change"], ["SPACE", "kick off"], ["ESC", "back"]]))
	add_child(_page)
	_refresh()


## [name, current value as shown] per row.
func _rows() -> Array:
	return [
		["MODE", "CHAOS FOOTBALL" if Match.chaos else "CLASSIC FOOTBALL"],
		["PITCH", "INDOOR (5 A SIDE)" if Pitch.indoor else "OUTDOOR (11 A SIDE)"],
		["HALF LENGTH", "%d MIN" % Match.half_minutes],
		["OFFSIDE", "NONE INDOORS" if Pitch.indoor else ("ON" if Match.offside_on else "OFF")],
		["FOULS", "ON" if Match.fouls_on else "OFF"],
		["CARDS", "ON" if Match.cards_on else "OFF"],
		["MATCH", "KNOCKOUT (EXTRA TIME, PENALTIES)" if Match.knockout else "FRIENDLY"],
		["REFEREE", Match.STRICTNESS[Match.strictness][0]],
		["PLAYERS", Match.PLAYER_ART[Match.player_art()]],
		["INJURIES", "ON" if Match.injuries_on else "OFF"],
		["REPLAYS", "ON" if Match.replays_on else "OFF"],
	] + (Match.MODIFIERS.map(func(m): return [m.to_upper(), "ON" if m in Match.modifiers else "OFF"]) if Match.chaos else [])


func _refresh() -> void:
	for c in _page.get_children():
		c.free()
	var rows := _rows()
	_row = mini(_row, rows.size() - 1)
	for i in rows.size():  # the match left, the Chaos modifiers in a column of their own
		var extra := i >= ROWS
		MenuFrame.option(_page, Vector2(720.0 if extra else MenuFrame.LEFT, TOP + (i - ROWS if extra else i) * ROW), 520.0 if extra else 640.0,
			rows[i][0], rows[i][1], i == _row)
	if Match.chaos:
		for heading in [["THE MATCH", MenuFrame.LEFT], ["CHAOS EXTRAS", 720.0]]:
			var l := UiText.label(heading[0], 16, MenuFrame.GOLD, 0)
			l.position = Vector2(heading[1], TOP - 30.0)
			_page.add_child(l)


## Change the picked row's value one step.
func _change(step: int) -> void:
	match _row:
		0: Match.chaos = not Match.chaos
		1: Pitch.indoor = not Pitch.indoor
		2:
			var i := HALF_LENGTHS.find(Match.half_minutes)
			Match.half_minutes = HALF_LENGTHS[posmod((i if i >= 0 else 1) + step, HALF_LENGTHS.size())]
		3: Match.offside_on = not Match.offside_on
		4: Match.fouls_on = not Match.fouls_on
		5: Match.cards_on = not Match.cards_on
		6: Match.knockout = not Match.knockout
		7: Match.strictness = clampi(Match.strictness + step, 0, Match.STRICTNESS.size() - 1)
		8: Match.change_player_art(step)
		9: Match.injuries_on = not Match.injuries_on
		10: Match.replays_on = not Match.replays_on
		_:
			var m: String = Match.MODIFIERS[_row - ROWS]
			if m in Match.modifiers:
				Match.modifiers.erase(m)
			else:
				Match.modifiers.append(m)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var button: bool = event is InputEventJoypadButton and event.pressed
	var n := _rows().size()
	if (key and event.physical_keycode in [KEY_UP, KEY_W]) or (button and event.button_index == JOY_BUTTON_DPAD_UP):
		_row = posmod(_row - 1, n)
		_refresh()
	elif (key and event.physical_keycode in [KEY_DOWN, KEY_S]) or (button and event.button_index == JOY_BUTTON_DPAD_DOWN):
		_row = posmod(_row + 1, n)
		_refresh()
	elif (key and event.physical_keycode in [KEY_LEFT, KEY_A]) or (button and event.button_index == JOY_BUTTON_DPAD_LEFT):
		_change(-1)
	elif (key and event.physical_keycode in [KEY_RIGHT, KEY_D]) or (button and event.button_index == JOY_BUTTON_DPAD_RIGHT):
		_change(1)
	elif (key and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) or (button and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]):
		get_tree().change_scene_to_file(MATCH)
	elif (key and event.physical_keycode == KEY_ESCAPE) or (button and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]):
		get_tree().change_scene_to_file(TEAM_MANAGER)
