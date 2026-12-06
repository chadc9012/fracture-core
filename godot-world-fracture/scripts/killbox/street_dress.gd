extends RefCounted
## A Killbox map dressed as a city street at night (owner, Dec 5, of Neon Skyline: "it looks cheap fix it before starting
## next"; the reference is the map's card on docs/reference/pvp-arena-series.png). What the bare arena had, and what this
## adds, in arena metres on the map's ground floor (y = the yard's top):
##  - the ground was one purple panel grid → a street plan in one shader: wet asphalt with lane lines and crosswalks on
##    the vehicle street and the avenues, paved sidewalks and plaza, polished stone inside the buildings, puddles that
##    mirror the neon (a reflection field, so it works on every renderer)
##  - buildings were dark boxes → lit storefronts round every building wall at street level (glass with a lit shop
##    behind, mullions, a neon sign band and the shop's name), the windowed storeys above as before
##  - nothing stood in the street → lamps with light pools, palms in planters, benches, holo ad columns, cars (the
##    `car` cover kind is drawn here as a real fleet model, solid like any cover)
## Everything emissive joins `view.signs`, so the map's Grid Surge blacks it out with the rest.

const Materials := preload("res://scripts/city/materials.gd")
const PALM := "res://models/city/palm.glb"
const SHOPS := ["KAIJU RAMEN", "NOVA OPTICS", "PULSE ARCADE", "HOLO HAUS", "CHROME & CO", "NIGHT MARKET", "SYNTH BAR", "VOLT CAFE",
	"ORBIT TICKETS", "DATA DUMPLING", "VELVET SALON", "GRID GAMES", "AFTERHOURS", "NEON NOODLE", "STATIC RECORDS", "LUMEN TECH"]
const CARS := ["res://models/fleet/street-racer-lod.glb", "res://models/fleet/muscle-car-lod.glb", "res://models/fleet/volt-hatch.glb", "res://models/fleet/luxury-sedan.glb"]
const VAN := "res://models/fleet/tech-transport.glb"
## cover kinds this dressing draws itself (arena_view skips them; their box stays the solid)
const DRAWN := ["bin", "hydrant", "utility", "phone", "monolith"]
## Poly Haven CC0 street furniture (models/ph/, LICENSE.md there) per cover kind, and the wall-mounted pieces
const PH := "res://models/ph/%s/%s_1k.gltf"
const PROP := { "bin": "metal_trash_can", "hydrant": "fire_hydrant", "utility": "utility_box_01", "phone": "korean_public_payphone_01" }

