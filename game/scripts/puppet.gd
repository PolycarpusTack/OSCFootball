class_name Puppet
extends Node3D
## A footballer in the 3D edition (ADR-005): our Blender footballer, one mesh on a skeleton
## (tools/blender/footballer_gltf.py), posed from a Footballer's look() in the Stadium's world,
## in metres. It only draws; the match plays in pitch pixels as in the 2D editions.

const MODEL := "res://assets/models/footballer.glb"
const KIT_SHADER := preload("res://scripts/kit3d.gdshader")
## The kit's parts by slot, as the mesh numbers them (tools/blender/footballer.py, SLOTS; 0 is the
## striped shirt), with the colour of a part the kit doesn't give.
const SLOTS := [["", Color.MAGENTA], ["shirt", Color.WHITE], ["shirt2", Color.WHITE], ["shorts", Color.WHITE],
	["socks", Color.WHITE], ["boots", Color.WHITE], ["skin", Color(0.85, 0.66, 0.48)], ["hair", Color(0.2, 0.15, 0.1)]]
const SIZE := 1.2  # he's this much larger than life, as the sprites are (FIFA 96's more so)
## The model's own gaits for the game's: the run is its longer-striding sprint (footballer_gltf.py).
const GAITS := {"run": "sprint", "ref_run": "sprint", "jog": "jog", "walk": "walk"}
## Metres a second the ground goes by under the drawn gait (SPRINT, JOG and WALK there): its cycle
## goes on by the ground he covers at this, so the feet don't slide.
const STRIDE := {"sprint": 4.4 * SIZE, "jog": 2.8 * SIZE, "walk": 1.45 * SIZE}
const STILL := 0.35  # m/s: slower and he puts his feet down, though the game's gait holds on
const FASTER := {"walk": ["jog", 2.8], "jog": ["sprint", 6.8]}  # the next gait, for going faster than this (m/s): the game's holds on a moment
const REF_GAITS := [["sprint", 5.0], ["jog", 2.2], ["walk", 0.0]]  # the referee has one run: by his speed, m/s
## Seconds one animation flows into the next: into an action quickly, back into a gait at ease,
## up off the ground slower.
const BLEND := 0.12
const BLEND_GAIT := 0.26
const BLEND_UP := 0.5
const ROUND := ["sprint", "jog", "walk", "xstandd", "gready", "mark"]  # go round and round; anything else ends in its last pose
const DOWN := ["slide", "bulldozer_clear"]  # end half down
## How he gets up from what leaves him lying: from UP_LEAD seconds before the match has him free
## again, and on while he sets off.
const UP := {"fall": "up_front", "divehed": "up_front", "bicycle": "up_back",
	"ghdsa": "up_left", "gldsa": "up_left", "ghdsb": "up_right", "gldsb": "up_right"}
