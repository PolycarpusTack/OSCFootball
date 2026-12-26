class_name Stadium
extends Node3D
## The match in 3D: the pitch (ground.gdshader), advertising boards, stands with the clubs'
## supporters in rows (terrace.gdshader) and the goals, seen through a side-on TV camera.
## Units are metres: x along the pitch (0..105), z across it (0..68), y up. The match
## simulates in pitch pixels (Pitch.PX_PER_M); to_screen() maps a pitch point to the
## screen so the 2D sprites can be drawn on top. The original game's boards are mixed in when they're there.

const TEX := "res://assets/stadium/"
const BOARD_DIST := 6.0  # advertising boards, metres outside the lines
const STAND_DIST := 8.5  # foot of the stands
const BOARD := Vector2(8.0, 1.0)  # one board texture (8:1) in metres
# our own boards in place of the original ones that advertise the original game; the set is
# used in the order 0 3 6 9 2 5 8 1 4 7, so the long and short ones alternate
const OWN_BOARDS := {5: "res://brand/board_name.png", 8: "res://brand/board_oscf.png",
	1: "res://brand/board_name.png", 7: "res://brand/board_oscf.png", 9: "res://brand/board_oscf.png",
	4: "res://brand/board_pte.png"}
const STEP := Vector2(1.15, 0.75)  # a row of the stands: metres back, metres up
const FAN := 1.1  # how much of a man stands in his row, metres
# The TV camera always looks down, by 3 degrees at least: nothing over 11 m or so at the stands ever
# shows. So there are no higher rows and there's no roof to build.
const ROWS := 14  # outdoors
const LOWER_ROWS := 6  # then a walkway with the clubs' banners
const WALL_H := 2.2  # the wall in front of a stand
const NET_SWING := 1.2  # seconds a net moves after a goal
const CAM_OFFSET := Vector3(0.0, 15.0, 42.0)  # TV camera relative to what it looks at
const CAM_FOV := 30.0
const SUN := Vector3(-0.45, 0.7, 0.55)  # toward the light (tools/blender/footballer.py LIGHT, y up, z to the camera)
const SUN_ENERGY := 0.6  # with AMBIENT, a surface facing the light a little over its colour on screen, as the sprites; more and light skin washes out to white
const AMBIENT := 0.25  # the light in the shade
const SHADOW := 0.4  # how dark the bodies' shadows are on the grass
const HALL := Color("17181e")  # indoors: the dark of the hall's roof, where outdoors there's sky
const GLASS_H := 1.4  # indoors: perspex above the boards, metres
const CEILING := 16.0  # indoors: the roof, metres up (the hall's walls reach it)
const GANTRY := 8.5  # indoors: the lamp gantries over the stands, metres up
const CAM_FOLLOW := 3.0  # how quickly the camera catches up, 1/s

var camera := Camera3D.new()
var nearer := 0.0  # metres the camera looks this side of the play, when something covers the bottom of the screen
var _sun: DirectionalLight3D  # the 3D edition's light (light_bodies), made when first needed
var _shadows: MeshInstance3D  # ... and the sheet over the ground its shadows fall on
var _env := Environment.new()
var shake := 0.0  # seconds of camera shake left; set by the match
var club_boards: Array[Texture2D] = []  # the two clubs' boards, mixed in with the originals; set before adding
var club_crowds: Array[Texture2D] = []  # home and away supporters (null: empty seats); set before adding
var club_colours: Array[Color] = [Color("2b4f8c"), Color("2b4f8c")]  # home and away, on the walls and banners; set before adding

