extends SceneTree
## Two players: each controls their own team with their own keys, and player 2 can
## score. Each one's specials are on one line in his half of the screen's bottom, over his prompts. Then, alone, a gamepad's stick moves player 1.
## godot --headless --path game -s res://tests/two_player_test.gd

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var m: Node = scene.instantiate()
	m.get_script().players = 2  # Match.players; the class can't be named here before the Anims autoload exists
	root.add_child(m)
	await create_timer(1.5).timeout  # kick-off pause
	var ok := true

	var p1 = m.humans[0].controlled
	var p2 = m.humans[1].controlled
	print("controlled: P1 %s, P2 %s" % [p1.name if p1 else "-", p2.name if p2 else "-"])
	ok = ok and p1 and p2 and p1.team == m.home and p2.team == m.away and p1.marker != p2.marker

	# player 2's keys move only player 2's footballer
	Input.action_press("p2_move_up")
	await create_timer(0.3).timeout
	p1 = m.humans[0].controlled
	p2 = m.humans[1].controlled
	print("p2_move_up held: P2 wish %s, P1 wish %s" % [p2.wish, p1.wish])
	ok = ok and p2.wish == Vector2(0, -1) and p1.wish == Vector2.ZERO
	Input.action_release("p2_move_up")

	# player 2 (Anderlecht, attacking the left goal) shoots and scores
	p2.position = Vector2(250.0, Pitch.field_rect().size.y / 2.0)
	m.ball.stop_at(p2.feet_front())
	m.ball.take(p2)
	m.home.keeper().position.y -= 200.0
	for o in m.home.players.slice(1):
		o.position.x = Pitch.field_rect().size.x * 0.6
	await physics_frame
	Input.action_press("p2_move_left")
	await create_timer(0.3).timeout
	Input.action_press("p2_shoot")
	await physics_frame
	Input.action_release("p2_shoot")
	Input.action_release("p2_move_left")
	await create_timer(2.0).timeout
	print("P2 shot: score %d - %d" % [m.home.score, m.away.score])
	ok = ok and m.away.score == 1

	# both with a midfielder on the ball in turn: what special does, on two lines at most, in his own
	# half, and not over the prompts under it or his name above
	m.state = 1  # in play: there are prompts
	for h in m.humans:
		var mf = h.team.players.filter(func(q): return q.role == "M")[0]
		if h.controlled:
			h.controlled.controlled = false
		h.controlled = mf
		m.ball.release()
		m.ball.stop_at(mf.feet_front())
		m.ball.take(mf)
		m.chaos_actions.update_labels()
		await process_frame
		await process_frame
		var l: RichTextLabel = m.chaos_actions.labels[h.index]
		var moves: int = l.get_parsed_text().count("50")
		print("P%d's specials: %d moves on %d lines, at %s: %s" % [h.index + 1, moves, l.get_line_count(), l.get_rect(), l.get_parsed_text().replace("\n", " | ")])
		ok = ok and moves == 3 and l.get_line_count() <= 2 and Rect2(640.0 * h.index, 560, 640, 160).encloses(l.get_rect())
		var prompts: Rect2 = m.control_hints._lines[h.index].get_global_rect()
		print("   his prompts at %s" % prompts)
		ok = ok and prompts.has_area() and not prompts.intersects(l.get_global_rect())
		ok = ok and not m._player_labels[h.index].get_global_rect().intersects(l.get_global_rect())
	m.ball.release()  # nobody's: only how to do them
	m.ball.stop_at(Vector2.ZERO)
	m.chaos_actions.update_labels()
	await process_frame
	var idle: RichTextLabel = m.chaos_actions.labels[1]
	print("without the ball: %s at %s" % [idle.get_parsed_text().replace("\n", " | "), idle.get_rect()])
	ok = ok and idle.get_parsed_text().contains("specials") and idle.get_rect().position.x >= 640.0
	ok = ok and not m.chaos_actions.labels[0].get_rect().intersects(m.chaos_actions.labels[1].get_rect())
	m.queue_free()
	await process_frame

	# alone, any gamepad's left stick moves player 1
	m = scene.instantiate()
	m.get_script().players = 1
	root.add_child(m)
	await create_timer(1.5).timeout
	var stick := InputEventJoypadMotion.new()
	stick.device = 0
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	Input.parse_input_event(stick)
	await create_timer(0.2).timeout
	var wish: Vector2 = m.humans[0].controlled.wish
	print("1 player, pad stick right: wish %s" % wish)
	ok = ok and wish.x > 0.9
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	var name_at: Rect2 = m._player_labels[0].get_global_rect()
	var specials: Rect2 = m.chaos_actions.labels[0].get_global_rect()
	print("his name at %s, his specials at %s" % [name_at, specials])
	ok = ok and name_at.has_area() and specials.has_area() and not name_at.intersects(specials)
	print("TWO PLAYER TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
