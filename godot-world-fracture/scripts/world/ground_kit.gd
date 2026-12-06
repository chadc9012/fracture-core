extends RefCounted
## The ground and the sky that make a place read like the owner's reference pictures (Dec 6: "roads and game still doesnt
## look nothing like reference images"; docs/reference/world-dec6). Poly Haven CC0 assets (fetched on the owner's Mac by
## ~/WorldFracture/fetch-world.command):
##   * `sky(name)`: a photographed sky (textures/sky/<name>_2k.hdr, the "puresky" cuts: sky only, no ground in them) as a
##     PanoramaSkyMaterial; it lights the scene too (ambient and reflections come from it).
##   * `material(look)`: a ground surface by look (LOOKS): a real photographed ground (grass and stones, dry earth, snow,
##     beach sand, forest floor) that gives way to a rock face where the ground is steep (the slope from the normal),
##     sampled in world space at two scales blended by noise so it never shows its tile.
##   * `rock(name, height)`: a Poly Haven rock or cliff scan (models/ph, reduced to ~3k / 8k triangles with gltfpack) as
##     one mesh `height` m tall, for multimesh scatter.
## Pure, no nodes.

const Flora := preload("res://scripts/region_flora.gd")
const PBR := "res://textures/pbr/"
const SKY := "res://textures/sky/"

## look -> [flat ground set, steep rock set, metres per tile, tint]
const LOOKS := {
	"grass": ["aerial_grass_rock", "cliff_side", 9.0, Color(0.82, 0.92, 0.78)],
	"meadow": ["sparse_grass", "rock_ground", 6.0, Color(1, 1, 1)],
	"dry": ["dry_ground_rocks", "rock_ground", 6.0, Color(1.05, 0.98, 0.9)],
	"snow": ["snow_02", "dark_rock", 7.0, Color(1, 1, 1)],
	"beach": ["aerial_beach_01", "cliff_side", 8.0, Color(0.88, 0.84, 0.76)],
	"forest": ["forest_ground_05", "cliff_side", 5.0, Color(1, 1, 1)],
	"lava": ["dark_rock", "dark_rock", 6.0, Color(0.7, 0.66, 0.66)],
	"rock": ["cliff_side", "cliff_side", 6.0, Color(1, 1, 1)],
}

static var _cache := {}

static func has_sky(name: String) -> bool:
	return ResourceLoader.exists(SKY + name + "_2k.hdr")

## a photographed sky; `energy` scales its light
static func sky(name: String, energy := 1.0) -> Sky:
	var key := "sky:" + name + str(energy)
	if _cache.has(key):
		return _cache[key]
	if not has_sky(name):
		return null
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load(SKY + name + "_2k.hdr")
	pm.energy_multiplier = energy
	var s := Sky.new()
	s.sky_material = pm
	s.radiance_size = Sky.RADIANCE_SIZE_128
	_cache[key] = s
	return s

static func has(look: String) -> bool:
	return LOOKS.has(look) and ResourceLoader.exists(PBR + String(LOOKS[look][0]) + "_diff.jpg")

static func material(look: String) -> ShaderMaterial:
	if _cache.has(look):
		return _cache[look]
	if not has(look):
		return null
	var l: Array = LOOKS[look]
	var m := ShaderMaterial.new()
	m.shader = _shader()
	for pair in [["flat", String(l[0])], ["steep", String(l[1])]]:
		var set: String = pair[1]
		m.set_shader_parameter(pair[0] + "_diff", load(PBR + set + "_diff.jpg"))
		if ResourceLoader.exists(PBR + set + "_nor.jpg"):
			m.set_shader_parameter(pair[0] + "_nor", load(PBR + set + "_nor.jpg"))
		if ResourceLoader.exists(PBR + set + "_arm.jpg"):
			m.set_shader_parameter(pair[0] + "_arm", load(PBR + set + "_arm.jpg"))
	m.set_shader_parameter("tile", float(l[2]))
	var c: Color = l[3]
	m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	_cache[look] = m
	return m

static var _sh: Shader
static func _shader() -> Shader:
	if _sh:
		return _sh
	_sh = Shader.new()
	_sh.code = """
shader_type spatial;
uniform sampler2D flat_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flat_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flat_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steep_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steep_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steep_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 8.0;
uniform vec3 tint = vec3(1.0);
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = wpos.xz / tile;
	// two scales, blended by a slow noise, so the tile never repeats; a big tonal swell over that
	float mixn = smoothstep(0.3, 0.7, vn(wpos.xz * 0.012));
	vec3 a = mix(texture(flat_diff, p).rgb, texture(flat_diff, p * 0.37 + 0.13).rgb, mixn);
	vec3 an = mix(texture(flat_nor, p).xyz, texture(flat_nor, p * 0.37 + 0.13).xyz, mixn);
	float ar = texture(flat_arm, p).g;
	// the rock face: world-space triplanar on the two vertical planes
	vec3 n = abs(normalize(wnrm));
	vec2 px = wpos.zy / (tile * 1.5);
	vec2 pz = wpos.xy / (tile * 1.5);
	float wx = n.x / max(n.x + n.z, 0.001);
	vec3 b = mix(texture(steep_diff, pz).rgb, texture(steep_diff, px).rgb, wx);
	vec3 bn = mix(texture(steep_nor, pz).xyz, texture(steep_nor, px).xyz, wx);
	float br = texture(steep_arm, pz).g;
	float steep = smoothstep(0.82, 0.62, normalize(wnrm).y + (vn(wpos.xz * 0.08) - 0.5) * 0.12);
	float swell = 0.86 + 0.28 * vn(wpos.xz * 0.004);
	ALBEDO = mix(a, b, steep) * tint * swell;
	NORMAL_MAP = mix(an, bn, steep);
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = mix(ar, br, steep);
	SPECULAR = 0.3;
}
"""
	return _sh

## a Poly Haven rock or cliff (models/ph/<name>) as a mesh `height` m tall, standing on y = 0
static func rock(name: String, height := 1.0) -> Mesh:
	return Flora.glb_mesh("res://models/ph/%s/%s_1k.gltf" % [name, name], height)
