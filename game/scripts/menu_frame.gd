class_name MenuFrame
extends Control
## What every menu screen has in common, always in the same place: a quiet dark ground, the screen's
## name top left with a line under it that says where you are, and the keys that work here along
## the bottom, each on its cap. The screens put their own things between HEAD and FOOT.

const HEAD := 84.0
const FOOT := 672.0
const LEFT := 40.0
const GOLD := Color("ffd933")
const GREY := Color("aab3c5")
const ROW := 54.0  # an option's height
const PANEL := Color(1, 1, 1, 0.045)
const PICKED := Color(1.0, 0.85, 0.2, 0.16)
const SIZE := 18  # the keys' letters; smaller only when they don't fit

var title := UiText.label("", 34, Color.WHITE, 0)
var where := UiText.label("", 16, GREY, 0)
var _keys: Array = []
var _tabs: Array = []  # the screen's pages, top right
var _tab := 0
var clear := false  # the match shows through: the pause menu
var bare := false  # only the keys: over the title card


func _init(name_ := "", where_ := "", keys: Array = []) -> void:
	title.position = Vector2(LEFT, 1)
	add_child(title)
	where.position = Vector2(LEFT, 45)
	add_child(where)
	say(name_, where_, keys)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280, 720)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `keys`: [[key, what it does], ...], the most used first.
func say(name_: String, where_: String, keys: Array) -> void:
	title.text = name_
	where.text = where_
	_keys = keys
	queue_redraw()


## The screen's pages, top right, `on` lit. Tab (LB/RB) or a click goes to another.
func tabs(names: Array, on: int) -> void:
	_tabs = names
	_tab = on
	queue_redraw()


func _tab_rects() -> Array:
	var x := size.x - LEFT
	var rects := []
	for i in range(_tabs.size() - 1, -1, -1):
		var w := ThemeDB.fallback_font.get_string_size(_tabs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 32.0
		x -= w
		rects.push_front(Rect2(x, 14, w, HEAD - 26.0))
	return rects


## The page whose tab this event clicks, or -1.
func tab_clicked(event: InputEvent) -> int:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var rects := _tab_rects()
		for i in rects.size():
			if rects[i].has_point(event.position):
				return i
	return -1


static func is_back(event: InputEvent) -> bool:
	return (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK])


static func is_tab(event: InputEvent) -> bool:
	return (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var top := Color("101a2e")
	var bottom := Color("070b14")
	if clear:
		var dark := Color(0.02, 0.03, 0.06, 0.95)
		var side := size.x * 0.4  # the rows' side; from there it clears up
		draw_rect(Rect2(0, 0, side, size.y), Color(dark, 0.9))
		draw_polygon(PackedVector2Array([Vector2(side, 0), Vector2(size.x, 0), size, Vector2(side, size.y)]),
			PackedColorArray([Color(dark, 0.9), Color(dark, 0.25), Color(dark, 0.25), Color(dark, 0.9)]))
		draw_rect(Rect2(0, 0, size.x, HEAD - 12.0), dark)
		draw_rect(Rect2(0, HEAD - 12.0, size.x, 2), Color(GOLD, 0.55))
	elif not bare:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([top, top, bottom, bottom]))
		draw_rect(Rect2(0, 0, size.x, HEAD - 12.0), Color(0, 0, 0, 0.28))
		draw_rect(Rect2(0, HEAD - 12.0, size.x, 2), Color(GOLD, 0.55))
	draw_rect(Rect2(0, FOOT, size.x, size.y - FOOT), Color(0, 0, 0, 0.88 if clear else 0.7 if bare else 0.4))
	var font := ThemeDB.fallback_font
	var rects := _tab_rects()
	for i in rects.size():
		var r: Rect2 = rects[i]
		draw_string(font, r.position + Vector2(16, 32), _tabs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE if i == _tab else GREY)
		if i == _tab:
			draw_rect(Rect2(r.position.x, r.end.y - 4.0, r.size.x, 4), GOLD)
	var letters := SIZE
	while letters > 11 and _keys_width(font, letters) > size.x - LEFT * 2.0:
		letters -= 1
	var x := LEFT
	for k in _keys:
		var w := font.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var cap := Rect2(x, FOOT + 11.0, w + 14.0, 26.0)
		draw_rect(cap, Color(1, 1, 1, 0.16))
		draw_rect(Rect2(cap.position + Vector2(0, 24), Vector2(cap.size.x, 2)), Color(1, 1, 1, 0.3))
		draw_string(font, Vector2(x + 7.0, FOOT + 30.0), k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
		x += cap.size.x + 7.0
		draw_string(font, Vector2(x, FOOT + 30.0), k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, GREY)
		x += font.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 22.0


func _keys_width(font: Font, letters: int) -> float:
	var w := 0.0
	for k in _keys:
		w += font.get_string_size(k[0] + k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 43.0
	return w


## The columns of a table's row in `rect`, each a Dictionary: {"x", "text", "colour"} and, for a
## column that ends or is centred, "w" and "align"; or a bar: {"x", "w", "level" (0-1), "colour"}.
static func cells(parent: Node, rect: Rect2, columns: Array) -> void:
	for c in columns:
		if c.has("level"):
			for part in [[1.0, Color(1, 1, 1, 0.14)], [c.level, c.colour]]:
				var bar := ColorRect.new()
				bar.position = rect.position + Vector2(c.x, rect.size.y / 2.0 - 4.0)
				bar.size = Vector2(c.w * part[0], 8)
				bar.color = part[1]
				bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				parent.add_child(bar)
			continue
		var l := UiText.label(str(c.text), mini(20, roundi(rect.size.y * 0.83)), c.get("colour", Color.WHITE), 0)
		l.position = rect.position + Vector2(c.x, 0)
		l.size.y = rect.size.y
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if c.has("w"):
			l.size.x = c.w
			l.horizontal_alignment = c.get("align", HORIZONTAL_ALIGNMENT_LEFT)
			l.clip_text = true
		parent.add_child(l)


## A choice on `parent`: its name left, its value in a column of its own, the picked one lit with
## the arrows that change it (`arrows`: not for a row that leads elsewhere). Without a value it's a button.
static func option(parent: Node, at: Vector2, width: float, name: String, value: String, picked: bool, arrows := true) -> void:
	var back := ColorRect.new()
	back.position = at
	back.size = Vector2(width, ROW)
	back.color = PICKED if picked else PANEL
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(back)
	if picked:
		var mark := ColorRect.new()
		mark.size = Vector2(5, ROW)
		mark.color = GOLD
		back.add_child(mark)
	var l := UiText.label(name, 26, Color.WHITE if picked else GREY, 0)
	l.position = Vector2(20, 0)
	l.size.y = ROW
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back.add_child(l)
	if value != "":
		var v := UiText.label(("◀  %s  ▶" if picked and arrows else "%s") % value, 26, GOLD if picked else Color.WHITE, 0)
		v.position = Vector2(width * 0.18, 0)
		v.size = Vector2(width * 0.82 - 20.0, ROW)
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.clip_text = true
		back.add_child(v)
