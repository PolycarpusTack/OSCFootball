extends SceneTree
## A manager match from the kick-off to full time, at speed, in Chaos and in Classic football: it
## waits for the half-time talk, the CPU's manager does things of his own, and Classic has only the
## shouts and the tactics.
## godot --headless --path game --fixed-fps 60 -s res://tests/manager_full_time_test.gd

var M: GDScript
var ok := true
var m: Node
var d  # the human's Dugout


func check(good: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if good else "FAIL", what])
	ok = ok and good


func start(chaos := true) -> void:
	if m:
		m.free()
	M.managed = true
	M.players = 1
	M.chaos = chaos
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	d = m.dugouts[m.home]


## Runs until `done` says so; false after `seconds` of physics steps.
func until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		await physics_frame
	return done.call()


func _initialize() -> void:
	M = load("res://scripts/main.gd")
	M.replays_on = false
	M.injuries_on = false
	M.modifiers.clear()
	seed(11)
	await process_frame
	await _whole_match(true)
	await _whole_match(false)
	print("PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _whole_match(chaos: bool) -> void:
	start(chaos)
	check(d.tabs() == (["shouts", "specials", "tricks", "tactics"] if chaos else ["shouts", "tactics"]), "tabs: %s" % [d.tabs()])
	m.half_seconds = 40.0
	m.set_speed(4)
	var at_half: bool = await until(func(): return m.state == 5, 600.0)
	check(at_half and d.talk_due and not m.dugouts[m.away].talk_due, "half-time: he has to say something, the CPU's manager has")
	for i in 60 * 10:
		await physics_frame
	check(m.state == 5 and d.tabs()[0] == "talk", "the match waits for him")
	check(d.items("talk").size() == (3 if chaos else 2), "%d talks" % d.items("talk").size())
	var energy: float = m.home.energy
	d.act("fans" if chaos else "rant")
	check(m.home.energy > energy if chaos else m.home.instruction("pressing") > 0.0, "it does something")
	var over: bool = await until(func(): return m.state == 6, 600.0)
	check(over and Engine.time_scale == 1.0, "full time: %d-%d, the CPU's manager did %s" % [m.home.score, m.away.score, m.dugouts[m.away].done])