var _crowds: Array[ShaderMaterial] = []  # home's and away's rows of fans
var _cheers := [0.0, 0.0]  # how much they're jumping, 0..1
var _nets: Array[ShaderMaterial] = []  # left and right
var _net_hit := [0.0, 0.0]  # seconds the net still moves
var _net_push := [Vector3.ZERO, Vector3.ZERO]
var _look := Vector3(52.5, 0.0, 34.0)
var _rng := RandomNumberGenerator.new()  # own generator: shaking mustn't change the match's random sequence
var _length := Pitch.length_m()
var _width := Pitch.width_m()
# indoors (Pitch.indoor) the boards are the walls on the lines, the stands close behind them,
# and the camera nearer
var _board_dist := 0.15 if Pitch.indoor else BOARD_DIST
var _stand_dist := 3.5 if Pitch.indoor else STAND_DIST
var _cam_offset := CAM_OFFSET * (0.75 if Pitch.indoor else 1.0)


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = _env
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = HALL if Pitch.indoor else Color("7a9ccc")
	add_child(env)
	camera.fov = CAM_FOV
	camera.far = 600.0
	add_child(camera)
	_build_ground()
	_build_boards()
	_build_stands()
	for side in [0, 1]:
		_build_goal(side)
	if Pitch.indoor:
		_build_roof()
	follow(Pitch.field_rect().get_center(), 0.0)


## The 3D edition's light (Puppet, ADR-005), from where the Rendered sprites' light comes (up,
## from the left, toward the camera), and a sheet over the ground that shows only the shadows
## on it: the stadium itself is unshaded, so it takes none. Made when first `on`; off, the 2D
## editions neither show nor pay for them.
func light_bodies(on: bool) -> void:
	if _sun:
		_sun.visible = on
		_shadows.visible = on
	if _sun or not on:
		return
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	_sun.look_at_from_position(Vector3.ZERO, -SUN, Vector3.UP)
	_sun.light_energy = SUN_ENERGY
	# the ambient is the background's sky blue unless set: it washed the bodies out pale
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color.WHITE
	_env.ambient_light_energy = AMBIENT
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 80.0
	_shadows = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var outer := Pitch.field_rect().grow(Pitch.m(Pitch.margin_m()))
	plane.size = outer.size / Pitch.PX_PER_M
	_shadows.mesh = plane
	_shadows.position = Vector3(outer.get_center().x / Pitch.PX_PER_M, 0.01, outer.get_center().y / Pitch.PX_PER_M)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/shadow_sheet.gdshader")
	m.set_shader_parameter("strength", SHADOW)
	_shadows.material_override = m
	_shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadows)


## Screen position of a pitch point (pixels) at `height_px` above the grass, plus how
## many screen pixels one pitch pixel measures there (in z), for scaling sprites.
func to_screen(p: Vector2, height_px := 0.0) -> Vector3:
	var w := Vector3(p.x, height_px, p.y) / Pitch.PX_PER_M
	var s := camera.unproject_position(w)
	var up := camera.unproject_position(w + Vector3.UP)
	return Vector3(s.x, s.y, s.distance_to(up) / Pitch.PX_PER_M)


## Ease the camera toward the pitch point `focus` (pixels). delta 0 snaps.
func follow(focus: Vector2, delta: float) -> void:
	var target := Vector3(clampf(focus.x / Pitch.PX_PER_M, minf(14.0, _length / 2.0), maxf(_length - 14.0, _length / 2.0)), 0.0,
		clampf(focus.y / Pitch.PX_PER_M + nearer, minf(18.0, _width / 2.0), maxf(_width - 8.0, _width / 2.0)))
	_look = target if delta == 0.0 else _look.lerp(target, 1.0 - exp(-CAM_FOLLOW * delta))
	camera.position = _look + _cam_offset
	camera.look_at(_look + Vector3(0, 0, -4.0))  # a little beyond the ball: more of the far side in view
	_move_crowd_and_nets(delta)
	shake = maxf(0.0, shake - delta)
	camera.h_offset = _rng.randf_range(-1, 1) * 0.6 * shake
	camera.v_offset = _rng.randf_range(-1, 1) * 0.6 * shake


## The supporters of `side` (0 home, 1 away) jump for joy, and calm down again.
func cheer(side: int) -> void:
	_cheers[side] = 1.0


## The ball, at `point` (pitch pixels) and `height_px` up, hits a net at `velocity`.
func hit_net(point: Vector2, height_px: float, velocity: Vector2) -> void:
	var side := 0 if point.x < Pitch.m(_length) / 2.0 else 1
	var at := Vector3(point.x, height_px, point.y) / Pitch.PX_PER_M
	at.x = _length + 1.5 if side == 1 else -1.5  # the net's back, whichever way he scored
	_nets[side].set_shader_parameter("hit", at)
	_net_hit[side] = NET_SWING
	_net_push[side] = Vector3(velocity.x, 0.0, velocity.y).normalized() * clampf(velocity.length() / 700.0, 0.35, 0.9)


