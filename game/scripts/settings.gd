class_name Settings
extends RefCounted
## What's kept between launches, in `path`: the match options as the last friendly had them (never a
## cup's or season's own rules: Match.friendly_rules), the player art, the sound and full screen.
## Read once, when the title first opens (load_saved). Nothing is written before that, so a screen
## opened on its own, as in a test, leaves the player's file alone.

const LOUDEST := 5  # volume steps: 0 (off) to 5 (100%)

static var path := "user://settings.cfg"  # tests point it elsewhere
static var volume := LOUDEST
static var full_screen := false
static var _read := false


static func load_saved() -> void:
	if _read:
		return
	_read = true
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		var r := Match.rules()
		for rule: String in r:
			r[rule] = _value(cfg, "rules", rule, r[rule])
		if not r.half_minutes in Match.HALF_LENGTHS:
			r.half_minutes = Match.HALF_LENGTH
		r.strictness = clampi(r.strictness, 0, Match.STRICTNESS.size() - 1)
		r.modifiers = Match.MODIFIERS.filter(func(m): return m in r.modifiers)
		Match.set_rules(r)
		Match.chaos = _value(cfg, "game", "chaos", Match.chaos)
		Match.replays_on = _value(cfg, "game", "replays", Match.replays_on)
		Match.set_player_art(clampi(_value(cfg, "game", "players", Match.player_art()), 0, Match.PLAYER_ART.size() - 1))
		volume = clampi(_value(cfg, "game", "volume", volume), 0, LOUDEST)
		full_screen = _value(cfg, "game", "full_screen", full_screen)
	_apply_volume()
	if full_screen:  # else the window as the desktop opened it
		_apply_screen()


## The file's value, or `otherwise` without one of the same type (an edited or older file).
static func _value(cfg: ConfigFile, section: String, key: String, otherwise: Variant) -> Variant:
	var v: Variant = cfg.get_value(section, key, otherwise)
	return v if typeof(v) == typeof(otherwise) else otherwise


static func save() -> void:
	if not _read:
		return
	var cfg := ConfigFile.new()
	var r := Match.friendly_rules()
	for rule: String in r:
		cfg.set_value("rules", rule, r[rule])
	cfg.set_value("game", "chaos", Match.chaos)
	cfg.set_value("game", "replays", Match.replays_on)
	cfg.set_value("game", "players", Match.player_art())
	cfg.set_value("game", "volume", volume)
	cfg.set_value("game", "full_screen", full_screen)
	cfg.save(path)


## The sound `step` louder, round from 100% to OFF.
static func change_volume(step: int) -> void:
	volume = posmod(volume + step, LOUDEST + 1)
	_apply_volume()
	save()


static func toggle_full_screen() -> void:
	full_screen = not full_screen
	_apply_screen()
	save()


static func sound_text() -> String:
	return "SOUND: %s" % ("OFF" if volume == 0 else "%d%%" % (volume * 100 / LOUDEST))


static func screen_text() -> String:
	return "SCREEN: %s" % ("FULL" if full_screen else "WINDOW")


static func _apply_volume() -> void:
	AudioServer.set_bus_mute(0, volume == 0)  # bus 0: Master, everything's
	AudioServer.set_bus_volume_db(0, linear_to_db(float(maxi(volume, 1)) / LOUDEST))


static func _apply_screen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full_screen else DisplayServer.WINDOW_MODE_WINDOWED)
