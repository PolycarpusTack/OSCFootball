extends SceneTree
## The stadium: every club's crowd and board is there; a goal bulges the right net and gets the
## scorers' own supporters jumping, and both settle again; the TV camera never looks over the last
## row of the stands (that's why there is no roof: Stadium.ROWS).
## godot --headless --path game -s res://tests/stadium_test.gd


func _initialize() -> void:
	var ok := true
	var pitch: GDScript = load("res://scripts/pitch.gd")
	for d in load("res://scripts/team.gd").league():
		ok = ok and ResourceLoader.exists("res://brand/crowds/%s.png" % d.short) and ResourceLoader.exists("res://brand/boards/%s.png" % d.short)
	print("a crowd and a board for every club: %s" % ok)
	for indoor in [false, true]:
		pitch.indoor = indoor
		var s: Node3D = load("res://scripts/stadium.gd").new()
		root.add_child(s)
		await process_frame
		var field: Rect2 = pitch.field_rect()
		s.hit_net(Vector2(field.end.x + 5.0, field.get_center().y), 20.0, Vector2(600, 0))
		s.cheer(1)
		s.follow(field.get_center(), 0.02)
		var out: Vector3 = s._nets[1].get_shader_parameter("push")
		var still = s._nets[0].get_shader_parameter("push")
		var away: float = s._crowds[1].get_shader_parameter("cheer")
		var home = s._crowds[0].get_shader_parameter("cheer")
		for i in 400:
			s.follow(field.get_center(), 0.02)
		var after: Vector3 = s._nets[1].get_shader_parameter("push")
		print("indoor %s: the net goes out %.2f m, then %.2f; the away fans cheer %.1f, then %.1f" % [indoor, out.x, after.x, away,
			s._crowds[1].get_shader_parameter("cheer")])
		ok = ok and out.x > 0.2 and still == null and after.length() < 0.01 and away > 0.5 and home == null \
			and s._crowds[1].get_shader_parameter("cheer") == 0.0
		if not indoor:  # the highest thing in view at the far stand's last row, the camera as far back as it goes
			s.follow(Vector2(field.get_center().x, field.end.y), 0.0)
			var row: float = s.ROWS - 1
			var back := Vector3(52.5, s.WALL_H + 1.3 + s.STEP.y * row, -s.STAND_DIST - 1.8 - s.STEP.x * row)
			var at: Vector2 = s.camera.unproject_position(back)
			print("the last row's feet at y %.0f on the screen (above it: under 0)" % at.y)
			ok = ok and at.y < 0.0
		s.free()
	pitch.indoor = false
	print("STADIUM TEST PASSED" if ok else "STADIUM TEST FAILED")
	quit(0 if ok else 1)
