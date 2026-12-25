class_name Pitch
extends RefCounted
## The pitch's measures, outdoors and in, to real proportions. Origin is the top-left corner of the
## field of play; goals are left and right. Stadium draws it (ground.gdshader).

const PX_PER_M := 18.0
const LENGTH_M := 105.0
const WIDTH_M := 68.0
const MARGIN_M := 6.0
## Indoor (5 a side): a walled arena, the boards on the lines (see Match.indoor rules)
const INDOOR_M := Vector2(44.0, 28.0)
const INDOOR_MARGIN_M := 3.0  # floor between the boards and the stands

## Indoor or outdoor; set on the match options screen, kept between matches.
static var indoor := false


static func m(v: float) -> float:
	return v * PX_PER_M


static func length_m() -> float:
	return INDOOR_M.x if indoor else LENGTH_M


static func width_m() -> float:
	return INDOOR_M.y if indoor else WIDTH_M


static func margin_m() -> float:
	return INDOOR_MARGIN_M if indoor else MARGIN_M


static func field_rect() -> Rect2:
	return Rect2(0, 0, m(length_m()), m(width_m()))


## The penalty area (pixels): how deep, half its width, and the spot's distance from goal.
static func box_depth() -> float:
	return m(8.0 if indoor else 16.5)


static func box_half_width() -> float:
	return m(9.0 if indoor else 20.16)


static func penalty_spot() -> float:
	return m(7.0 if indoor else 11.0)
