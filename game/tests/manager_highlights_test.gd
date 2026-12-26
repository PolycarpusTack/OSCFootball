extends SceneTree
## A manager match with only the highlights shown (backlog MA-3-AC2): between them it runs unseen at 8
## times the speed, told in words, and it's the match it would have been; every goal, save, shot on the
## frame and penalty is shown from its build-up on, once, with the banner, clock, score and sounds of
## then; V, T, half-time and full time.
## godot --headless --path game --fixed-fps 60 -s res://tests/manager_highlights_test.gd

var M: GDScript
var ok := true
var m: Node


func check(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "FAIL", what])
	ok = ok and good


func start(view: int) -> void:
	if m:
		m.free()
	M.view = view
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
	await process_frame
	await process_frame


## Runs until `done` says so, replays too; false after `frames` drawn.
func until(done: Callable, frames: int) -> bool:
	for i in frames:
		if done.call():
			return true
		await process_frame
	return done.call()


## A shot into the empty corner, from open play.
func score_one() -> void:
	await until(func(): return m.state == 1 and not m.replay.playing, 3000)
	var goal: Vector2 = m.home.goal_attacked()
	m.away.keeper().position = Pitch.field_rect().get_center()
	m.ball.stop_at(goal - Vector2(m.home.side * 20.0, 0.0))
	m.ball.last_touch = m.home.players[9]
	m.ball.kick(Vector2(m.home.side * 600.0, 0.0), 0.0)


