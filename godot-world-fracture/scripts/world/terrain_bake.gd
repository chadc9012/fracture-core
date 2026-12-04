extends RefCounted
## A land's baked terrain detail (tools/bake_terrain.py -> data/terrain/<id>.bake.pngb): the eroded field's normal, silt and
## flow at 1024 px. Read as raw PNG bytes (never imported, so never compressed: the normals must stay exact).

const DIR := "res://data/terrain/"
static var _cache := {}

static func path(id: String) -> String:
	return "%s%s.bake.pngb" % [DIR, id]

static func has(id: String) -> bool:
	return FileAccess.file_exists(path(id))

static func image(id: String) -> Image:
	if not has(id):
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path(id))) != OK:
		return null
	return img

static func texture(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var img := image(id)
	if img == null:
		return null
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache[id] = t
	return t

## the baked normal at a fraction (0..1, 0..1) of the land: Vector3 (world, y up)
static func normal_at(img: Image, u: float, v: float) -> Vector3:
	var c := img.get_pixel(clampi(int(u * (img.get_width() - 1)), 0, img.get_width() - 1), clampi(int(v * (img.get_height() - 1)), 0, img.get_height() - 1))
	var x := c.r * 2.0 - 1.0
	var z := c.g * 2.0 - 1.0
	return Vector3(x, sqrt(maxf(1.0 - x * x - z * z, 0.03)), z).normalized()
