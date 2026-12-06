extends RefCounted
## The Grand Casino's gaming floor as a Las Vegas casino (owner, Dec 3: "i want my casino to look like las Vegas"; Dec 4:
## "compare my casino to las vegas and GTA V casino and fix the difference because what you created looks cheap").
## What made the first pass cheap, and what this one does instead (references: the Wynn and Bellagio floors, the
## Diamond in GTA Online):
##  - the floor: polished ivory marble (marble_01, mirror-glossy, reflection probes) with black and gold inlay, and
##    small-scale art-deco carpet (teal, gold fans, ivory pinlines, a woven normal) only where the games stand —
##    not a cartoon flower carpet under matte stone
##  - the light: a dark lacquered coffered ceiling with gold trim and pin downlights; the light comes in pools from
##    chandeliers, a pendant over every table and the machines themselves — not a ceiling glowing end to end
##  - one palette: ivory, teal, gold, walnut, black lacquer (GTA's Diamond keeps to one); the slots' colour lives in
##    their screens and a thin LED edge, not in pink boxes
##  - real shapes: sculpted slot cabinets (a curved portrait screen, a sloped deck, a topper) in black lacquer with
##    chrome sides; kidney tables with padded leather rails, printed felt and armchairs; Poly Haven bar stools,
##    armchairs, pendant lamps, plants (CC0, models/ph)
##  - small signs: gold on black glass plaques, not glowing billboards
##  - things to look at: a showroom car turning on a lit podium by the doors (GTA has one), lounges, plants
## The rotunda (painted-sky dome, the round onyx bar), the sportsbook, the high-limit salon and the cashier stay,
## restyled. Every slot part is a MultiMesh per bank; all screens share SCREEN (INSTANCE_CUSTOM = seed, theme, mode).
## Original names only (Dec 2 rule).

const W := 70.0
const L := 80.0
const CEIL := 7.0
const DOME_C := Vector3(0, 0, -2)
const DOME_R := 12.0
const GOLD := Color(0.93, 0.72, 0.36)
const TEAL := Color(0.03, 0.3, 0.33)
const IVORY := Color(0.93, 0.89, 0.82)
const THEMES := [
	["DRAGON EMBER", Color(1.0, 0.32, 0.1)],
	["BLUE DIAMOND DELUXE", Color(0.25, 0.6, 1.0)],
	["JADE TEMPLE", Color(0.2, 0.9, 0.55)],
	["VELVET PEARL", Color(0.7, 0.4, 1.0)],
	["SEVENS INFERNO", Color(1.0, 0.68, 0.2)],
	["LOTUS LANTERNS", Color(1.0, 0.42, 0.55)],
]
const PH := "res://models/ph/"
const PBR := "res://textures/pbr/"

## the live progressive meters: [Label3D, value, rate per second]
static var meters: Array = []
## where people sit, stand and work: [position, heading, clip, staff role or "", model or ""]
static var _spots: Array = []
## the showroom car's turntable (turned in step)
static var _turntable: Node3D

static func build(c: Control) -> void:
	meters.clear()
	_spots.clear()
	_mats.clear()
	_floor(c)
	_ceiling(c)
	_walls(c)
	_dome(c)
	_lights(c)
	_probes(c)
	for b: Array in _slot_layout():
		_slot_bank(c, b[0], b[1], b[2], b[3])
	_carousel(c, Vector3(-8.5, 0, 21.0), 4)
	_carousel(c, Vector3(-8.5, 0, -21.0), 1)
	_pits(c)
	_bar(c, DOME_C)
	_sportsbook(c)
	_high_limit(c)
	_cashier(c)
	_columns(c)
	_showroom(c, Vector3(9.5, 0, 34.0))
	_decor(c)
	_people(c)

# --------------------------------------------------------------------------------------------- materials
static func _sh(c: Control, code: String, params := {}) -> ShaderMaterial:
	return c._shader(code, params)

static func _tex(name: String) -> Texture2D:
	var p := PBR + name + ".jpg"
	return load(p) if ResourceLoader.exists(p) else null

const WORLD_VARY := "varying vec3 wp;\nvarying vec3 wn;\nvoid vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }\n"
const NOISE := """
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
"""

