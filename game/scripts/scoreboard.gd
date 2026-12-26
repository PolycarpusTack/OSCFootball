class_name Scoreboard
extends Control
## The score, top left in the match: each side's colour and letters round the goals, then the clock.
## In Chaos each side's energy runs under its own half, in the supers' segments, yellow from the
## first one it can spend. The human sides' tactics are underneath.

const H := 40.0
const TEAM := 86.0
const GOALS := 84.0
const CLOCK := 88.0
const BACK := Color(0.04, 0.05, 0.09, 0.88)
const DARK := Color(0.0, 0.0, 0.0, 0.92)
const GOLD := Color("ffd933")

var match_game: Match
var tactics := Label.new()
var then: Array = []  # in a replay: both scores and the minute as they were (Match.hud); else now's
var _crests: Array[Texture2D] = []


func _init(m: Match) -> void:
	match_game = m


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(16, 14)
	for t: Team in [match_game.home, match_game.away]:
		var path := Match.CLUBS + "%s.png" % t.short
		_crests.append(load(path) if ResourceLoader.exists(path) else null)
	tactics.add_theme_font_size_override("font_size", 14)
	tactics.add_theme_color_override("font_color", GOLD)
	tactics.add_theme_color_override("font_outline_color", Color.BLACK)
	tactics.add_theme_constant_override("outline_size", 5)
	tactics.position = Vector2(0, H + (16.0 if Match.chaos else 2.0))
	add_child(tactics)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var m := match_game
	var sides: Array[Team] = [m.home, m.away]
	var whole := TEAM * 2.0 + GOALS
	draw_rect(Rect2(0, 0, whole, H), BACK)
	draw_rect(Rect2(TEAM, 0, GOALS, H), DARK)
	for i in 2:
		var x := (TEAM + GOALS) * i
		draw_rect(Rect2(x + (TEAM - 7.0) * i, 0, 7, H), sides[i].colour)
		if _crests[i]:
			draw_texture_rect(_crests[i], Rect2(x + (11.0 if i == 0 else TEAM - 33.0), 9, 22, 22), false)
			_text(sides[i].short, Rect2(x + (32.0 if i == 0 else 4.0), 0, 50, H), 20)
		else:
			_text(sides[i].short, Rect2(x + 7.0 * (1 - i), 0, TEAM - 7.0, H), 22)
	_text("%d – %d" % ([then[0], then[1]] if then else [m.home.score, m.away.score]), Rect2(TEAM, 0, GOALS, H), 28)
	var minutes: float = then[2] if then else m.minute()
	draw_rect(Rect2(whole + 4.0, 0, CLOCK, H), BACK)
	_text("%02d:%02d" % [int(minutes), int(fmod(minutes, 1.0) * 60.0)], Rect2(whole + 4.0, 0, CLOCK, H), 22, Color("d8dce6"))
	if Match.chaos:
		for i in 2:
			_energy(sides[i], Rect2((whole / 2.0 + 1.0) * i, H + 3.0, whole / 2.0 - 1.0, 9.0))


func _energy(t: Team, bar: Rect2) -> void:
	draw_rect(bar, DARK)
	var level: float = t.energy / Supers.SEGMENT
	var segments := int(Supers.MAX_ENERGY / Supers.SEGMENT)
	var w := (bar.size.x - 2.0) / segments
	var full: bool = t.energy >= Supers.MAX_ENERGY
	for k in segments:
		var part := clampf(level - k, 0.0, 1.0)
		var colour := GOLD if k < ready_segments(t) else Color("8fa0bd")
		if full:  # everything can be spent: it glows
			colour = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
		draw_rect(Rect2(bar.position + Vector2(2.0 + w * k, 2.0), Vector2((w - 2.0) * part, bar.size.y - 4.0)), colour)
	if energy_text(t) != "":
		var at := bar.get_center() + Vector2(-20.0, 5.0)
		draw_string_outline(ThemeDB.fallback_font, at, energy_text(t), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 14, 5, Color.BLACK)
		draw_string(ThemeDB.fallback_font, at, energy_text(t), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 14, GOLD)


## Segments filled to the end: each can be spent.
func ready_segments(t: Team) -> int:
	return int(t.energy / Supers.SEGMENT)


## What's written over a side's energy.
func energy_text(t: Team) -> String:
	return "MAX!" if t.energy >= Supers.MAX_ENERGY else ""


func _text(text: String, box: Rect2, font_size: int, colour := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	var y := box.position.y + (box.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(box.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, font_size, colour)
