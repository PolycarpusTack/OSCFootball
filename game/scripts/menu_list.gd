class_name MenuList
extends Control
## The rows of a menu and the keys that work them, the same on every screen: ↑/↓ (W/S, d-pad) pick a
## row, ←/→ (A/D) change a choice, Space / Enter / A chooses. The mouse picks what it points at; a
## click chooses, or changes a choice (the right button back). The screen says what happens: `chosen`
## and `changed` carry the row's id. It fills the list again after a change (fill keeps the pick).
## What doesn't fit over the keys scrolls along with the picked row.

signal chosen(id: String)
signal moved(id: String)  # another row is picked, not chosen yet
signal changed(id: String, step: int)

const ROW := MenuFrame.ROW
const GAP := 8.0
const GO := 84.0

var rows: Array = []  # go(), choice(), link() ...; each with its "rect" once filled
var pick := 0
var _at := Vector2.ZERO
var _width := 0.0
var _scroll := 0.0


## The one gold button of a screen: what you came for.
static func go(id: String, text: String) -> Dictionary:
	return {"id": id, "name": text, "kind": "go", "height": GO}


## A setting with a value that ←/→ change.
static func choice(id: String, text: String, value: String) -> Dictionary:
	return {"id": id, "name": text, "value": value, "kind": "choice", "height": ROW}


## A loudness, 0-100, with a bar: ←/→ change it, a click on the bar sets it.
static func level(id: String, text: String, percent: int) -> Dictionary:
	return {"id": id, "name": text, "value": "%d%%" % percent if percent > 0 else "Off", "level": percent, "kind": "choice", "height": ROW}


## A way to another screen; `value` says what's behind it.
static func link(id: String, text: String, value := "") -> Dictionary:
	return {"id": id, "name": text, "value": value, "kind": "link", "height": ROW}


## A line of the title screen: big letters, no panel.
static func big(id: String, text: String, value := "") -> Dictionary:
	return {"id": id, "name": text, "value": value, "kind": "big", "height": 46.0}


## A choice drawn by the screen itself, in a place of its own: draw.call(parent, picked).
static func own(id: String, rect: Rect2, draw: Callable) -> Dictionary:
	return {"id": id, "kind": "choice", "rect": rect, "draw": draw}


## A thin row of a table (MenuFrame.cells): a player, on the line-up. `back` marks it. With "turns"
## set on it, ←/→ change something about him, and choosing stays apart from that.
static func line(id: String, height: float, cells: Array, back := Color.TRANSPARENT) -> Dictionary:
	return {"id": id, "kind": "line", "height": height, "cells": cells, "back": back}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `new_rows` from `at` down; the row picked before stays picked. A row's "gap" is room left over it.
func fill(at: Vector2, width: float, new_rows: Array) -> void:
	var before := picked()
	rows = new_rows
	pick = clampi(pick, 0, maxi(rows.size() - 1, 0))
	choose_row(before)
	_at = at
	_width = width
	_place()
	_show()


## Every row its place, scrolled as little as shows the picked one.
func _place() -> void:
	var y := 0.0
	var fits := MenuFrame.FOOT - 4.0 - _at.y
	for r in rows:
		if not r.has("draw"):
			y += r.get("gap", 0.0)
			r.rect = Rect2(_at.x, y, _width, r.height)
			y += r.height
			y += 0.0 if r.kind == "line" else GAP
	var last: Dictionary = rows.back() if not rows.is_empty() else {}
	if last.is_empty() or last.has("draw"):
		return
	_scroll = clampf(_scroll, 0.0, maxf(0.0, last.rect.end.y - fits))
	if not rows[pick].has("draw"):
		_scroll = clampf(_scroll, rows[pick].rect.end.y - fits, rows[pick].rect.position.y)
	for r in rows:
		if not r.has("draw"):
			r.rect.position.y += _at.y - _scroll
			r.shown = r.rect.position.y >= _at.y - 1.0 and r.rect.end.y <= _at.y + fits + 1.0


## The picked row's id ("" without rows).
func picked() -> String:
	return rows[pick].id if pick < rows.size() else ""


func choose_row(id: String) -> void:
	for i in rows.size():
		if rows[i].id == id:
			pick = i


func value_of(id: String) -> String:
	for r in rows:
		if r.id == id:
			return r.get("value", "")
	return ""


