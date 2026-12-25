class_name Puppet
extends Node3D
## A footballer in the 3D edition (ADR-005): our Blender footballer
## (tools/blender/footballer_gltf.py), posed from a Footballer's look() in the Stadium's world,
## in metres. It only draws; the match plays in pitch pixels as in the 2D editions.

const MODEL := "res://assets/models/footballer.glb"
const KIT_SHADER := preload("res://scripts/kit3d.gdshader")
const STRIPE := 0.16  # metres, as tools/blender/footballer.py stripes the shirt
const SIZE := 1.2  # he's this much larger than life, as the sprites are (FIFA 96's more so)
## The model's own gaits for the game's: the run is its longer-striding sprint (footballer_gltf.py).
const GAITS := {"run": "sprint", "ref_run": "sprint", "jog": "jog", "walk": "walk"}
## Metres a second the ground goes by under the drawn gait (SPRINT, JOG and WALK there): its cycle
## goes on by the ground he covers at this, so the feet don't slide.
const STRIDE := {"sprint": 4.4 * SIZE, "jog": 2.8 * SIZE, "walk": 1.45 * SIZE}
const UP := {"walk": ["jog", 2.8], "jog": ["sprint", 6.8]}  # the next gait, for going faster than this (m/s): the game's holds on a moment
const REF_GAITS := [["sprint", 5.0], ["jog", 2.2], ["walk", 0.0]]  # the referee has one run: by his speed, m/s
## Seconds one animation flows into the next: into an action quickly, back into a gait at ease,
## up off the ground slower.
const BLEND := 0.12
const BLEND_GAIT := 0.26
const BLEND_UP := 0.5
const ROUND := ["sprint", "jog", "walk", "xstandd", "gready", "mark"]  # go round and round; anything else ends in its last pose
const DOWN := ["fall", "slide", "divehed", "bicycle", "bulldozer_clear", "ghdsa", "ghdsb", "gldsa", "gldsb"]  # end on the ground
const HOLD := {"ref_card": 1.5, "ref_point": 1.3, "ref_whistle": 0.9}  # seconds the referee's gestures are held at least
const TURN := 11.0  # how quickly he turns to where he's going, 1/s
const TURN_MAX := 14.0  # rad/s, at most
const LEAN := 0.025  # rad he leans for each m/s2 he speeds up, brakes or swings round ...
const LEAN_MAX := 0.18  # ... at most
const EASE := 9.0  # how quickly his speed and lean follow, 1/s
const LOOK := Vector2(1.15, 0.5)  # rad his head turns to the ball at most: sideways, up and down
const LOOK_RATE := 7.0  # 1/s
const KEEPER_READY := 32.0  # metres: the ball nearer than this, a keeper standing still is on his toes
const CHEST := 24.0  # pitch pixels up: the Chaos spin turns him about here, as the sprite does
## The animations drawn only in FIFA 96's art (and the referee's), as the nearest pose the model
## has. Everything else the game plays has its own (tools/blender/footballer.py, ANIMS).
const NEAREST := {
	"angryh": "xstandd", "belly": "fall", "bullref": "xstandd", "celfall": "fall", "collair": "fall",
	"dummyrf": "run", "fwdstnd": "xstandd", "getup": "xstandd", "gguball": "gmdctch", "ggus": "xstandd",
	"gguthit": "xstandd", "ghdball": "gmdctch", "ghithw": "glwthrw", "gldball": "gldsa", "gmoveon": "walk",
	"gpunchsa": "gpunchu", "gpunchsb": "gpunchu", "groin": "fall", "gsidest": "walk", "gstand": "xstandd",
	"gstball": "gmdctch", "gwkball": "walk", "injankl": "fall", "injured": "fall", "kneesld": "slide",
	"limpwlk": "walk", "rcard": "ref_card", "roll": "fall", "rpoint": "ref_point", "strut": "walk",
	"tphyrun": "victrun", "tphystb": "celdnce", "tphystd": "xstandd", "xcupfac": "xstandd",
	"xnswipe": "xstandd", "xrready": "xstandd", "xstand6": "xstandd", "xstand7": "xstandd",
	"xstand9": "xstandd", "xstanda": "xstandd",
	"ref_run": "run", "ref_idle": "xstandd",
}