func _move_crowd_and_nets(delta: float) -> void:
	for side in 2:
		if _cheers[side] > 0.0:
			_cheers[side] = maxf(0.0, _cheers[side] - delta / 6.0)
			_crowds[side].set_shader_parameter("cheer", smoothstep(0.0, 0.5, _cheers[side]))
		if _net_hit[side] > 0.0:
			_net_hit[side] = maxf(0.0, _net_hit[side] - delta)
			var t: float = NET_SWING - _net_hit[side]
			_nets[side].set_shader_parameter("push", _net_push[side] * cos(t * 9.0) * exp(-t * 3.0) * minf(1.0, _net_hit[side] * 5.0))


func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ground.gdshader")
	mat.set_shader_parameter("pitch", Vector2(_length, _width))
	mat.set_shader_parameter("margin", _board_dist)
	mat.set_shader_parameter("indoor", Pitch.indoor)
	mat.set_shader_parameter("box", Vector2(Pitch.box_depth(), Pitch.box_half_width()) / Pitch.PX_PER_M)
	mat.set_shader_parameter("spot", Pitch.penalty_spot() / Pitch.PX_PER_M)
	mat.set_shader_parameter("circle", 4.0 if Pitch.indoor else 9.15)
	mat.set_shader_parameter("blades", StadiumArt.texture("grass"))
	var m := Pitch.margin_m()
	_quad([Vector3(-m, 0, -m), Vector3(_length + m, 0, -m), Vector3(_length + m, 0, _width + m), Vector3(-m, 0, _width + m)], mat)
	# the strip between the boards and the stands
	var track := _material(null)
	track.albedo_color = Color("6b6d72") if Pitch.indoor else Color("4a4d52")
	m = _stand_dist + 1.0
	_quad([Vector3(-m - 20, -0.02, -m), Vector3(_length + m + 20, -0.02, -m),
		Vector3(_length + m + 20, -0.02, _width + m + 30), Vector3(-m - 20, -0.02, _width + m + 30)], track)  # no sky below the near side