const GROUND := """
shader_type spatial;
// the street plan on real surfaces (Poly Haven CC0 scans, textures/pbr/): asphalt on the street and avenues, worn concrete
// slabs on the sidewalks, brushed concrete in the plaza, polished marble tiles inside the buildings; paint, curbs and
// gutters on top; rain puddles and a neon reflection field so every wet surface mirrors the signs (works on every renderer)
uniform vec4 street = vec4(-56.0, -5.0, 56.0, 5.0);      // the vehicle street: x0, z0, x1, z1
uniform vec4 plaza = vec4(-14.0, -14.0, 14.0, 14.0);
uniform float avenue_x = 30.0;                            // the avenues run along z at |x| > this
uniform vec3 neon_a : source_color = vec3(1.0, 0.2, 0.75);
uniform vec3 neon_b : source_color = vec3(0.2, 0.85, 1.0);
uniform sampler2D interiors : filter_nearest;             // 1 inside a building (its floor is stone), 0 outside
uniform vec4 interiors_rect = vec4(-56.0, -46.0, 112.0, 92.0);
uniform sampler2D asph_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asph_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asph_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaza_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaza_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_r : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float aa(float d) { float w = max(fwidth(d), 0.002); return 1.0 - smoothstep(-w, w, d); }
void fragment() {
	vec2 p = wp.xz;
	float fw = length(fwidth(p));
	vec2 iu = (p - interiors_rect.xy) / interiors_rect.zw;
	float inside = texture(interiors, iu).r;
	float cz = abs(p.y);
	bool on_street = p.y > street.y && p.y < street.w;
	bool on_avenue = abs(p.x) > avenue_x && abs(p.x) < 55.0 && abs(p.y) < 44.0;
	bool on_plaza = p.x > plaza.x && p.x < plaza.z && p.y > plaza.y && p.y < plaza.w && !on_street;
	// big soft variation over every surface so no tile repeats read: dirt, sun-bleach, oil
	float n = vn(p * 0.13) * 0.55 + vn(p * 0.6) * 0.3 + vn(p * 2.4) * 0.15;
	vec3 col;
	vec3 nm;
	float rough;
	float gloss = 0.0;
	if (inside > 0.5) {
		vec2 uv = p / 2.4;
		col = texture(stone_d, uv).rgb * vec3(0.78, 0.74, 0.72);
		nm = texture(stone_n, uv).rgb;
		rough = texture(stone_r, uv).g * 0.35;
		gloss = 0.5;
	} else if (on_street || on_avenue) {
		vec2 uv = p / 4.0;
		col = texture(asph_d, uv).rgb * 0.42 * (0.8 + 0.4 * n);
		nm = texture(asph_n, uv).rgb;
		rough = texture(asph_r, uv).g * 0.85;
		float paint = 0.0;
		vec3 pc = vec3(0.88, 0.88, 0.84);
		if (on_street) {
			paint += aa(abs(cz - 0.18) - 0.06) * step(abs(p.x), 55.0);            // the double yellow
			pc = cz < 0.4 ? vec3(0.95, 0.72, 0.12) : pc;
			paint += aa(abs(cz - 2.5) - 0.06) * step(0.5, fract(p.x / 6.0));        // the lane dashes
			paint += aa(abs(cz - 4.45) - 0.08);                                     // the edge lines
			float zebra = step(abs(abs(p.x) - 16.0), 2.0) * step(0.5, fract(p.y / 1.2)) * step(cz, 4.3);
			paint = max(paint, zebra);
			pc = zebra > 0.5 ? vec3(0.9, 0.9, 0.88) : pc;
			// the gutter: a darker wet band against the curb
			col *= 1.0 - 0.45 * smoothstep(4.55, 4.95, cz);
			gloss += smoothstep(4.55, 4.95, cz) * 0.8;
		} else {
			float ax = abs(p.x) - (avenue_x + 12.5);
			paint += aa(abs(ax) - 0.07) * step(0.5, fract(p.y / 6.0));
		}
		// paint worn through where tyres run: the asphalt's own grain shows in it
		float wear = smoothstep(0.25, 0.75, texture(asph_d, p / 1.3).r * 1.4 * (0.7 + 0.6 * vn(p * 1.7)));
		col = mix(col, pc * 0.75 * mix(0.55, 1.0, wear), clamp(paint, 0.0, 1.0) * (1.0 - smoothstep(0.05, 0.2, fw)));
		rough = mix(rough, 0.45, clamp(paint, 0.0, 1.0));
		gloss += 1.0;
	} else {
		if (on_plaza) {
			vec2 uv = p / 3.0;
			col = texture(plaza_d, uv).rgb * vec3(0.62, 0.6, 0.66) * (0.85 + 0.3 * n);
			nm = texture(plaza_n, uv).rgb;
			rough = 0.55;
			float ring = aa(abs(length(p) - 11.0) - 0.15) + aa(abs(length(p) - 6.5) - 0.1);
			col = mix(col, vec3(0.62, 0.6, 0.58), clamp(ring, 0.0, 1.0) * 0.7);
		} else {
			vec2 uv = p / 3.0;
			col = texture(pave_d, uv).rgb * vec3(0.5, 0.5, 0.54) * (0.8 + 0.4 * n);
			nm = texture(pave_n, uv).rgb;
			rough = texture(pave_r, uv).g;
			// 1.5 m slabs with sealed joints, each slab a touch different
			vec2 t = p / 1.5;
			vec2 f = abs(fract(t) - 0.5);
			float joint = aa(0.485 - max(f.x, f.y)) * (1.0 - smoothstep(0.03, 0.12, fw));
			col *= (0.92 + 0.14 * h21(floor(t))) * (1.0 - 0.55 * joint);
		}
		// the curb: a lighter granite edge where the sidewalk meets the street, and the yellow tactile pads at crossings
		float curb = aa(abs(cz - 5.15) - 0.15) * step(abs(p.x), 55.0) * (1.0 - inside);
		col = mix(col, vec3(0.42, 0.42, 0.44) * (0.85 + 0.3 * n), curb);
		float pad = step(abs(abs(p.x) - 16.0), 1.6) * step(5.35, cz) * step(cz, 6.1);
		col = mix(col, vec3(0.75, 0.6, 0.12) * (0.75 + 0.25 * step(0.5, fract(p.x * 5.0)) * step(0.5, fract(p.y * 5.0))), pad * 0.9);
		gloss = 0.5;
	}
	// rain: puddles where the ground dips, and every wet surface mirrors the neon round it
	float puddle = smoothstep(0.6, 0.72, vn(p * 0.28 + 13.0) * 0.7 + vn(p * 1.3) * 0.3) * min(gloss, 1.0) * (1.0 - inside);
	vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
	float fres = 0.04 + 0.96 * pow(1.0 - clamp(-V.y, 0.0, 1.0), 5.0);
	vec2 r = p + V.xz / max(-V.y, 0.08) * 3.0 + (nm.rg - 0.5) * 0.6;
	vec3 glow = mix(neon_a, neon_b, smoothstep(0.3, 0.7, vn(r * 0.05))) * smoothstep(0.45, 0.8, vn(r * 0.11 + 4.0));
	col = mix(col, col * 0.3, puddle);
	ALBEDO = col;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = mix(clamp(rough, 0.05, 1.0), 0.03, puddle);
	METALLIC = 0.1 * gloss;
	SPECULAR = 0.55;
	EMISSION = glow * fres * (0.18 * min(gloss, 1.0) + 1.0 * puddle) + glow * 0.06 * inside * fres;
}
"""