const UP_LEAD := 0.55
const LAID := {"fall": 0.55, "divehed": 0.8, "bicycle": 1.25, "ghdsa": 0.72, "ghdsb": 0.72, "gldsa": 0.72, "gldsb": 0.72}  # seconds until he's down: not before then
const UP_TIME := 0.8  # until he stands
const UP_HURRY := 1.6  # quicker once he's free
## Seconds into the model's kick the foot meets the ball; the match has it leave at
## Footballer.KICK_CONTACT, so the kick starts that much further on.
const CONTACT := {"kick": 0.33, "shoot": 0.42, "gdkick": 0.665}
const PUNTED := ["kick", "shoot", "gdkick"]  # a keeper with the ball in his hands drops it and volleys it instead
## The arms round a ball held at the chest: shoulders and elbows (rad: forward, in).
const CARRY := [["shoulderL", 0.5, 0.06], ["elbowL", 1.25, 0.0], ["shoulderR", 0.5, -0.06], ["elbowR", 1.25, 0.0]]
const CARRY_RATE := 6.0  # how quickly they close round it, 1/s
const JOINTS := ["pelvis", "torso", "head", "hipL", "kneeL", "ankleL", "shoulderL", "elbowL", "hipR", "kneeR", "ankleR", "shoulderR", "elbowR"]
const HAND := Vector3(0.0, -0.27, 0.0)  # from the elbow
const CARD := Vector2(0.16, 0.22)  # metres: twice a real one, to read from the stand as the sprite's does
const CARD_AT := Vector3(0.0, -0.36, 0.0)  # from the elbow: held up in the hand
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
	"dummyrf": "sprint", "fwdstnd": "xstandd", "getup": "up_front", "gguball": "gmdctch", "ggus": "xstandd",
	"gguthit": "xstandd", "ghdball": "gmdctch", "ghithw": "glwthrw", "gldball": "gldsa", "gmoveon": "walk",
	"gpunchsa": "gpunchu", "gpunchsb": "gpunchu", "groin": "fall", "gsidest": "walk", "gstand": "xstandd",
	"gstball": "gmdctch", "gwkball": "walk", "injankl": "fall", "injured": "fall", "kneesld": "slide",
	"limpwlk": "walk", "rcard": "ref_card", "roll": "fall", "rpoint": "ref_point", "strut": "walk",
	"tphyrun": "victrun", "tphystb": "celdnce", "tphystd": "xstandd", "xcupfac": "xstandd",
	"xnswipe": "xstandd", "xrready": "xstandd", "xstand6": "xstandd", "xstand7": "xstandd",
	"xstand9": "xstandd", "xstanda": "xstandd",
	"ref_run": "sprint", "ref_idle": "xstandd",
}

static var _scene: PackedScene
static var _library: Array = []  # the model's animations: the same for every body

static var ball := Vector3.INF  # where the ball is shown, in metres: they watch it

var keeper := false
var _body: Node3D  # the model; turned to face, spun and lifted for Chaos
var _player: AnimationPlayer
var _card: MeshInstance3D  # the referee's, in his right hand (give_card)
var _card_art: ShaderMaterial  # the sprite's material: its card's colour
var _own := 0.0  # 0..1, his own place in the cycles
var _skeleton: Skeleton3D
var _joints: Array[int] = []  # JOINTS' bones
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
var _last := []  # the look last shown ...
var _waited := 0.0  # ... and for how long
var _up := ""  # getting up (UP) ...
var _up_for := 0.0  # ... for so long
var holding := false  # the ball is in his hands
var _punt := false  # ... and he's kicking it out of them
var _carrying := 0.0  # how far his arms are round it, 0..1


## `kit` the player's 2D kit material (Footballer, the kit shader's uniforms): its colours.
func _init(kit: ShaderMaterial) -> void:
	if _scene == null:
		_scene = load(MODEL)
	_body = _scene.instantiate()
	add_child(_body)
	_player = _body.find_child("AnimationPlayer", true, false)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _library.is_empty():
		_library = animations()
		for n in _library:  # show_look() goes round; the import loops any name that ends in "cycle" (bicycle)
			_player.get_animation(n).loop_mode = Animation.LOOP_NONE
	_dress(kit)
	_skeleton = _body.find_child("Skeleton3D", true, false)
	for n in JOINTS:
		_joints.append(_skeleton.find_bone(n))
	_off.resize(_joints.size())
	_off.fill(Quaternion.IDENTITY)
	_own = fposmod(get_instance_id() * 0.618034, 1.0)  # not randf(): the match's dice are its own
	_stride = _own


## The pose for animation `anim` of the game: its own, or the nearest.
static func pose_for(anim: String, library: Array) -> String:
	anim = GAITS.get(anim, anim)
	return anim if anim in library else NEAREST.get(anim, "xstandd")


func animations() -> Array:
	return Array(_player.get_animation_list())


## How `joint` (of JOINTS) is turned now, on the one it hangs from; and turning it.
func turned(joint: String) -> Quaternion:
	return _skeleton.get_bone_pose_rotation(_joints[JOINTS.find(joint)])


func _turn_joint(joint: String, q: Quaternion) -> void:
	_skeleton.set_bone_pose_rotation(_joints[JOINTS.find(joint)], q)


## Where `joint` is, in metres in the stadium; or `at` from it.
func place(joint: String, at := Vector3.ZERO) -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_joints[JOINTS.find(joint)]) * at)


