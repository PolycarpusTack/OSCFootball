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
const PANEL := Color(1, 1, 1, 0.045)
const PICKED := Color(1.0, 0.85, 0.2, 0.16)
const SIZE := 16  # the keys' letters; smaller only when they don't fit

var title := UiText.label("", 32, GOLD, 0)
var where := UiText.label("", 16, GREY, 0)
var _keys: Array = []


func _init(name_ := "", where_ := "", keys: Array = []) -> void:
	title.position = Vector2(LEFT, 4)
	add_child(title)
	where.position = Vector2(LEFT, 43)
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var top := Color("101a2e")
	var bottom := Color("070b14")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	draw_rect(Rect2(0, 0, size.x, HEAD - 12.0), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(0, HEAD - 12.0, size.x, 2), Color(GOLD, 0.55))
	draw_rect(Rect2(0, FOOT, size.x, size.y - FOOT), Color(0, 0, 0, 0.4))
	var font := ThemeDB.fallback_font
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


## A choice on `parent`: its name left, its value in a column of its own, the picked one lit with
## the arrows that change it. A row without a value ("") is a button.
static func option(parent: Node, at: Vector2, width: float, name: String, value: String, picked: bool) -> void:
	var back := ColorRect.new()
	back.position = at
	back.size = Vector2(width, 40)
	back.color = PICKED if picked else PANEL
	parent.add_child(back)
	if picked:
		var mark := ColorRect.new()
		mark.size = Vector2(4, 40)
		mark.color = GOLD
		back.add_child(mark)
	var l := UiText.label(name, 20, Color.WHITE if picked else GREY, 0)
	l.position = Vector2(18, 6)
	back.add_child(l)
	if value != "":
		var v := UiText.label(("◀  %s  ▶" if picked else "%s") % value, 20, GOLD if picked else Color.WHITE, 0)
		v.position = Vector2(width * 0.18, 6)
		v.size.x = width * 0.82 - 18.0
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.clip_text = true
		back.add_child(v)