## the shop glass at street level: each 5 m shop is a real-looking room behind the glass (interior mapping: the view ray
## is traced into a box room — floor tiles, a ceiling of light strips, side walls and a back wall of stocked shelves —
## so it shifts with parallax as you move, like the shops in CoD's city maps), the glass reflects the street over it;
## above, the shop's lightbox sign band. Mullions, kick plate and sign frame are real geometry (see _storefronts).
const STORE := """
shader_type spatial;
render_mode cull_back;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 sign_col : source_color = vec3(1.0, 0.2, 0.75);
uniform float seed = 0.0;
uniform float len = 10.0;
uniform float tall = 4.0;
uniform float shop_w = 5.0;
uniform float depth = 4.5;
varying vec3 lp;
varying vec3 cam_l;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	lp = VERTEX;
	cam_l = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
vec3 shop_colour(float shop) {
	return vec3(h21(vec2(shop, seed + 2.0)), h21(vec2(shop, seed + 4.0)), h21(vec2(shop, seed + 6.0)));
}
void fragment() {
	float x = lp.x + len * 0.5;
	float y = lp.y + tall * 0.5;
	float glass_top = tall * 0.78;
	float shop = floor(x / shop_w);
	vec3 accent = mix(sign_col, shop_colour(shop), 0.55);
	vec3 lamp = mix(tint, vec3(1.0, 0.95, 0.88), 0.5) * (0.75 + 0.5 * h21(vec2(shop, seed)));
	vec3 em = vec3(0.0);
	vec3 alb = vec3(0.015);
	float rough = 0.05;
	if (y < glass_top) {
		// trace into the room behind this shop's glass
		vec3 d = normalize(lp - cam_l);
		float rx = x - shop * shop_w;
		float tx = d.x > 0.0 ? (shop_w - rx) / d.x : -rx / min(d.x, -1e-4);
		float ty = d.y > 0.0 ? (glass_top - y) / d.y : -y / min(d.y, -1e-4);
		float tz = depth / max(-d.z, 1e-4);
		float t = min(min(tx, ty), tz);
		vec3 h = vec3(rx + d.x * t, y + d.y * t, -d.z * t);   // x across, y up, z depth into the shop
		vec3 c;
		float kind = h21(vec2(shop, seed + 21.0));
		if (t == tz) {
			// the back wall: painted in the shop's colour, three or four shelves of stock lit from above
			c = mix(vec3(0.75), accent, 0.45) * 0.55;
			float shelf_y = fract(h.y / 0.55);
			float on_shelves = step(0.35, h.y) * step(h.y, 2.4) * step(0.3, h.x) * step(h.x, shop_w - 0.3);
			float board = step(shelf_y, 0.08);
			vec2 cell = vec2(floor(h.x / 0.22), floor(h.y / 0.55));
			float item = step(0.12, shelf_y) * step(shelf_y, 0.12 + 0.7 * h21(cell + shop)) * step(0.25, h21(cell * 1.7 + shop));
			vec3 goods = mix(accent, shop_colour(cell.x + cell.y * 7.0), 0.7);
			c = mix(c, vec3(0.08), board * on_shelves);
			c = mix(c, goods, item * on_shelves * (1.0 - board));
			// a lit display screen in some shops
			float screen = step(abs(h.x - shop_w * 0.5), 0.9) * step(abs(h.y - 2.75), 0.32) * step(0.5, kind);
			em += mix(accent, vec3(1.0), 0.3) * screen * 1.6;
		} else if (t == ty && d.y > 0.0) {
			// the ceiling: dark panels and bright strip lights running front to back
			c = vec3(0.06);
			float strip = step(abs(fract(h.x / 1.25) - 0.5), 0.05);
			em += lamp * strip * 2.2;
		} else {
			// a side wall: lighter, with an end rack of stock
			c = vec3(0.62, 0.6, 0.58) * 0.5;
			float rack = step(0.4, h.y) * step(h.y, 2.0) * step(1.0, h.z) * step(h.z, depth - 0.5) * step(0.12, fract(h.y / 0.5));
			vec2 cell2 = vec2(floor(h.z / 0.3), floor(h.y / 0.5));
			c = mix(c, mix(accent, shop_colour(cell2.x + 3.0 * cell2.y), 0.6), rack * step(0.35, h21(cell2 + shop + 5.0)));
		}
		// the floor where the ray ends low: polished tiles catching the strip lights
		if (t == ty && d.y < 0.0) {
			vec2 ft = h.xz / 0.6;
			c = mix(vec3(0.5, 0.48, 0.46), vec3(0.36, 0.35, 0.34), step(0.5, fract((floor(ft.x) + floor(ft.y)) * 0.5)));
			em += lamp * 0.18 * step(abs(fract(h.x / 1.25) - 0.5), 0.12);
		}
		// lit from the ceiling: brighter near the top and the front, a warm or cool cast per shop
		float light = (0.55 + 0.45 * clamp(h.y / glass_top, 0.0, 1.0)) * (1.0 - 0.35 * clamp(h.z / depth, 0.0, 1.0));
		em += c * lamp * light * 1.25;
		// the glass: a faint street reflection and a fresnel sheen, dark at the kick line below
		float fres = pow(1.0 - clamp(-d.z, 0.0, 1.0), 4.0);
		em *= 1.0 - 0.55 * fres;
		alb = vec3(0.02);
		rough = 0.04;
		em *= step(0.32, y);
	} else {
		// the sign band: a lightbox glowing in the shop's colour (the name is a Label3D over it)
		float v = (y - glass_top) / (tall - glass_top);
		float frame = 1.0 - step(0.08, v) * step(v, 0.92);
		em = mix(accent * 0.9, vec3(1.0), 0.12) * (1.0 - frame) * (0.8 + 0.2 * sin(v * 3.14159));
		alb = vec3(0.03);
		rough = 0.3;
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = 0.4;
	SPECULAR = 0.8;
	EMISSION = em;
}
"""

