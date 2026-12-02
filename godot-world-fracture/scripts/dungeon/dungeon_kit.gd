extends RefCounted
## The dungeon look kit (owner, Nov 28: "make them look like destiny or Shanghai-la frontier" — taken as a style brief:
## monumental scale, carved monoliths, light falling in shafts through broken ceilings, glyph light, dust; every piece and
## name is our own). Builders add finished pieces under a parent: chamfered slabs (bevelled edges catch the light, so a
## block never reads as a raw primitive), fluted columns, carved walls in courses with recessed panels and glyph strips,
## light shafts, dust, falling sand, dunes. Phone-safe: no volumetric fog or screen-space effects are needed for the look —
## the shafts and dust are meshes and particles that every renderer draws.

const Materials := preload("res://scripts/city/materials.gd")

# --- materials ---------------------------------------------------------------------------------------------------------

static var _cache := {}

## cut stone (owner, Nov 29: "give this more detail it just looks like colorful lines no texture"; Dec 1: "add better
## textures"): one shader for every stone surface — world-space masonry (courses of blocks with staggered joints cut in, a
## different shade and a different patch of the scan per block, worn arrises) on real scanned stone: Poly Haven
## concrete_wall_008 on the faces, concrete_floor_worn_001 on the tops, weathered patches of cracked_concrete_wall eating
## into some blocks, dirty_concrete grime toward the floor, sand settled on the tops. Relief from the scans' own normal maps
## in a frame built from the face's plane (world space, no mesh tangents needed); the joints and worn edges lean the normal
## analytically — nothing from screen derivatives, so nothing sparkles. Albedo is the scan's light and shade under `tint`,
## so every theme's colour still holds.
##   course: block height (m) · block: block length (m) · ground: the floor's y (grime starts there)
static func masonry(tint: Color, course := 1.1, block := 2.4, rough := 0.85, ground := 0.0, sand_on_top := 0.55, bump := 1.0, top_col := Color(0.86, 0.72, 0.52)) -> ShaderMaterial:
	var key := "mason|%s|%s|%s|%s|%s|%s|%s|%s" % [tint.to_html(), course, block, rough, ground, sand_on_top, bump, top_col.to_html()]
	if _cache.has(key):
		return _cache[key]
	if not _cache.has("mason_shader"):
		var sh := Shader.new()
		sh.code = MASONRY_GLSL
		_cache["mason_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache["mason_shader"]
	for slot in [["face", "concrete_wall_008"], ["wear", "cracked_concrete_wall"], ["top", "concrete_floor_worn_001"], ["grime", "dirty_concrete"]]:
		m.set_shader_parameter(slot[0] + "_d", load("res://textures/pbr/%s_diff.jpg" % slot[1]))
		m.set_shader_parameter(slot[0] + "_n", load("res://textures/pbr/%s_nor.jpg" % slot[1]))
		m.set_shader_parameter(slot[0] + "_a", load("res://textures/pbr/%s_arm.jpg" % slot[1]))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("course", course)
	m.set_shader_parameter("block", block)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("ground", ground)
	m.set_shader_parameter("sand_amt", sand_on_top)
	m.set_shader_parameter("bump", bump)
	m.set_shader_parameter("top_col", top_col)
	_cache[key] = m
	return m

const MASONRY_GLSL := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D face_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_a : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D wear_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_a : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D top_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_a : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_a : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform float course = 1.1;
uniform float block = 2.4;
uniform float rough = 0.85;
uniform float ground = 0.0;
uniform float sand_amt = 0.55;
uniform float bump = 1.0;
uniform vec4 top_col : source_color = vec4(0.86, 0.72, 0.52, 1.0);
varying vec3 wp;
varying vec3 wn;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wn);
	// the face's own plane, and the world directions its u and v run along
	vec2 uv;
	vec3 tu;
	vec3 tv;
	float top = 0.0;
	if (an.y > 0.65) { uv = wp.xz; tu = vec3(1, 0, 0); tv = vec3(0, 0, 1); top = 1.0; }
	else if (an.x > an.z) { uv = vec2(wp.z * sign(wn.x), wp.y); tu = vec3(0, 0, sign(wn.x)); tv = vec3(0, 1, 0); }
	else { uv = vec2(-wp.x * sign(wn.z), wp.y); tu = vec3(-sign(wn.z), 0, 0); tv = vec3(0, 1, 0); }
	// masonry: courses with staggered joints (floors: square slabs)
	float ch = top > 0.5 ? block : course;
	float row = floor(uv.y / ch);
	float off = mod(row, 2.0) * 0.5 * block;
	float col = floor((uv.x + off) / block);
	vec2 cell = vec2((uv.x + off) / block - col, uv.y / ch - row);
	vec2 edge = min(cell, 1.0 - cell) * vec2(block, ch);
	float ed = min(edge.x, edge.y);
	float chip = vn(uv * 3.1) * 0.035;
	float joint = 1.0 - smoothstep(0.012, 0.05 + chip, ed);
	float bevel = 1.0 - smoothstep(0.03, 0.13 + chip, ed);
	float bid = h1(vec2(col, row) + 7.31);
	// each block its own patch of the scan (the faces ~2.6 m a repeat, the tops ~3 m)
	vec2 suv = uv / (top > 0.5 ? 3.0 : 2.6) + vec2(bid * 5.31, fract(bid * 7.7) * 3.17);
	vec3 sd = top > 0.5 ? texture(top_d, suv).rgb : texture(face_d, suv).rgb;
	vec3 sn = top > 0.5 ? texture(top_n, suv).rgb : texture(face_n, suv).rgb;
	vec3 sa = top > 0.5 ? texture(top_a, suv).rgb : texture(face_a, suv).rgb;
	// weathering: the cracked, flaking scan eats into some blocks in broad patches
	vec2 wuv = uv / 2.2 + vec2(bid * 2.9, bid * 1.3);
	float wm = smoothstep(0.52, 0.74, vn(uv * 0.42 + bid * 4.0) * 0.75 + bid * 0.4) * (1.0 - top * 0.35);
	vec3 wd = texture(wear_d, wuv).rgb;
	vec3 wnm = texture(wear_n, wuv).rgb;
	vec3 wa = texture(wear_a, wuv).rgb;
	// the scan's light and shade around 1.0, its contrast pushed so the stone reads at a distance
	float l = mix(lum(sd) / 0.42, lum(wd) / 0.62, wm);
	l = 0.84 * (1.0 + (l - 1.0) * 1.7);
	vec3 hue = mix(sd / max(lum(sd), 0.05), wd / max(lum(wd), 0.05), wm);
	vec3 base = tint.rgb * clamp(l, 0.35, 1.6) * mix(vec3(1.0), hue, 0.22);
	base *= mix(0.84, 1.12, bid);
	base = mix(base, base * vec3(1.06, 0.98, 0.9), step(0.82, bid));        // a few warmer blocks
	base = mix(base, base * 1.12, bevel * (1.0 - joint) * 0.45);              // worn, lighter arrises
	base *= mix(1.0, 0.3, joint);                                            // the joints, deep and dark
	// grime toward the floor: the dirty scan's dark mottling
	vec3 gd = texture(grime_d, uv / 3.4).rgb;
	float low = 1.0 - smoothstep(0.0, 2.6, wp.y - ground);
	base *= 1.0 - low * 0.5 * clamp(1.15 - lum(gd) * 1.6, 0.0, 1.0);
	// sand settled on upward faces
	float sandm = smoothstep(0.65, 0.95, wn.y) * sand_amt * smoothstep(0.35, 0.75, vn(uv * 0.9) + 0.25);
	base = mix(base, top_col.rgb * (0.8 + 0.4 * lum(sd) / 0.42), sandm);
	ALBEDO = base;
	float scan_r = mix(sa.g, wa.g, wm);
	ROUGHNESS = clamp(mix(rough, scan_r, 0.5) + joint * 0.1 - sandm * 0.05, 0.0, 1.0);
	AO = mix(sa.r, wa.r, wm) * mix(1.0, 0.55, joint);
	AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.35;
	// relief: the scans' normal maps in the face's frame, the worn edges leaning toward the joint
	// (the normal maps import two-channel: rebuild z from x and y)
	vec3 tn;
	tn.xy = mix(sn.xy, wnm.xy, wm) * 2.0 - 1.0;
	tn.z = sqrt(max(1.0 - dot(tn.xy, tn.xy), 0.0));
	tn.xy *= 1.4 * bump * (1.0 - sandm * 0.7);
	vec2 to_edge = vec2(cell.x < 0.5 ? -1.0 : 1.0, cell.y < 0.5 ? -1.0 : 1.0);
	vec2 lean = edge.x < edge.y ? vec2(to_edge.x, 0.0) : vec2(0.0, to_edge.y);
	tn.xy += lean * bevel * (1.0 - joint) * 0.55;
	tn.xy -= lean * joint * 0.35;
	vec3 nw = normalize(tu * tn.x + tv * tn.y + wn * max(tn.z, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
"""

## the carved stone of a dungeon: masonry under a tint; `tile` is the block length
static func stone(tint: Color, tile := 3.0, rough := 0.88, ground := 0.0) -> Material:
	# big ashlar: monumental walls are a few large blocks a course, not brickwork
	return masonry(tint, clampf(tile * 0.55, 0.9, 1.9), tile * 1.25, rough, ground)

## stone for floors: big square paving slabs, a little smoother
static func paving(tint: Color, tile := 4.0, rough := 0.55, ground := 0.0) -> Material:
	return masonry(tint, 1.0, tile * 0.5, rough, ground, 0.35, 0.7)

## polished floor stone (the marble set under a tint)
static func floor_stone(tint: Color, tile := 4.0) -> BaseMaterial3D:
	return Materials.pbr("marble_01", tint, tile, 0.7)

static func sand(tint: Color) -> BaseMaterial3D:
	return Materials.surface("concrete_floor", tint, 1.6, 1.0)

## glyph light: an emissive line that breathes and has a slow bright scan running through it
static func glyph(col: Color, power := 3.0) -> ShaderMaterial:
	var key := "glyph|%s|%s" % [col.to_html(), power]
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 col : source_color;
uniform float power = 3.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float breathe = 0.75 + 0.25 * sin(TIME * 1.3 + wp.x * 0.15 + wp.z * 0.11);
	float scan = smoothstep(0.92, 1.0, fract(wp.y * 0.08 - TIME * 0.18 + wp.x * 0.02));
	ALBEDO = col.rgb * power * (breathe + scan * 2.5);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("power", power)
	_cache[key] = m
	return m

## a light shaft: additive, brightest down its axis, fading toward its ends and its edges, motes drifting through it
static func shaft_mat(col: Color, strength := 0.55) -> ShaderMaterial:
	var key := "shaft|%s|%s" % [col.to_html(), strength]
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color;
uniform float strength = 0.55;
varying float along;
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { along = UV.y; lp = VERTEX; }
void fragment() {
	float edge = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.2);
	float ends = smoothstep(0.0, 0.12, along) * smoothstep(1.0, 0.55, along);
	float streak = 0.65 + 0.35 * n(vec2(atan(lp.x, lp.z) * 3.0, along * 2.0 - TIME * 0.05));
	float motes = smoothstep(0.93, 1.0, n(vec2(atan(lp.x, lp.z) * 18.0, along * 40.0 + TIME * 0.6)));
	ALBEDO = col.rgb * strength * edge * ends * (streak + motes * 1.5);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("strength", strength)
	_cache[key] = m
	return m

## falling sand: a ribbon of streaks scrolling down
static func sandfall_mat(col: Color) -> ShaderMaterial:
	var key := "sandfall|%s" % col.to_html()
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float s = n(vec2(UV.x * 14.0, UV.y * 3.0 + TIME * 2.2)) * n(vec2(UV.x * 40.0, UV.y * 9.0 + TIME * 3.1));
	float side = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float fade = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.85, UV.y);
	ALBEDO = col.rgb;
	ROUGHNESS = 1.0;
	ALPHA = clamp(s * 2.2 * side * fade, 0.0, 0.9);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	_cache[key] = m
	return m

## data flood: the reservoir's glowing liquid — a deep cyan surface with a slow grid of data running across it and bright
## crests, slightly see-through so the floor below shows near the edges
static func data_water(col: Color, grid_amt := 1.0) -> ShaderMaterial:
	var key := "datawater|%s|%s" % [col.to_html(), grid_amt]
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform vec4 col : source_color;
uniform float grid_amt = 1.0;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (n(wp.xz * 0.35 + TIME * 0.25) - 0.5) * 0.12;
}
void fragment() {
	vec2 p = wp.xz;
	float r = length(p);
	float flow = n(vec2(r * 0.6 - TIME * 0.6, atan(p.y, p.x) * 6.0));
	vec2 g = abs(fract(p * 0.25 + vec2(TIME * 0.03, 0.0)) - 0.5);
	float grid = smoothstep(0.485, 0.5, max(g.x, g.y)) * smoothstep(0.35, 0.8, flow);
	float crest = smoothstep(0.78, 0.97, n(p * 0.6 + TIME * 0.35));
	float deep = n(p * 0.12 - TIME * 0.02);
	ALBEDO = col.rgb * 0.06;
	EMISSION = col.rgb * (0.18 + deep * 0.3 + grid * 1.1 * grid_amt + crest * 0.7 + flow * 0.18);
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.8;
	ALPHA = 0.88;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("grid_amt", grid_amt)
	_cache[key] = m
	return m

## glacier ice: pale blue at the surface going deep blue inside, a bright rim where it turns from the eye, a web of
## white fractures through it and frost settled on the tops; a little glow of its own so it reads in the dark
static func ice(tint := Color(0.62, 0.82, 0.95), deep := Color(0.05, 0.22, 0.42), crack := Color(0.92, 0.97, 1.0), crack_emit := 0.0, frost := 0.8, rim := Color(0.5, 0.8, 1.0)) -> ShaderMaterial:
	var key := "ice|%s|%s|%s|%s|%s|%s" % [tint.to_html(), deep.to_html(), crack.to_html(), crack_emit, frost, rim.to_html()]
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 tint : source_color;
uniform vec4 deep_col : source_color = vec4(0.05, 0.22, 0.42, 1.0);
uniform vec4 crack_col : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float crack_emit = 0.0;
uniform float frost_amt = 0.8;
uniform vec4 rim_col : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_scale = 2.5;
uniform float nstr = 0.6;
uniform float base_rough = 0.12;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float cracks(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float d1 = 9.0; float d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float d = length(o + h2(i + o) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	// anti-aliased: a line never thinner than a pixel and a half (thin lines broke up into dots at a distance)
	float e = d2 - d1;
	float w = max(0.05, fwidth(e) * 1.5);
	return (1.0 - smoothstep(0.0, w, e)) * clamp(0.05 / w, 0.0, 1.0);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wn);
	vec2 uv;
	vec3 tu;
	vec3 tv;
	if (an.y > 0.6) { uv = wp.xz; tu = vec3(1, 0, 0); tv = vec3(0, 0, 1); }
	else if (an.x > an.z) { uv = vec2(wp.z * sign(wn.x), wp.y); tu = vec3(0, 0, sign(wn.x)); tv = vec3(0, 1, 0); }
	else { uv = vec2(-wp.x * sign(wn.z), wp.y); tu = vec3(-sign(wn.z), 0, 0); tv = vec3(0, 1, 0); }
	float far = smoothstep(10.0, 28.0, length(VERTEX));
	float c = max(cracks(uv * 0.45), cracks(uv * 1.3) * 0.6 * (1.0 - far));
	vec3 gs = texture(grain, uv / grain_scale).rgb;
	float g = clamp(dot(gs, vec3(0.3, 0.55, 0.15)) * 1.6, 0.0, 1.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 deep = deep_col.rgb;
	vec3 base = mix(deep, tint.rgb, 0.45 + 0.35 * g);
	base = mix(base, crack_col.rgb, c * 0.75);
	float frost = smoothstep(0.6, 0.95, wn.y) * frost_amt;
	base = mix(base, vec3(0.9, 0.95, 1.0), frost);
	ALBEDO = base;
	ROUGHNESS = mix(base_rough, 0.6, max(c, frost));
	SPECULAR = 0.7;
	EMISSION = (deep * 0.35 + rim_col.rgb * fres * 0.5) * (1.0 - frost * 0.6) + crack_col.rgb * c * crack_emit;
	// relief from the scan's own normal map in the face's frame (no screen-derivative bump: it sparkled)
	vec3 tn;
	tn.xy = texture(grain_n, uv / grain_scale).xy * 2.0 - 1.0;
	tn.z = sqrt(max(1.0 - dot(tn.xy, tn.xy), 0.0));
	tn.xy *= nstr * (1.0 - frost * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(tu * tn.x + tv * tn.y + wn * tn.z), 0.0)).xyz);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("deep_col", deep)
	m.set_shader_parameter("crack_col", crack)
	m.set_shader_parameter("crack_emit", crack_emit)
	m.set_shader_parameter("frost_amt", frost)
	m.set_shader_parameter("rim_col", rim)
	# (Dec 1, "add better textures"): the ice's body and relief from the Poly Haven concrete_wall_008 scan, softly
	m.set_shader_parameter("grain", load("res://textures/pbr/concrete_wall_008_diff.jpg"))
	m.set_shader_parameter("grain_n", load("res://textures/pbr/concrete_wall_008_nor.jpg"))
	m.set_shader_parameter("grain_scale", 3.0)
	m.set_shader_parameter("nstr", 0.45)
	_cache[key] = m
	return m

## lava rock: black basalt split by cracks that burn orange (the ice look with its colours turned)
static func lava_rock() -> ShaderMaterial:
	var m := ice(Color(0.16, 0.13, 0.12), Color(0.05, 0.04, 0.04), Color(1.0, 0.42, 0.12), 1.1, 0.0, Color(0.6, 0.25, 0.1))
	# (Dec 1, "add better textures"): its grain the Poly Haven burned_ground_01 scan, charred and ashy, not concrete
	m.set_shader_parameter("grain", load("res://textures/pbr/burned_ground_01_diff.jpg"))
	m.set_shader_parameter("grain_n", load("res://textures/pbr/burned_ground_01_nor.jpg"))
	m.set_shader_parameter("grain_scale", 4.0)
	m.set_shader_parameter("nstr", 0.8)
	m.set_shader_parameter("base_rough", 0.78)     # rock, not glass: no glints off the scan's relief
	return m

# --- meshes ------------------------------------------------------------------------------------------------------------

static var _mesh := {}

## a box with chamfered edges (bevel `b` metres), so its silhouette and edges catch the light
static func bevel_box(size: Vector3, b: float) -> ArrayMesh:
	var key := "bb|%s|%s" % [size, b]
	if _mesh.has(key):
		return _mesh[key]
	b = minf(b, minf(size.x, minf(size.y, size.z)) * 0.3)
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a convex hull of 24 points (each corner pulled in by b along two axes) triangulated by faces: the 6 big faces,
	# 12 edge chamfers and 8 corner triangles
	var c := func(sx: float, sy: float, sz: float, ax: int) -> Vector3:
		var p := Vector3(sx * h.x, sy * h.y, sz * h.z)
		if ax != 0: p.x -= sx * b
		if ax != 1: p.y -= sy * b
		if ax != 2: p.z -= sz * b
		return p
	var quad := func(a: Vector3, bb: Vector3, cc: Vector3, d: Vector3) -> void:
		var nrm := (bb - a).cross(cc - a).normalized()
		var mid := (a + bb + cc + d) * 0.25
		if nrm.dot(mid) < 0.0:
			nrm = -nrm
			var t := bb
			bb = d
			d = t
		# Godot's front faces wind clockwise seen from outside: with the counter-clockwise order the box showed its inside
		# faces (a floor's underside, lit from below: black)
		for v in [a, cc, bb, a, d, cc]:
			st.set_normal(nrm)
			st.add_vertex(v)
	var tri := func(a: Vector3, bb: Vector3, cc: Vector3) -> void:
		var nrm := (bb - a).cross(cc - a).normalized()
		if nrm.dot(a + bb + cc) < 0.0:
			nrm = -nrm
			var t := bb
			bb = cc
			cc = t
		for v in [a, cc, bb]:
			st.set_normal(nrm)
			st.add_vertex(v)
	for ax in 3:
		for s in [-1.0, 1.0]:
			var pts := []
			for u in [-1.0, 1.0]:
				for v in [-1.0, 1.0]:
					var sx: float = s if ax == 0 else u
					# the two free axes take u and v in order: (s, u, v) · (u, s, v) · (u, v, s) — x and z faces had both free
					# axes on v, came out with no area and the blocks' sides were missing
					var sy: float = s if ax == 1 else (u if ax == 0 else v)
					var sz: float = s if ax == 2 else v
					pts.append(c.call(sx, sy, sz, ax))
			quad.call(pts[0], pts[1], pts[3], pts[2])
	# edge chamfers: for each pair of axes, the strip between the two faces
	for a1 in 3:
		for a2 in range(a1 + 1, 3):
			var a3 := 3 - a1 - a2
			for s1 in [-1.0, 1.0]:
				for s2 in [-1.0, 1.0]:
					var pts := []
					for s3 in [-1.0, 1.0]:
						for which in [a1, a2]:
							var sg := [0.0, 0.0, 0.0]
							sg[a1] = s1
							sg[a2] = s2
							sg[a3] = s3
							pts.append(c.call(sg[0], sg[1], sg[2], which))
					quad.call(pts[0], pts[1], pts[3], pts[2])
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				tri.call(c.call(sx, sy, sz, 0), c.call(sx, sy, sz, 1), c.call(sx, sy, sz, 2))
	var m := st.commit()
	_mesh[key] = m
	return m

## a fluted column shaft (flutes cut into a cylinder), `r` radius, `h` tall, standing on y = 0
static func fluted(r: float, h: float, flutes := 16) -> ArrayMesh:
	var key := "fl|%s|%s|%s" % [r, h, flutes]
	if _mesh.has(key):
		return _mesh[key]
	var seg := flutes * 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := []
	for i in seg + 1:
		var a := TAU * float(i) / seg
		var k := 1.0 - 0.07 * pow(maxf(0.0, cos(a * flutes)), 2.0)
		ring.append(Vector2(cos(a), sin(a)) * r * k)
	for i in seg:
		var p0: Vector2 = ring[i]
		var p1: Vector2 = ring[i + 1]
		var n0 := Vector3(p0.x, 0, p0.y).normalized()
		var n1 := Vector3(p1.x, 0, p1.y).normalized()
		var v := [Vector3(p0.x, 0, p0.y), Vector3(p1.x, 0, p1.y), Vector3(p1.x, h, p1.y), Vector3(p0.x, h, p0.y)]
		var ns := [n0, n1, n1, n0]
		for j in [0, 2, 1, 0, 3, 2]:
			st.set_normal(ns[j])
			st.add_vertex(v[j])
	var m := st.commit()
	_mesh[key] = m
	return m

## the same stone a shade lighter or darker, so stacked courses read as separate blocks
static func _varied(mat: Material, rng: RandomNumberGenerator) -> Material:
	if not (mat is BaseMaterial3D):
		return mat
	var b := mat as BaseMaterial3D
	var k: float = [0.82, 0.9, 1.0, 1.08][rng.randi() % 4]
	if k == 1.0:
		return mat
	var key := "var|%d|%s" % [mat.get_instance_id(), k]
	if _cache.has(key):
		return _cache[key]
	var m := b.duplicate() as BaseMaterial3D
	m.albedo_color = Color(b.albedo_color.r * k, b.albedo_color.g * k, b.albedo_color.b * k * (0.97 if k < 1.0 else 1.0))
	_cache[key] = m
	return m

# --- pieces ------------------------------------------------------------------------------------------------------------

static func slab(p: Node3D, size: Vector3, pos: Vector3, mat: Material, bevel := 0.06, yaw := 0.0, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bevel_box(size, bevel)
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

## a column: stepped plinth, fluted shaft with a glyph band, stepped capital; `broken` snaps it at that height
static func column(p: Node3D, at: Vector3, r: float, h: float, mat: Material, trim: Material, glow: Material, broken := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	var base_h := r * 0.9
	slab(n, Vector3(r * 3.0, base_h * 0.5, r * 3.0), Vector3(0, base_h * 0.25, 0), trim, 0.05)
	slab(n, Vector3(r * 2.6, base_h * 0.5, r * 2.6), Vector3(0, base_h * 0.75, 0), mat, 0.05)
	var shaft_h := (broken if broken > 0.0 else h) - base_h - (0.0 if broken > 0.0 else r * 1.1)
	var sh := MeshInstance3D.new()
	sh.mesh = fluted(r, shaft_h)
	sh.material_override = mat
	sh.position.y = base_h
	n.add_child(sh)
	# a glyph band a third of the way up, set in a dark collar
	var band_y := base_h + shaft_h * 0.32
	if band_y < base_h + shaft_h - 0.5:
		var collar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r * 1.04
		cm.bottom_radius = r * 1.04
		cm.height = 0.7
		cm.radial_segments = 48
		collar.mesh = cm
		collar.material_override = trim
		collar.position.y = band_y
		n.add_child(collar)
		var line := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = r * 1.055
		lm.bottom_radius = r * 1.055
		lm.height = 0.08
		lm.radial_segments = 48
		lm.cap_top = false
		lm.cap_bottom = false
		line.mesh = lm
		line.material_override = glow
		line.position.y = band_y
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(line)
	if broken <= 0.0:
		slab(n, Vector3(r * 2.4, r * 0.4, r * 2.4), Vector3(0, h - r * 0.9, 0), trim, 0.05)
		slab(n, Vector3(r * 3.0, r * 0.6, r * 3.0), Vector3(0, h - r * 0.35, 0), mat, 0.06)
	else:
		# the snapped top: a tilted drum lying at its foot
		var drum := MeshInstance3D.new()
		drum.mesh = fluted(r, r * 1.6)
		drum.material_override = mat
		drum.position = Vector3(r * 2.4, r, r * 0.6)
		drum.rotation = Vector3(PI * 0.5, 0.4, 0.15)
		n.add_child(drum)
	return n

## a carved wall face `w` wide and `h` tall facing +z (rotate with `yaw`): stacked courses of differing depth, recessed
## panels between pilasters, a glyph strip down each pilaster and a frieze course near the top
static func carved_wall(p: Node3D, w: float, h: float, at: Vector3, yaw: float, mat: Material, trim: Material, glow: Material, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	p.add_child(n)
	slab(n, Vector3(w, h, 1.6), Vector3(0, h * 0.5, -0.8), mat, 0.04)        # the wall mass
	var bay := 6.0
	var bays := maxi(1, int(round(w / bay)))
	bay = w / bays
	for i in bays + 1:
		var x := -w * 0.5 + i * bay
		slab(n, Vector3(1.1, h, 0.9), Vector3(x, h * 0.5, 0.35), trim, 0.06)      # pilaster
		if i % 2 == 1:
			continue    # a glyph strip on every other pilaster: the lines were crowding out the stone
		var gl := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.06, h * 0.4)
		gl.mesh = q
		gl.material_override = glow
		gl.position = Vector3(x, h * 0.42, 0.81)
		gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(gl)
	for i in bays:
		var x := -w * 0.5 + (i + 0.5) * bay
		# a recessed panel: frame stones around a deeper face, stacked courses inside
		var ph := h * 0.55
		var py := h * 0.12
		slab(n, Vector3(bay - 1.6, 0.5, 0.5), Vector3(x, py, 0.1), trim, 0.04)
		slab(n, Vector3(bay - 1.6, 0.5, 0.5), Vector3(x, py + ph, 0.1), trim, 0.04)
		var cy := py + 0.5
		while cy < py + ph - 0.6:
			var ch := rng.randf_range(0.9, 1.6)
			ch = minf(ch, py + ph - 0.25 - cy)
			slab(n, Vector3(bay - 2.0, ch - 0.06, 0.3 + rng.randf() * 0.25), Vector3(x + rng.randf_range(-0.05, 0.05), cy + ch * 0.5, -0.05), _varied(mat, rng), 0.03)
			cy += ch
	# the frieze: a deep course with a glyph line under it
	slab(n, Vector3(w + 0.4, 1.4, 1.3), Vector3(0, h * 0.8, 0.45), trim, 0.08)
	var fl := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(w, 0.07)
	fl.mesh = fq
	fl.material_override = glow
	fl.position = Vector3(0, h * 0.8 - 0.8, 1.11)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(fl)
	slab(n, Vector3(w + 0.8, 0.8, 1.6), Vector3(0, h - 0.4, 0.2), mat, 0.08)
	return n

## a shaft of light from `top` down to `bottom`, `r0` wide at the top and `r1` at the bottom
static func light_shaft(p: Node3D, top: Vector3, bottom: Vector3, r0: float, r1: float, col: Color, strength := 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r0
	cm.bottom_radius = r1
	cm.height = top.distance_to(bottom)
	cm.radial_segments = 32
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	mi.material_override = shaft_mat(col, strength)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	mi.position = (top + bottom) * 0.5    # set pieces hang off a root at the origin
	var up := (top - bottom).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()
	return mi

## dust motes drifting in a box round `center`
static func dust(p: Node3D, center: Vector3, extent: Vector3, col: Color, amount := 220) -> GPUParticles3D:
	if OS.has_environment("NODUST"):
		return null
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = 9.0
	gp.preprocess = 9.0
	gp.visibility_aabb = AABB(-extent, extent * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extent
	pm.direction = Vector3(0.3, -0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.18
	pm.gravity = Vector3(0, -0.02, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	q.material = m
	gp.draw_pass_1 = q
	gp.position = center
	p.add_child(gp)
	return gp

## sand pouring from `top` down to the floor, `w` wide, with a mound where it lands
static func sandfall(p: Node3D, top: Vector3, floor_y: float, w: float, col: Color, sand_mat: Material) -> void:
	var h := top.y - floor_y
	for k in 2:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		mi.mesh = q
		mi.material_override = sandfall_mat(col)
		mi.position = Vector3(top.x, floor_y + h * 0.5, top.z)
		mi.rotation.y = k * PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)
	mound(p, Vector3(top.x, floor_y, top.z), w * 2.6, w * 0.8, sand_mat)

## a rail of `mat` from a to b (a low wall the mover slides along), returned as its box for the obstacle list
static func rail(p: Node3D, a: Vector3, b: Vector3, h: float, mat: Material, glow: Material = null) -> AABB:
	var mid := (a + b) * 0.5
	var d := b - a
	var along_x := absf(d.x) >= absf(d.z)
	var size := Vector3(absf(d.x) if along_x else 0.5, h, 0.5 if along_x else absf(d.z))
	slab(p, size, mid + Vector3(0, h * 0.5, 0), mat, 0.06)
	if glow:
		var gl := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(size.x + 0.02, 0.05, size.z + 0.02)
		gl.mesh = q
		gl.material_override = glow
		gl.position = mid + Vector3(0, h + 0.03, 0)
		gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(gl)
	return AABB(mid - Vector3(size.x, 0, size.z) * 0.5 + Vector3(0, a.y, 0) * 0.0, size)

## rubble: broken blocks of `mat` scattered round `at` within `r`, tilted and half sunk into the floor at `floor_y`
static func rubble(p: Node3D, at: Vector3, r: float, count: int, mat: Material, rng: RandomNumberGenerator, big := 1.0) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var sz := Vector3(rng.randf_range(0.25, 0.9), rng.randf_range(0.2, 0.6), rng.randf_range(0.25, 0.8)) * big * (2.0 if rng.randf() < 0.12 else 1.0)
		var piece := slab(p, sz, at + Vector3(cos(a) * d, sz.y * 0.25, sin(a) * d), mat, minf(sz.y, sz.x) * 0.18, rng.randf() * TAU)
		piece.rotation.x = rng.randf_range(-0.5, 0.5)
		piece.rotation.z = rng.randf_range(-0.5, 0.5)

## a smooth heap of sand
static func mound(p: Node3D, at: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = h * 2.0
	sm.radial_segments = 32
	sm.rings = 12
	sm.is_hemisphere = true
	mi.mesh = sm
	mi.material_override = mat
	mi.position = at + Vector3(0, -0.05, 0)
	p.add_child(mi)
	return mi

## a drift of sand banked against a wall: a long, low, half-buried ellipsoid
static func drift(p: Node3D, at: Vector3, length: float, depth: float, h: float, yaw: float, mat: Material) -> MeshInstance3D:
	var mi := mound(p, at, 1.0, 1.0, mat)
	mi.scale = Vector3(length * 0.5, h, depth * 0.5)
	mi.rotation.y = yaw
	return mi

## a round sealed gate in a wall: a stone disc in a stepped frame, a glyph ring and spokes; returns the ring material
## node so a stage can light it up when sealed / opened
static func seal_gate(p: Node3D, at: Vector3, yaw: float, r: float, mat: Material, trim: Material, glow: Material) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	p.add_child(n)
	for k in 3:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r * (1.0 + k * 0.12)
		tm.outer_radius = r * (1.12 + k * 0.12)
		tm.rings = 48
		tm.ring_segments = 8
		t.mesh = tm
		t.material_override = trim if k != 1 else mat
		t.rotation.x = PI * 0.5
		t.position.z = 0.15 - k * 0.12
		n.add_child(t)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = r
	dm.bottom_radius = r
	dm.height = 0.5
	dm.radial_segments = 48
	disc.mesh = dm
	disc.material_override = mat
	disc.rotation.x = PI * 0.5
	n.add_child(disc)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = r * 0.62
	rm.outer_radius = r * 0.66
	rm.rings = 64
	rm.ring_segments = 6
	ring.mesh = rm
	ring.material_override = glow
	ring.rotation.x = PI * 0.5
	ring.position.z = 0.27
	ring.name = "Ring"
	n.add_child(ring)
	for i in 6:
		var a := TAU * i / 6.0
		var sp := slab(n, Vector3(0.12, r * 0.55, 0.06), Vector3(cos(a), sin(a), 0) * r * 0.32 + Vector3(0, 0, 0.27), glow, 0.0)
		sp.rotation.z = a - PI * 0.5
	return n