static var _mats := {}
static func _mat(c: Control, key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"screen": m = _sh(c, SCREEN)
		"led": m = _sh(c, "shader_type spatial;\nrender_mode shadows_disabled;\nvoid fragment() { ALBEDO = COLOR.rgb * 0.15; EMISSION = COLOR.rgb * 0.8; ROUGHNESS = 0.3; }")
		"lacquer": m = c.flat(Color(0.018, 0.016, 0.02), 0.1, 0.25)
		"chrome": m = c.flat(Color(0.86, 0.86, 0.88), 0.08, 1.0)
		"gold": m = c.flat(GOLD, 0.2, 1.0)
		"gold_glow": m = c.flat(GOLD, 0.25, 1.0, 0.35)
		"walnut":
			var w := StandardMaterial3D.new()
			w.albedo_texture = _tex("wood_floor_diff")
			w.albedo_color = Color(0.62, 0.42, 0.3)
			w.normal_enabled = true
			w.normal_texture = _tex("wood_floor_nor")
			w.roughness = 0.32
			w.uv1_triplanar = true
			w.uv1_scale = Vector3(0.6, 0.6, 0.6)
			m = w
		"leather":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(0.05, 0.035, 0.03)
			l.normal_enabled = true
			l.normal_texture = _tex("leather_red_02_nor")
			l.roughness = 0.42
			l.uv1_triplanar = true
			l.uv1_scale = Vector3(3, 3, 3)
			m = l
		"black_glass": m = c.flat(Color(0.01, 0.01, 0.012), 0.04, 0.4)
		"felt":
			m = _sh(c, """
shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	// a blackjack layout printed in gold on deep teal felt: two arcs, the betting circles, the insurance band
	vec2 q = lp.xz / vec2(1.5, 0.95);
	float r = length(q);
	float a = atan(q.y, q.x);
	vec3 col = vec3(0.02, 0.2, 0.22) * (0.9 + 0.1 * fract(sin(dot(floor(lp.xz * 300.0), vec2(12.9, 78.2))) * 43758.5));
	float arc = smoothstep(0.012, 0.0, abs(r - 0.58)) + smoothstep(0.012, 0.0, abs(r - 0.42));
	float band = step(0.43, r) * step(r, 0.57) * 0.18;
	vec2 cp = vec2(cos(a), sin(a)) * 0.78;
	float seat = floor(clamp(a / 3.14159 * 6.0, 0.0, 5.99));
	vec2 sc = vec2(cos((seat + 0.5) / 6.0 * 3.14159), sin((seat + 0.5) / 6.0 * 3.14159)) * 0.78;
	float circle = smoothstep(0.012, 0.0, abs(length((q - sc) * vec2(1.0, 1.0)) - 0.07)) * step(0.0, q.y);
	float gold = clamp(arc + circle, 0.0, 1.0) * step(0.0, q.y);
	col = mix(col, vec3(0.06, 0.3, 0.32), band * step(0.0, q.y));
	col = mix(col, vec3(0.9, 0.7, 0.35), gold);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.4, gold);
	METALLIC = gold * 0.6;
}
""")
	_mats[key] = m
	return m

# --------------------------------------------------------------------------------------------- the floor
## ivory marble everywhere people walk (path_d < 0: the racetrack loop, the entry aisle and spoke, the rotunda), deco
## carpet where the games stand; black and gold inlay at the marble's edges; a black-and-gold rosette in the rotunda
static func _floor(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\n" + WORLD_VARY + NOISE + """
uniform sampler2D marble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D marble_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec2 rot_c = vec2(0.0, -2.0);
uniform float rot_r = 12.6;
const vec3 lamp[8] = vec3[](vec3(0.0, 6.2, 33.0), vec3(0.0, 6.2, 25.0), vec3(0.0, 6.2, 17.0), vec3(-16.5, 6.2, 0.0),
	vec3(-16.5, 6.2, -12.0), vec3(-16.5, 6.2, 12.0), vec3(0.0, 13.0, -2.0), vec3(31.0, 6.2, 22.0));
const float lamp_r[8] = float[](1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.5, 1.0);
float sd_rr(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float path_d(vec2 p) {
	float loop = abs(sd_rr(p, vec2(24.0, 27.0), 6.0)) - 2.0;
	float entry = sd_rr(p - vec2(0.0, 34.0), vec2(2.6, 7.0), 0.0);
	float spoke = sd_rr(p - vec2(0.0, 19.0), vec2(2.6, 8.5), 0.0);
	float lobby = sd_rr(p - vec2(9.5, 34.0), vec2(5.0, 5.0), 1.0);   // the showroom podium's apron
	float rot = length(p - rot_c) - rot_r;
	return min(min(min(loop, entry), min(spoke, rot)), lobby);
}
vec3 carpet(vec2 p) {
	// art deco: rows of gold fans (scallops) on deep teal, ivory pinlines between, a darker teal field
	vec2 t = p / 0.5;
	vec2 cell = vec2(fract(t.x + 0.5 * mod(floor(t.y), 2.0)), fract(t.y));
	vec2 o = cell - vec2(0.5, 0.0);
	float r = length(o);
	float fan = step(r, 0.5) * step(0.0, o.y);
	float rings = smoothstep(0.035, 0.0, abs(fract(r * 5.0) - 0.5) - 0.38) * fan;
	float ray = smoothstep(0.04, 0.0, abs(sin(atan(o.y, o.x) * 7.0)) * r - 0.006) * fan * step(0.12, r);
	float edge = smoothstep(0.02, 0.0, abs(r - 0.5)) * step(0.0, o.y);
	vec3 col = vec3(0.012, 0.13, 0.15);
	col = mix(col, vec3(0.02, 0.2, 0.22), fan);
	col = mix(col, vec3(0.62, 0.45, 0.2), max(rings, ray) * 0.55);
	col = mix(col, vec3(0.7, 0.62, 0.5), edge * 0.6);
	col *= 0.88 + 0.2 * vn(p * 70.0);
	float fw = length(fwidth(p)) / 0.5;
	return mix(col, vec3(0.09, 0.13, 0.12), smoothstep(0.12, 0.45, fw));
}
void fragment() {
	vec2 p = wp.xz;
	float d = path_d(p);
	float m = step(d, 0.0);
	// marble in 1.2 m slabs, each slab its own patch of the stone so the veins don't repeat
	vec2 slab = floor(p / 2.4);
	vec2 off = vec2(h2(slab), h2(slab + 7.0));
	vec2 muv = fract(p / 2.4) * 0.6 + off * 0.4;
	vec3 mb = mix(texture(marble, muv).rgb, vec3(0.93, 0.9, 0.85), 0.35) * vec3(1.03, 1.0, 0.95);
	vec2 jf = fract(p / 2.4);
	float joint = smoothstep(0.002, 0.0, min(min(jf.x, 1.0 - jf.x), min(jf.y, 1.0 - jf.y))) * (1.0 - smoothstep(0.003, 0.01, length(fwidth(p)) / 2.4));
	mb = mix(mb, vec3(0.55, 0.5, 0.45), joint * 0.5);
	float b1 = smoothstep(0.015, 0.0, abs(d + 0.16) - 0.035);
	float b2 = smoothstep(0.015, 0.0, abs(d + 0.4) - 0.14);
	float b3 = smoothstep(0.015, 0.0, abs(d + 0.68) - 0.025);
	vec3 col = mix(carpet(p), mb, m);
	col = mix(col, vec3(0.02, 0.02, 0.022), b2 * m);
	col = mix(col, vec3(0.92, 0.7, 0.34), max(b1, b3) * m);
	// the rotunda rosette: a black ring, gold rays, an inner gold ring
	vec2 q = p - rot_c;
	float qa = atan(q.y, q.x), qr = length(q);
	float ringb = step(9.6, qr) * step(qr, 11.4);
	float ray = smoothstep(0.03, 0.0, abs(sin(qa * 24.0)) * qr - 0.05) * ringb;
	float gr = smoothstep(0.02, 0.0, abs(qr - 9.5) - 0.04) + smoothstep(0.02, 0.0, abs(qr - 11.5) - 0.04);
	col = mix(col, vec3(0.06, 0.05, 0.045), ringb * 0.6 * m);
	col = mix(col, vec3(0.92, 0.7, 0.34), clamp(ray + gr, 0.0, 1.0) * m);
	float metal = clamp(max(b1, b3) + ray + gr, 0.0, 1.0) * m;
	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.07 + 0.08 * joint, m);
	METALLIC = metal * 0.85;
	SPECULAR = mix(0.15, 0.75, m);
	vec3 nm = texture(marble_n, muv).rgb;
	vec3 nc = texture(weave_n, p / 0.45).rgb;
	NORMAL_MAP = mix(nc, mix(nm, vec3(0.5, 0.5, 1.0), 0.6), m);
	vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 R = vec3(V.x, -V.y, V.z);
	float tc = (6.95 - wp.y) / max(R.y, 0.03);
	vec3 hit = wp + R * tc;
	float blur = 0.06 + tc * 0.006;
	vec2 dq = (fract(hit.xz / 4.0 + 0.5) - 0.5) * 4.0;
	float spots = exp(-dot(dq, dq) / (blur * blur)) * step(12.4, length(hit.xz - rot_c));
	float lamps = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 L = lamp[i];
		vec3 to = L - wp;
		float a = dot(R, normalize(to));
		lamps += smoothstep(0.9975 - 0.002 * lamp_r[i], 0.99995, a) * 0.6;
	}
	float dome = smoothstep(0.0, 4.0, 12.4 - length(hit.xz - rot_c)) * 0.25;
	float fres = 0.08 + 0.92 * pow(1.0 - clamp(-V.y, 0.0, 1.0), 4.0);
	EMISSION = m * (1.0 - b2) * fres * (vec3(1.0, 0.9, 0.75) * spots * 1.2 + vec3(1.0, 0.85, 0.62) * lamps * 2.2 + vec3(0.9, 0.7, 0.5) * dome);
}
""", { "marble": _tex("marble_01_diff"), "marble_n": _tex("marble_01_nor"), "weave_n": _tex("quatrefoil_jacquard_fabric_nor") })
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, L)
	fl.mesh = pm
	fl.material_override = m
	c.world.add_child(fl)

## the ceiling: dark lacquered coffers in gold frames, a thin warm cove inside each, a pin downlight at every crossing;
## the rotunda is cut out of it
static func _ceiling(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\nrender_mode cull_disabled;\n" + WORLD_VARY + """
uniform vec2 hole = vec2(0.0, -2.0);
uniform float hole_r = 12.4;
void fragment() {
	vec2 p = wp.xz;
	if (length(p - hole) < hole_r) discard;
	vec2 g = p / 4.0;
	vec2 f = fract(g) - 0.5;
	float e = max(abs(f.x), abs(f.y));
	float beam = smoothstep(0.43, 0.45, e);
	float far = smoothstep(0.02, 0.08, length(fwidth(g)));
	float trim = smoothstep(0.005, 0.0, abs(e - 0.4)) * (1.0 - far * 0.8);
	float cove = smoothstep(0.04, 0.0, abs(e - 0.36)) * (1.0 - trim);
	vec3 col = vec3(0.07, 0.045, 0.03);
	col = mix(col, vec3(0.13, 0.085, 0.055), beam);
	col = mix(col, vec3(0.55, 0.4, 0.2), trim);
	vec2 q = (fract(g + 0.5) - 0.5) * 4.0;
	float dl = smoothstep(0.08, 0.05, length(q));
	ALBEDO = col;
	ROUGHNESS = mix(0.5, 0.3, trim);
	METALLIC = trim * 0.9;
	EMISSION = vec3(1.0, 0.7, 0.4) * cove * 0.3 + vec3(1.0, 0.9, 0.75) * dl * 9.0;
}
""")
	var ce := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, L)
	ce.mesh = pm
	ce.material_override = m
	ce.position = Vector3(0, CEIL, 0)
	ce.rotation.x = PI
	ce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.world.add_child(ce)

## walls: walnut panelling to the crown, every other bay a backlit onyx panel in a gold frame, a black marble base
const WALL := """
uniform sampler2D wood : source_color, filter_linear_mipmap, repeat_enable;
void fragment() {
	float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
	float y = wp.y;
	float bay = floor(u / 3.2);
	float bx = fract(u / 3.2) - 0.5;
	vec3 col = texture(wood, vec2(y * 0.35, u * 0.12)).rgb * vec3(0.55, 0.38, 0.27);
	float reveal = smoothstep(0.006, 0.0, abs(abs(bx) - 0.47));
	float onyx_bay = step(0.5, mod(bay, 2.0)) * step(abs(bx), 0.36) * step(1.5, y) * step(y, 5.6);
	float frame = step(abs(bx), 0.39) * step(1.4, y) * step(y, 5.7) * (1.0 - step(abs(bx), 0.36) * step(1.5, y) * step(y, 5.6)) * step(0.5, mod(bay, 2.0));
	float v = sin((bx * 9.0 + y * 1.7) + sin(y * 3.1 + bx * 5.0) * 1.6);
	vec3 onyx = mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.86, 0.6), 0.5 + 0.5 * v);
	col = mix(col, vec3(0.9, 0.68, 0.32), max(reveal, frame));
	col = mix(col, vec3(0.025), step(y, 0.35));
	col = mix(col, vec3(0.9, 0.68, 0.32), step(6.55, y));
	ALBEDO = mix(col, onyx * 0.35, onyx_bay);
	ROUGHNESS = mix(0.3, 0.15, onyx_bay);
	METALLIC = max(reveal, frame) * 0.9;
	EMISSION = onyx * onyx_bay * (0.55 + 0.25 * v);
}
"""
static func _walls(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\n" + WORLD_VARY + WALL, { "wood": _tex("wood_floor_diff") })
	for sx: float in [-1.0, 1.0]:
		c._box(Vector3(0.4, CEIL, L), Vector3(sx * (W * 0.5 + 0.2), CEIL * 0.5, 0), m)
	c._box(Vector3(W, CEIL, 0.4), Vector3(0, CEIL * 0.5, -L * 0.5 - 0.2), m)
	var gold := _mat(c, "gold")
	for sx2: float in [-1.0, 1.0]:
		c._box(Vector3(W * 0.5 - 7.0, CEIL, 0.4), Vector3(sx2 * (W * 0.25 + 3.5), CEIL * 0.5, L * 0.5 + 0.2), m)
	c._box(Vector3(14.0, CEIL - 4.4, 0.4), Vector3(0, 4.4 + (CEIL - 4.4) * 0.5, L * 0.5 + 0.2), m)
	for k in 6:
		var x := -6.0 + k * 2.4
		c._box(Vector3(2.2, 4.2, 0.06), Vector3(x, 2.1, L * 0.5 + 0.1), c.glass(Color(0.9, 0.85, 0.7, 0.18)))
		c._box(Vector3(0.1, 4.4, 0.16), Vector3(x - 1.15, 2.2, L * 0.5 + 0.08), gold)
	c._box(Vector3(14.4, 0.2, 0.3), Vector3(0, 4.35, L * 0.5 + 0.05), gold)
	c._label("NEON CITY GRAND CASINO", Vector3(0, 5.3, L * 0.5 - 0.05), PI, GOLD * 0.9, 110, 0.009)
	c._label("NEON  CITY  GRAND  CASINO", Vector3(0, CEIL + 1.25, DOME_C.z + DOME_R + 0.45), 0.0, GOLD * 0.9, 110, 0.011)

## the rotunda: a drum ringed in gold, a cove of warm light, the painted dusk sky in the dome, the grand chandelier
static func _dome(c: Control) -> void:
	var drum_m := StandardMaterial3D.new()
	drum_m.albedo_color = IVORY
	drum_m.roughness = 0.35
	drum_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var drum := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = DOME_R + 0.3
	cm.bottom_radius = DOME_R + 0.3
	cm.height = 2.6
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 64
	drum.mesh = cm
	drum.material_override = drum_m
	drum.position = DOME_C + Vector3(0, CEIL + 1.3, 0)
	c.world.add_child(drum)
	for yy: float in [CEIL, CEIL + 2.6]:
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = DOME_R + 0.18
		tm.outer_radius = DOME_R + 0.5
		tm.rings = 64
		band.mesh = tm
		band.position = DOME_C + Vector3(0, yy, 0)
		band.scale = Vector3(1, 0.5, 1)
		band.material_override = _mat(c, "gold")
		c.world.add_child(band)
	var cove := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = DOME_R - 0.08
	ct.outer_radius = DOME_R + 0.08
	ct.rings = 64
	cove.mesh = ct
	cove.position = DOME_C + Vector3(0, CEIL + 2.75, 0)
	cove.material_override = c.flat(Color(1.0, 0.78, 0.5), 0.3, 0.0, 4.0)
	c.world.add_child(cove)
	var sky := _sh(c, "shader_type spatial;\nrender_mode unshaded, cull_front;\nvarying vec3 lp;\nvoid vertex() { lp = VERTEX; }\n" + NOISE + """