## striped canvas for the awnings: the stripes run out from the wall, a little sag shading and a scalloped dark edge
const AWNING := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 X = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	float u = dot(wp, X);
	float stripe = step(0.5, fract(u / 0.5));
	vec3 c = mix(a * 0.8, b, stripe);
	ALBEDO = c * (0.75 + 0.25 * UV.y);
	ROUGHNESS = 0.85;
	EMISSION = c * 0.12;
}
"""

static func build(view: Node) -> void:
	var arena: RefCounted = view.arena
	var world: Node3D = view.world
	var look: Dictionary = view.look
	var y0 := INF
	for r in arena.def.roofs:
		y0 = minf(y0, float(r.top))
	_ground(view, arena, world, look, y0)
	_storefronts(view, arena, world, look, y0)
	_street_life(view, arena, world, look, y0)
	_cars(view, arena, world, y0)
	_stairs(view, arena, world, y0)
	_props(view, arena, world, y0)
	_wall_kit(view, arena, world, y0)
	_holo_statues(view, arena, world, look)

static func _mat(code: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

static func _flat(c: Color, rough := 0.6, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

## a Poly Haven set's maps into a shader's <slot>_d / _n / _r uniforms (roughness is the arm map's green)
static func _tex(m: ShaderMaterial, slot: String, set: String) -> void:
	var dir := "res://textures/pbr/" + set
	for pair: Array in [["_d", "_diff.jpg"], ["_n", "_nor.jpg"], ["_r", "_arm.jpg"]]:
		if ResourceLoader.exists(dir + pair[1]):
			m.set_shader_parameter(slot + pair[0], load(dir + pair[1]))

## the street plan over the yard; the buildings' walled insides read from a small mask (1 = stone floor)
static func _ground(view: Node, arena: RefCounted, world: Node3D, look: Dictionary, y0: float) -> void:
	var yard: Dictionary = arena.def.roofs[0]
	for r in arena.def.roofs:
		if float(r.x1) - float(r.x0) > float(yard.x1) - float(yard.x0):
			yard = r
	var rect := Rect2(float(yard.x0), float(yard.z0), float(yard.x1) - float(yard.x0), float(yard.z1) - float(yard.z0))
	var img := Image.create(int(rect.size.x), int(rect.size.y), false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	for blk: Rect2 in buildings(arena):
		for x in range(int(blk.position.x - rect.position.x), int(blk.end.x - rect.position.x)):
			for z in range(int(blk.position.y - rect.position.y), int(blk.end.y - rect.position.y)):
				if x >= 0 and z >= 0 and x < img.get_width() and z < img.get_height():
					img.set_pixel(x, z, Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	var trim: Array = look.trim
	var m := _mat(GROUND, { "interiors": tex, "interiors_rect": Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y), "neon_a": trim[0], "neon_b": trim[1] })
	for slot: Array in [["asph", "asphalt_02"], ["pave", "concrete_floor_worn_001"], ["plaza", "brushed_concrete"], ["stone", "marble_tiles"]]:
		_tex(m, slot[0], slot[1])
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = rect.size
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(rect.get_center().x, y0 + 0.015, rect.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

## the buildings on the ground: the rings of tall walls (ledges at least 5 m) that stand on the yard, as rectangles
static func buildings(arena: RefCounted) -> Array[Rect2]:
	var y0 := INF
	for r in arena.def.roofs:
		y0 = minf(y0, float(r.top))
	var segs: Array = []
	for l in arena.def.ledges:
		if float(l.base) <= y0 and float(l.top) - y0 >= 5.0:
			segs.append(l)
	# group walls whose ends touch into rings, then take each ring's bounds
	var out: Array[Rect2] = []
	var used := {}
	for i in segs.size():
		if used.has(i):
			continue
		var r := Rect2(Vector2(float(segs[i].ax), float(segs[i].az)), Vector2.ZERO).expand(Vector2(float(segs[i].bx), float(segs[i].bz)))
		used[i] = true
		var grew := true
		while grew:
			grew = false
			for j in segs.size():
				if used.has(j):
					continue
				var a := Vector2(float(segs[j].ax), float(segs[j].az))
				var b := Vector2(float(segs[j].bx), float(segs[j].bz))
				if r.grow(4.5).has_point(a) or r.grow(4.5).has_point(b):
					r = r.expand(a).expand(b)
					used[j] = true
					grew = true
		if r.size.x > 4.0 and r.size.y > 3.0:
			out.append(r)
	return out

## storefront glass and a sign band on both faces of every building wall at street level, the shop's name in neon
static func _storefronts(view: Node, arena: RefCounted, world: Node3D, look: Dictionary, y0: float) -> void:
	var trim: Array = look.trim
	var k := 0
	var frames: Array = []
	var awnings: Array = []
	for l in arena.def.ledges:
		if float(l.base) > y0 or float(l.top) - y0 < 4.0:
			continue
		var wall_h := float(l.top) - y0
		var a := Vector3(float(l.ax), y0, float(l.az))
		var b := Vector3(float(l.bx), y0, float(l.bz))
		var len := a.distance_to(b)
		if len < 2.0:
			continue
		var along := (b - a).normalized()
		var nrm := Vector3(-along.z, 0, along.x)
		for side: float in [-1.0, 1.0]:
			k += 1
			var face := nrm * side
			var yaw := atan2(face.x, face.z)
			var tall := minf(4.1, wall_h - 0.3)
			var n := maxi(int(len / 5.0), 1)
			var shop_w := len / n
			var glass_top := tall * 0.78
			var m := _mat(STORE, { "tint": Color(1.0, 0.82, 0.58).lerp(trim[k % trim.size()], 0.25), "sign_col": trim[k % trim.size()], "seed": float(k) * 3.7, "len": len, "tall": tall, "shop_w": shop_w })
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(len, tall)
			mi.mesh = q
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(mi)
			mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5 + face * 0.17 + Vector3(0, tall * 0.5, 0))
			view.signs.append(mi)
			var fb := Basis(Vector3.UP, yaw)
			var out := face * 0.17
			# the shopfront's frame as real metal: a pilaster between shops, two mullions in each, the transom over the glass,
			# a kick plate, the sign box's top and bottom lips (it stands out of the wall like a lightbox)
			for i in n + 1:
				var p := a.lerp(b, float(i) / n) + out + Vector3(0, glass_top * 0.5, 0)
				frames.append(Transform3D(fb.scaled(Vector3(0.16, glass_top, 0.2)), p))
				if i < n:
					for j in [1, 2]:
						var pm := a.lerp(b, (i + j / 3.0) / n) + out + Vector3(0, glass_top * 0.5, 0)
						frames.append(Transform3D(fb.scaled(Vector3(0.05, glass_top, 0.09)), pm))
			var mid := (a + b) * 0.5 + out
			frames.append(Transform3D(fb.scaled(Vector3(len, 0.1, 0.16)), mid + Vector3(0, glass_top, 0)))
			frames.append(Transform3D(fb.scaled(Vector3(len, 0.32, 0.1)), mid + Vector3(0, 0.16, 0)))
			frames.append(Transform3D(fb.scaled(Vector3(len, 0.07, 0.34)), mid + Vector3(0, tall - 0.03, 0) + face * 0.12))
			frames.append(Transform3D(fb.scaled(Vector3(len, 0.07, 0.34)), mid + Vector3(0, glass_top + 0.08, 0) + face * 0.12))
			# the names along the sign band, and a canvas awning over every other shop's glass
			for s in n:
				var t := (s + 0.5) / n
				var lab := Label3D.new()
				lab.text = SHOPS[(k * 5 + s) % SHOPS.size()]
				lab.font_size = 64
				lab.pixel_size = 0.0072
				lab.modulate = Color(1, 1, 1) * 1.6
				lab.outline_size = 12
				lab.outline_modulate = (trim[(k + s) % trim.size()] as Color)
				lab.shaded = false
				lab.double_sided = false
				world.add_child(lab)
				lab.global_transform = Transform3D(fb, a.lerp(b, t) + face * 0.32 + Vector3(0, glass_top + (tall - glass_top) * 0.5 + 0.03, 0))
				view.signs.append(lab)
				if (k + s) % 2 == 0 and shop_w > 3.0:
					var aw := a.lerp(b, t) + face * (0.17 + 0.6) + Vector3(0, glass_top - 0.22, 0)
					awnings.append(Transform3D(fb * Basis(Vector3.RIGHT, 0.55).scaled(Vector3(shop_w - 0.5, 0.04, 1.3)), aw))
	var frame_m := _flat(Color(0.13, 0.135, 0.15), 0.32, 0.9)
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	_mm(world, unit, frame_m, frames)
	var aw_m := _mat(AWNING, { "a": trim[0], "b": Color(0.92, 0.9, 0.86) })
	_mm(world, unit, aw_m, awnings)

## lamps along the street and avenues with real light pools, palms in planters on the sidewalks, benches, holo ad columns
static func _street_life(view: Node, arena: RefCounted, world: Node3D, look: Dictionary, y0: float) -> void:
	var trim: Array = look.trim
	var blocks := buildings(arena)
	var spots: Array[Vector3] = []
	var lamp_at: Array[Vector3] = []
	for x in range(-48, 49, 12):
		for side: float in [-1.0, 1.0]:
			lamp_at.append(Vector3(float(x) + (3.0 if side > 0 else -3.0), y0, side * 5.6))
	for z in range(-36, 37, 12):
		for side2: float in [-1.0, 1.0]:
			lamp_at.append(Vector3(side2 * 29.4, y0, float(z)))
	# only where nothing solid stands and inside no building
	var free := func(p: Vector3, r: float) -> bool:
		for blk: Rect2 in blocks:
			if blk.grow(r).has_point(Vector2(p.x, p.z)):
				return false
		for c in arena.def.cover:
			if absf(p.x - float(c.x)) < float(c.w) * 0.5 + r and absf(p.z - float(c.z)) < float(c.d) * 0.5 + r:
				return false
		for w in arena.def.walks:
			var q: Rect2 = arena._walk_rect(w)
			if q.grow(r).has_point(Vector2(p.x, p.z)):
				return false
		return absf(arena.surface_at(p.x, p.z) - y0) < 0.05
	var poles: Array = []
	var heads: Array = []
	var lit := 0
	for p: Vector3 in lamp_at:
		if not free.call(p, 0.6):
			continue
		var out := Vector3(0, 0, -signf(p.z)) if absf(p.z) < 7.0 else Vector3(-signf(p.x), 0, 0)
		poles.append(Transform3D(Basis(), p + Vector3(0, 3.0, 0)))
		heads.append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + out * 0.9 + Vector3(0, 5.9, 0)))
		if lit % 2 == 0:
			var o := OmniLight3D.new()
			o.position = p + out * 1.2 + Vector3(0, 5.4, 0)
			o.light_color = Color(1.0, 0.78, 0.55) if lit % 4 == 0 else (trim[(lit / 2) % trim.size()] as Color).lerp(Color.WHITE, 0.3)
			o.light_energy = 2.2
			o.omni_range = 11.0
			o.shadow_enabled = false
			world.add_child(o)
		lit += 1
	_mm(world, _cyl(0.09, 6.0), _flat(Color(0.12, 0.12, 0.14), 0.4, 0.8), poles)
	var head := BoxMesh.new()
	head.size = Vector3(0.35, 0.16, 1.9)
	var head_m := _flat(Color(1.0, 0.9, 0.75), 0.3, 0.0, 4.0)
	view.signs.append(_mm(world, head, head_m, heads))
	# palms in round planters along the sidewalks and round the plaza
	var palm_spots: Array[Vector3] = []
	for x2 in [-44.0, -24.0, 24.0, 44.0]:
		for s3: float in [-1.0, 1.0]:
			palm_spots.append(Vector3(x2, y0, s3 * 7.6))
	for a in 8:
		var ang := TAU * (a + 0.5) / 8.0
		palm_spots.append(Vector3(cos(ang) * 12.6, y0, sin(ang) * 12.6))
	var palms: Array = []
	var planters: Array = []
	for p2: Vector3 in palm_spots:
		if not free.call(p2, 1.0):
			continue
		palms.append(Transform3D(Basis(Vector3.UP, p2.x * 0.37), p2 + Vector3(0, 0.55, 0)))
		planters.append(Transform3D(Basis(), p2 + Vector3(0, 0.28, 0)))
	var pl_m: Material = Materials.pbr("concrete_wall_008", Color(0.55, 0.55, 0.6), 1.5) if Materials.has("concrete_wall_008") else _flat(Color(0.22, 0.22, 0.25), 0.7)
	_mm(world, _cyl(0.85, 0.55, 0.95), pl_m, planters)
	# dark soil and a rim of mulch in each, under the palm
	_mm(world, _cyl(0.8, 0.04), _flat(Color(0.06, 0.045, 0.03), 0.95), planters.map(func(t: Transform3D) -> Transform3D: return t.translated(Vector3(0, 0.27, 0))))
	_glb_mm(world, PALM, palms, 7.5)
	# benches facing the street, holo ad columns at the plaza corners
	var benches: Array = []
	for x3 in [-36.0, -8.0, 8.0, 36.0]:
		for s4: float in [-1.0, 1.0]:
			var bp := Vector3(x3, y0, s4 * 7.2)
			if free.call(bp, 1.2):
				benches.append(Transform3D(Basis(Vector3.UP, 0.0 if s4 < 0 else PI), bp + Vector3(0, 0.45, 0)))
	var seat := PH % ["modular_street_seating", "modular_street_seating"]
	if ResourceLoader.exists(seat):
		for t: Transform3D in benches:
			_place(world, seat, t.origin - Vector3(0, 0.45, 0), t.basis.get_euler().y, 0.0, Vector2(2.4, 0.0))
	else:
		var bench := BoxMesh.new()
		bench.size = Vector3(2.0, 0.12, 0.55)
		_mm(world, bench, _flat(Color(0.35, 0.22, 0.14), 0.5), benches)
	var holos: Array = []
	for c2 in [Vector3(-13.0, y0, -13.0), Vector3(13.0, y0, 13.0), Vector3(-13.0, y0, 13.0), Vector3(13.0, y0, -13.0)]:
		if free.call(c2, 0.8):
			holos.append(c2)
	for h in holos.size():
		var hp: Vector3 = holos[h]
		var col: Color = trim[h % trim.size()]
		var base := MeshInstance3D.new()
		base.mesh = _cyl(0.5, 0.4)
		base.material_override = _flat(Color(0.1, 0.1, 0.12), 0.3, 0.7)
		base.position = hp + Vector3(0, 0.2, 0)
		world.add_child(base)
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.45
		cm.height = 3.6
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		var bm := _flat(col, 0.2, 0.0, 2.4)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color.a = 0.35
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.position = hp + Vector3(0, 2.2, 0)
		world.add_child(beam)
		view.signs.append(beam)
		var lab := Label3D.new()
		lab.text = ["NOVA OPTICS", "PULSE ARCADE", "KAIJU RAMEN", "SYNTH BAR"][h % 4]
		lab.font_size = 56
		lab.pixel_size = 0.006
		lab.modulate = col * 1.8
		lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lab.shaded = false
		lab.position = hp + Vector3(0, 2.4, 0)
		world.add_child(lab)
		view.signs.append(lab)

## a scanning hologram wall (the plaza's holo barriers): see-through, bright edges, moving scan lines, a hex grid
const HOLO := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(0.2, 0.85, 1.0);
varying vec3 lp;
varying vec3 wp;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float u = wp.x + wp.z;
	vec2 g = vec2(u * 2.2, wp.y * 2.5);
	vec2 hx = abs(fract(g + vec2(0.5 * floor(g.y), 0.0)) - 0.5);
	float cell = smoothstep(0.42, 0.48, max(hx.x, hx.y));
	float scan = smoothstep(0.9, 1.0, fract(wp.y * 0.8 - TIME * 0.6)) + 0.4 * smoothstep(0.96, 1.0, fract(wp.y * 6.0 + TIME * 2.0));
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = col * (0.08 + 0.35 * cell + 0.6 * scan + 0.5 * fres);
	ALPHA = 1.0;
}
"""