static var _scene: PackedScene

static var ball := Vector3.INF  # where the ball is shown, in metres: they watch it

var keeper := false
var _body: Node3D  # the model; turned to face, spun and lifted for Chaos
var _player: AnimationPlayer
var _library: Array = []
var _own := 0.0  # 0..1, his own place in the cycles
var _joints: Array[Node3D] = []
var _pelvis: Node3D
var _torso: Node3D
var _head: Node3D
var _shown: Array[Quaternion] = []  # each joint as last posed, without the lean and the look
var _shown_at := Vector3.ZERO  # and the pelvis
var _off: Array[Quaternion] = []  # how far each was from the animation when it began: fades out
var _off_at := Vector3.ZERO
var _blend := 0.0  # seconds that takes
var _blended := 1.0  # how far it is, 0..1
var _heading := NAN
var _stride := 0.0  # seconds into the gait's cycle at the drawn pace, gone on by distance
var _was := Vector3.INF  # where he was last shown
var _speed := Vector3.ZERO  # m/s, eased
var _lean := Vector3.ZERO  # rad toward where he speeds up to, in the world
var _look := Vector2.ZERO  # rad his head is turned, sideways and up
var _anim := ""  # the look's animation ...
var _time := 0.0  # ... and how far it was
var _at := 0.0  # where the model's animation is
var _held := ""  # a gesture held on after its animation (HOLD) ...
var _hold := 0.0  # ... and how long it has been going


## `kit` the player's 2D kit material (Footballer, the kit shader's uniforms): its colours.
func _init(kit: ShaderMaterial) -> void:
	if _scene == null:
		_scene = load(MODEL)
	_body = _scene.instantiate()
	add_child(_body)
	_player = _body.find_child("AnimationPlayer", true, false)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_fill_rest(_player)
	_dress(kit)
	for n in ["pelvis", "torso", "head", "hipL", "kneeL", "ankleL", "shoulderL", "elbowL", "hipR", "kneeR", "ankleR", "shoulderR", "elbowR"]:
		_joints.append(_body.find_child(n, true, false))
	_pelvis = _joints[0]
	_torso = _joints[1]
	_head = _joints[2]
	_off.resize(_joints.size())
	_off.fill(Quaternion.IDENTITY)
	_library = animations()
	_own = fposmod(get_instance_id() * 0.618034, 1.0)  # not randf(): the match's dice are its own
	_stride = _own


## The pose for animation `anim` of the game: its own, or the nearest.
static func pose_for(anim: String, library: Array) -> String:
	anim = GAITS.get(anim, anim)
	return anim if anim in library else NEAREST.get(anim, "xstandd")


func animations() -> Array:
	return Array(_player.get_animation_list())


## Posed as `l` (Footballer.look()) shows him; `giant` scales him up as the sprite.
func show_look(l: Array, giant: float) -> void:
	visible = l[7]
	var delta := get_process_delta_time()
	var at := Vector3(l[0].x, 0.0, l[0].y) / Pitch.PX_PER_M
	var moved := at - _was if _was != Vector3.INF else Vector3.ZERO
	var jumped := _was == Vector3.INF or moved.length() > 2.0  # a reset, a replay's cut
	if jumped:
		moved = Vector3.ZERO
	_was = at
	_move(moved, delta, jumped)
	# frame by frame in slow motion an action goes on by its own time, and so does the blend into it
	var name := _pose_now(l, delta)
	var step := delta
	if l[1] == _anim and not l[3]:
		step = clampf(l[2] - _time, 0.0, 0.1)
	_anim = l[1]
	_time = l[2]
	var t: float = _hold if _held != "" else l[2]
	if STRIDE.has(name):
		_stride += moved.length() / (STRIDE[name] * giant)
		t = _stride
	elif name == "xstandd" or name == "gready":
		t += _own * 4.0  # they don't all breathe together
	_pose(name, t, name in ROUND, step, jumped)
	_turn(l, moved, delta, jumped)
	_carry(name, l, delta)
	position = at
	scale = Vector3.ONE * giant
	# the Chaos spin is in the screen's plane, the camera's side-on: about the world's z
	var pivot := Vector3(0.0, CHEST / Pitch.PX_PER_M, 0.0)
	var spin := Basis(Vector3.BACK, -l[5])
	var upright := Basis(Vector3.UP, _heading)
	if _lean.length() > 0.001:  # the whole body from the feet, over toward where he's speeding up to
		upright = Basis(Vector3.UP.cross(_lean).normalized(), _lean.length()) * upright
	_body.transform = Transform3D(spin, pivot - spin * pivot + Vector3.UP * l[6] / Pitch.PX_PER_M) \
		* Transform3D(upright.scaled(Vector3.ONE * SIZE), Vector3.ZERO)