void fragment() {
	vec3 d = normalize(lp);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.95, 0.62, 0.45), vec3(0.2, 0.36, 0.7), pow(up, 0.55));
	vec2 uv = d.xz / (d.y + 0.35) * 1.7;
	float cl = smoothstep(0.45, 0.82, fbm(uv * 1.4 + vec2(TIME * 0.008, 0.0)));
	col = mix(col, mix(vec3(1.0, 0.8, 0.66), vec3(0.95, 0.93, 0.9), up), cl * 0.75);
	col = mix(col, vec3(0.9, 0.66, 0.3), smoothstep(0.06, 0.03, d.y));
	ALBEDO = col * 0.85;
}
""")
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = DOME_R + 0.3
	sm.height = (DOME_R + 0.3) * 2.0
	sm.is_hemisphere = true
	sm.radial_segments = 48
	sm.rings = 16
	dome.mesh = sm
	dome.material_override = sky
	dome.position = DOME_C + Vector3(0, CEIL + 2.6, 0)
	dome.scale = Vector3(1, 0.55, 1)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.world.add_child(dome)
	c._grand_chandelier(DOME_C + Vector3(0, CEIL + 8.0, 0), 0.8)
	for at: Vector3 in [Vector3(0, CEIL, 33.0), Vector3(0, CEIL, 25.0), Vector3(0, CEIL, 17.0), Vector3(-16.5, CEIL, 0.0), Vector3(-16.5, CEIL, -12.0), Vector3(-16.5, CEIL, 12.0)]:
		c._grand_chandelier(at, 0.28)

## light in pools: a few broad warm fills, the rest from the chandeliers, the pendants over the tables and the screens
static func _lights(c: Control) -> void:
	for x: float in [-24.0, -9.0, 9.0, 24.0]:
		for z: float in [-26.0, -6.0, 14.0, 32.0]:
			c._light(Vector3(x, CEIL - 0.8, z), Color(1.0, 0.78, 0.55), 1.3, 13.0)
	c._light(DOME_C + Vector3(0, CEIL + 1.0, 0), Color(1.0, 0.8, 0.55), 2.2, 16.0)

## reflection probes over the floor so the marble, the lacquer and the chrome carry the casino's lights
static func _probes(c: Control) -> void:
	for x: float in [-17.5, 17.5]:
		for z: float in [-20.0, 20.0]:
			var p := ReflectionProbe.new()
			p.size = Vector3(35.0, CEIL, 40.0)
			p.position = Vector3(x, CEIL * 0.5, z)
			p.origin_offset = Vector3(0, -CEIL * 0.5 + 1.6, 0)
			p.box_projection = true
			p.update_mode = ReflectionProbe.UPDATE_ONCE
			p.intensity = 1.0
			p.interior = true
			p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			c.world.add_child(p)

# --------------------------------------------------------------------------------------------- slots
static func _slot_layout() -> Array:
	var b: Array = []
	var t := 0
	for z: float in [-21.0, -15.0, -9.0, -3.0, 3.0, 9.0, 15.0, 21.0]:
		b.append([Vector3(-16.5, 0, z), Vector3.RIGHT, 8, t % 6]); t += 1
	for z2: float in [-15.0, 15.0]:
		b.append([Vector3(-8.5, 0, z2), Vector3.RIGHT, 8, t % 6]); t += 1
	for z3: float in [-16.0, -5.5, 5.5, 16.0]:
		b.append([Vector3(-30.2, 0, z3), Vector3.BACK, 8, t % 6]); t += 1
	for x: float in [-21.0, -11.5]:
		b.append([Vector3(x, 0, 34.0), Vector3.RIGHT, 8, t % 6]); t += 1
	return b

## the cabinet's side profile, (forward z, up y), counter-clockwise: toe, belly, the deck's lip, the curved portrait
## screen sweeping back, the topper, the back
static func _profile() -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.3, 0.09), Vector2(0.26, 0.12),
		Vector2(0.26, 0.8), Vector2(0.3, 0.86), Vector2(0.45, 0.97), Vector2(0.45, 1.02), Vector2(0.27, 1.1)])
	for i in range(1, 11):
		p.append(_screen_pt(i / 10.0) + Vector2(0.02, 0.0))
	p.append_array([Vector2(0.06, 2.18), Vector2(0.1, 2.24), Vector2(0.1, 2.58), Vector2(0.04, 2.68), Vector2(-0.3, 2.68)])
	return p

## the screen's centre line: t = 0 at its foot, 1 at its head
static func _screen_pt(t: float) -> Vector2:
	return Vector2(0.24 - 0.2 * pow(t, 1.5), 1.12 + 1.0 * t)

## Godot faces front clockwise: emit (a, b, c) so that it is clockwise seen from along n
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, cc: Vector3, n: Vector3, uva := Vector2.ZERO, uvb := Vector2.ZERO, uvc := Vector2.ZERO) -> void:
	st.set_normal(n)
	if (b - a).cross(cc - a).dot(n) > 0.0:
		st.set_uv(uva); st.add_vertex(a)
		st.set_uv(uvc); st.add_vertex(cc)
		st.set_uv(uvb); st.add_vertex(b)
	else:
		st.set_uv(uva); st.add_vertex(a)
		st.set_uv(uvb); st.add_vertex(b)
		st.set_uv(uvc); st.add_vertex(cc)

static var _meshes := {}
## the three cabinet meshes: the lacquered body, the chrome side plates, the curved screen with 0..1 UVs, the LED edge
static func _cabinet() -> Dictionary:
	if not _meshes.is_empty():
		return _meshes
	var prof := _profile()
	var hw := 0.35
	# the body: the profile extruded across the cabinet (the sides are the chrome plates)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := prof.size()
	for i in n:
		var a2 := prof[i]
		var b2 := prof[(i + 1) % n]
		var e := b2 - a2
		var nn := Vector3(0, -e.x, e.y).normalized()   # outward for a counter-clockwise (z, y) profile
		var a0 := Vector3(-hw, a2.y, a2.x)
		var a1 := Vector3(hw, a2.y, a2.x)
		var b0 := Vector3(-hw, b2.y, b2.x)
		var b1 := Vector3(hw, b2.y, b2.x)
		_tri(st, a0, a1, b1, nn)
		_tri(st, a0, b1, b0, nn)
	var body := st.commit()
	# the side plates: the profile as a flat polygon each side, a touch proud of the body
	var sp := SurfaceTool.new()
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(prof)
	for side: float in [-1.0, 1.0]:
		var nx := Vector3(side, 0, 0)
		for k in range(0, tris.size(), 3):
			var pa := prof[tris[k]]
			var pb := prof[tris[k + 1]]
			var pc := prof[tris[k + 2]]
			_tri(sp, Vector3(side * (hw + 0.01), pa.y, pa.x), Vector3(side * (hw + 0.01), pb.y, pb.x), Vector3(side * (hw + 0.01), pc.y, pc.x), nx)
	var sides := sp.commit()
	# the screen: the curve between its foot and head, a hair in front of the body, UV v = 0 at the head
	var ss := SurfaceTool.new()
	ss.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sw := 0.3
	for i2 in 16:
		var t0 := 0.03 + 0.94 * i2 / 16.0
		var t1 := 0.03 + 0.94 * (i2 + 1) / 16.0
		var p0 := _screen_pt(t0)
		var p1 := _screen_pt(t1)
		var e2 := p1 - p0
		var n2 := Vector3(0, -e2.x, e2.y).normalized()
		var q0 := Vector3(0, p0.y, p0.x + 0.028)
		var q1 := Vector3(0, p1.y, p1.x + 0.028)
		var v0 := 1.0 - (t0 - 0.03) / 0.94
		var v1 := 1.0 - (t1 - 0.03) / 0.94
		_tri(ss, q0 + Vector3(-sw, 0, 0), q0 + Vector3(sw, 0, 0), q1 + Vector3(sw, 0, 0), n2, Vector2(0, v0), Vector2(1, v0), Vector2(1, v1))
		_tri(ss, q0 + Vector3(-sw, 0, 0), q1 + Vector3(sw, 0, 0), q1 + Vector3(-sw, 0, 0), n2, Vector2(0, v0), Vector2(1, v1), Vector2(0, v1))
	var screen := ss.commit()
	# the LED edge: a thin lit line down each front corner, from the belly over the screen to the topper
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side2: float in [-1.0, 1.0]:
		for i3 in range(4, n - 2):
			var a3 := prof[i3]
			var b3 := prof[i3 + 1]
			var e3 := b3 - a3
			var n3 := Vector3(0, -e3.x, e3.y).normalized()
			var x0 := side2 * (hw + 0.011)
			var x1 := side2 * (hw + 0.002)
			var A := Vector3(x0, a3.y, a3.x) + n3 * 0.006
			var B := Vector3(x1, a3.y, a3.x) + n3 * 0.006
			var C := Vector3(x1, b3.y, b3.x) + n3 * 0.006
			var D := Vector3(x0, b3.y, b3.x) + n3 * 0.006
			_tri(sl, A, B, C, n3)
			_tri(sl, A, C, D, n3)
	var led := sl.commit()
	var top := QuadMesh.new()
	top.size = Vector2(0.62, 0.3)
	_meshes = { "body": body, "sides": sides, "screen": screen, "led": led, "topscreen": top }
	return _meshes

## a MultiMesh: rows are [Transform3D, Color, Color custom]
static func _mm(c: Control, mesh: Mesh, rows: Array, mat: Material, colors := false, custom := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, rows[i][0])
		if colors:
			mm.set_instance_color(i, rows[i][1])
		if custom:
			mm.set_instance_custom_data(i, rows[i][2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat:
		mi.material_override = mat
	c.world.add_child(mi)
	return mi

## contact shadows: soft dark footprints on the floor under things (what grounds them in photos and AAA games); one
## MultiMesh per call. xfs: the things' transforms (feet at the floor); size: the footprint; a: how dark
static func _blobs(c: Control, xfs: Array, size: Vector2, a: float, lift := Vector3.ZERO) -> void:
	if xfs.is_empty():
		return
	if not _mats.has("blob"):
		_mats["blob"] = _sh(c, "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;\nvoid fragment() { vec2 u = abs(UV * 2.0 - 1.0); float d = length(max(u - 0.4, 0.0)) / 0.6; ALBEDO = vec3(0.0); ALPHA = COLOR.a * (1.0 - smoothstep(0.0, 1.0, d)); }")
	var rows: Array = []
	for xf: Transform3D in xfs:
		var b := Basis(Vector3.UP, xf.basis.get_euler().y).scaled(Vector3(size.x, 1.0, size.y))
		rows.append([Transform3D(b, Vector3(xf.origin.x, 0.012, xf.origin.z) + lift), Color(0, 0, 0, a), Color()])
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var mi := _mm(c, pm, rows, _mats["blob"], true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## a model from models/ph, many times: every mesh in it becomes one MultiMesh; `fit` is the height it's scaled to
static var _model_cache := {}
static func _model_parts(path: String) -> Array:
	if _model_cache.has(path):
		return _model_cache[path]
	var parts: Array = []
	if ResourceLoader.exists(path):
		var root := (load(path) as PackedScene).instantiate() as Node3D
		var bb := AABB()
		var first := true
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY
			var n: Node = mi
			while n != root and n is Node3D:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			parts.append([mi.mesh, xf])
			var a: AABB = xf * mi.mesh.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		root.free()
		parts.append(bb)
	_model_cache[path] = parts
	return parts

static func _models(c: Control, path: String, xfs: Array, fit: float, shade := 0.45) -> void:
	var parts := _model_parts(path)
	if parts.is_empty() or xfs.is_empty():
		return
	var bb: AABB = parts[parts.size() - 1]
	var s := fit / maxf(bb.size.y, 0.001)
	var base := Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s))
	for k in parts.size() - 1:
		var rows: Array = []
		for xf: Transform3D in xfs:
			rows.append([xf * base * (parts[k][1] as Transform3D), Color.WHITE, Color()])
		_mm(c, parts[k][0], rows, null)
	if shade > 0.0 and xfs[0].origin.y < 0.5:
		_blobs(c, xfs, Vector2(bb.size.x, bb.size.z) * s * 1.25, shade)

## machines: [Transform3D (world, feet), theme, seed]
static func _machines(c: Control, ms: Array, stools := true) -> void:
	var cab := _cabinet()
	var rows_body: Array = []
	var rows_side: Array = []
	var rows_led: Array = []
	var rows_scr: Array = []
	var rows_top: Array = []
	var stool_xf: Array = []
	for m: Array in ms:
		var xf: Transform3D = m[0]
		var th: int = m[1]
		var tc: Color = THEMES[th][1]
		rows_body.append([xf, Color.WHITE, Color()])
		rows_side.append([xf, Color.WHITE, Color()])
		rows_led.append([xf, tc, Color()])
		rows_scr.append([xf, Color.WHITE, Color(float(m[2]), float(th), 0.0, 0.0)])
		rows_top.append([xf * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 2.41, 0.105)), Color.WHITE, Color(float(m[2]), float(th), 1.0, 0.0)])
		if stools:
			stool_xf.append(xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.78)))
	_mm(c, cab.body, rows_body, _mat(c, "lacquer"))
	_mm(c, cab.sides, rows_side, _mat(c, "chrome"))
	_mm(c, cab.led, rows_led, _mat(c, "led"), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm(c, cab.screen, rows_scr, _mat(c, "screen"), false, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm(c, cab.topscreen, rows_top, _mat(c, "screen"), false, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_models(c, PH + "bar_chair_round_01/bar_chair_round_01_1k.gltf", stool_xf, 0.95)
	var cab_xf: Array = ms.map(func(m: Array) -> Transform3D: return (m[0] as Transform3D) * Transform3D(Basis(), Vector3(0, 0, 0.06)))
	_blobs(c, cab_xf, Vector2(0.95, 1.0), 0.6)

static var _seed := 0
## a bank: two rows back to back, a slim black-glass plaque over the middle with the game's name in gold and its
## progressive jackpot in red LED
static func _slot_bank(c: Control, at: Vector3, along: Vector3, n: int, theme: int) -> void:
	var across := Vector3.UP.cross(along).normalized()
	var ms: Array = []
	for side: float in [-1.0, 1.0]:
		var face := across * side
		for k in n:
			var p := at + along * ((k - (n - 1) * 0.5) * 0.78) + face * 0.34
			_seed += 1
			ms.append([Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), p), theme if k % 3 != 2 else (theme + 3) % 6, float(_seed) * 1.37])
			if (k * 5 + _seed) % 4 == 0:
				_spots.append([p + face * 0.78 + Vector3(0, 0.12, 0), atan2(-face.x, -face.z), "sit", "", ""])
	_machines(c, ms)
	var tc: Color = THEMES[theme][1]
	var len := n * 0.78
	var yaw := atan2(across.x, across.z)
	var sy := 3.15
	c._box(Vector3(len * 0.55, 0.62, 0.12), at + Vector3(0, sy, 0), _mat(c, "black_glass"), null, yaw)
	c._box(Vector3(len * 0.55 + 0.06, 0.04, 0.16), at + Vector3(0, sy + 0.33, 0), _mat(c, "gold"), null, yaw)
	c._box(Vector3(len * 0.55 + 0.06, 0.04, 0.16), at + Vector3(0, sy - 0.33, 0), _mat(c, "gold"), null, yaw)
	c._box(Vector3(len * 0.55 + 0.02, 0.025, 0.14), at + Vector3(0, sy - 0.36, 0), c.flat(tc, 0.3, 0.0, 1.2), null, yaw)
	for pole: float in [-1.0, 1.0]:
		c._box(Vector3(0.035, 0.4, 0.035), at + along * (pole * len * 0.22) + Vector3(0, sy - 0.53, 0), _mat(c, "chrome"))
	var nm: String = THEMES[theme][0]
	var amount := 180000.0 + float((theme * 7919 + _seed * 104729) % 2400000)
	for side2: float in [-1.0, 1.0]:
		var ty := yaw + (0.0 if side2 > 0 else PI)
		var t: Variant = c._label(nm, at + across * (side2 * 0.07) + Vector3(0, sy + 0.12, 0), ty, GOLD * 0.75, 56, 0.006)
		var mt: Variant = c._label("", at + across * (side2 * 0.07) + Vector3(0, sy - 0.14, 0), ty, Color(1.0, 0.16, 0.06) * 0.7, 52, 0.0055)
		meters.append([mt, amount, 0.6 + float(theme) * 0.17])
	# end caps: black lacquer with a chrome band
	for e: float in [-1.0, 1.0]:
		var ep := at + along * (e * (len * 0.5 + 0.12))
		c._box(Vector3(0.18, 1.2, 1.36), ep + Vector3(0, 0.6, 0), _mat(c, "lacquer"), null, yaw)
		c._box(Vector3(0.2, 0.05, 1.38), ep + Vector3(0, 1.2, 0), _mat(c, "chrome"), null, yaw)

## a carousel: eight cabinets in a ring round a lacquered column under a gold crown, its name on a black glass drum
static func _carousel(c: Control, at: Vector3, theme: int) -> void:
	var ms: Array = []
	var n := 8
	for k in n:
		var a := TAU * k / n
		var face := Vector3(sin(a), 0, cos(a))
		_seed += 1
		ms.append([Transform3D(Basis(Vector3.UP, a), at + face * 1.4), theme, float(_seed) * 1.37])
		if k % 3 == 0:
			_spots.append([at + face * (1.4 + 0.78) + Vector3(0, 0.12, 0), atan2(-face.x, -face.z), "sit", "", ""])
	_machines(c, ms)
	c._cyl(0.5, 3.0, at + Vector3(0, 1.5, 0), _mat(c, "lacquer"))
	c._cyl(1.7, 0.55, at + Vector3(0, 3.35, 0), _mat(c, "black_glass"), null, -1.0, 32)
	c._cyl(1.74, 0.04, at + Vector3(0, 3.64, 0), _mat(c, "gold"), null, -1.0, 32)
	c._cyl(1.74, 0.04, at + Vector3(0, 3.06, 0), _mat(c, "gold"), null, -1.0, 32)
	c._cyl(1.72, 0.03, at + Vector3(0, 3.03, 0), c.flat(THEMES[theme][1], 0.3, 0.0, 1.2), null, -1.0, 32)
	for k2 in 4:
		var a2 := TAU * k2 / 4.0
		c._label(String(THEMES[theme][0]), at + Vector3(sin(a2), 0, cos(a2)) * 1.72 + Vector3(0, 3.36, 0), a2, GOLD * 0.75, 50, 0.006)
	c._crown(at + Vector3(0, 3.7, 0), 0.5, c.flat(GOLD, 0.25, 1.0, 0.6))

# --------------------------------------------------------------------------------------------- tables
## a kidney table in the frame of a dealer at -z facing +z: printed felt, a padded leather rail swept round the arc,
## a walnut apron, chip tray and shoe, armchairs at the arc, a pendant lamp over it
static func _table_mesh() -> Dictionary:
	if _meshes.has("felt"):
		return _meshes
	_cabinet()
	var rx := 1.5
	var rz := 0.95
	# the felt: a half-ellipse fan
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 32
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var p0 := Vector3(cos(a0) * rx, 0, sin(a0) * rz)
		var p1 := Vector3(cos(a1) * rx, 0, sin(a1) * rz)
		_tri(st, Vector3(0, 0, -0.2), p0, p1, Vector3.UP)
	_tri(st, Vector3(0, 0, -0.2), Vector3(rx, 0, 0), Vector3(rx, 0, -0.2), Vector3.UP)
	_tri(st, Vector3(0, 0, -0.2), Vector3(-rx, 0, -0.2), Vector3(-rx, 0, 0), Vector3.UP)
	var felt := st.commit()
	# the rail: a padded tube swept round the arc
	var sr := SurfaceTool.new()
	sr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := 0.085
	var sides := 10
	for i2 in seg:
		var a := PI * i2 / seg
		var b := PI * (i2 + 1) / seg
		var ca := Vector3(cos(a) * (rx + tube * 0.6), 0, sin(a) * (rz + tube * 0.6))
		var cb := Vector3(cos(b) * (rx + tube * 0.6), 0, sin(b) * (rz + tube * 0.6))
		var oa := Vector3(cos(a) * rz, 0, sin(a) * rx).normalized()
		var ob := Vector3(cos(b) * rz, 0, sin(b) * rx).normalized()
		for j in sides:
			var u0 := TAU * j / sides
			var u1 := TAU * (j + 1) / sides
			var na0 := (oa * cos(u0) + Vector3.UP * sin(u0))
			var na1 := (oa * cos(u1) + Vector3.UP * sin(u1))
			var nb0 := (ob * cos(u0) + Vector3.UP * sin(u0))
			var nb1 := (ob * cos(u1) + Vector3.UP * sin(u1))
			var A := ca + na0 * tube
			var B := ca + na1 * tube
			var C := cb + nb1 * tube
			var D := cb + nb0 * tube
			var nq := (na0 + na1 + nb0 + nb1).normalized()
			_tri(sr, A, B, C, nq)
			_tri(sr, A, C, D, nq)
	var rail := sr.commit()
	_meshes["felt"] = felt
	_meshes["rail"] = rail
	return _meshes

static func _pendant(c: Control, at: Vector3) -> void:
	_models(c, PH + "modern_ceiling_lamp_01/modern_ceiling_lamp_01_1k.gltf", [Transform3D(Basis(), at)], 0.55)
	c._box(Vector3(0.012, CEIL - at.y - 0.5, 0.012), Vector3(at.x, (CEIL + at.y + 0.5) * 0.5, at.z), _mat(c, "gold"))
	# on the strong phones and desktops the lamp casts real shadows: the chairs, chips and players on the felt
	c._light(at + Vector3(0, -0.1, 0), Color(1.0, 0.82, 0.6), 1.4, 4.5, _shadows())

static func _blackjack(c: Control, at: Vector3, yaw: float, limit: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	var tm := _table_mesh()
	var felt := MeshInstance3D.new()
	felt.mesh = tm.felt
	felt.material_override = _mat(c, "felt")
	felt.transform = Transform3D(b, at + Vector3(0, 0.9, 0))
	c.world.add_child(felt)
	var rail := MeshInstance3D.new()
	rail.mesh = tm.rail
	rail.material_override = _mat(c, "leather")
	rail.transform = Transform3D(b, at + Vector3(0, 0.9, 0))
	c.world.add_child(rail)
	var apron: Variant = c._cyl(1.52, 0.16, at + Vector3(0, 0.8, 0), _mat(c, "walnut"), null, -1.0, 32)
	apron.scale = Vector3(1.0, 1.0, 0.64)
	apron.rotation.y = yaw
	c._box(Vector3(3.0, 0.16, 0.24), at + b * Vector3(0, 0.8, -0.12), _mat(c, "walnut"), null, yaw)
	c._cyl(0.22, 0.72, at + Vector3(0, 0.36, 0), _mat(c, "lacquer"))
	c._cyl(0.5, 0.05, at + Vector3(0, 0.025, 0), _mat(c, "chrome"))
	c._box(Vector3(0.95, 0.05, 0.26), at + b * Vector3(0, 0.925, -0.08), _mat(c, "chrome"), null, yaw)
	c._box(Vector3(0.28, 0.12, 0.16), at + b * Vector3(0.95, 0.96, 0.02), c.flat(Color(0.06, 0.05, 0.05), 0.3), null, yaw)
	var chip_cols := [Color(0.85, 0.12, 0.12), Color(0.1, 0.25, 0.85), Color(0.06, 0.06, 0.06), Color(0.1, 0.55, 0.25), Color(0.92, 0.9, 0.85)]
	var chips: Array = []
	var chairs: Array = []
	for k in 6:
		var a := PI * (k + 0.5) / 6.0
		var p := at + b * Vector3(cos(a) * 1.05, 0.0, sin(a) * 0.68)
		c._box(Vector3(0.065, 0.003, 0.09), p + Vector3(0, 0.905, 0), c.flat(Color(0.96, 0.96, 0.93), 0.5), null, yaw + a)
		for s in 1 + k % 3:
			chips.append([Transform3D(Basis(), p + b * Vector3(0.1, 0.91 + s * 0.012, 0.1)), chip_cols[(k + s) % 5], Color()])
		if k != 2:
			var cp := b * Vector3(cos(a) * 2.05, 0, sin(a) * 1.45)
			chairs.append(Transform3D(Basis(Vector3.UP, atan2(-cp.x, -cp.z)), at + cp))
			if k == 1 or k == 4:
				_spots.append([at + cp * 0.97 + Vector3(0, 0.05, 0), atan2(-cp.x, -cp.z), "sit", "", ""])
	var chip := CylinderMesh.new()
	chip.top_radius = 0.02
	chip.bottom_radius = 0.02
	chip.height = 0.011
	chip.radial_segments = 12
	_mm(c, chip, chips, _chip_mat(c), true)
	_models(c, PH + "modern_arm_chair_01/modern_arm_chair_01_1k.gltf", chairs, 0.86)
	# the limit plaque at the dealer's left, the pendant over the felt
	var sp := at + b * Vector3(1.3, 0, -0.55)
	c._cyl(0.02, 1.25, sp + Vector3(0, 0.63, 0), _mat(c, "chrome"))
	c._box(Vector3(0.36, 0.2, 0.03), sp + Vector3(0, 1.32, 0), _mat(c, "black_glass"), null, yaw)
	c._label(limit, sp + b * Vector3(0, 1.32, 0.02), yaw, Color(1.0, 0.2, 0.08) * 0.8, 34, 0.0045)
	_pendant(c, at + Vector3(0, 2.6, 0.1))
	_blobs(c, [Transform3D(b, at + b * Vector3(0, 0, 0.25))], Vector2(3.6, 2.2), 0.55)
	_spots.append([at + b * Vector3(0, 0, -0.62), yaw, "work_counter", "dealer", ""])

## real shadows from the table lamps and the showroom's key spot: the high tier only (each costs a shadow pass)
static func _shadows() -> bool:
	var Phone: GDScript = load("res://scripts/phone.gd")
	return Phone.tier() == "high"

static func _chip_mat(c: Control) -> Material:
	if not _mats.has("chip"):
		_mats["chip"] = _sh(c, "shader_type spatial;\nvoid fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.45; }")
	return _mats["chip"]

static func _craps(c: Control, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	c._box(Vector3(5.4, 0.78, 2.5), at + Vector3(0, 0.39, 0), _mat(c, "walnut"), null, yaw)
	c._box(Vector3(5.0, 0.04, 2.1), at + Vector3(0, 0.8, 0), _mat(c, "felt"), null, yaw)
	for e: float in [-1.0, 1.0]:
		c._box(Vector3(5.5, 0.18, 0.2), at + b * Vector3(0, 0.95, e * 1.2), _mat(c, "leather"), null, yaw)
		c._box(Vector3(0.2, 0.18, 2.6), at + b * Vector3(e * 2.75, 0.95, 0), _mat(c, "leather"), null, yaw)
		c._box(Vector3(5.2, 0.05, 0.12), at + b * Vector3(0, 0.86, e * 1.08), _mat(c, "chrome"), null, yaw)
		var pl: Variant = c._label("PASS LINE", at + b * Vector3(0, 0.825, e * 0.74), yaw, GOLD * 0.8, 40, 0.007)
		pl.rotation = Vector3(-PI / 2, yaw + (0.0 if e > 0 else PI), 0)
	_pendant(c, at + b * Vector3(-1.2, 0, 0) + Vector3(0, 2.6, 0))
	_pendant(c, at + b * Vector3(1.2, 0, 0) + Vector3(0, 2.6, 0))
	_blobs(c, [Transform3D(b, at)], Vector2(6.2, 3.3), 0.6)
	_spots.append([at + b * Vector3(0, 0, -1.55), yaw, "work_counter", "dealer", ""])
	for k in 4:
		var x := -1.9 + k * 1.25
		_spots.append([at + b * Vector3(x, 0, 1.6), yaw + PI, ["chat", "idle", "chat", "idle"][k], "", ""])

static func _roulette(c: Control, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	if not c._meshy("roulette.glb", at, yaw, 4.4):
		c._box(Vector3(4.2, 0.9, 1.7), at + Vector3(0, 0.45, 0), _mat(c, "walnut"), null, yaw)
		c._box(Vector3(4.0, 0.04, 1.5), at + Vector3(0, 0.92, 0), _mat(c, "felt"), null, yaw)
	_pendant(c, at + Vector3(0, 2.7, 0))
	_blobs(c, [Transform3D(b, at)], Vector2(5.0, 2.4), 0.55)
	var chairs: Array = []
	for k in 3:
		var cp := b * Vector3(-1.0 + k * 1.0, 0, 1.35)
		chairs.append(Transform3D(Basis(Vector3.UP, yaw + PI), at + cp))
	_models(c, PH + "modern_arm_chair_01/modern_arm_chair_01_1k.gltf", chairs, 0.86)
	_spots.append([at + b * Vector3(-1.4, 0, -1.25), yaw, "work_counter", "dealer", ""])
	_spots.append([at + b * Vector3(0.0, 0.05, 1.3), yaw + PI, "sit", "", ""])

## the pits right of the rotunda, each under a slim gold-on-black plaque hung from the ceiling
static func _pits(c: Control) -> void:
	var limits := ["$25 - $2,500", "$15 - $1,000", "$50 - $5,000"]
	for k in 3:
		_blackjack(c, Vector3(12.0 + k * 4.4, 0, 7.6), PI, limits[k])
		_blackjack(c, Vector3(12.0 + k * 4.4, 0, 17.6), 0.0, limits[(k + 1) % 3])
	c._box(Vector3(1.4, 1.05, 0.7), Vector3(16.4, 0.525, 12.6), _mat(c, "walnut"))
	c._box(Vector3(1.5, 0.05, 0.8), Vector3(16.4, 1.07, 12.6), _mat(c, "black_glass"))
	_spots.append([Vector3(16.4, 0, 13.3), PI, "wait", "dealer", "people-beige-suit"])
	_roulette(c, Vector3(12.5, 0, -12.0), 0.0)
	_roulette(c, Vector3(19.5, 0, -12.0), 0.0)
	_craps(c, Vector3(13.0, 0, -20.5), PI)
	_craps(c, Vector3(19.8, 0, -20.5), PI)
	for s: Array in [["BLACKJACK", Vector3(16.4, 4.4, 12.6)], ["ROULETTE  ·  CRAPS", Vector3(16.2, 4.4, -16.2)]]:
		var at: Vector3 = s[1]
		c._box(Vector3(5.0, 0.6, 0.1), at, _mat(c, "black_glass"))
		c._box(Vector3(5.08, 0.035, 0.14), at + Vector3(0, 0.32, 0), _mat(c, "gold"))
		c._box(Vector3(5.08, 0.035, 0.14), at + Vector3(0, -0.32, 0), _mat(c, "gold"))
		for side: float in [-1.0, 1.0]:
			c._label(String(s[0]), at + Vector3(0, 0, side * 0.06), 0.0 if side > 0 else PI, GOLD * 0.8, 72, 0.0065)
		for pole: float in [-2.2, 2.2]:
			c._box(Vector3(0.015, CEIL - at.y - 0.3, 0.015), Vector3(at.x + pole, (CEIL + at.y + 0.3) * 0.5, at.z), _mat(c, "gold"))

# --------------------------------------------------------------------------------------------- the bar
static func _bar(c: Control, at: Vector3) -> void:
	var r := 6.6
	var onyx := _sh(c, "shader_type spatial;\n" + WORLD_VARY + NOISE + """