static func holo_wall(c: Color) -> ShaderMaterial:
	return _mat(HOLO, { "col": c })

## the solid street furniture from the data (bins, hydrants, utility boxes, payphones) as real CC0 models, fitted to
## their box and turned to face the nearer street; manhole covers in the road
static func _props(view: Node, arena: RefCounted, world: Node3D, y0: float) -> void:
	for c in arena.def.cover:
		var kind := String(c.kind)
		if not PROP.has(kind):
			continue
		var path := PH % [PROP[kind], PROP[kind]]
		if not ResourceLoader.exists(path):
			continue
		var top: float = arena.surface_at(float(c.x), float(c.z))
		var face_z := -signf(float(c.z)) if absf(float(c.z)) < 20.0 else 0.0
		var yaw := 0.0 if face_z >= 0.0 else PI
		_place(world, path, Vector3(float(c.x), top, float(c.z)), yaw, float(c.h), Vector2(float(c.w), float(c.d)))
	var cover_path := PH % ["water_manhole_cover", "water_manhole_cover"]
	if ResourceLoader.exists(cover_path):
		for x in [-40.0, -12.0, 22.0, 46.0]:
			for s: float in [-1.0, 1.0]:
				_place(world, cover_path, Vector3(x * s, y0 + 0.02, 2.5 * s), 0.0, 0.0, Vector2(0.9, 0.9))