## Posed as `l` (Footballer.look()) shows him; `giant` scales him up as the sprite.
func show_look(l: Array, giant: float) -> void:
	visible = l[7]
	_waited += get_process_delta_time()
	if l == _last:  # paused, or between two steps of the match or frames of a replay: as he was
		scale = Vector3.ONE * giant
		return
	_last = l.duplicate()
	# (a screen quicker than the match skips some; after a pause he goes on from where he was)
	var delta := minf(_waited, maxf(get_process_delta_time(), 1.0 / Engine.physics_ticks_per_second))
	_waited = 0.0
	var at := Vector3(l[0].x, 0.0, l[0].y) / Pitch.PX_PER_M
	var moved := at - _was if _was != Vector3.INF else Vector3.ZERO
	var jumped := _was == Vector3.INF or moved.length() > 2.0  # a reset, a replay's cut
	if jumped:
		moved = Vector3.ZERO
	_was = at
	_move(moved, delta, jumped)
	# frame by frame in slow motion an action goes on by its own time, and so does the blend into it
	var step := delta
	if l[1] == _anim and not l[3]:
		step = clampf(l[2] - _time, 0.0, 0.1)
	var held: bool = l.size() > 8 and l[8]
	if l[1] != _anim or l[2] < _time - 0.05:
		_punt = l[1] in PUNTED and (held or holding)
	holding = held
	var name := _pose_now(l, moved.length() < STILL * delta, delta, step)
	_anim = l[1]
	_time = l[2]
	var t: float = _hold if _held != "" else _up_for if _up != "" else l[2]
	if CONTACT.has(name):
		t += CONTACT[name] - Footballer.KICK_CONTACT
	if STRIDE.has(name):
		_stride += moved.length() / (STRIDE[name] * giant)
		t = _stride
	elif name == "xstandd" or name == "gready":
		t += _own * 4.0  # they don't all breathe together
	_pose(name, t, name in ROUND, step, jumped)
	_turn(l, moved, delta, jumped)
	_carry(name, l, delta)
	_close_arms(l, delta)
	if _card:
		_card.visible = name == "ref_card"
		if _card.visible:
			_card.material_override.albedo_color = _card_art.get_shader_parameter("card")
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
func _pose_now(l: Array, stopped: bool, delta: float, step: float) -> String:
	var name := pose_for(l[1], _library)
	if _punt:
		name = "gdkick"
	elif name == "gdkick" and not l[3]:
		name = "shoot"  # a goal kick, off the ground
	if _getting_up(l, name, step):
		return _up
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
	while FASTER.has(name) and _speed.length() > FASTER[name][1]:
		name = FASTER[name][0]
	if name in ["walk", "jog", "sprint"] and stopped and _speed.length() < 4.0:
		name = "xstandd"
	if name == "xstandd" and keeper and not holding and ball != Vector3.INF and ball.distance_to(_was) < KEEPER_READY:
		return "gready"
	return name