void fragment() {
	float a = atan(wp.z + 2.0, wp.x);
	vec2 p = vec2(a * 6.6, wp.y);
	float v = fbm(p * vec2(1.2, 2.2));
	float vein = smoothstep(0.03, 0.0, abs(fract(v * 4.0) - 0.5) - 0.02);
	vec3 col = mix(vec3(1.0, 0.6, 0.26), vec3(1.0, 0.84, 0.56), v);
	col = mix(col, vec3(0.4, 0.17, 0.05), vein * 0.6);
	ALBEDO = col * 0.35;
	EMISSION = col * (0.6 + 0.5 * v) * 1.0;
	ROUGHNESS = 0.08;
}
""")
	var front := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = r
	fm.bottom_radius = r
	fm.height = 0.95
	fm.cap_top = false
	fm.cap_bottom = false
	fm.radial_segments = 64
	front.mesh = fm
	front.material_override = onyx
	front.position = at + Vector3(0, 0.6, 0)
	c.world.add_child(front)
	c._cyl(r + 0.04, 0.12, at + Vector3(0, 0.06, 0), _mat(c, "black_glass"), null, -1.0, 64)
	c._cyl(r + 0.05, 0.03, at + Vector3(0, 0.135, 0), _mat(c, "gold"), null, -1.0, 64)
	var top := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.75
	tm.outer_radius = r + 0.45
	tm.rings = 64
	tm.ring_segments = 12
	top.mesh = tm
	top.scale = Vector3(1, 0.07, 1)
	top.position = at + Vector3(0, 1.1, 0)
	top.material_override = _mat(c, "black_glass")
	c.world.add_child(top)
	var rim := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = r + 0.36
	rt.outer_radius = r + 0.48
	rt.rings = 64
	rim.mesh = rt
	rim.position = at + Vector3(0, 1.1, 0)
	rim.material_override = _mat(c, "gold")
	c.world.add_child(rim)
	var rows: Array = []
	var stools: Array = []
	var n := 18
	for k in n:
		var a := TAU * (k + 0.5) / n
		var out := Vector3(sin(a), 0, cos(a))
		var p := at + out * (r - 0.05) + Vector3(0, 1.16, 0)
		_seed += 1
		rows.append([Transform3D((Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.0)).scaled(Vector3(0.6, 0.45, 1)), p), Color.WHITE, Color(float(_seed) * 1.37, float(k % 6), 0.0, 0.0)])
		var sp := at + out * (r + 0.85)
		stools.append(Transform3D(Basis(Vector3.UP, a + PI), sp))
		if k % 4 == 1:
			_spots.append([sp + Vector3(0, 0.2, 0), atan2(-out.x, -out.z), "sit", "", ""])
	var vp := QuadMesh.new()
	vp.size = Vector2(0.5, 0.36)
	_mm(c, vp, rows, _mat(c, "screen"), false, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_models(c, PH + "bar_chair_round_01/bar_chair_round_01_1k.gltf", stools, 1.02)
	# the back bar: a walnut drum with lit glass shelves of bottles, a black glass crown
	var back := _sh(c, "shader_type spatial;\nvarying vec3 lp;\nvoid vertex() { lp = VERTEX; }\nvoid fragment() { float y = lp.y / 4.6 + 0.5; float band = 0.5 + 0.5 * sin(atan(lp.z, lp.x) * 18.0); vec3 c = mix(vec3(1.0, 0.55, 0.2), vec3(1.0, 0.82, 0.55), y) * (0.75 + 0.25 * band); ALBEDO = c * 0.2; EMISSION = c * 1.3 * smoothstep(0.02, 0.2, y) * (1.0 - smoothstep(0.9, 1.0, y)); ROUGHNESS = 0.2; }")
	c._cyl(2.1, 4.6, at + Vector3(0, 2.3, 0), back, null, -1.0, 32)
	c._cyl(2.16, 0.9, at + Vector3(0, 0.45, 0), _mat(c, "walnut"), null, -1.0, 32)
	var bottle_cols := [Color(0.75, 0.42, 0.1), Color(0.2, 0.45, 0.25), Color(0.7, 0.12, 0.15), Color(0.85, 0.85, 0.8), Color(0.55, 0.32, 0.12)]
	var brows: Array = []
	for shelf in 4:
		c._cyl(2.38, 0.025, at + Vector3(0, 1.4 + shelf * 0.8, 0), c.glass(Color(0.95, 0.9, 0.8, 0.35)), null, -1.0, 32)
		for k3 in 26:
			var a3 := TAU * k3 / 26.0 + shelf * 0.3
			brows.append([Transform3D(Basis(), at + Vector3(sin(a3) * 2.27, 1.58 + shelf * 0.8, cos(a3) * 2.27)), bottle_cols[(k3 + shelf) % 5], Color()])
	var bottle := CylinderMesh.new()
	bottle.top_radius = 0.03
	bottle.bottom_radius = 0.05
	bottle.height = 0.3
	bottle.radial_segments = 8
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	glass.emission_enabled = true
	glass.emission = Color(0.06, 0.035, 0.012)
	_mm(c, bottle, brows, glass, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c._cyl(2.5, 0.3, at + Vector3(0, 4.75, 0), _mat(c, "black_glass"), null, -1.0, 32)
	c._cyl(2.52, 0.03, at + Vector3(0, 4.6, 0), _mat(c, "gold"), null, -1.0, 32)
	c._label("THE GILDED ROUND", at + Vector3(0, 4.75, 2.52), 0.0, GOLD * 0.85, 48, 0.007)
	for k4 in 2:
		var a4 := PI * 0.15 + k4 * PI * 0.9
		_spots.append([at + Vector3(sin(a4), 0, cos(a4)) * 4.6, a4, "work_counter", "bartender", ""])

# --------------------------------------------------------------------------------------------- screens
const SCREEN := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec4 cu;
void vertex() { cu = INSTANCE_CUSTOM; }
float h(float x) { return fract(sin(x * 91.37) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 theme(float t) {
	int i = int(mod(t, 6.0));
	if (i == 0) return vec3(1.0, 0.28, 0.08);
	if (i == 1) return vec3(0.2, 0.55, 1.0);
	if (i == 2) return vec3(0.15, 0.95, 0.45);
	if (i == 3) return vec3(0.75, 0.3, 1.0);
	if (i == 4) return vec3(1.0, 0.62, 0.1);
	return vec3(1.0, 0.3, 0.62);
}
void fragment() {
	float seed = cu.x;
	vec3 tc = theme(cu.y);
	vec2 uv = UV;
	vec3 col;
	if (cu.z > 0.5) {
		// the topper: a bonus wheel turning, sparkles round it
		vec2 p = (uv - vec2(0.5)) * vec2(2.0, 1.0);
		float r = length(p);
		float a = atan(p.y, p.x) + TIME * 0.7 + seed;
		float seg = floor(mod(a / 6.28318 * 12.0, 12.0));
		vec3 wc = mix(tc * 1.3, vec3(1.0, 0.85, 0.3) * 1.4, mod(seg, 2.0));
		col = mix(tc * 0.18, wc, step(r, 0.42));
		col = mix(col, vec3(1.0, 0.9, 0.5) * 2.0, smoothstep(0.035, 0.0, abs(r - 0.44)));
		col = mix(col, vec3(1.6), step(r, 0.07));
		col += vec3(1.0, 0.9, 0.6) * step(0.982, h2(floor(uv * vec2(30.0, 16.0)) + floor(TIME * 4.0 + seed))) * 1.5;
	} else {
		col = mix(tc * 0.6, tc * 0.12, uv.y);
		if (uv.y < 0.2) {
			col = mix(vec3(0.06, 0.02, 0.02), tc * 1.1, 0.5 + 0.5 * sin(uv.x * 18.0 + TIME * 3.0 + seed));
			float glyph = step(abs(uv.y - 0.1), 0.04) * step(abs(uv.x - 0.5), 0.36) * step(0.35, fract(uv.x * 22.0));
			col = mix(col, vec3(1.0, 0.86, 0.38) * 1.7, glyph);
		} else if (uv.y < 0.78) {
			vec2 g = vec2((uv.x - 0.04) / 0.92 * 5.0, (uv.y - 0.2) / 0.58 * 3.0);
			float reel = floor(g.x);
			float cyc = 7.0 + h(seed) * 6.0;
			float tt = TIME + h(seed + 1.0) * cyc;
			float ph = mod(tt, cyc);
			float stop_at = 1.1 + reel * 0.28;
			float spinning = step(ph, stop_at);
			float rnd = floor(tt / cyc);
			float off = spinning * ph * 15.0;
			vec2 cell_uv = vec2(g.x, g.y - off);
			float row = floor(cell_uv.y);
			vec2 f = fract(cell_uv) - 0.5;
			float s = floor(h2(vec2(reel, row + rnd * 7.0) + seed) * 6.0);
			float d;
			if (s < 1.0) d = length(f) - 0.3;
			else if (s < 2.0) d = abs(f.x) + abs(f.y) - 0.36;
			else if (s < 3.0) d = max(abs(f.x) - 0.3, abs(f.y) - 0.14);
			else if (s < 4.0) d = min(length(f - vec2(-0.13, 0.1)), length(f - vec2(0.13, 0.1))) - 0.15;
			else if (s < 5.0) d = min(max(abs(f.y + 0.26) - 0.06, abs(f.x) - 0.24), max(abs(f.x - 0.05 + f.y * 0.45) - 0.07, abs(f.y - 0.02) - 0.3));
			else d = length(f) - (0.2 + 0.11 * cos(atan(f.y, f.x) * 5.0));
			vec3 sc = theme(s + cu.y + 1.0);
			float cov = smoothstep(0.03, -0.01, d);
			vec3 cell = mix(vec3(0.96, 0.93, 0.86) * 0.22 + tc * 0.1, sc * 1.6 + vec3(0.35) * smoothstep(0.0, -0.22, d), cov);
			cell = mix(cell, tc * 0.45, spinning * 0.45);
			col = mix(cell, vec3(1.0, 0.8, 0.35), step(0.96, fract(g.x)));
			float lucky = step(0.72, h(rnd + seed * 3.0));
			float flash = lucky * (1.0 - spinning) * step(ph, stop_at + 2.6) * (0.5 + 0.5 * sin(TIME * 20.0));
			col += vec3(1.0, 0.9, 0.5) * flash * 0.6 * step(abs(g.y - 1.5), 0.5);
		} else {
			col = vec3(0.03, 0.02, 0.045);
			float digit = step(0.3, fract(uv.x * 30.0)) * step(abs(uv.y - 0.86), 0.035) * step(abs(uv.x - 0.32), 0.24);
			col += vec3(1.0, 0.25, 0.1) * 1.5 * digit * step(0.25, h2(vec2(floor(uv.x * 30.0), floor(TIME * 0.5 + seed))));
			float btn = length((uv - vec2(0.8, 0.89)) * vec2(1.0, 1.7));
			col = mix(col, tc * 2.0, smoothstep(0.1, 0.085, btn));
		}
		float tiny = smoothstep(0.004, 0.012, length(fwidth(uv)));
		col = mix(col, mix(tc * 0.55, vec3(0.9, 0.85, 0.7), 0.18), tiny * 0.85);
		col = mix(col, vec3(1.0, 0.78, 0.3) * 1.3, step(0.965, max(abs(uv.x - 0.5) * 2.0, abs(uv.y - 0.5) * 2.0)));
	}
	ALBEDO = col;
}
"""

