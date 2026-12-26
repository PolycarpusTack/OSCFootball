extends SceneTree
## The player art: Pixel draws FIFA 96's sprites; Rendered draws the animations rendered by
## tools/blender (the everyday ones, the specials' and the Chaos line moves) through their
## own palette in the player's kit, and falls back to FIFA 96's for the rest. In Pixel the line
## moves play a FIFA 96 stand-in. The match options and the pause menu switch it.
## In a copy without FIFA 96's sprites (they aren't in the repository) Pixel draws the Rendered art
## too, and the menus go past it.
## godot --headless --path game -s res://tests/rendered_test.gd

const RENDERED := ["run", "jog", "xstandd", "kick", "vollkck", "bicycle", "tackle", "header", "nutmeg",
	"mark", "fall", "gpound", "glwthrw", "gpunchu", "power_strike", "bulldozer_clear", "grapple_tackle",
	"laser_pass", "whirlwind_turn", "cannon_punt", "rising_fist", "stepover_storm", "walk", "shoot", "slide",
	"throwin", "jump", "chest", "stumble", "push", "bodychk", "divehed", "ghdsa", "ghdsb", "gldsa", "gldsb",
	"glwctch", "gmdctch", "gjmctch", "gdkick", "bckheel", "rainbow", "aeropla", "victrun", "celdnce", "celdnc2",
	"celdpnc", "duckflp", "vctflip", "ref_card", "ref_point", "ref_whistle"]

var m: Node
var match_script: GDScript  # Match; the class can't be named here


