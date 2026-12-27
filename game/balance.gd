extends SceneTree
## Not a test: AI-vs-AI Chaos matches at true step size (run with --fixed-fps 60). Per Chaos
## move, line move and super: uses, and whether the user's side has the ball (or scored) 2 s
## later. Energy gained, spent and wasted at a full bar; goals; cards.
const MOVES := ["ghost", "magnet", "pinball", "stego", "bass", "wall", "spring", "boomerang", "rocket",
	"palm", "cyclone", "dive", "captain", "bribe", "grapple", "stepover", "whirlwind", "fist",
	"bulldozer", "laser", "cannon", "fireball", "banana", "thunder"]
func _initialize() -> void:
	seed(int(OS.get_environment("SEED")))
	var games := int(OS.get_environment("GAMES"))
	for i in games:
		var m: Node = load("res://scenes/main.tscn").instantiate()
		m.get_script().chaos = true
		m.autoplay = true
		root.add_child(m)
		await process_frame  # the teams are there from its _ready on
		var uses := {}
		var kept := {}
		var pending := []
		var other := {"goal": 0, "yellow card": 0, "red card": 0, "foul": 0, "unseen foul": 0, "save": 0, "shot": 0}
		var clock := [0.0]
		var scored := {}
		m.event.connect(func(kind, t):
			if kind in MOVES:
				uses[kind] = uses.get(kind, 0) + 1
				pending.append({"id": kind, "t": t, "at": clock[0]})
			elif other.has(kind): other[kind] += 1
			if kind == "goal": scored[t] = clock[0])
		var gained := {m.home: 0.0, m.away: 0.0}
		var spent := {m.home: 0.0, m.away: 0.0}
		var full_s := 0.0
		var last := {m.home: m.home.energy, m.away: m.away.energy}
		var t0 := Time.get_ticks_msec()
		while m.state != 6 and Time.get_ticks_msec() - t0 < 900000:
			await physics_frame
			clock[0] += 1.0 / 60.0
			for t in [m.home, m.away]:
				var d: float = t.energy - last[t]
				if d > 0: gained[t] += d
				else: spent[t] -= d
				last[t] = t.energy
				if t.energy >= 100.0 and m.state == 1: full_s += 1.0 / 60.0
			for p in pending.duplicate():
				if clock[0] - p.at >= 2.0:
					var h = m.ball.holder
					var good: bool = (h != null and h.team == p.t) or (scored.has(p.t) and scored[p.t] >= p.at)
					if good: kept[p.id] = kept.get(p.id, 0) + 1
					pending.erase(p)
		var row := {}
		for id in uses: row[id] = "%d/%d" % [kept.get(id, 0), uses[id]]
		print("match %d done=%s mins=%.1f uses(kept/used)=%s %s gained=%.0f/%.0f spent=%.0f/%.0f full_bar_s=%.0f" % [
			i, m.state == 6, clock[0] / 60.0, row, other, gained[m.home], gained[m.away], spent[m.home], spent[m.away], full_s])
		m.queue_free()
		await process_frame
	quit()
