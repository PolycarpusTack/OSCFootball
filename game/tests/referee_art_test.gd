extends SceneTree
## The referee stands, blows the whistle, points and shows a yellow or red card in his own art
## (assets/sprites/oscf_roles), and walks, jogs and runs as the FIFA 96 players do, in black. With
## the Rendered player art he's the players' own figure in everything; and so he is in a copy without
## FIFA 96's sprites, which has no Pixel.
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

	var pixel: bool = anims.has_pixel()
	var sprite: Sprite2D = ref._sprite
	print("FIFA 96's sprites are there: %s; referee material: %s" % [pixel, sprite.material.shader.resource_path])
	ok = ok and sprite.material.shader.resource_path.ends_with("referee_card.gdshader" if pixel else "kit.gdshader")

	var looks := []  # what his locomotion plays at a run, a jog, a walk and standing still
	for speed in [200.0, 80.0, 20.0, 0.0]:  # the match steers him every frame, so not via wish
		ref.velocity = Vector2(speed, 0.0)
		ref._gait = ""  # each speed on its own: no gait held from the one before (Footballer.GAIT_MIN)
		ref._play(ref._locomotion_anim())
		looks.append(ref._anim)
	print("run, jog, walk, stand: %s" % [looks])
	ok = ok and looks == ["run", "jog", "walk", "ref_idle" if pixel else "xstandd"]
	var run_sheet: String = anims.frame_at("run", 2, 0.0).tex.atlas.resource_path
	var shirt: Vector3 = ref._kit.get_shader_parameter("shirt")
	print("his run: %d frames of %s, shirt %s, own hair %s and skin %s" % [anims._frames_for("run", 4).size(), run_sheet, shirt,
		ref._kit.get_shader_parameter("has_hair"), ref._kit.get_shader_parameter("has_skin")])
	# his own art's hair and skin on those frames, not FIFA 96's blond: the same man moving as standing
	ok = ok and ref._kit.get_shader_parameter("has_hair") == true and ref._kit.get_shader_parameter("has_skin") == true
	ok = ok and run_sheet.contains("sprites/players/" if pixel else "oscf_rendered/") and anims._frames_for("run", 4).size() == 12 \
		and ref.art_for("run") == (ref._kit if pixel else ref._rendered_kit) and ref.art_for("ref_idle") == ref.art_material and shirt.length() < 0.2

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
	match_script.rendered = false

	print("REFEREE ART TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)