func _initialize() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	match_script = m.get_script()
	await create_timer(1.6).timeout
	m.state = 5  # HALF_TIME with a long pause: freeze the play
	m._state_left = 1e9
	var anims = root.get_node("Anims")
	var p = m.home.players[6]
	var ok := true

	# Pixel: FIFA 96's frames and palette, or ours where they aren't there
	var has_pixel: bool = FileAccess.file_exists("res://assets/sprites/players/animations.json")
	var pixel_dir := "players/" if has_pixel else "oscf_rendered/"
	print("FIFA 96's sprites are there: %s" % has_pixel)
	ok = ok and anims.has_pixel() == has_pixel
	match_script.rendered = false
	var pixel := _drawn(p, "run")
	print("pixel run: %s, palette %s" % [pixel.sheet, pixel.palette])
	ok = ok and pixel_dir in pixel.sheet and pixel_dir in pixel.palette
	var strike := _drawn(p, "power_strike")
	print("pixel power_strike: %s, palette %s" % [strike.sheet, strike.palette])
	ok = ok and pixel_dir in strike.sheet and pixel_dir in strike.palette

	# FIFA 96 draws sleeves and sides in the shirt's second colour: a near-black one goes on the chest
	# instead, lifted, and the club's own on the sleeves; other kits as they are
	if has_pixel:
		var kit: ShaderMaterial = p._kit
		var worn: ShaderMaterial = p.art_for("run")
		var blue: Vector3 = kit.get_shader_parameter("shirt")
		var chest: Vector3 = worn.get_shader_parameter("shirt")
		print("Club Brugge in Pixel: sleeves %s, chest %s (kit %s)" % [worn.get_shader_parameter("shirt2"), chest, blue])
		ok = ok and worn.get_shader_parameter("shirt2") == blue and chest.z > 0.2 and chest.z < blue.z \
			and worn.get_shader_parameter("shorts") == kit.get_shader_parameter("shorts")
		ok = ok and m.away.players[6].art_for("run") == m.away.players[6]._kit and m.referee.art_for("run") == m.referee._kit

	# Rendered: our frames, our palette, the same kit colours; for every rendered animation
	match_script.rendered = true
	for anim in RENDERED:
		var d := _drawn(p, anim)
		var kit_kept: bool = ["shirt", "shirt2"].all(func(part): return p.art_for(anim).get_shader_parameter(part) == p._kit.get_shader_parameter(part))
		print("rendered %s: %s, palette %s, kit kept %s" % [anim, d.sheet, d.palette, kit_kept])
		ok = ok and anims.rendered(anim) and "oscf_rendered/" in d.sheet and "oscf_rendered/" in d.palette and kit_kept

	# not rendered yet: FIFA 96's frames with FIFA 96's palette
	if has_pixel:
		var dummy := _drawn(p, "dummyrf")
		print("rendered, dummyrf (not rendered): %s, palette %s" % [dummy.sheet, dummy.palette])
		ok = ok and not anims.rendered("dummyrf") and "players/" in dummy.sheet and "players/" in dummy.palette
	else:
		ok = ok and not anims.has("dummyrf")

	# standing, he breathes: more than one frame, and a team lined up doesn't breathe as one
	var breath: Array = anims._rendered["xstandd"][4]
	var mates := [m.home.players[3], m.home.players[4]]
	for mate in mates:
		mate._action_left = 0.0
		mate._anim = "run"
		mate._play("xstandd")
	print("a stand has %d frames; two players start it at %.2f and %.2f s" % [breath.size(), mates[0]._anim_time, mates[1]._anim_time])
	ok = ok and breath.size() > 1 and mates[0]._anim_time != mates[1]._anim_time

	# every rendered animation has the five drawn directions and FIFA 96's length (but the stand: a
	# loop, longer than FIFA 96's one frame)
	for anim in RENDERED:
		var dirs: Array = anims._rendered[anim].keys()
		dirs.sort()
		var length: float = anims.length_seconds(anim)
		match_script.rendered = false
		var pixel_length: float = anims.length_seconds(anim)
		match_script.rendered = true
		print("%s: directions %s, %.2f s (pixel %.2f s)" % [anim, dirs, length, pixel_length])
		ok = ok and dirs == [0, 2, 4, 6, 8] and (anim == "xstandd" or is_equal_approx(length, pixel_length))

	# a keeper's dive, facing the ball right or left: "a" to his own left, "b" to his right, in
	# every art, and drawn going the way he dives. The sheets: Rendered drew both sides facing
	# right (mirrored, "a" goes the other way); FIFA 96 only dives to his left, "a" for the
	# right-facing directions and "b" for the left-facing ones, drawn as such.
	var keeper = m.home.keeper()
	var ball_at: Vector2 = m.ball.position
	for rendered in [true, false]:
		match_script.rendered = rendered
		for facing in [2, 6]:
			for side in [-1.0, 1.0]:
				keeper._action_left = 0.0
				keeper.position = ball_at + Vector2(-100.0 if facing == 2 else 100.0, 0.0)
				keeper.velocity = Vector2.ZERO
				keeper.dive(Vector2(0.0, side), true)
				keeper._physics_process(0.05)
				var up: bool = side < 0.0
				var his_left: bool = up == (facing == 2)
				var f: Dictionary = anims.frame_at(keeper._anim, keeper.facing, 0.5, false)
				var sheet: String = f.tex.atlas.resource_path.get_file()
				var drawn: Array  # [sheet, mirrored]
				if rendered or not has_pixel:
					drawn = ["ghdsa.png" if up else "ghdsb.png", facing == 6]
				else:
					drawn = ["ghdsa.png" if up else "ghdsb.png", not his_left]
				print("%s dive %s facing %d: %s, drawn %s%s" % ["rendered" if rendered else "pixel", "up" if up else "down",
					keeper.facing, keeper._anim, sheet, " mirrored" if f.flip else ""])
				ok = ok and keeper.facing == facing and keeper._anim == ("ghdsa" if his_left else "ghdsb") \
					and [sheet, f.flip] == drawn
	keeper._action_left = 0.0
	match_script.rendered = true

	# the F1 animation viewer draws the Rendered art through its own palette too
	var viewer = load("res://scripts/anim_viewer.gd").new()
	root.add_child(viewer)
	await process_frame
	viewer._index = viewer._names.find("kick")
	viewer._process(0.0)
	var viewer_palette: Texture2D = viewer._sprites[2].material.get_shader_parameter("palette")
	print("viewer, rendered kick: palette %s, label '%s'" % [viewer_palette.resource_path, viewer._label.text.get_slice("\n", 0)])
	ok = ok and "oscf_rendered/" in viewer_palette.resource_path and "[Rendered]" in viewer._label.text
	viewer.queue_free()

	# the settings switch it
	load("res://scripts/game_settings.gd").path = "user://settings_rendered_test.cfg"
	var settings = load("res://scripts/settings_menu.gd").new()
	root.add_child(settings)
	await process_frame
	settings.open()
	settings._list._change(1)  # Rendered -> 3D (slice 2: Pixel, Rendered, 3D)
	var three_d: String = settings._list.value_of("art")
	var solid: bool = match_script.solid and match_script.rendered
	settings._list._change(1)  # -> Pixel
	var after_settings: bool = match_script.rendered or match_script.solid
	if not has_pixel:  # past Pixel, to Rendered; and back the other way
		print("settings without Pixel: %s" % settings._list.value_of("art"))
		ok = ok and settings._list.value_of("art") == "Rendered" and after_settings
		settings._list._change(-1)
		ok = ok and settings._list.value_of("art") == "3D"
		match_script.set_player_art(0)  # the fonts below start from Pixel's
		settings.refresh()
		after_settings = false
	print("settings, Player art: %s, then %s" % [three_d, settings._list.value_of("art")])
	ok = ok and three_d == "3D" and solid and settings._list.value_of("art") == "Pixel" and not after_settings
	# P-1-AC2: in a match the font follows it, on a Label already on screen: Jersey for Pixel (Pixelify
	# Sans for headings), the condensed one for Rendered; the menus before it are always condensed
	var ui: GDScript = load("res://scripts/ui_text.gd")
	var in_match: bool = ui.in_match
	var frame = settings.get_child(0)
	var pixel_font := _font_file(frame.where)
	var heading := _font_file(frame.title)
	settings._list._change(1)
	var rendered_font := _font_file(frame.where)
	match_script.set_player_art(0)  # back to Pixel
	ui.in_match = false
	ui.apply_font(false)
	var menu_font := _font_file(frame.where)
	ui.in_match = true
	ui.apply_font(false)
	print("font in a match (%s): Pixel %s (heading %s), Rendered %s; in the menus %s" % [in_match, pixel_font, heading, rendered_font, menu_font])
	ok = ok and in_match and pixel_font == "OSCFJersey.ttf" and heading == "PixelifySans.ttf" and rendered_font == menu_font \
		and (menu_font == "Antonio.ttf" or menu_font.begins_with("Tungsten"))
	settings.queue_free()

	# and so do the pause menu's settings, mid-match
	var pause
	for c in m.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("pause_menu.gd"):
			pause = c
	pause.set_paused(true)
	pause._choose("settings")
	pause._settings._list._change(1)
	print("pause menu, Settings: rendered %s, row '%s'" % [match_script.rendered, pause._settings._list.value_of("art")])
	ok = ok and match_script.rendered and pause._settings._list.value_of("art") == "Rendered"
	pause.set_paused(false)
	DirAccess.remove_absolute("user://settings_rendered_test.cfg")

	match_script.rendered = false
	print("RENDERED TEST PASSED" if ok else "RENDERED TEST FAILED")
	quit(0 if ok else 1)


## {sheet, palette} `p` draws `anim` from: its frame (facing right) and his kit for it.
func _drawn(p, anim: String) -> Dictionary:
	var f: Dictionary = root.get_node("Anims").frame_at(anim, 2, 0.0)
	var mat: ShaderMaterial = p.art_for(anim)
	return {"sheet": f.tex.atlas.resource_path, "palette": mat.get_shader_parameter("palette").resource_path}


func _font_file(l: Label) -> String:
	var font = l.get_theme_font("font")
	return (font if font is FontFile else font.base_font).resource_path.get_file()
