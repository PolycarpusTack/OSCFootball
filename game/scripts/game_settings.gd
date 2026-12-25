class_name GameSettings
extends RefCounted
## What the Settings screen keeps on disk (user://settings.cfg): the player art, replays, and how
## loud the music, the crowd and the effects are, each on an audio bus of its own. The title reads it
## once at the start; the screen writes it at every change. The keys are in a file of their own (Human.save_path).

const BUSES := ["Music", "Crowd", "Effects"]
const STEP := 10

static var path := "user://settings.cfg"  # tests point it elsewhere
static var volumes := {"Music": 100, "Crowd": 100, "Effects": 100}  # percent; 100 is the mix as it was made
static var _read := false


## The name of audio bus `bus_name`, made the first time it's asked for.
static func bus(bus_name: String) -> StringName:
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
		_apply(bus_name)
	return bus_name


static func set_volume(bus_name: String, percent: int) -> void:
	volumes[bus_name] = clampi(percent, 0, 100)
	_apply(bus(bus_name))


## Squared, so that half way sounds about half as loud; 0 is silent.
static func _apply(bus_name: String) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	var part: float = volumes[bus_name] / 100.0
	AudioServer.set_bus_mute(i, part <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(part * part, 0.0001)))


## Reads the file, once; whatever isn't there or doesn't make sense stays as it is.
static func load_saved() -> void:
	if _read:
		return
	_read = true
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for b: String in BUSES:
		var v = _value(cfg, "sound", b.to_lower())
		if v is int:
			set_volume(b, v)
	var replays = _value(cfg, "picture", "replays")
	if replays is bool:
		Match.replays_on = replays
	var art := Match.PLAYER_ART.find(_value(cfg, "picture", "player_art"))
	if art > 0 or (art == 0 and Anims.has_pixel()):
		Match.set_player_art(art)


## null when it isn't there (get_value would call that an error).
static func _value(cfg: ConfigFile, section: String, key: String) -> Variant:
	return cfg.get_value(section, key) if cfg.has_section_key(section, key) else null


static func save() -> void:
	var cfg := ConfigFile.new()
	for b: String in BUSES:
		cfg.set_value("sound", b.to_lower(), volumes[b])
	cfg.set_value("picture", "replays", Match.replays_on)
	cfg.set_value("picture", "player_art", Match.PLAYER_ART[Match.player_art()])
	if cfg.save(path) != OK:
		push_warning("GameSettings: can't write %s" % path)
