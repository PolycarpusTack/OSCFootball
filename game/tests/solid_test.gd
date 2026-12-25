extends SceneTree
## The 3D edition (slice 2, S-3 and S-4, ADR-005): PLAYERS cycles Pixel, Rendered and 3D; in 3D
## each player, the referee and the ball have a 3D body posed from what the sprite would show,
## in ## in their kit, the sprite hidden; every animation the game plays has a pose; they turn
## smoothly; a foot on the ground stays put, no joint jumps; replays pose them too.
## godot --headless --path game -s res://tests/solid_test.gd


func _initialize() -> void:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var puppet_script: GDScript = load("res://scripts/puppet.gd")
	var px: float = load("res://scripts/pitch.gd").PX_PER_M
	var ok := true

	# S-4-AC1: the cycle, and the Rendered font with 3D
	var arts := []
	for art in 3:
		match_script.set_player_art(art)
		arts.append([match_script.player_art(), match_script.rendered, match_script.solid])
	print("player art: %s" % [arts])
	ok = ok and arts == [[0, false, false], [1, true, false], [2, true, true]]

	match_script.replays_on = false
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m.autoplay = true
	root.add_child(m)
	await create_timer(1.0).timeout

	# S-4-AC2: everyone has a body in the stadium, where he is, and no sprite
	for t in [m.home, m.away]:
		t.subs_left = 0  # the same 22 all along
	var actors: Array = m.home.players + m.away.players + [m.referee]
	var placed := 0
	for p in actors:
		var q = p.puppet
		if q and q.get_parent() == m.stadium and q.visible and not p._sprite.visible \
				and q.position.distance_to(Vector3(p.position.x, 0, p.position.y) / px) < 0.5:
			placed += 1
	var ball_ok: bool = m.ball.puppet != null and m.ball.puppet.visible and not m.ball._sprite.visible
	print("bodies placed: %d of %d; the ball's %s" % [placed, actors.size(), ball_ok])
	ok = ok and placed == actors.size() and ball_ok

	# S-3-AC2: in the kit's colours, the shirt striped in its two
	var p0 = m.home.players[1]
	var colours := {}
	for mesh in p0.puppet.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat: ShaderMaterial = mesh.get_surface_override_material(i)
			colours[mesh.mesh.surface_get_material(i).resource_name] = [mat.get_shader_parameter("colour"), mat.get_shader_parameter("stripe")]
	var kit: ShaderMaterial = m.home.outfield_material
	var shirt: Vector3 = kit.get_shader_parameter("shirt")
	var shorts: Vector3 = kit.get_shader_parameter("shorts")
	print("slots: %s" % [colours.keys()])
	ok = ok and colours.size() == 7 and colours.striped[0] == Color(shirt.x, shirt.y, shirt.z) \
		and colours.striped[1] > 0.0 and colours.shorts[0] == Color(shorts.x, shorts.y, shorts.z)

	# S-4-AC4: every animation the game knows, and the referee's, has a pose the model has
	var library: Array = p0.puppet.animations()
	var names: Array = root.get_node("Anims").names() + m.referee.anim_names.values()
	var missing := names.filter(func(n): return puppet_script.pose_for(n, library) not in library)
	print("%d poses for %d animations; without one: %s" % [library.size(), names.size(), missing])
	ok = ok and missing.is_empty() and library.size() == 57

	# S-4-AC3: a turn about is smooth, at Puppet.TURN
	var q = p0.puppet
	var l: Array = p0.look()
	l[4] = 0
	for i in 30:
		q.show_look(l, 1.0)
	var before: float = q._heading
	l[4] = 4
	q.show_look(l, 1.0)
	var step: float = absf(angle_difference(before, q._heading))
	print("a turn about: %.2f rad in one frame (TURN %.1f rad/s)" % [step, puppet_script.TURN])
	ok = ok and step > 0.0 and step < 0.5

	# S-4-AC6: the giant players modifier scales the body
	q.show_look(l, 1.6)
	print("giant: scale %.1f" % q.scale.x)
	ok = ok and is_equal_approx(q.scale.x, 1.6)

	q.show_look(l, 1.0)

	# S-5-AC1: the run is the model's sprint, its cycle going on by the ground covered
	var run: Array = p0.look()
	run[1] = "run"
	run[3] = true
	q.show_look(run, 1.0)
	var from: float = q._stride
	run[0] = run[0] + Vector2(puppet_script.STRIDE.sprint * px * 0.25, 0)  # 0.25 s of the drawn pace's ground
	q.show_look(run, 1.0)
	print("run plays %s; %.2f s on for its stride's ground" % [q._player.assigned_animation, q._stride - from])
	ok = ok and q._player.assigned_animation == "sprint" and is_equal_approx(q._stride - from, 0.25)

	# S-5-AC2: a kick fades in from the run, then is the kick
	var kick: Array = run.duplicate()
	kick[1] = "kick"
	kick[2] = 0.0
	kick[3] = false
	var anim: Animation = q._player.get_animation("kick")
	var hip: Node3D = q.find_child("hipR", true, false)
	var track := anim.find_track(q._player.get_node(q._player.root_node).get_path_to(hip), Animation.TYPE_ROTATION_3D)
	q.show_look(kick, 1.0)
	var off_at_once := hip.quaternion.angle_to(anim.rotation_track_interpolate(track, q._at))
	for i in 6:
		kick[2] += 0.05
		q.show_look(kick, 1.0)
	var off_later := hip.quaternion.angle_to(anim.rotation_track_interpolate(track, q._at))
	print("kick's hip: %.2f rad off it at once, %.3f after 0.3 s" % [off_at_once, off_later])
	ok = ok and off_at_once > 0.05 and off_later < 0.01

	# a body of our own, that the match doesn't pose
	var own = puppet_script.new(kit)
	m.stadium.add_child(own)

	# a foot on the ground stays there: straight on at each gait's speed, the lower foot when it's flat
	for gait in [["run", 9.0], ["jog", 4.5], ["walk", 1.5]]:
		var slid := []
		var was := Vector3.INF
		var foot: Node3D = own.find_child("ankleL", true, false)
		for i in 240:
			await process_frame
			own.show_look([Vector2(i * gait[1] / 60.0 * px, 0), gait[0], i / 60.0, true, 2, 0.0, 0.0, true], 1.0)
			if i > 90 and foot.global_position.y < 0.1 and was.y < 0.1:
				slid.append(Vector2(foot.global_position.x - was.x, foot.global_position.z - was.z).length() * 60.0)
			was = foot.global_position
		slid.sort()
		var usual: float = slid[slid.size() / 2] if slid else INF
		print("%s at %.1f m/s: a flat foot slides %.2f m/s" % [gait[0], gait[1], usual])
		ok = ok and usual < 0.12 * gait[1]

	# every animation ends in its last pose, held (not round to its first)
	var held := true
	for n in ["tackle", "slide", "kick"]:
		var over: Array = p0.look()
		over[1] = n
		over[3] = false
		var seen := []
		for i in 100:
			over[2] = i / 60.0
			over[3] = i > 98  # the frame he's free again, before he's running
			own.show_look(over, 1.0)
			seen.append(own._pelvis.quaternion * own._joints[8].quaternion)
		held = held and seen[99].angle_to(seen[90]) < 0.01
	print("actions held to the end: %s" % held)
	ok = ok and held

	# felled, he gets up: lying halfway, standing soon after the match has him free, in no jump
	for n in ["fall", "bicycle", "divehed", "ghdsa", "gldsb"]:
		var down: Array = [Vector2.ZERO, "xstandd", 0.0, true, 2, 0.0, 0.0, true]
		var long: float = root.get_node("Anims").length_seconds(n)
		var low := INF
		var jumpy := 0.0
		var prior := []
		for i in int((long + 0.8) * 60.0):
			await process_frame
			down[1] = n if i / 60.0 < long else "xstandd"
			down[2] = i / 60.0
			down[3] = i / 60.0 >= long
			own.show_look(down, 1.0)
			low = minf(low, own._head.global_position.y)
			var js: Array = own._joints.map(func(x): return x.quaternion)
			for k in js.size():
				jumpy = maxf(jumpy, js[k].angle_to(prior[k]) if prior else 0.0)
			prior = js
		var up: float = own._head.global_position.y
		print("%s: head down to %.2f m, then up to %.2f; the most a joint turns in a picture %.2f" % [n, low, up, jumpy])
		ok = ok and low < 0.7 and up > 1.7 and jumpy < 0.8

	# he looks at the ball
	puppet_script.ball = own.position + Vector3(0.0, 0.2, 20.0)
	var idle: Array = p0.look()
	idle.assign([idle[0], "xstandd", 0.0, true, 2, 0.0, 0.0, true])  # facing right, the ball toward the camera
	for i in 120:
		await process_frame
		puppet_script.ball = own.position + Vector3(0.0, 0.2, 20.0)
		idle[2] = i / 60.0
		own.show_look(idle, 1.0)
	print("head turned %.2f rad to the ball" % own._look.x)
	ok = ok and own._look.x < -0.8

	own.queue_free()

	# a joint never jumps in play: actions, gaits and falls flow into one another
	var stood := {}
	var jumps := 0
	var pictures := 0
	for i in 600:
		await process_frame
		for p in actors:
			var now: Array = p.puppet._joints.map(func(x): return x.quaternion)
			if stood.has(p) and p.puppet.visible:
				pictures += 1
				if range(now.size()).any(func(k): return now[k].angle_to(stood[p][k]) > 0.8):
					jumps += 1
			stood[p] = now
	print("joints jumping: %d in %d pictures" % [jumps, pictures])
	ok = ok and jumps < pictures / 2000.0

	# a keeper who has the ball in his box in play has it in his hands, and it's on his foot when
	# he plays it; the match still has it on the ground. One given a goal kick doesn't hold it.
	var k = m.home.keeper()
	while m.state != 1 or k.busy():  # (a kick he has begun would go on, and take the ball away)
		await process_frame
	k.position = m.home.goal_defended() + Vector2(m.home.side * 4.0 * px, 0.0)
	m.ball.stop_at(k.position)
	m.ball.take(k)  # at once: left loose he'd take it himself, and could play it straight away
	k.think_timer = 5.0
	for i in 30:
		await process_frame
	var grip: float = m.ball.puppet.position.distance_to(k.puppet.hands())
	print("keeper holds %s: the ball %.2f m from his hands, %.1f m up; in the match at %.0f px" % [k.holding, grip, m.ball.puppet.position.y, m.ball.z])
	ok = ok and k.holding and grip < 0.05 and m.ball.puppet.position.y > 0.9 and m.ball.z == 0.0
	k.touch_cooldown = 0.0
	k.pass_to(m.home.players[5])
	# the picture never moves much more in a frame than the ball itself does: no jump as it leaves
	# (awaiting process_frame, the picture is still that of the last step: so one frame of leeway)
	var place := func(): return Vector3(m.ball.position.x, m.ball.z, m.ball.position.y) / px
	var jump := 0.0
	var at_foot := INF
	var shown: Vector3 = m.ball.puppet.position
	var places: Array[Vector3] = [place.call(), place.call(), place.call()]
	for i in 20:
		await process_frame
		at_foot = minf(at_foot, m.ball.puppet.position.distance_to(k.puppet.find_child("ankleR", true, false).global_position))
		var flown := maxf(places[2].distance_to(places[1]), places[1].distance_to(places[0]))
		jump = maxf(jump, m.ball.puppet.position.distance_to(shown) - flown)
		shown = m.ball.puppet.position
		places = [places[1], places[2], place.call()]
	print("punted: the ball comes within %.2f m of his ankle; the picture moves at most %.2f m more than the ball in a frame" % [at_foot, jump])
	ok = ok and at_foot < 0.55 and jump < 0.35 and not k.holding and shown.distance_to(places[1]) < 0.3
	m._award_restart("goal kick", m.home, m.home.goal_defended() + Vector2(m.home.side * 5.0 * px, 0.0))
	await physics_frame
	await physics_frame
	print("goal kick: taker holds it %s" % m.ball.holder.holding)
	ok = ok and not m.ball.holder.holding
	m._award_restart("throw-in", m.home, Vector2(900.0, 40.0))
	await physics_frame
	await physics_frame
	await process_frame
	await process_frame
	print("throw-in: holds it %s, the ball shown %s" % [m.ball.holder.holding, m.ball.puppet.visible])
	ok = ok and m.ball.holder.holding and m.ball.puppet.visible

	# S-4-AC5: a replay poses the bodies as they were, not as they are
	await create_timer(3.0).timeout
	var r = m.replay
	r.play(2.0, 1.0, false)
	await process_frame
	await process_frame
	var frame: Array = r.clip[int(r.at)]
	var replayed := 0
	for a in frame[2]:
		if a[0].puppet.position.distance_to(Vector3(a[1][0].x, 0, a[1][0].y) / px) < 0.01:
			replayed += 1
	print("replay: %d of %d bodies where the frame has them" % [replayed, frame[2].size()])
	ok = ok and replayed == frame[2].size() and replayed > 0
	r.stop()
	await process_frame

	# back to Pixel: bodies hidden, sprites back
	match_script.set_player_art(0)
	await process_frame
	var hidden := actors.all(func(p): return not p.puppet.visible and p._sprite.visible)
	print("back to Pixel: bodies hidden, sprites shown %s" % hidden)
	ok = ok and hidden

	print("SOLID TEST %s" % ("PASSED" if ok else "FAILED"))
	quit()