# --------------------------------------------------------------------------------------------- around the walls
static func _sportsbook(c: Control) -> void:
	var z := -L * 0.5 + 0.05
	var m := _sh(c, "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\n" + NOISE + """
uniform vec2 grid = vec2(7.0, 3.0);
void fragment() {
	vec2 uv = vec2(UV.x, UV.y / 0.88);
	vec3 col = vec3(0.01);
	if (uv.y > 1.0) {
		// the ticker: lines of odds sliding by
		float x = UV.x * 90.0 + TIME * 6.0;
		col = vec3(0.02, 0.03, 0.08) + vec3(1.0, 0.82, 0.2) * step(0.35, fract(x)) * step(0.45, h2(vec2(floor(x), 3.0))) * step(abs(UV.y - 0.94), 0.025);
	} else {
		vec2 g = uv * grid;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float kind = floor(h2(id + 4.0) * 4.0);
		vec3 s;
		if (kind < 1.0) {
			s = mix(vec3(0.1, 0.45, 0.14), vec3(0.14, 0.55, 0.18), step(0.5, fract(f.x * 6.0)));
			s = mix(s, vec3(0.9), smoothstep(0.012, 0.0, abs(f.x - 0.5)) + smoothstep(0.012, 0.0, abs(length((f - 0.5) * vec2(1.8, 1.0)) - 0.15)));
			for (int k = 0; k < 8; k++) {
				vec2 pp = vec2(0.5 + 0.38 * sin(TIME * (0.3 + float(k) * 0.07) + float(k) * 2.1 + id.x), 0.5 + 0.3 * cos(TIME * 0.25 + float(k) * 1.3 + id.y));
				s = mix(s, k < 4 ? vec3(0.9, 0.15, 0.1) : vec3(0.95), smoothstep(0.03, 0.02, length((f - pp) * vec2(1.8, 1.0))));
			}
		} else if (kind < 2.0) {
			s = vec3(0.62, 0.4, 0.2) * (0.9 + 0.1 * step(0.5, fract(f.x * 14.0)));
			s = mix(s, vec3(0.95), smoothstep(0.012, 0.0, abs(f.x - 0.5)) + smoothstep(0.012, 0.0, abs(length((f - vec2(0.0, 0.5)) * vec2(1.8, 1.0)) - 0.3)));
			vec2 bp = vec2(0.5 + 0.4 * sin(TIME * 0.9 + id.x), 0.5 + 0.3 * sin(TIME * 1.3 + id.y));
			s = mix(s, vec3(1.0, 0.5, 0.1), smoothstep(0.03, 0.02, length((f - bp) * vec2(1.8, 1.0))));
		} else if (kind < 3.0) {
			s = vec3(0.12, 0.35, 0.12);
			vec2 q = (f - 0.5) * vec2(2.0, 1.4);
			float track = abs(length(q * vec2(0.8, 1.2)) - 0.55);
			s = mix(s, vec3(0.55, 0.38, 0.22), smoothstep(0.12, 0.1, track));
			for (int k = 0; k < 6; k++) {
				float a = TIME * (0.5 + float(k) * 0.03) + float(k) * 0.12;
				vec2 hp = vec2(cos(a), sin(a)) * vec2(0.55 / 0.8, 0.55 / 1.2) * (1.0 + float(k) * 0.025);
				s = mix(s, vec3(h2(vec2(float(k), 1.0)), h2(vec2(float(k), 2.0)), h2(vec2(float(k), 3.0))) * 1.4, smoothstep(0.045, 0.03, length(q - hp)));
			}
		} else {
			s = vec3(0.02, 0.05, 0.16);
			float rowi = floor(f.y * 8.0);
			float cell = step(0.2, fract(f.y * 8.0)) * step(fract(f.y * 8.0), 0.85);
			s = mix(s, vec3(0.08, 0.14, 0.35), cell * step(0.5, mod(rowi, 2.0)));
			float txt = cell * step(0.4, fract(f.x * 24.0)) * step(0.4, h2(vec2(floor(f.x * 24.0), rowi + floor(TIME * 0.3))));
			s = mix(s, mix(vec3(0.9), vec3(1.0, 0.85, 0.2), step(0.7, f.x)), txt * 0.9);
		}
		float bezel = step(0.97, max(abs(f.x - 0.5) * 2.0, abs(f.y - 0.5) * 2.0));
		col = mix(s * 1.25, vec3(0.01), bezel);
	}
	ALBEDO = col;
}
""")
	var wall := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(24.0, 4.4)
	wall.mesh = q
	wall.material_override = m
	wall.position = Vector3(21.0, 3.5, z + 0.12)
	c.world.add_child(wall)
	c._box(Vector3(24.6, 5.0, 0.16), Vector3(21.0, 3.5, z + 0.02), _mat(c, "black_glass"))
	c._box(Vector3(24.8, 0.05, 0.22), Vector3(21.0, 6.02, z + 0.06), _mat(c, "gold"))
	c._box(Vector3(24.8, 0.05, 0.22), Vector3(21.0, 0.98, z + 0.06), _mat(c, "gold"))
	c._label("THE LINE  SPORTSBOOK", Vector3(21.0, 6.45, z + 0.12), 0.0, GOLD * 0.85, 72, 0.0075)
	# tiered rows of armchairs at walnut counters, each with its own little screen
	var chairs: Array = []
	for row in 3:
		var rz := z + 7.0 + row * 2.6
		var rise := row * 0.2
		if row > 0:
			c._box(Vector3(22.0, 0.1 + rise, 2.6), Vector3(21.0, (0.1 + rise) * 0.5, rz), _mat(c, "walnut"))
		c._box(Vector3(22.0, 0.78, 0.45), Vector3(21.0, rise + 0.39, rz - 0.75), _mat(c, "walnut"))
		c._box(Vector3(22.1, 0.04, 0.55), Vector3(21.0, rise + 0.8, rz - 0.75), _mat(c, "black_glass"))
		for k in 13:
			var x := 11.4 + k * 1.6
			chairs.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, rise + (0.1 if row > 0 else 0.0), rz)))
			if (k + row) % 4 == 1:
				_spots.append([Vector3(x, rise + 0.05, rz - 0.05), PI, "sit", "", ""])
	_models(c, PH + "modern_arm_chair_01/modern_arm_chair_01_1k.gltf", chairs, 0.86)
	c._light(Vector3(21.0, 4.5, z + 8.0), Color(0.75, 0.82, 1.0), 1.0, 12.0)

