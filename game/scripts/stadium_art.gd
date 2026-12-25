class_name StadiumArt
extends RefCounted
## The stadium's textures, drawn when it's built: grass, the net, the walls and the empty seats.
## All our own; nothing here comes from the original game's files.

const SIZE := 256


static var _made := {}  # each drawn once: they're the same every match


static func texture(name: String) -> Texture2D:
	if not _made.has(name):
		_made[name] = {"grass": _grass, "net": _net, "wall": _wall, "seats": _seats}[name].call()
	return _made[name]


## Red: blades of grass, light and dark. Green: patches, for the shader to stretch over metres. Tiles.
static func _grass() -> Texture2D:
	var rng := RandomNumberGenerator.new()  # its own: the match's random sequence isn't touched
	rng.seed = 1
	var data := PackedByteArray()
	data.resize(SIZE * SIZE * 3)
	data.fill(110)
	for i in 14000:
		var x := rng.randi() % SIZE
		var y := rng.randi() % SIZE
		var light := rng.randi_range(30, 225)
		var lean := rng.randf_range(-0.5, 0.5)
		for k in rng.randi_range(4, 9):
			data[(posmod(y + k, SIZE) * SIZE + posmod(x + int(lean * k), SIZE)) * 3] = clampi(light - k * 8, 0, 255)
	var noise := FastNoiseLite.new()
	noise.seed = 1
	noise.frequency = 0.02
	var patches := noise.get_seamless_image(SIZE, SIZE).get_data()  # one byte a dot
	for i in SIZE * SIZE:
		data[i * 3 + 1] = patches[i]
	return _mipmapped(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, data))


## White cords round square holes, 4 by 4; the holes are white too, but clear, so the cords don't
## darken in the distance.
static func _net() -> Texture2D:
	var img := _plain(128, 128, Color(1, 1, 1, 0.0))
	for k in range(0, 128, 32):
		img.fill_rect(Rect2i(k, 0, 5, 128), Color(1, 1, 1, 0.8))
		img.fill_rect(Rect2i(0, k, 128, 5), Color(1, 1, 1, 0.8))
		for j in range(0, 128, 32):  # the knots
			img.fill_rect(Rect2i(k, j, 6, 6), Color.WHITE)
	return _mipmapped(img)


## The wall in front of a stand, in greys for the club's colour to go over: panels with a pale top.
static func _wall() -> Texture2D:
	var img := _plain(128, 64, Color(0.62, 0.62, 0.62))
	for y in 64:
		img.fill_rect(Rect2i(0, y, 128, 1), Color.WHITE * lerpf(0.75, 0.45, y / 63.0) + Color(0, 0, 0, 1))
	img.fill_rect(Rect2i(0, 0, 2, 64), Color(0.25, 0.25, 0.25))
	img.fill_rect(Rect2i(2, 0, 1, 64), Color(0.85, 0.85, 0.85))
	return _mipmapped(img)


## Empty seats, for a stand without its club's supporters: 4 rows of 8.
static func _seats() -> Texture2D:
	var img := _plain(128, 64, Color("23262e"))
	for y in 4:
		for x in 8:
			img.fill_rect(Rect2i(x * 16 + 2, y * 16 + 4, 12, 10), Color("3b5a8c") if (x + y) % 5 else Color("4a6ca3"))
			img.fill_rect(Rect2i(x * 16 + 2, y * 16 + 4, 12, 2), Color("6f8fc4"))
	return _mipmapped(img)


static func _plain(w: int, h: int, colour: Color) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(colour)
	return img


static func _mipmapped(img: Image) -> Texture2D:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