## His speed, and how he leans into a change of it.
func _move(moved: Vector3, delta: float, jumped: bool) -> void:
	if delta <= 0.0:
		return
	var before := _speed
	_speed = Vector3.ZERO if jumped else _speed.lerp(moved / delta, 1.0 - exp(-EASE * delta))
	var push := (_speed - before) / delta * LEAN
	_lean = Vector3.ZERO if jumped else _lean.lerp(push.limit_length(LEAN_MAX), 1.0 - exp(-EASE * delta))


## The model's animation for the look `l`: the referee's gestures held on, his run by his speed,
## a keeper ready for the ball.
func _pose_now(l: Array, delta: float) -> String:
	var name := pose_for(l[1], _library)
	if HOLD.has(name):
		_hold = l[2]
		_held = name if l[2] < HOLD[name] else ""
	elif _held != "":
		_hold += delta
		if _hold >= HOLD[_held] or _speed.length() > 2.5 or not l[3]:
			_held = ""
	if _held != "":
		return _held
	if l[1] == "ref_run":
		for g in REF_GAITS:
			if _speed.length() >= g[1] * (0.85 if g[0] == _player.assigned_animation else 1.0):
				return g[0]
	while UP.has(name) and _speed.length() > UP[name][1]:
		name = UP[name][0]
	if name == "xstandd" and keeper and ball != Vector3.INF and ball.distance_to(_was) < KEEPER_READY:
		return "gready"
	return name


## The joints as animation `name` has them `t` seconds in (round and round with `loops`). A new
## one starts from how he stood: what he was off it then fades out, whatever either does meanwhile.
func _pose(name: String, t: float, loops: bool, step: float, jumped: bool) -> void:
	var length := _player.get_animation(name).length
	t = fposmod(t, length) if loops else minf(t, length)
	var before := _player.assigned_animation
	var fresh := before != name or (not loops and t < _at - 0.05)  # or the same one over again
	_at = t
	if before != name:
		_player.play(name, 0.0)
	_player.seek(t, true)
	if fresh and before != "" and not jumped:
		_blend = BLEND_GAIT if loops else BLEND
		if before in DOWN and name not in DOWN:
			_blend = BLEND_UP
		_blended = 0.0
		for i in _joints.size():
			_off[i] = _joints[i].quaternion.inverse() * _shown[i]
		_off_at = _shown_at - _pelvis.position
	elif jumped:
		_blended = 1.0
	if _blended < 1.0:
		var left := 1.0 - smoothstep(0.0, 1.0, _blended)
		for i in _joints.size():
			_joints[i].quaternion *= Quaternion.IDENTITY.slerp(_off[i], left)
		_pelvis.position += _off_at * left
		_blended += step / _blend
	_shown.resize(_joints.size())
	for i in _joints.size():
		_shown[i] = _joints[i].quaternion
	_shown_at = _pelvis.position