## the high-limit salon behind glass on the right: a gold portal, velvet, its own machines, a private table
static func _high_limit(c: Control) -> void:
	var x := 27.4
	var glass: Variant = c.glass(Color(0.85, 0.78, 0.6, 0.16))
	for seg: Array in [[8.0, 17.5], [21.5, 36.0]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		c._box(Vector3(0.06, 3.2, z1 - z0), Vector3(x, 1.75, (z0 + z1) * 0.5), glass)
		c._box(Vector3(0.1, 0.06, z1 - z0), Vector3(x, 3.37, (z0 + z1) * 0.5), _mat(c, "gold"))
		c._box(Vector3(0.18, 0.15, z1 - z0), Vector3(x, 0.075, (z0 + z1) * 0.5), _mat(c, "black_glass"))
	for pz: float in [17.5, 21.5]:
		c._box(Vector3(0.45, 4.2, 0.45), Vector3(x, 2.1, pz), _mat(c, "lacquer"))
		c._box(Vector3(0.48, 0.06, 0.48), Vector3(x, 4.2, pz), _mat(c, "gold"))
	c._box(Vector3(0.12, 0.55, 4.2), Vector3(x, 4.6, 19.5), _mat(c, "black_glass"))
	c._label("HIGH LIMIT SALON", Vector3(x - 0.08, 4.6, 19.5), -PI * 0.5, GOLD * 0.85, 64, 0.0065)
	var ms: Array = []
	for k in 8:
		_seed += 1
		ms.append([Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(34.4, 0, 10.0 + k * 0.9)), 4, float(_seed) * 1.37])
	_machines(c, ms)
	_blackjack(c, Vector3(31.0, 0, 28.0), -PI * 0.5, "$500 - $25,000")
	c._grand_chandelier(Vector3(31.0, CEIL, 22.0), 0.3)

