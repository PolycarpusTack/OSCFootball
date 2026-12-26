class_name ControlsMenu
extends Control
## The Controls page of the settings: both players' keys, one per action.
## ↑ / ↓ picks an action, ← / → the player, Enter / Space / A (or a click on a key) waits for the new
## key and says so large, since any key then counts, the arrows too (Esc / B: keep the old one). A
## key another action has is swapped over (Human.rebind). The last row puts every key back. Esc / B closes. The gamepad's buttons are fixed and listed below.

const NAMES := {"move_up": "Up", "move_down": "Down", "move_left": "Left", "move_right": "Right",
	"shoot": "Shoot / tackle", "pass": "Pass", "switch": "Switch / dodge / skill", "special": "Special (hold, + a button)",
	"tactic_1": "Tactic 1: balanced", "tactic_2": "Tactic 2: attack", "tactic_3": "Tactic 3: defend", "tactic_4": "Tactic 4: all out"}
const RESET := "Reset to defaults"
const TOP := 126.0
const ROW := 36.0
const COLUMNS := [60.0, 440.0, 760.0]  # the action, player 1's key, player 2's
const WIDTH := 1040.0

var row := 0  # an index of Human.ACTIONS, or ACTIONS.size() for the reset row
var player := 0
var waiting := false  # for the key to bind
var _labels: Array = []  # per row: [name, player 1's key, player 2's]
var _back := ColorRect.new()  # behind the picked row
var _ask := ColorRect.new()  # over the list while waiting
var _ask_text: RichTextLabel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.size = Vector2(WIDTH, ROW)
	_back.color = MenuFrame.PICKED
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	for i in 2:
		_add_label(Vector2(COLUMNS[i + 1], TOP - 34.0), 18, MenuFrame.GREY).text = "Player %d" % (i + 1)
	for i in Human.ACTIONS.size() + 1:
		_labels.append(COLUMNS.map(func(x): return _add_label(Vector2(x, TOP + i * ROW + 2.0), 22, Color.WHITE)))
	_add_label(Vector2(COLUMNS[0], TOP + (Human.ACTIONS.size() + 1) * ROW + 10.0), 16, MenuFrame.GREY).text = \
		("Gamepad (fixed): d-pad or stick move, B shoot, A pass, X / LB switch, Y special; right stick tactics: ← 1, ↑ 2, ↓ 3, → 4.\n"
		+ "Playing alone, player 1 moves with the arrows too.")
	_ask.color = MenuFrame.GOLD  # its edge
	_ask.position = Vector2(190, 270)
	_ask.size = Vector2(900, 180)
	_ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ask)
	var inside := ColorRect.new()
	inside.color = Color("070b14")
	inside.position = Vector2(4, 4)
	inside.size = _ask.size - Vector2(8, 8)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ask.add_child(inside)
	_ask_text = _add_label(Vector2(190, 300), 40, Color.WHITE)
	_ask_text.size.x = _ask.size.x
	_ask_text.reparent(_ask)
	visible = false


func _add_label(at: Vector2, font_size: int, colour: Color) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	l.size = Vector2(1160, 0)
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_color_override("default_color", colour)
	add_child(l)
	return l


func open() -> void:
	row = 0
	player = 0
	waiting = false
	visible = true
	_refresh()


## An event while shown. False when it closes the screen.
func handle(event: InputEvent) -> bool:
	if event is InputEventMouse:
		_mouse(event)
		return true
	var key: bool = event is InputEventKey and event.pressed
	var code: Key = event.physical_keycode if key else KEY_NONE
	var pad: int = event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if waiting:
		if key and not event.echo:
			waiting = false
			if code != KEY_ESCAPE:
				Human.rebind(player, Human.ACTIONS[row], code)
			_refresh()
		elif pad == JOY_BUTTON_B:
			waiting = false
			_refresh()
		return true
	if MenuFrame.is_back(event):
		visible = false
		return false
	var rows := Human.ACTIONS.size() + 1
	if code in [KEY_UP, KEY_W] or pad == JOY_BUTTON_DPAD_UP:
		row = (row + rows - 1) % rows
	elif code in [KEY_DOWN, KEY_S] or pad == JOY_BUTTON_DPAD_DOWN:
		row = (row + 1) % rows
	elif code in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D] or pad in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		player = 1 - player
	elif (code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not event.echo) or pad == JOY_BUTTON_A:
		_choose()
	_refresh()
	return true


## The picked key waits for another, or the last row resets them.
func _choose() -> void:
	if row == Human.ACTIONS.size():
		Human.reset_keys()
	else:
		waiting = true


func _mouse(event: InputEventMouse) -> void:
	var over := floori((event.position.y - TOP) / ROW)
	if waiting or over < 0 or over > Human.ACTIONS.size() or event.position.x < MenuFrame.LEFT or event.position.x > MenuFrame.LEFT + WIDTH:
		return
	row = over
	if event.position.x >= COLUMNS[1]:
		player = 0 if event.position.x < COLUMNS[2] else 1
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_choose()
	_refresh()


func _refresh() -> void:
	_ask.visible = waiting
	if waiting:
		_ask_text.text = "[center][color=#ffd933]Press the new key[/color]\n[font_size=26]Player %d: %s[/font_size]\n[font_size=18][color=#aab3c5]%s[/color][/font_size][/center]" % [
			player + 1, NAMES[Human.ACTIONS[row]], UiText.hint([["Esc / B", "keep %s" % Human.button_name(player, Human.ACTIONS[row], false)]])]
	_back.position = Vector2(MenuFrame.LEFT, TOP + row * ROW)
	for i in _labels.size():
		var selected := i == row
		var text: String = RESET if i == Human.ACTIONS.size() else NAMES[Human.ACTIONS[i]]
		_labels[i][0].text = "[color=%s]%s[/color]" % ["#ffffff" if selected else "#aab3c5", text]
		for p in 2:
			var cell: RichTextLabel = _labels[i][p + 1]
			if i == Human.ACTIONS.size():
				cell.text = ""
				continue
			var k := "Press a key" if selected and p == player and waiting else Human.button_name(p, Human.ACTIONS[i], false)
			var on := selected and p == player
			cell.text = "[bgcolor=%s][color=%s] %s [/color][/bgcolor]" % ["#ffd933" if on else "#ffffff2a", "#14140a" if on else "#ffffff", k]
