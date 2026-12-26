class_name MatchText
extends Control
## A manager match in words (Match.view), and between its highlights when only those are shown: what the commentary said, minute by minute, the
## newest on top; beside it a small pitch with everybody on it, who has the ball, and the numbers so far.

const FEED := Rect2(24, 132, 640, 446)
const PITCH := Rect2(704, 132, 552, 357)
const SAID := 22  # letters of the newest line, and of the others
const BEFORE := 17

var match_game: Match


func _init(m: Match) -> void:
	match_game = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = match_game.in_text()
	if visible:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b1322"))
	_draw_news()
	_draw_feed()
	_draw_pitch()
	_draw_numbers()


## What the banner says in the match itself, on one line over the commentary.
func _draw_news() -> void:
	var news := match_game._banner.text.replace("\n", "  ")
	if news != "":
		draw_rect(Rect2(FEED.position.x, 98, FEED.size.x, 30), Color(MenuFrame.GOLD, 0.16))
		var letters := 22
		while letters > 12 and _font().get_string_size(news, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > FEED.size.x - 24.0:
			letters -= 1
		draw_string(_font(), Vector2(FEED.position.x + 12.0, 120), news, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, MenuFrame.GOLD)


func _draw_feed() -> void:
	var y := FEED.position.y
	var log: Array = match_game.commentary.log
	for i in range(log.size() - 1, -1, -1):
		var said: Array = log[i]
		var letters := SAID if i == log.size() - 1 else BEFORE
		var width := FEED.size.x - 74.0
		var h := _font().get_multiline_string_size(said[1], HORIZONTAL_ALIGNMENT_LEFT, width, letters).y + 14.0
		if y + h > FEED.end.y:
			return
		var big: bool = said[2] == 2
		if big or i == log.size() - 1:
			draw_rect(Rect2(FEED.position.x, y, FEED.size.x, h - 4.0), MenuFrame.PICKED if big else Color(1, 1, 1, 0.06))
		var line := y + 4.0 + _font().get_ascent(letters)
		draw_string(_font(), Vector2(FEED.position.x + 12.0, line), "%d'" % said[0], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, MenuFrame.GOLD)
		draw_multiline_string(_font(), Vector2(FEED.position.x + 62.0, line), said[1], HORIZONTAL_ALIGNMENT_LEFT, width, letters, -1,
			Color.WHITE if big or i == log.size() - 1 else MenuFrame.GREY)
		y += h


func _draw_pitch() -> void:
	var m := match_game
	var field := Pitch.field_rect().size
	var line := Color(1, 1, 1, 0.45)
	draw_rect(PITCH, Color("1f5a34"))
	draw_rect(PITCH, line, false, 2.0)
	draw_line(Vector2(PITCH.get_center().x, PITCH.position.y), Vector2(PITCH.get_center().x, PITCH.end.y), line, 2.0)
	draw_arc(PITCH.get_center(), 9.15 * Pitch.PX_PER_M / field.x * PITCH.size.x, 0.0, TAU, 40, line, 2.0)
	var box := Vector2(Pitch.box_depth() / field.x * PITCH.size.x, Pitch.box_half_width() * 2.0 / field.y * PITCH.size.y)
	for x: float in [PITCH.position.x, PITCH.end.x - box.x]:
		draw_rect(Rect2(Vector2(x, PITCH.get_center().y - box.y / 2.0), box), line, false, 2.0)
	for t: Team in [m.home, m.away]:
		for p in t.players:
			if p.sent_off:
				continue
			var at := _on_pitch(p.position)
			draw_circle(at, 10.0, Color.WHITE if p == m.ball.holder else Color(0, 0, 0, 0.6))
			draw_circle(at, 8.5, t.colour)
			draw_string(_font(), at + Vector2(-9, 4), str(p.number), HORIZONTAL_ALIGNMENT_CENTER, 18, 11,
				Color.BLACK if t.colour.get_luminance() > 0.45 else Color.WHITE)
	if m.referee.position != Match.OFF_PITCH:
		draw_circle(_on_pitch(m.referee.position), 4.0, Color.BLACK)
	var ball := _on_pitch(m.ball.position) + (Vector2(8, 8) if m.ball.holder else Vector2.ZERO)
	draw_circle(ball, 6.0, Color.BLACK)
	draw_circle(ball, 4.5, Color.WHITE)
	if m._dark.visible:
		draw_rect(PITCH, Color(0, 0, 0.03, 0.6))


func _on_pitch(at: Vector2) -> Vector2:
	return PITCH.position + (at / Pitch.field_rect().size).clamp(Vector2.ZERO, Vector2.ONE) * PITCH.size


func _draw_numbers() -> void:
	var m := match_game
	var on := m.ball.holder
	draw_string(_font(), Vector2(PITCH.position.x, 118), "On the ball: %s (%s)" % [on.display_name, on.team.short] if on else "Loose ball",
		HORIZONTAL_ALIGNMENT_LEFT, PITCH.size.x, 18, Color.WHITE)
	var x := PITCH.position.x
	for r in [["Possession", "%d%% – %d%%" % [m.stats.possession_percent(m.home), m.stats.possession_percent(m.away)]]] \
			+ ["shots", "fouls", "yellow cards", "red cards"].map(func(s): return [s.capitalize(), "%d – %d" % [m.stats.counts[m.home][s], m.stats.counts[m.away][s]]]):
		draw_string(_font(), Vector2(x, 516), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MenuFrame.GREY)
		draw_string(_font(), Vector2(x, 542), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		x += PITCH.size.x / 5.0


func _font() -> Font:
	return ThemeDB.fallback_font
