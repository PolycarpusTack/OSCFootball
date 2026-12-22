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
const TURN := 12.0  # rad/s he turns toward his facing: the 8 directions, smoothed
## The model's own gaits for the game's: the run is its longer-striding sprint (footballer_gltf.py).
const GAITS := {"run": "sprint", "ref_run": "sprint", "jog": "jog"}
## m/s the planted foot moves back at the drawn pace (measured in Blender, slice 2 S-5): the cycle
## goes on by the ground he covers at this, so the feet don't slide.
const STRIDE := {"sprint": 4.91, "jog": 1.78}
const BLEND := 0.12  # seconds one animation fades into the next
const CARD := Vector2(0.16, 0.22)  # metres: twice a real one, to read from the stand as the sprite's does
const HAND := 0.36  # metres from the elbow to the card he holds up
const CHEST := 24.0  # pitch pixels up: the Chaos spin turns him about here, as the sprite does
## The animations drawn only in FIFA 96's art (and the referee's), as the nearest pose the model
## has: the game plays none of them on a player. Everything else has its own (tools/blender/
## footballer.py, ANIMS). The referee's Pixel gaits show if the art changes while he's in one.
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
static var _poses: Array = []  # the model's animations: the same for every body, asked for every frame

var _body: Node3D  # the model; turned to face, spun and lifted for Chaos
var _player: AnimationPlayer
var _card: MeshInstance3D  # the referee's, in his right hand (give_card)
var _card_art: ShaderMaterial  # the sprite's material: its card's colour
var _heading := NAN
var _stride := 0.0  # seconds into the gait's cycle at the drawn pace, gone on by distance
var _was := Vector3.INF  # where he was last shown


## `kit` the player's 2D kit material (Footballer, the kit shader's uniforms): its colours.
func _init(kit: ShaderMaterial) -> void:
	if _scene == null:
		_scene = load(MODEL)
	_body = _scene.instantiate()
	add_child(_body)
	_player = _body.find_child("AnimationPlayer", true, false)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_dress(kit)


## The pose for animation `anim` of the game: its own, or the nearest.
static func pose_for(anim: String, library: Array) -> String:
	anim = GAITS.get(anim, anim)
	return anim if anim in library else NEAREST.get(anim, "xstandd")


func animations() -> Array:
	if _poses.is_empty():
		_poses = Array(_player.get_animation_list())
	return _poses


## Posed as `l` (Footballer.look()) shows him; `giant` scales him up as the sprite.
func show_look(l: Array, giant: float) -> void:
	visible = l[7]
	var name := pose_for(l[1], animations())
	if _card:
		_card.visible = name == "ref_card"
		_card.material_override.albedo_color = _card_art.get_shader_parameter("card") if _card.visible else Color.WHITE
	var length := _player.get_animation(name).length
	var at := Vector3(l[0].x, 0.0, l[0].y) / Pitch.PX_PER_M
	var moved := at.distance_to(_was) if _was != Vector3.INF else 0.0
	_was = at
	var t: float = l[2]
	if STRIDE.has(name):
		if moved < 2.0:  # not a jump (a reset, a replay's cut)
			_stride += moved / STRIDE[name]
		t = _stride
	t = fposmod(t, length) if l[3] else minf(t, length)
	if _player.assigned_animation != name:
		_player.play(name, 0.0 if is_nan(_heading) else BLEND)
		_player.seek(t, false)
		_player.advance(0.0)
	else:
		var step := t - _player.current_animation_position
		if step >= 0.0 and step < 0.25:
			_player.advance(step)  # on in time, so a blend in progress goes on with it
		else:
			_player.seek(t, true)  # looped round, or a replay stepped back
	var face: Vector2 = Anims.FACING_VECTORS[l[4]]
	var want := atan2(-face.x, -face.y)  # the model faces -Z; pitch y is the world's z
	var delta := get_process_delta_time()
	_heading = want if is_nan(_heading) else _heading + clampf(angle_difference(_heading, want), -TURN * delta, TURN * delta)
	position = at
	scale = Vector3.ONE * giant
	# the Chaos spin is in the screen's plane, the camera's side-on: about the world's z
	var pivot := Vector3(0.0, CHEST / Pitch.PX_PER_M, 0.0)
	var spin := Basis(Vector3.BACK, -l[5])
	_body.transform = Transform3D(spin, pivot - spin * pivot + Vector3.UP * l[6] / Pitch.PX_PER_M) \
		* Transform3D(Basis(Vector3.UP, _heading), Vector3.ZERO)


## Out of sight (the 2D editions). Back in it he stands as he then is: no turning or blending from
## where he was before.
func put_away() -> void:
	visible = false
	_heading = NAN


## The referee's card, facing the camera in his right hand while he holds one up, in the colour his
## sprite's (`art`, referee_card.gdshader) has now.
func give_card(art: ShaderMaterial) -> void:
	_card_art = art
	var skeleton: Skeleton3D = _body.find_child("Skeleton3D", true, false)
	var hand := BoneAttachment3D.new()
	hand.bone_name = "elbowR"
	skeleton.add_child(hand)
	_card = MeshInstance3D.new()
	_card.mesh = QuadMesh.new()
	_card.mesh.size = CARD
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_card.material_override = m
	_card.position = skeleton.get_bone_global_rest(skeleton.find_bone("elbowR")).basis.inverse() * Vector3(0.0, -HAND, 0.0)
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