## A key, gamepad or mouse event while the menu is shown; false when it isn't the list's.
func handle(event: InputEvent) -> bool:
	if rows.is_empty():
		return false
	if event is InputEventMouse:
		return _mouse(event)
	var key: bool = event is InputEventKey and event.pressed
	var code: Key = event.physical_keycode if key else KEY_NONE
	var pad: int = event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if code in [KEY_UP, KEY_W] or pad == JOY_BUTTON_DPAD_UP:
		_move(-1)
	elif code in [KEY_DOWN, KEY_S] or pad == JOY_BUTTON_DPAD_DOWN:
		_move(1)
	elif code in [KEY_LEFT, KEY_A] or pad == JOY_BUTTON_DPAD_LEFT:
		_change(-1)
	elif code in [KEY_RIGHT, KEY_D] or pad == JOY_BUTTON_DPAD_RIGHT:
		_change(1)
	elif (code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not event.echo) or pad in [JOY_BUTTON_A, JOY_BUTTON_START]:
		_choose()
	else:
		return false
	return true


func _mouse(event: InputEventMouse) -> bool:
	for i in rows.size():
		if rows[i].get("shown", true) and rows[i].rect.has_point(event.position):
			if i != pick:
				pick = i
				_show()
				moved.emit(picked())
			if event is InputEventMouseButton and event.pressed:
				if event.button_index == MOUSE_BUTTON_LEFT and rows[i].has("level") and _bar(rows[i].rect).grow(12.0).has_point(event.position):
					var bar := _bar(rows[i].rect)
					changed.emit(rows[i].id, roundi((event.position.x - bar.position.x) / bar.size.x * 10.0) - roundi(rows[i].level / 10.0))
				elif event.button_index == MOUSE_BUTTON_LEFT:
					_choose()
				elif event.button_index == MOUSE_BUTTON_RIGHT:
					_change(-1)
			return true
	return false


func _move(step: int) -> void:
	pick = posmod(pick + step, rows.size())
	_place()
	_show()
	moved.emit(picked())


func _change(step: int) -> void:
	if rows[pick].kind == "choice" or rows[pick].get("turns", false):
		changed.emit(rows[pick].id, step)


func _choose() -> void:
	if rows[pick].kind == "choice":
		_change(1)
	else:
		chosen.emit(rows[pick].id)


func _show() -> void:
	for c in get_children():
		c.free()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var on := i == pick
		if not r.get("shown", true):
			continue
		if r.has("draw"):
			r.draw.call(self, on)
		elif r.kind == "line":
			if on or r.back.a > 0.0:
				_rect(r.rect, r.back if r.back.a > 0.0 else MenuFrame.PICKED)
			if on:
				_rect(Rect2(r.rect.position, Vector2(5, r.rect.size.y)), MenuFrame.GOLD)
			MenuFrame.cells(self, r.rect, r.cells)
		elif r.kind == "go":
			_gold(r, on)
		elif r.kind == "big":
			_big(r, on)
		else:
			MenuFrame.option(self, r.rect.position, r.rect.size.x, r.name, r.value, on, r.kind == "choice")
			if r.has("level"):
				var bar := _bar(r.rect)
				_rect(bar, Color(1, 1, 1, 0.14))
				_rect(Rect2(bar.position, Vector2(bar.size.x * r.level / 100.0, bar.size.y)), MenuFrame.GOLD if on else MenuFrame.GREY)


## A level's bar, in the middle of its row.
static func _bar(row: Rect2) -> Rect2:
	return Rect2(row.position.x + row.size.x * 0.4, row.get_center().y - 4.0, row.size.x * 0.38, 8.0)


func _gold(r: Dictionary, on: bool) -> void:
	if on:  # a white edge says the keys are on it
		_rect(r.rect.grow(4.0), Color.WHITE)
		_rect(r.rect.grow(2.0), Color("070b14"))
	_rect(r.rect, MenuFrame.GOLD if on else Color(MenuFrame.GOLD, 0.82))
	_text(r.name, 44, Color("14140a"), r.rect, 22.0)


func _big(r: Dictionary, on: bool) -> void:
	if on:
		_rect(r.rect, MenuFrame.PICKED)
		_rect(Rect2(r.rect.position, Vector2(5, r.rect.size.y)), MenuFrame.GOLD)
	_text(r.name, 30, Color.WHITE if on else MenuFrame.GREY, r.rect, 22.0)
	if r.value != "":
		_text(r.value, 18, MenuFrame.GOLD if on else MenuFrame.GREY, r.rect, 22.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _rect(rect: Rect2, colour: Color) -> void:
	var c := ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	c.color = colour
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)


func _text(text: String, letters: int, colour: Color, rect: Rect2, inset: float, side := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var l := UiText.label(text, letters, colour, 0)
	l.position = rect.position + Vector2(inset, 0)
	l.size = rect.size - Vector2(inset * 2.0, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = side
	add_child(l)