static func _cashier(c: Control) -> void:
	var z := -L * 0.5
	c._box(Vector3(15.0, 1.1, 1.0), Vector3(-22.0, 0.55, z + 1.4), _mat(c, "walnut"))
	c._box(Vector3(15.1, 0.05, 1.1), Vector3(-22.0, 1.12, z + 1.4), _mat(c, "black_glass"))
	c._box(Vector3(15.0, 1.9, 0.03), Vector3(-22.0, 2.1, z + 1.85), c.glass(Color(0.85, 0.8, 0.65, 0.12)))
	for k in 16:
		c._box(Vector3(0.05, 2.0, 0.05), Vector3(-29.4 + k * 0.98, 2.15, z + 1.88), _mat(c, "gold"))
	c._box(Vector3(15.2, 0.06, 0.1), Vector3(-22.0, 3.12, z + 1.88), _mat(c, "gold"))
	c._box(Vector3(6.0, 0.55, 0.1), Vector3(-22.0, 3.7, z + 1.85), _mat(c, "black_glass"))
	c._label("CASHIER", Vector3(-22.0, 3.7, z + 1.92), 0.0, GOLD * 0.85, 72, 0.0065)
	for k2 in 3:
		_spots.append([Vector3(-26.0 + k2 * 4.0, 0, z + 0.8), 0.0, "work_counter", "dealer", "civ-business"])
	for k3 in 4:
		var x := -7.5 + k3 * 3.4
		c._box(Vector3(2.4, 3.2, 0.12), Vector3(x, 1.6, z + 0.12), c.flat(GOLD, 0.12, 1.0))
		c._box(Vector3(0.03, 3.2, 0.14), Vector3(x, 1.6, z + 0.13), _mat(c, "lacquer"))
		c._box(Vector3(2.8, 0.45, 0.14), Vector3(x, 3.55, z + 0.15), _mat(c, "black_glass"))
	c._label("RESIDENCES  ·  SPA  ·  SKYDECK", Vector3(-2.4, 3.55, z + 0.23), 0.0, GOLD * 0.85, 48, 0.0065)