func _build_boards() -> void:
	var boards: Array[Texture2D] = []
	for i in 10:
		var original := TEX + "board%d.png" % i
		var own: String = OWN_BOARDS.values()[i % OWN_BOARDS.size()]  # for an original that isn't there
		boards.append(load(OWN_BOARDS.get(i, original if ResourceLoader.exists(original) else own)))
	var back := _material(null)
	back.albedo_color = Color("202020")
	var glass := _material(null)
	glass.albedo_color = Color(0.75, 0.88, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rail := _material(null)
	rail.albedo_color = Color("9a9da6")
	var d := _board_dist
	# each side as a run of boards facing the pitch: start, direction along, count
	var runs := [
		[Vector3(-d, 0, -d), Vector3.RIGHT, ceili((_length + 2 * d) / BOARD.x)],
		[Vector3(_length + d, 0, _width + d), Vector3.LEFT, ceili((_length + 2 * d) / BOARD.x)],
		[Vector3(-d, 0, _width + d), Vector3.BACK * -1, ceili((_width + 2 * d) / BOARD.x)],
		[Vector3(_length + d, 0, -d), Vector3.BACK, ceili((_width + 2 * d) / BOARD.x)],
	]
	if Pitch.indoor:  # the near wall would hide the near touchline from the camera: glass, unseen
		runs.remove_at(1)
	var n := 0
	var faces := {}  # texture -> SurfaceTool: one mesh for all the boards with it
	var backs := SurfaceTool.new()
	backs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in runs:
		var start: Vector3 = r[0]
		var along: Vector3 = r[1]
		var behind := Vector3.UP.cross(along) * 0.15  # back face, away from the pitch
		for i in r[2]:
			var a: Vector3 = start + along * BOARD.x * i
			var b: Vector3 = a + along * BOARD.x
			var top := Vector3.UP * BOARD.y
			var tex := boards[n % boards.size()]
			if not club_boards.is_empty() and i % 3 == 1:  # every third board: one of the clubs playing
				tex = club_boards[(i / 3) % club_boards.size()]
			if not faces.has(tex):
				faces[tex] = SurfaceTool.new()
				faces[tex].begin(Mesh.PRIMITIVE_TRIANGLES)
			_add_quad(faces[tex], [a + top, b + top, b, a])
			_add_quad(backs, [b + top + behind, a + top + behind, a + behind, b + behind])
			_add_quad(backs, [a + top + behind, b + top + behind, b + top, a + top])
			if Pitch.indoor:  # dasher boards: perspex above, in a frame with a rail on top
				var up := Vector3.UP * GLASS_H
				_quad([a + top + up, b + top + up, b + top, a + top], glass)
				_box((a + b) / 2.0 + top + up + Vector3.UP * 0.04, (b - a).abs() + Vector3(0.08, 0.08, 0.08), rail)
				_box(a + top + up / 2.0, Vector3(0.06, GLASS_H, 0.06), rail)
			n += 3  # step through the set so neighbours differ
	for tex in faces:
		_mesh(faces[tex].commit(), _material(tex))
	_mesh(backs.commit(), back)


func _build_stands() -> void:
	for side in 2:
		var fans: Texture2D = club_crowds[side] if club_crowds.size() > side else null
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/terrace.gdshader")
		mat.set_shader_parameter("crowd", fans if fans else StadiumArt.texture("seats"))
		mat.set_shader_parameter("rows", 6.0 if fans else 4.0)
		mat.set_shader_parameter("people", 28.0 if fans else 8.0)
		mat.set_shader_parameter("tile", FAN * 24.0 if fans else 7.0)
		_crowds.append(mat)
	var s := _stand_dist
	var corner := 24.0  # stands run on past the corners so no sky shows through
	# No stand on the near (camera) side: the camera is always either in front of it (it's behind the
	# camera) or behind it, when play is near that touchline, and then it would hide the pitch. The
	# away fans are behind the left-hand goal.
	_terrace(Vector3(-s - corner, 0, -s), Vector3.RIGHT, _length + 2 * (s + corner), 0)
	_terrace(Vector3(_length + s, 0, -s), Vector3.BACK, _width + 2 * s, 0)
	_terrace(Vector3(-s, 0, _width + s), Vector3.FORWARD, _width + 2 * s, 1)


## A stand from `start`, `length` metres along: the wall, the rows of `side`'s supporters each on
## their step, outdoors a walkway with banners between them, and dark behind the last row. The rows
## are one mesh.
func _terrace(start: Vector3, along: Vector3, length: float, side: int) -> void:
	var out := Vector3.UP.cross(along)  # away from the pitch
	var e := along * length
	var colour := club_colours[side]
	var wall := _material(StadiumArt.texture("wall"))
	wall.albedo_color = colour.lerp(Color("30343c"), 0.35).lightened(0.12)
	var steel := _material(null)
	steel.albedo_color = Color("c9ccd2")
	var dark := _material(null)
	dark.albedo_color = Color("14151a")
	var up := Vector3.UP * WALL_H
	_quad([start + up, start + e + up, start + e, start], wall, Vector2(length / 4.0, 1.0))
	_rail(start + up, e, steel)
	var rows := 5 if Pitch.indoor else ROWS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := start + up + out * 0.4
	for row in rows:
		if row == LOWER_ROWS:  # the walkway, on a wall of its own
			var top := foot + Vector3.UP * 1.3
			_quad([top, top + e, foot + e, foot], wall, Vector2(length / 4.0, 0.6))
			_banners(top + Vector3.DOWN * 0.15 - out * 0.05, along, length, side)
			_rail(top, e, steel)
			foot = top + out * 1.4
		var shoulder := foot + Vector3.UP * FAN
		var corners := [shoulder, shoulder + e, foot + e, foot]
		var uv := [Vector2(0, 0), Vector2(length, 0), Vector2(length, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.set_uv2(Vector2(row, 0))
			st.add_vertex(corners[i])
		foot += out * STEP.x + Vector3.UP * STEP.y
	_mesh(st.commit(), _crowds[side])
	if not Pitch.indoor:  # indoors the hall shows over the back row
		_quad([foot + Vector3.UP * 6.0, foot + e + Vector3.UP * 6.0, foot + e, foot], dark)


## Cloths in the club's colour over the walkway's wall, every other one with a pale band.
func _banners(from: Vector3, along: Vector3, length: float, side: int) -> void:
	var cloth := _material(null)
	cloth.albedo_color = club_colours[side].lightened(0.1)
	var band := _material(null)
	band.albedo_color = Color("e9e9e4")
	var toward := along.cross(Vector3.UP) * 0.02
	for i in int(length / 9.0):
		var a := from + along * (9.0 * i + 1.5)
		var b := a + along * (4.5 if i % 2 else 6.0)
		var down := Vector3.DOWN * 0.95
		_quad([a, b, b + down, a + down], cloth)
		if i % 2:
			_quad([a + down * 0.35 + toward, b + down * 0.35 + toward, b + down * 0.65 + toward, a + down * 0.65 + toward], band)


## A steel cap and handrail along the top of a wall.
func _rail(from: Vector3, run: Vector3, mat: Material) -> void:
	var thick := Vector3(0.08, 0.08, 0.08)
	_box(from + run / 2.0, run.abs() + thick * 2.0, mat)
	_box(from + run / 2.0 + Vector3.UP * 0.45, run.abs() + thick, mat)


## Indoors: the hall's back walls behind the stands, up to the roof, and lamp gantries hung
## over the stands. The TV camera looks down from below the roof, so the roof itself never shows.
func _build_roof() -> void:
	var wall := _material(null)
	wall.albedo_color = HALL.lightened(0.05)
	var steel := _material(null)
	steel.albedo_color = Color("44464f")
	var lamp := _material(null)
	lamp.albedo_color = Color(1.0, 0.97, 0.86)
	var back := _stand_dist + 0.4 + 5 * STEP.x + 0.5  # behind the stand's five rows
	var x0 := -back - 30.0
	var x1 := _length + back + 30.0
	var far := -back
	_quad([Vector3(x0, CEILING, far), Vector3(x1, CEILING, far), Vector3(x1, 0, far), Vector3(x0, 0, far)], wall)
	for x in [-back, _length + back]:  # behind the stands at the ends
		_quad([Vector3(x, CEILING, far), Vector3(x, CEILING, _width + back + 30.0), Vector3(x, 0, _width + back + 30.0), Vector3(x, 0, far)], wall)
	# a gantry along the far stand, and one over each end: a girder with lamps under it
	var gantries := [[Vector3(x0 + 20.0, GANTRY, -back + 2.0), Vector3(x1 - 20.0, GANTRY, -back + 2.0)],
		[Vector3(-back + 2.0, GANTRY, -back + 2.0), Vector3(-back + 2.0, GANTRY, _width)],
		[Vector3(_length + back - 2.0, GANTRY, -back + 2.0), Vector3(_length + back - 2.0, GANTRY, _width)]]
	for g in gantries:
		var a: Vector3 = g[0]
		var b: Vector3 = g[1]
		var along := (b - a).normalized()
		_box((a + b) / 2.0, (b - a).abs() + Vector3(0.35, 0.35, 0.35), steel)
		var n := int((b - a).length() / 4.0)
		for k in n:
			var at := a + along * (4.0 * k + 2.0) + Vector3.DOWN * 0.35
			_box(at, Vector3(1.2, 0.3, 1.2) if along.x == 0.0 else Vector3(1.2, 0.3, 0.8), lamp)


func _build_goal(side: int) -> void:
	var x := 0.0 if side == 0 else _length
	var dir := -1.0 if side == 0 else 1.0  # out of the pitch
	var half := 7.32 / 2.0
	var h := 2.44
	var cz := _width / 2.0
	var white := _painted(Color(0.98, 0.98, 0.98))
	var steel := _painted(Color("6d7178"))
	for z in [cz - half, cz + half]:
		_tube(Vector3(x, 0, z), Vector3(x, h, z), 0.07, white)
		# the frame the net hangs on
		_tube(Vector3(x, h, z), Vector3(x + dir * 0.9, h, z), 0.03, steel)
		_tube(Vector3(x + dir * 0.9, h, z), Vector3(x + dir * 2.0, 0, z), 0.03, steel)
		_tube(Vector3(x, 0.03, z), Vector3(x + dir * 2.0, 0.03, z), 0.03, steel)
	_tube(Vector3(x, h, cz - half - 0.07), Vector3(x, h, cz + half + 0.07), 0.07, white)
	_tube(Vector3(x + dir * 2.0, 0.03, cz - half), Vector3(x + dir * 2.0, 0.03, cz + half), 0.03, steel)

	var net := ShaderMaterial.new()
	net.shader = preload("res://scripts/net.gdshader")
	net.set_shader_parameter("mesh", StadiumArt.texture("net"))
	_nets.append(net)
	# the net's outline from the bar back and down to the ground: [metres back, metres up, how loose]
	var line := [[0.0, h, 0.0], [0.45, h - 0.07, 0.5], [0.9, h - 0.04, 0.6], [1.12, h * 0.76, 1.0], [1.38, h * 0.5, 1.0],
		[1.68, h * 0.24, 0.8], [2.0, 0.0, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var hole := 0.8  # metres to one tile of 4 holes
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		var next := run + Vector2(b[0] - a[0], b[1] - a[1]).length()
		for k in 12:  # the top and back, across the goal
			var z0 := half * 2.0 * k / 12.0
			var z1 := half * 2.0 * (k + 1) / 12.0
			var free := [minf(1.0, minf(k, 12 - k) / 2.0), minf(1.0, minf(k + 1, 11 - k) / 2.0)]  # tied at the sides
			_net_quad(st, [Vector3(x + dir * a[0], a[1], cz - half + z0), Vector3(x + dir * a[0], a[1], cz - half + z1),
				Vector3(x + dir * b[0], b[1], cz - half + z1), Vector3(x + dir * b[0], b[1], cz - half + z0)],
				[Vector2(z0, run), Vector2(z1, run), Vector2(z1, next), Vector2(z0, next)],
				[a[2] * free[0], a[2] * free[1], b[2] * free[1], b[2] * free[0]], hole)
		for z in [cz - half, cz + half]:  # the sides, down to the ground
			_net_quad(st, [Vector3(x + dir * a[0], a[1], z), Vector3(x + dir * b[0], b[1], z), Vector3(x + dir * b[0], 0, z), Vector3(x + dir * a[0], 0, z)],
				[Vector2(a[0], -a[1]), Vector2(b[0], -b[1]), Vector2(b[0], 0), Vector2(a[0], 0)], [0.0, 0.0, 0.0, 0.0], hole)
		run = next
	_mesh(st.commit(), net)


func _net_quad(st: SurfaceTool, corners: Array, metres: Array, loose: Array, hole: float) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(metres[i] / hole)
		st.set_color(Color(loose[i], 0, 0))
		st.add_vertex(corners[i])


func _painted(colour: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/post.gdshader")
	m.set_shader_parameter("colour", colour)
	return m


## A round bar from `a` to `b`.
func _tube(a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = radius
	bar.bottom_radius = radius
	bar.height = a.distance_to(b)
	bar.radial_segments = 10
	bar.rings = 1
	var mi := _mesh(bar, mat)
	mi.position = (a + b) / 2.0
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


func _material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.texture_repeat = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex:
		m.albedo_texture = tex
	return m


## A textured quad from four corners (top-left, top-right, bottom-right, bottom-left
## as seen from its front), the texture repeated `reps` times.
func _quad(c: Array, mat: Material, reps := Vector2.ONE) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_quad(st, c, reps)
	_mesh(st.commit(), mat)


func _add_quad(st: SurfaceTool, c: Array, reps := Vector2.ONE) -> void:
	var uv := [Vector2(0, 0), Vector2(reps.x, 0), Vector2(reps.x, reps.y), Vector2(0, reps.y)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(c[i])


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _box(center: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = center
	add_child(mi)
