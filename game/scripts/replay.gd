class_name Replay
extends Node
## Replays (ADR-004: record what's drawn, don't re-simulate). Every other physics frame (HZ) the
## match's look is kept, the last SECONDS of it: the camera's focus, the ball's look and each
## player's and the referee's (Footballer.look: where he is, his animation and how far into it,
## his facing). A replay pauses the match and draws those looks (show_look) without touching
## anything in it, then draws the live frame again and lets the match go on.
## The banner, the commentary, the clock, the score and the sounds are kept too, for a clip shown "as it was".
## Four ways in: the instant replay after a goal (Match, at half speed, any key skips it), the
## pause menu's REPLAY (stepped: SPACE plays / pauses, ←/→ a frame, S the speed, Esc back) and
## the highlights (each goal and save, CLIP long, H on the full-time screen); and in a manager match
## of which only those are shown (Match.View), each of them, and the other big chances, as it happens.

const HZ := 30
const SECONDS := 10.0
const CLIP := 6.0  # a highlight: seconds, ending AFTER seconds after the goal or save
const AFTER := 1.0
const CHANCES := ["woodwork", "shoot-out goal", "shoot-out miss"]  # besides goals, saves and penalties: with only the highlights shown
const CHANCE_AFTER := 2.0  # seconds shown after one, then
const SPEEDS := [0.25, 0.5, 1.0]

var frames: Array = []  # [camera focus, Ball.look(), [[actor, Footballer.look()], ...], Match.hud(), what happened: Callables], oldest first
var highlights: Array = []  # of clips (Arrays of frames), in the order they happened
var clip: Array = []  # the frames being replayed
var at := 0.0  # where in the clip, in frames
var speed := 0.5
var playing := false
var running := true  # false: stepped through (the pause menu's replay)
var mark: Label  # "R", under the scoreboard, while replaying
var _m  # the Match
var _count := 0  # frames recorded in all
var _tick := 0
var _due: Array = []  # _count at which a highlight is cut (AFTER past its goal or save)
var _since := -1  # _count the next chance is shown from, with only the highlights shown; -1 none waiting
var _shown := 0  # ... and up to which they've been shown
var _penalty := false  # one is given: whatever comes of it is a chance
var _notes: Array[Callable] = []  # since the last frame
var _as_it_was := false  # the clip has its own banner, clock, score and sounds
var _heard := 0  # frames of the clip whose Callables were called
var _hint: Label
var _live: Array = []  # the frame when the replay started, drawn again at the end
var _auto := true  # any key ends it (else: the stepped controls)
var _was_paused := false
var _on_done: Callable


func _init(match_game) -> void:
	_m = match_game


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	mark = UiText.label("R", 40, Color(1, 0.85, 0.2), 8)
	mark.position = Vector2(24, 92)  # under the scoreboard and the tactic
	mark.visible = false
	layer.add_child(mark)
	_hint = UiText.label("Any key: on with the match", 18, Color.WHITE, 5)
	_hint.position = Vector2(24, 684)
	_hint.visible = false
	layer.add_child(_hint)
	_m.event.connect(_on_event)


func _on_event(kind: String, _t) -> void:
	if _m.highlights_only():
		if kind == "penalty":
			_penalty = true
		elif kind in ["goal", "save"] or kind in CHANCES or (kind == "shot" and _penalty):
			_penalty = false
			if _since < 0:
				_since = maxi(_count - int((CLIP - AFTER) * HZ), 0)
			_due = [_count + int(CHANCE_AFTER * HZ)]  # what follows on it is part of it
	elif kind in ["goal", "save"]:
		_due.append(_count + int(AFTER * HZ))


## Something seen or heard that a frame doesn't show: `what` is called when it's replayed as it was.
func note(what: Callable) -> void:
	_notes.append(what)


## Every physics frame of the match: every other one is kept.
func record() -> void:
	_tick += 1
	if _tick % (Engine.physics_ticks_per_second / HZ / _m.speed) == 0:
		record_frame()


func record_frame() -> void:
	frames.append(_frame())
	frames[-1][4] = _notes
	_notes = []
	_count += 1
	if frames.size() > int(SECONDS * HZ):
		frames.pop_front()
	while not _due.is_empty() and _count >= _due[0]:
		_due.pop_front()
		if _since >= 0:
			_show_chance()
			continue
		highlights.append(frames.slice(-int(CLIP * HZ)))