func _initialize() -> void:
	M = load("res://scripts/main.gd")
	M.managed = true
	M.players = 1
	M.replays_on = false  # only the one after a goal in other matches
	M.injuries_on = false
	M.modifiers.clear()
	await process_frame
	await _a_goal()
	await _penalty_and_two_in_one()
	await _ways_out()
	await _same_match()
	await _whole_match()
	M.view = M.View.PITCH
	M.managed = false
	print("PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _a_goal() -> void:
	seed(3)
	start(M.View.HIGHLIGHTS)
	check(m.skimming() and m.speed == 8 and Engine.physics_ticks_per_second == 480 and m.in_text() and not m.stadium.visible,
		"it runs unseen, 8 times as fast")
	await process_frame
	check(m._match_text.visible and not m._scoreboard.then, "told in words")
	await score_one()
	var before := [m.home.score, m.away.score]
	check(await until(func(): return m.replay.playing, 300) and paused, "a goal: it's shown, the match waits")
	var r = m.replay
	check(not m._match_text.visible and not m.manager_bar.visible and m.stadium.visible and r.speed == 1.0, "on the pitch, at its own pace")
	check(m._sfx_players[0].process_mode == Node.PROCESS_MODE_ALWAYS, "to be heard")
	check(m._scoreboard.then.slice(0, 2) == before and m.home.score == before[0] + 1 and not "GOAL" in m._banner.text, "from before the goal: %s" % [m._scoreboard.then])
	var heard := []
	for f in r.clip:
		for what: Callable in f[4]:
			heard.append(what.get_method())
	check("hit_net" in heard and "cheer" in heard and "_sound_out" in heard, "the net, the supporters and the sounds are in it")
	var steps: int = Engine.get_process_frames()
	var clock: float = m.clock
	var up := false
	while r.playing:
		up = up or (m._scoreboard.then and m._scoreboard.then[0] == before[0] + 1 and "GOAL" in m._banner.text)
		await process_frame
	steps = Engine.get_process_frames() - steps
	check(up, "the score goes up, and the banner, when it's in")
	check(steps > 60 * 3 and steps < 60 * 10, "%.1f s of it" % (steps / 60.0))
	check(m.clock - clock < 0.1 and not paused and m.skimming() and m._match_text.visible and m.manager_bar.visible and not m.stadium.visible
		and m._scoreboard.then.is_empty() and m._sfx_players[0].process_mode == Node.PROCESS_MODE_INHERIT, "and on with the match")
	check(r.highlights.size() == 1, "one highlight kept")
	await until(func(): return m.state == 1, 600)
	check(not r.playing and r.highlights.size() == 1, "shown once")


func _penalty_and_two_in_one() -> void:
	seed(4)
	start(M.View.HIGHLIGHTS)
	await until(func(): return m.state == 1, 600)
	var r = m.replay
	r._due.clear()
	r._since = -1
	m.event.emit("shot", m.home)
	check(r._due.is_empty(), "a shot isn't a big chance yet")
	m.event.emit("penalty", m.home)
	m.event.emit("shot", m.home)
	check(r._due.size() == 1, "a penalty is")
	var since: int = r._since
	for i in 5:
		await physics_frame
	m.event.emit("woodwork", m.home)
	check(r._due.size() == 1 and r._since == since, "the post right after it: the same highlight")
	r._due.clear()
	r._since = -1
	m.event.emit("save", m.away)
	await until(func(): return r.playing, 300)
	await press(KEY_V)
	check(not r.playing and M.view == M.View.HIGHLIGHTS, "any key: on with the match")
	var first: int = r._shown
	m.event.emit("save", m.away)
	await until(func(): return r.playing, 300)
	check(r.playing and r.clip.size() <= r._shown - first, "the next one starts where it ended: %d frames of %d" % [r.clip.size(), r._shown - first])
	r.stop()


func _ways_out() -> void:
	await press(KEY_V)
	check(M.view == M.View.PITCH and m.speed == 1 and m.stadium.visible and not m.in_text() and Engine.physics_ticks_per_second == 60, "V: on the pitch, at 1")
	m.event.emit("woodwork", m.home)
	await press(KEY_V)
	await press(KEY_V)
	check(m.skimming() and m.speed == 8, "V twice: the highlights again")
	await press(KEY_EQUAL)
	check(m.speed == 8, "+ does nothing there")
	await press(KEY_T)
	check(not m.autoplay and m.speed == 1 and M.view == M.View.PITCH and m.stadium.visible, "T: he plays, and sees it")
	await press(KEY_T)
	M.managed = false
	start(M.View.HIGHLIGHTS)
	check(not m.skimming() and m.speed == 1 and not m.in_text() and m.stadium.visible, "any other match is played as ever")
	M.managed = true


## The same seed, told in words at 1 and with only the highlights shown: the same match.
func _same_match() -> void:
	var runs := []
	for view in [M.View.TEXT, M.View.HIGHLIGHTS]:
		seed(5)
		start(view)
		var at := {}
		var shown := 0
		for i in 60 * 25:
			if i == 60 * 8:
				m.event.emit("save", m.away)  # one to show, whatever they do
			await physics_frame
			while m.replay.playing:
				shown += 1
				await process_frame
			at[roundi(m.clock * 60.0)] = [m.ball.position, m.home.players[9].position]
		runs.append([at, shown])
	var both: Array = runs[0][0].keys().filter(func(k): return runs[1][0].has(k))
	for k in both:
		if runs[0][0][k] != runs[1][0][k]:
			print("they part at step %d: %s, %s" % [k, runs[0][0][k], runs[1][0][k]])
			break
	check(runs[1][1] > 0 and both.size() > 900 and both.all(func(k): return runs[0][0][k] == runs[1][0][k]), "the same match with a highlight shown in it: %d steps alike" % both.size())


func _whole_match() -> void:
	seed(12)
	start(M.View.HIGHLIGHTS)
	m.half_seconds = 60.0
	var d = m.dugouts[m.home]
	var due := [0]
	m.event.connect(func(kind, _t): due[0] += int(kind in ["goal", "save", "woodwork"]))
	check(await until(func(): return m.state == 5 and not m.replay.playing, 60 * 200) and d.talk_due, "half-time: it waits for his talk")
	d.act("kind")
	await until(func(): return m.state == 1 and m.clock > 115.0 and not m.replay.playing, 60 * 200)
	await score_one()
	m.clock = 119.95  # over right after it
	check(await until(func(): return m.state == 6, 60 * 60), "full time")
	check(not m.skimming() and m.speed == 1 and Engine.time_scale == 1.0 and m.stadium.visible and m._full_time_panel.visible, "with its screen")
	var goals: int = m.home.score + m.away.score
	check(m.replay.highlights.size() >= mini(goals, 1) and m.replay.highlights.size() <= due[0], "%d goals, %d chances, %d highlights" % [goals, due[0], m.replay.highlights.size()])
	m.event.emit("save", m.away)  # in the last second
	check(await until(func(): return m.replay.playing, 60 * 4) and not m._full_time_panel.visible, "a save just before the whistle is still shown")
	m.replay.stop()
	check(m._full_time_panel.visible, "and then the full-time screen")
	await press(KEY_H)
	check(m.replay.playing and not m._full_time_panel.visible and not m._match_text.visible and m._scoreboard.then, "H: all of them, with the clock and score of then")
	m.replay.stop()
	check(m._full_time_panel.visible and m._scoreboard.then.is_empty(), "and back")
