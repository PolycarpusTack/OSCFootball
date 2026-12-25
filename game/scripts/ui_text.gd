class_name UiText
extends RefCounted
## The menus' text: a Label in OSCF's style, its colour on a black outline. Each screen places it
## (position, width, alignment, parent) as its layout needs. The font is the edition's (apply_font).

const PIXEL_FONT := "res://fonts/OSCFJersey.ttf"  # Jersey 10, scaled (fonts/README.md). OFL 1.1: fonts/Jersey10-OFL.txt
const PIXEL_HEADING := "res://fonts/PixelifySans.ttf"  # OFL 1.1: fonts/PixelifySans-OFL.txt. Blocky, for big text only
const CONDENSED := "res://fonts/Antonio.ttf"  # OFL 1.1: fonts/Antonio-OFL.txt
## Tungsten is what the design asks for, but it's sold by Hoefler&Co and can't be in a public
## repository: your own licensed copy, put here (.gitignore keeps it out), takes Antonio's place.
const TUNGSTEN := ["res://fonts/Tungsten-Semibold.otf", "res://fonts/Tungsten-Semibold.ttf"]

static var in_match := false  # Match sets it: only there Pixel's text is in pixels, the menus are always condensed

const HEADING := 28  # font size from which label() is a heading ("Heading", a Label variation)


## Every text without a font of its own in the right font. The menus, and the match in the Rendered
## and 3D editions: a condensed semibold. A match in the Pixel edition: Jersey 10, and Pixelify Sans
## for headings (it isn't readable small). Called at the title, by Match as it comes and goes, and
## whenever the player art changes (Match.rendered). Controls read
## the default theme's font (and cache it: the notification makes those already shown read it
## again); draw_string callers read ThemeDB.fallback_font.
static func apply_font(rendered: bool) -> void:
	var pixel := in_match and not rendered
	var body: Font = load(PIXEL_FONT) if pixel else condensed()
	var theme := ThemeDB.get_default_theme()
	theme.default_font = body
	theme.set_type_variation("Heading", "Label")
	theme.set_font("font", "Heading", _font(PIXEL_HEADING, 500) if pixel else body)
	ThemeDB.fallback_font = body
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		tree.root.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)


## Tungsten Semibold when it's there, else Antonio, whose 700 comes closest to it.
static func condensed() -> Font:
	for path in TUNGSTEN:
		if ResourceLoader.exists(path):
			return load(path)
	var font := _font(CONDENSED, 700)
	font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("liga"): 0}  # its "fi" reads as "fl"
	return font


static func _font(path: String, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load(path)
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


## A line of key hints, the same on every screen: [[key, what it does], ...] ->
## "KEY: what it does     KEY: ...".
static func hint(pairs: Array) -> String:
	return "     ".join(pairs.map(func(p): return "%s: %s" % p))


static func label(text: String, font_size: int, colour: Color, outline := 6) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	if font_size >= HEADING:
		l.theme_type_variation = "Heading"
	return l


## Text that goes on on the next line where `width` ends. Both sizes at once, before it's in the tree:
## after that (or size.x alone) a label stays as wide as its whole text on one line.
static func paragraph(text: String, font_size: int, colour: Color, width: float) -> Label:
	var l := label(text, font_size, colour, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.size = Vector2(width, 0)
	return l
