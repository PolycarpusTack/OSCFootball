extends SceneTree
## Player jobs (backlog MC-1): get forward, stay back and free role move a man's spot, who chases and
## who runs into the box, and nobody without one plays any differently; seen in open play too. A
## human's man-marker sticks to his man. The jobs are set on the line-up (←/→, saved per club, a bad
## file ignored) and in the match (pause menu, manager's bar); a sub takes them over.
## godot --headless --path game --fixed-fps 60 -s res://tests/jobs_test.gd

var M: GDScript
var ok := true
var m: Node


func check(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "FAIL", what])
	ok = ok and good


func start(managed := false) -> void:
	if m:
		m.free()
	M.managed = managed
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


func jobs_menu() -> Node:
	for c in m.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("jobs_menu.gd") and not c.is_queued_for_deletion():
			return c
	return null


## How far (m) ahead of the spot he'd have without a job the right back is on average while his side
## has the ball, over three times 45 s of open play. Against that spot, not the pitch: the ball goes its own way.
func right_back_up(job: String) -> float:
	var sum := 0.0
	var n := 0
	var ai = load("res://scripts/ai.gd")
	for i in 60 * 45 * 3:
		if i % (60 * 45) == 0:
			seed(11 + i)
			start()
			m.autoplay = true
			m.home.players[1].job = job
		await physics_frame
		if m.state == 1 and ai.in_possession(m.home, m) and not m.home.players[1].sent_off:
			var p = m.home.players[1]
			p.job = "normal"
			sum += (p.position.x - ai.hold_spot(p, m, true).x) / Pitch.m(1.0)
			p.job = job
			n += 1
	return sum / maxf(n, 1)