## Whether he's getting up: from near the end of what laid him down, until he's up and free, or
## does something else.
func _getting_up(l: Array, name: String, step: float) -> bool:
	var anew: bool = l[1] != _anim or l[2] < _time - 0.05
	if _up != "":
		_up_for += step * (UP_HURRY if l[3] else 1.0)
		if (anew and not l[3]) or (l[3] and _up_for >= UP_TIME):
			_up = ""
		return _up != ""
	var lying: String = name if UP.has(name) else _player.assigned_animation  # or it was cut short
	if UP.has(lying) and (l[3] or (lying == name and l[2] >= maxf(LAID[name], Anims.length_seconds(l[1]) - UP_LEAD))):
		_up = UP[lying]
		_up_for = 0.0
	return _up != ""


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
			_off[i] = _skeleton.get_bone_pose_rotation(_joints[i]).inverse() * _shown[i]
		_off_at = _shown_at - _skeleton.get_bone_pose_position(_joints[0])
	elif jumped:
		_blended = 1.0
	if _blended < 1.0:
		var left := 1.0 - smoothstep(0.0, 1.0, _blended)
		for i in _joints.size():
			_skeleton.set_bone_pose_rotation(_joints[i],
				_skeleton.get_bone_pose_rotation(_joints[i]) * Quaternion.IDENTITY.slerp(_off[i], left))
		_skeleton.set_bone_pose_position(_joints[0], _skeleton.get_bone_pose_position(_joints[0]) + _off_at * left)
		_blended += step / _blend
	_shown.resize(_joints.size())
	for i in _joints.size():
		_shown[i] = _skeleton.get_bone_pose_rotation(_joints[i])
	_shown_at = _skeleton.get_bone_pose_position(_joints[0])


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
	if l[3] and _held == "" and not holding and ball != Vector3.INF:
		var to := ball - _was
		var far := Vector2(to.x, to.z).length()
		if far > 0.3:
			var side := angle_difference(_heading, atan2(-to.x, -to.z))
			if absf(side) < 2.6:  # behind him he looks where he's going
				want.x = clampf(side, -LOOK.x, LOOK.x) * (0.6 if name == "sprint" else 1.0)
			want.y = clampf(atan2(to.y - 1.6 * SIZE, far), -LOOK.y, LOOK.y)
	_look = _look.lerp(want, 1.0 - exp(-LOOK_RATE * delta))
	_turn_joint("torso", Quaternion(Vector3.UP, _look.x * 0.25) * turned("torso"))
	_turn_joint("head", Quaternion(Vector3.UP, _look.x * 0.75) * turned("head") * Quaternion(Vector3.RIGHT, _look.y * 0.7))


## His arms round the ball he holds, but for a throw, a catch or a dive, which have their own.
func _close_arms(l: Array, delta: float) -> void:
	var want := 1.0 if holding and (l[3] or _up != "") and not _punt else 0.0
	_carrying = move_toward(_carrying, want, delta * CARRY_RATE)
	if _carrying <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _carrying)
	for c in CARRY:
		_turn_joint(c[0], turned(c[0]).slerp(Quaternion(Vector3.BACK, c[2]) * Quaternion(Vector3.RIGHT, c[1]), w))


## Where the ball is when it's in his hands (metres, in the stadium): between them, or in the
## right one as he bowls it out.
func hands() -> Vector3:
	return place("elbowL", HAND).lerp(place("elbowR", HAND), 0.5 if _anim != "glwthrw" else lerpf(0.5, 1.0, smoothstep(0.1, 0.3, _time)))


## How much the ball is in his hands: 1, but less as he punts it: dropped onto his foot, at the knee.
func grip() -> float:
	return 1.0 - 0.75 * smoothstep(0.0, 1.0, _time / Footballer.KICK_CONTACT) if _punt else 1.0


## Out of sight (the 2D editions). Back in it he stands as he then is: no turning or blending from
## where he was before.
func put_away() -> void:
	visible = false
	_was = Vector3.INF
	_last = []


## The referee's card, facing the camera in his right hand while he holds one up, in the colour his
## sprite's (`art`, referee_card.gdshader) has now.
func give_card(art: ShaderMaterial) -> void:
	_card_art = art
	var hand := BoneAttachment3D.new()
	hand.bone_name = "elbowR"
	_skeleton.add_child(hand)
	_card = MeshInstance3D.new()
	_card.mesh = QuadMesh.new()
	_card.mesh.size = CARD
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_card.material_override = m
	_card.position = CARD_AT
	_card.visible = false
	hand.add_child(_card)


## One material for the whole mesh, with `kit`'s colours by slot.
func _dress(kit: ShaderMaterial) -> void:
	var colours := PackedColorArray()
	for s in SLOTS:
		var given: bool = not s[0] in ["skin", "hair"] or kit.get_shader_parameter("has_" + s[0])
		colours.append(_colour(kit, s[0], s[1]) if given else s[1])
	var m := ShaderMaterial.new()
	m.shader = KIT_SHADER
	m.set_shader_parameter("colours", colours)
	_body.find_children("*", "MeshInstance3D", true, false)[0].material_override = m


static func _colour(kit: ShaderMaterial, part: String, otherwise: Color) -> Color:
	var v = kit.get_shader_parameter(part)
	return Color(v.x, v.y, v.z) if v is Vector3 else otherwise