## a model at a spot: scaled so it is `h` tall (or `fit` wide when h is 0), its foot on the spot, turned by `yaw`
static func _place(world: Node3D, path: String, at: Vector3, yaw: float, h: float, fit: Vector2) -> Node3D:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	world.add_child(holder)
	holder.add_child(model)
	var bb := _aabb(model)
	var s := h / maxf(bb.size.y, 0.01) if h > 0.0 else maxf(fit.x, fit.y) / maxf(maxf(bb.size.x, bb.size.z), 0.01)
	model.scale = Vector3.ONE * s
	model.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s)
	holder.rotation.y = yaw
	holder.position = at
	return holder

## what hangs on a city wall above head height: air-con units and security cameras on the buildings' outer faces
## (decor only, out of reach, nothing to collide with), each wall's own share by its length
static func _wall_kit(view: Node, arena: RefCounted, world: Node3D, y0: float) -> void:
	var ac := PH % ["exterior_aircon_unit", "exterior_aircon_unit"]
	var cam := PH % ["security_camera_01", "security_camera_01"]
	var k := 0
	for l in arena.def.ledges:
		if float(l.base) > y0 or float(l.top) - y0 < 5.0:
			continue
		var a := Vector3(float(l.ax), y0, float(l.az))
		var b := Vector3(float(l.bx), y0, float(l.bz))
		var len := a.distance_to(b)
		if len < 6.0:
			continue
		var along := (b - a).normalized()
		var nrm := Vector3(-along.z, 0, along.x)
		# the outer face is the one turned away from the building's middle
		var mid := (a + b) * 0.5
		var centre := Vector3.ZERO
		for blk: Rect2 in buildings(arena):
			if blk.grow(1.0).has_point(Vector2(mid.x, mid.z)):
				centre = Vector3(blk.get_center().x, y0, blk.get_center().y)
		var out := nrm if nrm.dot(mid - centre) > 0.0 else -nrm
		var yaw := atan2(out.x, out.z)
		var top := float(l.top)
		var n := int(len / 9.0)
		for i in n:
			k += 1
			var p := a.lerp(b, (i + 0.5) / n) + out * 0.55
			if ResourceLoader.exists(ac) and k % 3 != 0:
				_place(world, ac, Vector3(p.x, minf(y0 + 4.45, top - 1.0), p.z), yaw, 0.8, Vector2.ZERO)
		if ResourceLoader.exists(cam):
			for end: Vector3 in [a, b]:
				var cp := end + (mid - end).normalized() * 0.6 + out * 0.35
				_place(world, cam, Vector3(cp.x, minf(y0 + 4.3, top - 0.4), cp.z), yaw, 0.35, Vector2.ZERO)

