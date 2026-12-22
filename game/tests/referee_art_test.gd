extends SceneTree
## The referee draws with his own art (assets/sprites/oscf_roles), not the FIFA 96 players':
## he stands, runs, blows the whistle, points and shows a yellow or red card. With the Rendered
## player art he's the players' own figure, in black: he walks, jogs and runs as they do.
## godot --headless --path game -s res://tests/referee_art_test.gd

func _initialize() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m.autoplay = true
	root.add_child(m)
	await create_timer(0.3).timeout
	var ok := true
	var ref = m.referee
	var anims: Node = root.get_node("Anims")  # not named in code: see classic_test.gd

	var art := ["ref_idle", "ref_run", "ref_whistle", "ref_card", "ref_point"].filter(func(a): return anims.has(a))
	print("referee animations loaded: %s" % [art])
	ok = ok and art.size() == 5

	var sprite: Sprite2D = ref._sprite
	print("referee material: %s" % [sprite.material.shader.resource_path])
	ok = ok and sprite.material.shader.resource_path.ends_with("referee_card.gdshader")

	var looks := []  # what his locomotion plays at a run, a jog, a walk and standing still
	for speed in [200.0, 80.0, 20.0, 0.0]:  # the match steers him every frame, so not via wish
		ref.velocity = Vector2(speed, 0.0)
		ref._gait = ""  # each speed on its own: no gait held from the one before (Footballer.GAIT_MIN)
		ref._play(ref._locomotion_anim())
		looks.append(ref._anim)
	print("run, jog, walk, stand: %s" % [looks])
	ok = ok and looks == ["ref_run", "ref_run", "ref_run", "ref_idle"]

	m.play_sfx("whistle")
	var whistle: String = ref._anim
	await create_timer(anims.length_seconds("ref_whistle") + 0.1).timeout
	m.book(m.away.players[7], false)
	var yellow: Color = sprite.material.get_shader_parameter("card")
	var card: String = ref._anim
	await create_timer(anims.length_seconds("ref_card") + 0.1).timeout
	m.book(m.away.players[7], false)  # a second yellow
	var red: Color = sprite.material.get_shader_parameter("card")
	print("whistle: %s; card: %s, first %s, second %s" % [whistle, card, yellow.to_html(false), red.to_html(false)])
	ok = ok and whistle == "ref_whistle" and card == "ref_card" \
		and yellow.is_equal_approx(m.YELLOW_CARD) and red.is_equal_approx(m.RED_CARD)

	# Rendered: our figure, through the kit shader in his black, with a gait for each speed
	var match_script: GDScript = m.get_script()
	match_script.rendered = true
	ref._action_left = 0.0
	looks = []
	var drawn := []
	for speed in [200.0, 80.0, 20.0, 0.0]:
		ref.velocity = Vector2(speed, 0.0)
		ref._gait = ""
		ref._play(ref._locomotion_anim())
		looks.append(ref._anim)
	for a in looks + ["ref_card", "ref_point", "ref_whistle"]:
		drawn.append(anims.frame_at(a, 2, 0.0).tex.atlas.resource_path.contains("oscf_rendered/") \
			and ref.art_for(a) == ref._rendered_kit)
	m.book(m.away.players[8], true)
	ref._physics_process(0.0)
	var held = sprite.material.get_shader_parameter("card")
	print("rendered: %s; all from our renders, in his kit: %s; %s, the card %s" % [looks, drawn, ref._anim, held])
	ok = ok and looks == ["run", "jog", "walk", "xstandd"] and not false in drawn \
		and ref._anim == "ref_card" and held is Color and held.is_equal_approx(m.RED_CARD)
	# back to Pixel while he's still in a player's gait (paused): FIFA 96's frames through the kit
	# shader, never his own art's, which would show their palette numbers
	match_script.rendered = false
	print("a player's gait in Pixel is drawn in his kit: %s" % [ref.art_for("run") == ref._kit])
	ok = ok and ref.art_for("run") == ref._kit and ref.art_for("ref_run") == ref.art_material

	print("REFEREE ART TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
