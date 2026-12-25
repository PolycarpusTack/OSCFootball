class_name StandIn
extends RefCounted
## Plain pictures of our own for the FIFA 96 textures (assets/pitch, assets/stadium, assets/goal)
## that aren't in the repository: with the original there, it's used; without it, texture() draws
## one of these.


## The texture at `path`, or without that file what `draw` makes.
static func texture(path: String, draw: Callable) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else draw.call()


## Grass: green, a little lighter or darker from one dot to the next. Tiles.
static func grass() -> Texture2D:
	var rng := RandomNumberGenerator.new()  # its own: the match's random sequence isn't touched
	rng.seed = 1
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, Color("3f7d2c").darkened(rng.randf_range(0.0, 0.16)))
	return ImageTexture.create_from_image(img)


## Empty seats in rows, for a stand without its club's supporters.
static func seats() -> Texture2D:
	var img := _plain(64, 32, Color("23262e"))
	for y in 4:
		for x in 8:
			img.fill_rect(Rect2i(x * 8 + 1, y * 8 + 2, 6, 5), Color("3b5a8c") if (x + y) % 5 else Color("4a6ca3"))
	return _mipmapped(img)


## The wall under the stands: concrete slabs.
static func front() -> Texture2D:
	var img := _plain(64, 32, Color("8b8d92"))
	img.fill_rect(Rect2i(0, 0, 64, 3), Color("b5b7bb"))
	img.fill_rect(Rect2i(0, 29, 64, 3), Color("5e6065"))
	img.fill_rect(Rect2i(0, 0, 1, 32), Color("5e6065"))
	return _mipmapped(img)


## The stands' roof: ribbed steel.
static func roof() -> Texture2D:
	var img := _plain(32, 32, Color("4b4e57"))
	for x in range(0, 32, 8):
		img.fill_rect(Rect2i(x, 0, 2, 32), Color("353841"))
	return _mipmapped(img)


## The goal net: a white mesh, clear between the cords.
static func net() -> Texture2D:
	var img := _plain(64, 64, Color(1, 1, 1, 0))
	for k in range(0, 64, 8):
		img.fill_rect(Rect2i(k, 0, 2, 64), Color(0.92, 0.92, 0.92))
		img.fill_rect(Rect2i(0, k, 64, 2), Color(0.92, 0.92, 0.92))
	return ImageTexture.create_from_image(img)


static func _plain(w: int, h: int, colour: Color) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(colour)
	return img


static func _mipmapped(img: Image) -> Texture2D:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