## the plaza's holo statue: a polished stone plinth, a slowly turning hologram figure above it (in the cover's box)
static func _holo_statues(view: Node, arena: RefCounted, world: Node3D, look: Dictionary) -> void:
	var k := 0
	for c in arena.def.cover:
		if String(c.kind) != "monolith":
			continue
		var top: float = arena.surface_at(float(c.x), float(c.z))
		var w := float(c.w)
		var h := float(c.h)
		var at := Vector3(float(c.x), top, float(c.z))
		var stone := Materials.pbr("marble_01", Color(0.35, 0.33, 0.36), 1.5, 0.4) if Materials.has("marble_01") else _flat(Color(0.1, 0.1, 0.12), 0.2, 0.3)
		var plinth := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(w, 1.0, float(c.d))
		plinth.mesh = pm
		plinth.material_override = stone
		plinth.position = at + Vector3(0, 0.5, 0)
		world.add_child(plinth)
		var col: Color = look.trim[k % (look.trim as Array).size()]
		k += 1
		# a glowing lip round the plinth top and the emitter disc
		var lip := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(w + 0.06, 0.06, float(c.d) + 0.06)
		lip.mesh = lm
		lip.material_override = _flat(col, 0.3, 0.0, 3.5)
		lip.position = at + Vector3(0, 1.0, 0)
		world.add_child(lip)
		view.signs.append(lip)
		var fig_path := "res://models/city/%s.glb" % ("woman" if k % 2 == 0 else "man")
		if ResourceLoader.exists(fig_path):
			var fig := _place(world, fig_path, at + Vector3(0, 1.05, 0), float(c.z) * 0.3, h - 1.15, Vector2.ZERO)
			var hm := holo_wall(col)
			for mi: MeshInstance3D in fig.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = hm
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.signs.append(fig)
			var spin := fig.create_tween().set_loops()
			spin.tween_property(fig, "rotation:y", fig.rotation.y + TAU, 14.0).from(fig.rotation.y)
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = w * 0.42
		cm.bottom_radius = w * 0.3
		cm.height = h - 1.0
		cm.cap_top = false
		cm.cap_bottom = false
		beam.mesh = cm
		beam.material_override = holo_wall(col * 0.35)
		beam.position = at + Vector3(0, 1.0 + (h - 1.0) * 0.5, 0)
		world.add_child(beam)
		view.signs.append(beam)

