extends RefCounted
## The atlas look (shaders/atlas_map.gdshader) for any view that draws a land: the Map page (region_map.gd) and the GPS dial
## (gps.gd). `material(data)` makes the shader material with the palette and cover indices; `configure(mat, data, id, md,
## data_tex)` points it at one land. `data` is the Data autoload (passed in, never named, so --script tests that load views
## still compile).

## the colour per land cover: lifted, harmonious biome colours
const PAL := {
	"deep": [22, 52, 92], "sea": [30, 76, 122], "shallow": [64, 140, 160], "lake": [44, 100, 138], "river": [70, 140, 170],
	"beach": [214, 196, 150], "meadow": [116, 146, 92], "grass": [100, 134, 80], "forest": [62, 106, 60], "denseForest": [44, 84, 50],
	"scrub": [150, 146, 96], "dirt": [160, 128, 92], "desert": [214, 184, 128], "dunes": [222, 184, 120], "rock": [136, 128, 118],
	"sandstone": [190, 124, 82], "basalt": [70, 64, 66], "cliff": [118, 108, 100], "snow": [200, 214, 228], "ice": [150, 190, 214],
	"ash": [104, 94, 90], "lava": [200, 76, 32], "magma": [240, 150, 40], "marsh": [88, 118, 86], "urban": [112, 116, 126],
	"paved": [96, 100, 110], "town": [132, 124, 114], "wash": [184, 158, 120], "crystal": [150, 120, 210], "rift": [60, 32, 90], "reef": [64, 176, 176],
	"crop": [196, 170, 82],
}

static func material(data: Node) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/atlas_map.gdshader")
	var covers: Array = data.styles.get("covers", [])
	var pal := PackedVector3Array()
	for cv in covers:
		var ar: Array = PAL.get(cv, [90, 100, 110])
		pal.append(Vector3(ar[0] / 255.0, ar[1] / 255.0, ar[2] / 255.0))
	while pal.size() < 32:
		pal.append(Vector3(0.12, 0.3, 0.5))
	mat.set_shader_parameter("pal", pal)
	for pair in [["i_deep", "deep"], ["i_sea", "sea"], ["i_shallow", "shallow"], ["i_lake", "lake"], ["i_river", "river"], ["i_reef", "reef"],
			["i_snow", "snow"], ["i_ice", "ice"], ["i_lava", "lava"], ["i_magma", "magma"], ["i_forest", "forest"], ["i_dense", "denseForest"],
			["i_marsh", "marsh"], ["i_meadow", "meadow"], ["i_grass", "grass"], ["i_scrub", "scrub"], ["i_desert", "desert"], ["i_dunes", "dunes"],
			["i_sandstone", "sandstone"], ["i_wash", "wash"], ["i_rock", "rock"], ["i_cliff", "cliff"], ["i_basalt", "basalt"], ["i_dirt", "dirt"],
			["i_crop", "crop"], ["i_beach", "beach"], ["i_urban", "urban"], ["i_paved", "paved"], ["i_town", "town"]]:
		mat.set_shader_parameter(pair[0], covers.find(pair[1]))
	return mat

## true when the land has what the look needs (its height grid); the data image is checked by the caller
static func configure(mat: ShaderMaterial, data: Node, id: String, md: Dictionary, data_tex: Texture2D) -> bool:
	var hd: Dictionary = md.get("heights", {})
	var htex: Texture2D = data.texture("maps/%s.height.pngb" % id)
	var b: Dictionary = md.get("bounds", {})
	if hd.is_empty() or htex == null or data_tex == null or b.is_empty():
		return false
	mat.set_shader_parameter("bounds", Vector4(b.x0, b.z0, b.span, 0))
	mat.set_shader_parameter("hmap", htex)
	mat.set_shader_parameter("hrange", Vector3(float(hd.lo), float(hd.hi), float(hd.n)))
	mat.set_shader_parameter("contour_m", maxf(1.0, snappedf((float(hd.hi) - float(hd.lo)) / 12.0, 0.5)))
	mat.set_shader_parameter("tex_px", float(data_tex.get_width()))
	return true