## columns: ivory marble shafts with smoked-bronze mirror panels and gold capitals, clear of the aisles
static func _columns(c: Control) -> void:
	var marble := StandardMaterial3D.new()
	marble.albedo_texture = _tex("marble_01_diff")
	marble.normal_enabled = true
	marble.normal_texture = _tex("marble_01_nor")
	marble.roughness = 0.12
	marble.uv1_triplanar = true
	marble.uv1_scale = Vector3(0.5, 0.5, 0.5)
	var mirror: Variant = c.flat(Color(0.5, 0.42, 0.32), 0.06, 0.8)
	for x: float in [-27.0, 27.0]:
		for z: float in [-24.0, -8.0, 8.0, 24.0]:
			if x > 0.0 and z > 6.0:
				continue
			var at := Vector3(x, 0, z)
			c._box(Vector3(1.2, CEIL, 1.2), at + Vector3(0, CEIL * 0.5, 0), marble)
			for k in 4:
				var d := Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, 0, 0.61)
				c._box(Vector3(0.7, 3.4, 0.02), at + Vector3(0, 3.4, 0) + d, mirror, null, k * PI * 0.5)
			c._box(Vector3(1.36, 0.3, 1.36), at + Vector3(0, CEIL - 0.25, 0), _mat(c, "gold"))
			c._box(Vector3(1.32, 0.3, 1.32), at + Vector3(0, 0.15, 0), _mat(c, "black_glass"))
			c._box(Vector3(1.3, 0.04, 1.3), at + Vector3(0, 1.55, 0), _mat(c, "gold"))

## the showroom car (GTA's Diamond turns one by the doors): the owner's concept GT on a lacquered turntable ringed in
## light, under its own spots, a black glass plinth with its name
static func _showroom(c: Control, at: Vector3) -> void:
	c._cyl(3.4, 0.25, at + Vector3(0, 0.125, 0), _mat(c, "black_glass"), null, -1.0, 48)
	c._cyl(3.45, 0.03, at + Vector3(0, 0.26, 0), _mat(c, "gold"), null, -1.0, 48)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.38
	tm.outer_radius = 3.48
	tm.rings = 64
	ring.mesh = tm
	ring.position = at + Vector3(0, 0.12, 0)
	ring.scale = Vector3(1, 0.4, 1)
	ring.material_override = c.flat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 3.0)
	c.world.add_child(ring)
	_turntable = Node3D.new()
	_turntable.position = at + Vector3(0, 0.27, 0)
	c.world.add_child(_turntable)
	c._cyl(3.0, 0.04, Vector3(0, 0.02, 0), _mat(c, "lacquer"), _turntable, -1.0, 48)
	var path := "res://models/fleet/nightfall-gt.glb"
	if not ResourceLoader.exists(path):
		path = "res://models/fleet/concept-gt.glb"
	if ResourceLoader.exists(path):
		var car := (load(path) as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		holder.add_child(car)
		var bb := AABB()
		var first := true
		for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
			var xf := mi.transform
			var up := mi.get_parent()
			while up != car and up is Node3D:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			var a: AABB = xf * mi.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		var s := 4.7 / maxf(maxf(bb.size.x, bb.size.z), 0.01)
		car.scale = Vector3.ONE * s
		car.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s + 0.04, -(bb.position.z + bb.size.z * 0.5) * s)
		_turntable.add_child(holder)
	var plinth := at + Vector3(-3.9, 0, 3.9)
	c._box(Vector3(1.4, 1.0, 0.35), plinth + Vector3(0, 0.5, 0), _mat(c, "black_glass"), null, -PI * 0.25)
	c._label("WIN THE NIGHTFALL GT", plinth + Vector3(0.13, 0.62, 0.13), -PI * 0.25 + PI, GOLD * 0.85, 40, 0.0055)
	for k in 3:
		var a2 := TAU * k / 3.0
		c._light(at + Vector3(sin(a2) * 3.2, 4.2, cos(a2) * 3.2), Color(1.0, 0.9, 0.78), 2.0, 7.0, _shadows() and k == 0)

## plants and a lounge: potted palms at the aisle corners, a lounge by the doors
static func _decor(c: Control) -> void:
	var big: Array = []
	var small: Array = []
	for p: Vector3 in [Vector3(-3.6, 0, 27.0), Vector3(3.6, 0, 27.0), Vector3(-3.6, 0, 10.6), Vector3(3.6, 0, 10.6),
			Vector3(-27.0, 0, 30.0), Vector3(27.0, 0, -30.0), Vector3(-27.0, 0, -30.0), Vector3(-4.0, 0, 38.5), Vector3(4.0, 0, 38.5)]:
		big.append(Transform3D(Basis(Vector3.UP, p.x * 0.7), p))
	for p2: Vector3 in [Vector3(-22.8, 0, 0.0), Vector3(-22.8, 0, 12.0), Vector3(-22.8, 0, -12.0), Vector3(23.0, 0, -4.0), Vector3(6.0, 0, 2.0), Vector3(6.0, 0, -8.0)]:
		small.append(Transform3D(Basis(Vector3.UP, p2.z), p2))
	_models(c, PH + "potted_plant_02/potted_plant_02_1k.gltf", big, 2.4)
	_models(c, PH + "potted_plant_04/potted_plant_04_1k.gltf", small, 1.4)
	# the lounge by the doors: two sofas facing over a low table, lounge chairs, a rug
	var lc := Vector3(19.5, 0, 34.0)
	c._box(Vector3(6.4, 0.015, 4.6), lc + Vector3(0, 0.008, 0), _sh(c, "shader_type spatial;\nvoid fragment() { vec2 u = UV - 0.5; float b = step(0.44, max(abs(u.x), abs(u.y))) - step(0.47, max(abs(u.x), abs(u.y))); ALBEDO = mix(vec3(0.02, 0.18, 0.2), vec3(0.9, 0.7, 0.35), b); ROUGHNESS = 0.95; }"))
	_models(c, PH + "sofa_03/sofa_03_1k.gltf", [Transform3D(Basis(), lc + Vector3(0, 0, -1.7)), Transform3D(Basis(Vector3.UP, PI), lc + Vector3(0, 0, 1.7))], 0.85)
	_models(c, PH + "modern_coffee_table_01/modern_coffee_table_01_1k.gltf", [Transform3D(Basis(), lc)], 0.42)
	_models(c, PH + "mid_century_lounge_chair/mid_century_lounge_chair_1k.gltf", [Transform3D(Basis(Vector3.UP, -PI * 0.5), lc + Vector3(2.7, 0, 0))], 0.9)
	_spots.append([lc + Vector3(0.6, 0.02, -1.55), 0.0, "sit", "", ""])
	_spots.append([lc + Vector3(-0.7, 0.02, 1.55), PI, "sit", "", ""])


# --------------------------------------------------------------------------------------------- people
## the owner's Meshy cast (catalog.gd) placed at the spots: dealers and bartenders in black, players seated, others
## standing at the tables. A budget by tier (40 high, 28 medium, 18 low): the dealers first, then the guests.
static func _people(c: Control) -> void:
	var Player: GDScript = load("res://scripts/player/operator_player.gd")
	var Store: GDScript = load("res://scripts/character/character_store.gd")
	var Catalog: GDScript = load("res://scripts/character/catalog.gd")
	var Phone: GDScript = load("res://scripts/phone.gd")
	var share: float = Phone.crowd()
	var full: bool = Phone.tier() == "high"
	# extra guests on the aisles, chatting and on their phones
	for g: Array in [[Vector3(-1.5, 0, 26.0), "chat"], [Vector3(1.4, 0, 25.4), "chat"], [Vector3(-22.6, 0, 8.0), "text"],
			[Vector3(-23.5, 0, -12.0), "chat"], [Vector3(-22.4, 0, -11.2), "chat"], [Vector3(7.5, 0, 12.6), "browse"],
			[Vector3(9.0, 0, -6.5), "text"], [Vector3(23.6, 0, 2.0), "chat"], [Vector3(24.6, 0, 2.8), "chat"],
			[Vector3(-4.5, 0, 31.0), "browse"], [Vector3(15.5, 0, 26.6), "text"], [Vector3(-12.0, 0, -27.0), "chat"]]:
		_spots.append([g[0], float(hash(g[0])) * 0.001, g[1], "", ""])
	# a budget by phone tier (each of the owner's people is ~31k triangles): the staff first, then the guests spread
	# over the floor (every other seat before the rest)
	var budget := int(56 * share)
	var order: Array = range(_spots.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa := String(_spots[a][3]) != ""
		var sb := String(_spots[b][3]) != ""
		if sa != sb:
			return sa
		return (a % 2) < (b % 2) if (a % 2) != (b % 2) else a < b)
	var placed := 0
	var feet: Array = []
	for k: int in order:
		var sp: Array = _spots[k]
		var staff := String(sp[3]) != ""
		if placed >= budget:
			continue
		var body := "female" if (k * 7 + 3) % 5 < 2 else "male"
		var outfit := "uniform-bartender" if staff else ""
		var look: Dictionary = Store.clean({ "frame": "nyx" if body == "female" else "cipher", "body": body, "name": "Guest", "outfit": outfit })
		var faces: Array = Catalog.faces(body)
		if not faces.is_empty():
			look = Store.apply_face(look, String(faces[(k * 11) % faces.size()].id))
		var model := String(sp[4])
		if model == "" and staff:
			model = "people-beige-suit" if body == "male" else "civ-business"
		look.model = model if model != "" else Catalog.person_model(body, outfit, "casino-%d" % k)
		var p: Node3D = Player.new()
		p.set_meta("dynamic", true)
		c.world.add_child(p)
		p.position = sp[0]
		p.set("heading", float(sp[1]))
		p.build(look)
		p.set("idle_clip", String(sp[2]))
		p.call("_animate", 0.0, false)
		if not full:
			for gi in p.find_children("*", "GeometryInstance3D", true, false):
				(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		placed += 1
		feet.append(Transform3D(Basis(), Vector3(p.position.x, 0, p.position.z)))
	_blobs(c, feet, Vector2(0.75, 0.75), 0.5)

## every frame: the progressive jackpots climb (a cent at a time, like the real meters)
static func step(dt: float) -> void:
	if is_instance_valid(_turntable):
		_turntable.rotation.y += dt * 0.25
	for m: Array in meters:
		m[1] = float(m[1]) + dt * float(m[2])
		var v := float(m[1])
		var whole := int(v)
		var s := str(whole)
		var out := ""
		while s.length() > 3:
			out = "," + s.substr(s.length() - 3) + out
			s = s.substr(0, s.length() - 3)
		(m[0] as Label3D).text = "$%s%s.%02d" % [s, out, int((v - whole) * 100.0)]