## every stair, escalator and ramp as one: treads on a steel stringer, a solid side panel down to the ground, a glass
## balustrade with a steel handrail on each side (the bare arena drew a dark grate slab)
static func _stairs(view: Node, arena: RefCounted, world: Node3D, y0: float) -> void:
	var treads: Array = []
	var panels: Array = []
	var glass: Array = []
	var rails: Array = []
	for w in arena.def.walks:
		var lo := float(w.top)
		var hi := float(w.topB)
		var rise := hi - lo
		var q: Rect2 = arena._walk_rect(w)
		var along_x := String(w.along) == "x"
		var run := q.size.x if along_x else q.size.y
		var width := q.size.y if along_x else q.size.x
		var dir := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
		var side := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
		var start := Vector3(q.position.x, 0, q.get_center().y) if along_x else Vector3(q.get_center().x, 0, q.position.y)
		var yaw := atan2(dir.x, dir.z)
		if absf(rise) > 0.2:
			# a tread every 0.3 m of run, at the walk's height there
			var n := int(run / 0.3)
			for i in n:
				var t := (i + 0.5) / n
				var p := start + dir * (run * t) + Vector3(0, lo + rise * t - 0.06, 0)
				treads.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(width, 0.12, 0.3)), p))
		# the side panels from the walk down to the floor under it, both sides (solid under a ramp, as the arena is)
		var under := y0
		for sgn: float in [-1.0, 1.0]:
			var mid := start + dir * (run * 0.5) + side * (sgn * width * 0.5)
			var top_mid := (lo + hi) * 0.5
			var ph := maxf(top_mid - under, 0.3)
			var pb := Basis(Vector3.UP, yaw)
			if absf(rise) > 0.01:
				pb = pb * Basis(Vector3.RIGHT, -atan2(rise, run))
			panels.append(Transform3D(pb.scaled(Vector3(0.12, 0.6, run * 1.0)), mid + Vector3(0, top_mid - 0.3, 0)))
			if w.rails:
				glass.append(Transform3D(pb.scaled(Vector3(0.04, 1.0, run)), mid + Vector3(0, top_mid + 0.5, 0)))
				rails.append(Transform3D(pb.scaled(Vector3(0.07, 0.07, run)), mid + Vector3(0, top_mid + 1.02, 0)))
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	_mm(world, unit, _flat(Color(0.55, 0.56, 0.6), 0.35, 0.85), treads)
	_mm(world, unit, _flat(Color(0.1, 0.1, 0.12), 0.3, 0.6), panels)
	var gm := _flat(Color(0.6, 0.8, 1.0), 0.05, 0.2)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color.a = 0.22
	_mm(world, unit, gm, glass)
	_mm(world, unit, _flat(Color(0.85, 0.86, 0.9), 0.15, 1.0), rails)

## the `car` cover drawn as a parked fleet car (the box stays the solid; nothing of it is drawn)
static func _cars(view: Node, arena: RefCounted, world: Node3D, y0: float) -> void:
	var k := 0
	for c in arena.def.cover:
		if String(c.kind) != "car":
			continue
		var top: float = arena.surface_at(float(c.x), float(c.z))
		var long_z := float(c.d) > float(c.w)
		var path: String = VAN if maxf(float(c.w), float(c.d)) > 5.0 else CARS[k % CARS.size()]
		k += 1
		if not ResourceLoader.exists(path):
			continue
		var car := (load(path) as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		world.add_child(holder)
		holder.add_child(car)
		var bb := _aabb(car)
		var length := maxf(float(c.w), float(c.d))
		var s := length / maxf(maxf(bb.size.x, bb.size.z), 0.01)
		car.scale = Vector3.ONE * s
		car.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s)
		# the model's long axis is z; turn it to lie along the box
		var model_long_z := bb.size.z >= bb.size.x
		holder.rotation.y = (0.0 if model_long_z == long_z else PI * 0.5) + (PI if (k % 2) == 0 else 0.0)
		holder.position = Vector3(float(c.x), top, float(c.z))

static func _aabb(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var up := mi.get_parent()
		while up != n and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var a: AABB = xf * mi.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return bb

static func _cyl(r: float, h: float, r_top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r_top < 0.0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	return c

static func _mm(world: Node3D, mesh: Mesh, mat: Material, xfs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	world.add_child(mi)
	return mi

## a GLB many times: each of its meshes as one MultiMesh, scaled to `fit` metres tall
static func _glb_mm(world: Node3D, path: String, xfs: Array, fit: float) -> void:
	if xfs.is_empty() or not ResourceLoader.exists(path):
		return
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var bb := _aabb(root)
	var s := fit / maxf(bb.size.y, 0.01)
	var base := Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s))
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var up := mi.get_parent()
		while up != root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var rows: Array = []
		for t: Transform3D in xfs:
			rows.append(t * base * xf)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = rows.size()
		for i in rows.size():
			mm.set_instance_transform(i, rows[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if mi.material_override:
			mmi.material_override = mi.material_override
		world.add_child(mmi)
	root.free()