## The chance that's due, from its build-up on, or from where the one before it ended.
func _show_chance() -> void:
	highlights.append(frames.slice(-mini(_count - maxi(_since, _shown), frames.size())))
	_since = -1
	_shown = _count
	_play_chance.call_deferred()  # pausing in the middle of the step, everybody would miss the rest of it


func _play_chance() -> void:
	if not _m.highlights_only() or get_tree().paused:  # he has turned to the pitch meanwhile, and saw it
		return
	var over: bool = _m.state == Match.State.FULL_TIME  # the last thing that happened: before the full-time screen
	_m._full_time_panel.visible = false
	_hint.visible = true
	play_clip(highlights[-1], 1.0, true, func(): _m._full_time_panel.visible = over, true)


func _frame() -> Array:
	var actors := []
	for t in [_m.home, _m.away]:
		for p in t.players + t.subbed_off:
			actors.append([p, p.look()])
	actors.append([_m.referee, _m.referee.look()])
	return [_m.camera_focus(), _m.ball.look(), actors, _m.hud(), []]


## The last `seconds` replayed at `spd`; `auto`: any key ends it (else stepped).
func play(seconds: float, spd: float, auto: bool, on_done := Callable()) -> void:
	play_clip(frames.slice(-int(seconds * HZ)), spd, auto, on_done)


## `as_it_was`: with the banner, clock, score and sounds of then.
func play_clip(frames_to_show: Array, spd: float, auto: bool, on_done := Callable(), as_it_was := false) -> void:
	if frames_to_show.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	clip = frames_to_show
	at = 0.0
	speed = spd
	_auto = auto
	running = auto
	_on_done = on_done
	_live = _frame()
	_was_paused = get_tree().paused
	get_tree().paused = true
	playing = true
	mark.visible = true
	_as_it_was = as_it_was
	_heard = 0
	_m.show_replay(true, as_it_was)
	_show(clip[0], 0.0)
	if as_it_was:
		_tell(0)


## The match as it stands now, drawn once.
func show_live() -> void:
	_show(_frame(), 0.0)


func stop() -> void:
	if not playing:
		return
	playing = false
	mark.visible = false
	_hint.visible = false
	_show(_live, 0.0)
	_m.show_replay(false, false)
	if _as_it_was:
		_m.show_hud(_live[3], true)
	get_tree().paused = _was_paused
	if _on_done.is_valid():
		_on_done.call()


func _process(delta: float) -> void:
	if not playing or not running:
		return
	at += delta / maxf(Engine.time_scale, 0.01) * HZ * speed  # real time, whatever the slow-mo
	if at >= clip.size() - 1:
		if _auto:
			stop()
			return
		at = clip.size() - 1
		running = false
	_show(clip[int(at)], delta)
	if _as_it_was:
		_tell(int(at))


## What was written and what was heard at frame `i` of the clip, and heard since the last one shown.
func _tell(i: int) -> void:
	_m.show_hud(clip[i][3], false)
	while _heard <= i:
		for what: Callable in clip[_heard][4]:
			what.call()
		_heard += 1


func _show(frame: Array, delta: float) -> void:
	_m.stadium.follow(frame[0], delta)
	_m.ball.show_look(frame[1], _m.stadium.to_screen)
	for a in frame[2]:
		a[0].show_look(a[1], _m.stadium.to_screen(a[1][0]))
	_m.hand_ball(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not playing or not event.is_pressed() or (event.is_echo() and _auto):  # holding ←/→ steps on
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if _auto:
		stop()
		return
	var code: int = event.physical_keycode if event is InputEventKey else -1
	var pad: int = event.button_index if event is InputEventJoypadButton else -1
	if code == KEY_ESCAPE or pad in [JOY_BUTTON_B, JOY_BUTTON_START]:
		stop()
	elif code == KEY_SPACE or pad == JOY_BUTTON_A:
		running = not running
		if running and at >= clip.size() - 1:
			at = 0.0
	elif code in [KEY_LEFT, KEY_RIGHT] or pad in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		running = false
		at = clampf(floorf(at) + (1.0 if code == KEY_RIGHT or pad == JOY_BUTTON_DPAD_RIGHT else -1.0), 0.0, clip.size() - 1)
		_show(clip[int(at)], 0.0)
	elif code == KEY_S or pad == JOY_BUTTON_Y:
		speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
