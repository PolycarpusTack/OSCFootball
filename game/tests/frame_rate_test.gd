extends SceneTree
## The frame rate must not change the match: the same seeded game, computer against computer, at
## 30, 60 and 120 frames a second of 60 physics steps, has to put everybody in the same place at
## every step. It runs four times as fast as a real match, the physics step kept at 1/60 s.
## godot --headless --path game -s res://tests/frame_rate_test.gd

const STEPS := 1500  # 25 s of play: some ten kicks, each with its wind-up
const SPEED := 4
const RATES := [30, 60, 120]


## The match at `fps`: a hash of the ball and every player for each physics step, and the frames drawn.
func _play(fps: int, chaos: bool) -> Dictionary:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	match_script.chaos = chaos
	match_script.half_minutes = 2
	seed(42)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m.autoplay = true
	root.add_child(m)
	Engine.max_fps = fps * SPEED
	Engine.time_scale = SPEED  # a new match sets it back to 1
	var trail := []
	var kicks := 0
	var winding := {}
	var frames := Engine.get_process_frames()
	for i in STEPS:
		await physics_frame
		var everyone: Array = m.home.players + m.away.players
		trail.append(hash([m.ball.position, m.ball.z, everyone.map(func(p): return p.position)]))
		for p in everyone:
			if p.busy() and not winding.get(p, false):
				kicks += 1
			winding[p] = p.busy()
	frames = Engine.get_process_frames() - frames
	m.queue_free()
	await process_frame
	await process_frame
	return {"trail": trail, "frames": frames, "actions": kicks}


func _initialize() -> void:
	Engine.physics_ticks_per_second = 60 * SPEED
	OS.low_processor_usage_mode_sleep_usec = 1  # without a window Godot naps every frame, 145 fps at most
	Engine.max_physics_steps_per_frame = 16
	var ok := true
	for chaos in [false, true]:
		var games := []
		for fps in RATES:
			games.append(await _play(fps, chaos))
		var reference: Array = games[1].trail
		for i in RATES.size():
			var g: Dictionary = games[i]
			var parted := range(STEPS).filter(func(s): return g.trail[s] != reference[s])
			print("%s at %d fps: %d frames for %d steps, %d actions; %s" % ["chaos" if chaos else "classic", RATES[i],
				g.frames, STEPS, g.actions, "the same match" if parted.is_empty() else "another match from step %d" % parted[0]])
			ok = ok and parted.is_empty() and g.actions >= 5
		# the rates have to differ, or this proves nothing
		ok = ok and games[0].frames < games[1].frames * 0.75 and games[1].frames < games[2].frames * 0.75
	print("FRAME RATE TEST PASSED" if ok else "FRAME RATE TEST FAILED")
	quit(0 if ok else 1)