func _initialize() -> void:
	M = load("res://scripts/main.gd")
	var team = load("res://scripts/team.gd")
	var lineup = load("res://scripts/lineup.gd")
	var ai = load("res://scripts/ai.gd")
	M.offside_on = false
	M.replays_on = false
	M.injuries_on = false

	# the spots, everybody standing still
	start()
	await create_timer(1.6).timeout
	m.state = 5  # HALF_TIME with a long pause: freeze the AI
	m._state_left = 1e9
	var field: Rect2 = Pitch.field_rect()
	m.ball.position = field.size * Vector2(0.5, 0.3)
	for t in [m.home, m.away]:
		for i in [1, 6, 9]:
			var p = t.players[i]
			var up := func(job: String, attacking: bool) -> float:
				p.job = job
				var x: float = ai.hold_spot(p, m, attacking).x / Pitch.m(1.0)
				p.job = "normal"
				return x * t.side
			var with := [up.call("forward", true) - up.call("normal", true), up.call("back", true) - up.call("normal", true)]
			var without := [up.call("forward", false) - up.call("normal", false), up.call("back", false) - up.call("normal", false)]
			check(with[0] > 9.0 and with[1] < -9.0 and without[0] > 3.0 and (without[1] == 0.0 if p.role == "D" else without[1] < -3.0),
				"%s (%s): with the ball %+.0f / %+.0f m, without it %+.0f / %+.0f m" % [p.name, p.role, with[0], with[1], without[0], without[1]])
			var spot: Vector2 = ai.hold_spot(p, m, true)
			p.job = "free"
			var free: Vector2 = ai.hold_spot(p, m, true)
			var gap: float = free.distance_to(m.ball.position)
			var was: float = spot.distance_to(m.ball.position)
			check(gap < was - Pitch.m(1.0) and gap >= Pitch.m(9.9) if was > Pitch.m(12.0) else free == spot,  # near enough: he stays
				"%s free: %.0f m from the ball, was %.0f" % [p.name, gap / Pitch.m(1.0), was / Pitch.m(1.0)])
			p.job = "normal"
	var k = m.home.players[0]
	var in_goal: Vector2 = ai.hold_spot(k, m, true)
	for job in team.JOBS:
		k.job = job
		check(ai.hold_spot(k, m, true) == in_goal, "the keeper stays put, %s" % job)
	k.job = "normal"

	# a cross coming: the left back told to get forward goes to the edge of the box, a striker told to
	# stay back doesn't go in
	var crosser = m.home.players[5]
	crosser.position = Vector2(field.size.x * 0.85, field.size.y * 0.95)
	m.ball.holder = crosser
	var back4 = m.home.players[4]
	var striker = m.home.players[9]
	check(ai._box_run(back4, m) == Vector2.INF and ai._box_run(striker, m) != Vector2.INF, "a cross: the striker goes, the left back doesn't")
	back4.job = "forward"
	striker.job = "back"
	check(ai._box_run(back4, m) != Vector2.INF and ai._box_run(striker, m) == Vector2.INF, "... and the other way round when told to")
	back4.job = "normal"
	striker.job = "normal"
	m.ball.holder = null

	# who chases a ball deep in our half: the midfielder nearest it, not when he is told to get forward
	m.ball.position = m.home.to_pitch(Vector2(0.15, 0.5))
	for p in m.home.players:
		p.position = m.home.to_pitch(Vector2(0.4, 0.5))
	m.home.players[6].position = m.home.to_pitch(Vector2(0.24, 0.5))
	m.home.players[2].position = m.home.to_pitch(Vector2(0.15, 0.75))
	ai._pressers.clear()
	var first = ai.presser(m.home, m)
	m.home.players[6].job = "forward"
	ai._pressers.clear()
	check(first == m.home.players[6] and ai.presser(m.home, m) == m.home.players[2], "a man told to get forward leaves the chasing to the back line")

	# in open play
	var up := {}
	for job in ["back", "normal", "forward"]:
		up[job] = await right_back_up(job)
	check(up.back < up.normal - 3.0 and up.forward > up.normal + 3.0, "in open play, the right back against his usual spot (m): %s" % [up])

	# man-marking for the human's side: he is near his man while the others have it in our half
	start()
	await create_timer(1.6).timeout
	var marker = m.home.players[6]
	var man = m.away.players[7]
	marker.marking = man
	m.state = 1
	var holder = m.away.players[9]
	for p in m.home.players + m.away.players:
		p.touch_cooldown = 9.0
	holder.position = m.home.to_pitch(Vector2(0.3, 0.9))
	man.position = m.home.to_pitch(Vector2(0.35, 0.15))
	marker.position = m.home.to_pitch(Vector2(0.4, 0.5))
	m.autoplay = true
	for i in 150:
		holder.think_timer = 9.0
		holder.touch_cooldown = 0.0
		if m.ball.holder != holder:
			m.ball.stop_at(holder.feet_front())
			m.ball.take(holder)
		await physics_frame
	var off: float = marker.position.distance_to(man.position) / Pitch.m(1.0)
	check(marker.ai_state == "mark" and off < 5.0, "marking: %.1f m off his man after 2.5 s (%s)" % [off, marker.ai_state])

	# a sub takes the job and the man over; the man who's marked goes off: his marker takes the sub
	marker.job = "free"
	check(m.request_sub(m.home, 6, m.home.bench[1]) and m.request_sub(m.away, 7, m.away.bench[1]), "two substitutions asked for")
	m._make_subs()
	var on = m.home.players[6]
	check(on != marker and on.job == "free" and on.marking == m.away.players[7] and on.marking != man, "the sub: %s, on %s" % [on.job, on.marking.name])

	# the line-up: ←/→ on a player, saved at once; the keeper has none; the match starts with it
	lineup.path = "user://lineups_jobs_test.json"  # not the player's own sheets
	DirAccess.remove_absolute(lineup.path)
	m.free()
	m = null
	var screen: Control = load("res://scripts/team_manager.gd").new()
	root.add_child(screen)
	await process_frame
	await press(KEY_RIGHT)  # the keeper
	check(screen._jobs.is_empty(), "no job for the keeper")
	await press(KEY_DOWN)
	await press(KEY_RIGHT)
	await press(KEY_DOWN)
	await press(KEY_LEFT)
	var ids: Array = screen._sheet().xi
	var expected := {str(int(ids[1])): "forward", str(int(ids[2])): "free"}
	var saved: Dictionary = lineup.load_saved(M.home_club)
	check(saved.get("jobs") == expected and screen._row == 2, "saved: %s" % [saved.get("jobs")])
	await press(KEY_TAB)
	await press(KEY_RIGHT)  # another page's ←/→ leaves them alone
	check(screen._sheet().jobs == expected, "the other pages leave them alone")
	screen.free()
	M.home_sheet = lineup.load_saved(M.home_club)
	start()
	await process_frame
	var told: Array = m.home.players.map(func(p): return p.job)
	check(told[1] == "forward" and told[2] == "free" and told.count("normal") == 9, "the match starts with them: %s" % [told])
	check(m.away.players.all(func(p): return p.job == "normal"), "the other side has none")
	check(team.checked_jobs({"1": "goalkeeper", "2": 7, "3": "back"}) == {"3": "back"} and team.checked_jobs("junk") == {}, "a bad file is ignored")
	M.home_sheet = {}

	# in the match: from the pause menu, by keys
	start()
	await create_timer(0.5).timeout
	await press(KEY_ESCAPE)
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_SPACE)
	var menu := jobs_menu()
	check(menu != null and paused and menu._list.rows.size() == 10, "pause menu: Player jobs, ten men")
	await press(KEY_DOWN)
	await press(KEY_RIGHT)
	await press(KEY_RIGHT)
	check(m.home.players[2].job == "back", "→ twice: %s" % m.home.players[2].job)
	await press(KEY_SPACE)
	check(menu._list.rows.size() == 11 and menu._marker == m.home.players[2], "Space: their ten, and Nobody")
	for i in 10:
		await press(KEY_DOWN)
	await press(KEY_SPACE)
	check(m.home.players[2].marking == m.away.players[10] and menu._list.rows.size() == 10 and menu._list.pick == 1, "he marks %s" % m.away.players[10].name)
	await press(KEY_SPACE)
	check(menu._list.pick == 10, "again: on the man he has")
	await press(KEY_ESCAPE)
	check(jobs_menu() != null and menu._marker == null, "Esc: his own side's list")
	await press(KEY_SPACE)
	menu._list.choose_row("nobody")
	await press(KEY_SPACE)
	check(m.home.players[2].marking == null, "Nobody: he's free of him")
	m.home.players[3].sent_off = true
	menu._refresh()
	check(menu._list.rows.size() == 9, "a man sent off isn't there")
	m.home.players[3].sent_off = false
	await press(KEY_ESCAPE)
	check(jobs_menu() == null and paused and m._pause._box.visible, "Esc: the pause menu")
	await press(KEY_ESCAPE)
	check(not paused, "Esc: playing")

	# ... and from the manager's bar
	start(true)
	await create_timer(0.5).timeout
	m.manager_bar.tab = "tactics"
	var items: Array = m.dugouts[m.home].items("tactics")
	var at := items.map(func(i): return i.id).find("jobs")
	m.home.players[4].job = "forward"
	check(at >= 0 and items[at].note == "" and m.dugouts[m.home].items("tactics")[at].note == "1 set", "the bar: Player jobs, 1 set")
	m.manager_bar._do(at)
	await process_frame
	check(jobs_menu() != null and paused, "the bar opens it")
	paused = false

	DirAccess.remove_absolute(lineup.path)
	lineup.path = lineup.SAVE
	M.managed = false
	print("JOBS TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