## Turned to where he's really going when he runs, not to the nearest of the eight directions
## the sprites are drawn in; to his facing when he stands or acts.
func _turn(l: Array, moved: Vector3, delta: float, jumped: bool) -> void:
	var face: Vector2 = Anims.FACING_VECTORS[l[4]]
	var want := atan2(-face.x, -face.y)  # the model faces -Z; pitch y is the world's z
	if l[3] and moved != Vector3.ZERO and _speed.length() > 1.0:
		var going := atan2(-_speed.x, -_speed.z)
		if absf(angle_difference(want, going)) < 0.8:  # else he has only just turned about
			want = going
	if is_nan(_heading) or jumped:
		_heading = want
		return
	var turn := angle_difference(_heading, want) * (1.0 - exp(-TURN * delta))
	_heading = wrapf(_heading + clampf(turn, -TURN_MAX * delta, TURN_MAX * delta), -PI, PI)


## On top of the animation, when he's only running or standing: his eyes on the ball, the
## shoulders a little after them.
func _carry(name: String, l: Array, delta: float) -> void:
	var want := Vector2.ZERO
	if l[3] and _held == "" and ball != Vector3.INF:
		var to := ball - _was
		var far := Vector2(to.x, to.z).length()
		if far > 0.3:
			var side := angle_difference(_heading, atan2(-to.x, -to.z))
			if absf(side) < 2.6:  # behind him he looks where he's going
				want.x = clampf(side, -LOOK.x, LOOK.x) * (0.6 if name == "sprint" else 1.0)
			want.y = clampf(atan2(to.y - 1.6 * SIZE, far), -LOOK.y, LOOK.y)
	_look = _look.lerp(want, 1.0 - exp(-LOOK_RATE * delta))
	_torso.quaternion = Quaternion(Vector3.UP, _look.x * 0.25) * _torso.quaternion
	_head.quaternion = Quaternion(Vector3.UP, _look.x * 0.75) * _head.quaternion * Quaternion(Vector3.RIGHT, _look.y * 0.7)


## Each part's material is named after its kit slot (footballer_gltf.py); coloured from `kit`.
func _dress(kit: ShaderMaterial) -> void:
	var colours := {}
	for part in ["shirt", "shirt2", "shorts", "socks", "boots"]:
		colours[part] = _colour(kit, part, Color.WHITE)
	colours.skin = _colour(kit, "skin", Color(0.85, 0.66, 0.48)) if kit.get_shader_parameter("has_skin") else Color(0.85, 0.66, 0.48)
	colours.hair = _colour(kit, "hair", Color(0.2, 0.15, 0.1)) if kit.get_shader_parameter("has_hair") else Color(0.2, 0.15, 0.1)
	var made := {}
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var slot := mesh.mesh.surface_get_material(i).resource_name
			if not made.has(slot):
				var m := ShaderMaterial.new()
				m.shader = KIT_SHADER
				m.set_shader_parameter("colour", colours.get("shirt" if slot == "striped" else slot, Color.MAGENTA))
				if slot == "striped":
					m.set_shader_parameter("colour2", colours.shirt2)
					m.set_shader_parameter("stripe", STRIPE)
				made[slot] = m
			mesh.set_surface_override_material(i, made[slot])


static func _colour(kit: ShaderMaterial, part: String, otherwise: Color) -> Color:
	var v = kit.get_shader_parameter(part)
	return Color(v.x, v.y, v.z) if v is Vector3 else otherwise


## A joint an animation leaves alone (the exporter drops a joint that doesn't move in it) is
## keyed at its rest pose, so nothing carries over from the animation before. Once: the
## animations are shared by every puppet.
static func _fill_rest(player: AnimationPlayer) -> void:
	var lib := player.get_animation_library("")
	if lib.has_meta("filled"):
		return
	var tracks := {}
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		a.loop_mode = Animation.LOOP_NONE  # show_look() goes round; the import loops any name that ends in "cycle" (bicycle)
		for t in a.get_track_count():
			tracks[[a.track_get_path(t), a.track_get_type(t)]] = true
	var base: Node = player.get_node(player.root_node)
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		for k in tracks:
			if a.find_track(k[0], k[1]) != -1:
				continue
			var joint: Node3D = base.get_node(NodePath(str(k[0])))
			var t := a.add_track(k[1])
			a.track_set_path(t, k[0])
			if k[1] == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(t, 0.0, joint.quaternion)
			else:
				a.position_track_insert_key(t, 0.0, joint.position)
	lib.set_meta("filled", true)
