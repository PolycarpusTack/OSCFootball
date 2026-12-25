extends SceneTree
## Every sound the match asks for is there: FIFA 96's when its files are, else our own
## (brand/sounds, tools/make_sounds.py). Ours are all there and can be heard; the crowd goes round.
## godot --headless --path game -s res://tests/sound_test.gd


func _initialize() -> void:
	var match_script: GDScript = load("res://scripts/main.gd")  # Match; the class can't be named here
	var ok := true
	for key in match_script.SFX.keys() + ["crowd"]:
		var own: AudioStreamWAV = load(match_script.OWN_SOUNDS + key + ".wav")
		var fine: bool = own != null and own.get_length() > 0.1 and match_script._sound("res://no/such/file.wav", key) == own
		print("%s: ours %.2f s %s" % [key, own.get_length() if own else 0.0, fine])
		ok = ok and fine

	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var crowd: AudioStreamWAV = m._crowd.stream
	print("crowd playing %s, loops %s" % [m._crowd.playing, crowd != null and crowd.loop_mode == AudioStreamWAV.LOOP_FORWARD])
	ok = ok and m._crowd.playing and crowd.loop_mode == AudioStreamWAV.LOOP_FORWARD \
		and absi(crowd.loop_end - int(crowd.get_length() * crowd.mix_rate)) <= 1
	for key in match_script.SFX:
		var p: AudioStreamPlayer = m._sfx_players[m._sfx_next]
		m.play_sfx(key)
		var original := "res://assets/audio/sfx/%s.wav" % match_script.SFX[key]
		var right: bool = p.playing and p.stream.resource_path == (original if ResourceLoader.exists(original) \
			else match_script.OWN_SOUNDS + key + ".wav")
		if not right:
			print("%s: not played" % key)
		ok = ok and right
	print("SOUND TEST PASSED" if ok else "SOUND TEST FAILED")
	quit(0 if ok else 1)
