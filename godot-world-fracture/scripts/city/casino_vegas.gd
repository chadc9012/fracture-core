extends RefCounted
## The Grand Casino's gaming floor as a Las Vegas casino (owner, Dec 3 14:21: "i want my casino to look like las Vegas").
## It replaces the black-and-violet nightclub hall of Nov 15. What a Strip floor has, in the 70 x 80 m hall:
##  - a loud woven carpet (burgundy, gold scrolls, teal medallions) cut by a cream-marble "racetrack" aisle that loops
##    the floor, the entry aisle from the doors, and a marble rotunda under a painted-sky dome
##  - a low coffered ceiling in cream and gold, every coffer glowing amber, downlights at the beam crossings
##  - slots everywhere: banks of tall video cabinets back to back under lit signs with live progressive jackpots,
##    LED-edged cabinets, carousels round a crowned column, a row down the wall
##  - table pits in green felt (blackjack, roulette, craps) with dealers, players and limit signs
##  - the round bar in the rotunda: a backlit onyx front, video poker in the bar top, the bottle tower
##  - the sportsbook: a wall of screens over rows of recliners; the high-limit salon behind glass; the cashier cage
##  - people from the owner's Meshy cast at the machines, at the tables, behind the bar and on the aisles
## Every slot part is a MultiMesh per bank (a few draws a bank), the screens one shader keyed by INSTANCE_CUSTOM.
## Original names only (Dec 2 rule).

const W := 70.0
const L := 80.0
const CEIL := 7.0
const DOME_C := Vector3(0, 0, -2)
const DOME_R := 12.0
const GOLD := Color(0.95, 0.72, 0.32)
const THEMES := [
	["DRAGON EMBER", Color(1.0, 0.28, 0.08)],
	["BLUE DIAMOND DELUXE", Color(0.2, 0.55, 1.0)],
	["JADE TEMPLE", Color(0.15, 0.95, 0.45)],
	["VELVET PEARL", Color(0.75, 0.3, 1.0)],
	["SEVENS INFERNO", Color(1.0, 0.62, 0.1)],
	["LOTUS LANTERNS", Color(1.0, 0.3, 0.62)],
]

## the live progressive meters: [Label3D, value, rate per second]
static var meters: Array = []
## where people sit, stand and work: [position, heading, clip, outfit, model or ""]
static var _spots: Array = []

static func build(c: Control) -> void:
	meters.clear()
	_spots.clear()
	_floor(c)
	_ceiling(c)
	_walls(c)
	_dome(c)
	_lights(c)
	var banks := _slot_layout()
	for b: Array in banks:
		_slot_bank(c, b[0], b[1], b[2], b[3])
	_carousel(c, Vector3(-8.5, 0, 21.0), 4)
	_carousel(c, Vector3(-8.5, 0, -21.0), 1)
	_pits(c)
	_bar(c, DOME_C)
	_sportsbook(c)
	_high_limit(c)
	_cashier(c)
	_columns(c)
	_people(c)

# --------------------------------------------------------------------------------------------- materials
static func _sh(c: Control, code: String, params := {}) -> ShaderMaterial:
	return c._shader(code, params)

const WORLD_VARY := "varying vec3 wp;\nvarying vec3 wn;\nvoid vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }\n"
const NOISE := """
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
"""

## the floor: carpet everywhere but the marble aisles (path_d < 0), a gold and a red band inlaid at their edges
static func _floor(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\n" + WORLD_VARY + NOISE + """
uniform vec2 rot_c = vec2(0.0, -2.0);
uniform float rot_r = 12.6;
float sd_rr(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float path_d(vec2 p) {
	float loop = abs(sd_rr(p, vec2(24.0, 27.0), 6.0)) - 2.0;     // the racetrack round the gaming floor
	float entry = sd_rr(p - vec2(0.0, 34.0), vec2(2.6, 7.0), 0.0); // from the doors to the loop
	float spoke = sd_rr(p - vec2(0.0, 19.0), vec2(2.6, 8.5), 0.0); // on to the rotunda
	float rot = length(p - rot_c) - rot_r;
	return min(min(loop, entry), min(spoke, rot));
}
vec3 carpet(vec2 p) {
	vec2 t = p / 0.85;
	vec2 c = fract(t) - 0.5;
	float r = length(c), a = atan(c.y, c.x);
	float lattice = smoothstep(0.38, 0.5, max(abs(c.x), abs(c.y)));
	float petals = smoothstep(0.02, 0.0, r - (0.17 + 0.08 * cos(a * 8.0)));
	float ring = smoothstep(0.022, 0.0, abs(r - 0.31));
	float dots = smoothstep(0.03, 0.0, length(vec2(r - 0.31, 0.0)) ) * step(0.85, cos(a * 16.0));
	float core = smoothstep(0.02, 0.0, r - 0.06);
	vec2 c2 = fract(t + 0.5) - 0.5;
	float r2 = length(c2), a2 = atan(c2.y, c2.x);
	float scroll = smoothstep(0.028, 0.0, abs(r2 - (0.19 + 0.05 * sin(a2 * 4.0 + r2 * 14.0)))) * step(r2, 0.28);
	float leaf = smoothstep(0.02, 0.0, abs(sin(a2 * 4.0)) * r2 - 0.025) * step(r2, 0.15);
	vec3 col = vec3(0.34, 0.03, 0.055);
	col = mix(col, vec3(0.12, 0.015, 0.03), lattice * 0.8);
	col = mix(col, vec3(0.88, 0.62, 0.2), max(ring, dots));
	vec2 cid = floor(t);
	float pick = fract(sin(dot(cid, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 pc = pick < 0.4 ? vec3(0.04, 0.36, 0.4) : (pick < 0.7 ? vec3(0.5, 0.12, 0.42) : vec3(0.72, 0.44, 0.1));
	col = mix(col, pc, petals);
	vec2 dg = abs(fract(t * 2.0 + 0.25) - 0.5);
	col = mix(col, vec3(0.55, 0.3, 0.08), smoothstep(0.03, 0.0, abs(dg.x + dg.y - 0.48)) * 0.35);
	col = mix(col, vec3(0.98, 0.76, 0.28), core);
	col = mix(col, vec3(0.82, 0.56, 0.16), scroll);
	col = mix(col, vec3(0.42, 0.1, 0.44), leaf);
	return col * (0.82 + 0.3 * vn(p * 55.0));
}
void fragment() {
	vec2 p = wp.xz;
	float d = path_d(p);
	float m = step(d, 0.0);
	float v = fbm(p * 0.6);
	float vein = smoothstep(0.02, 0.0, abs(sin((p.x * 0.5 + p.y * 0.3 + v * 6.0)))) * 0.6;
	vec2 tile = fract(p / 1.2);
	float joint = step(0.985, max(tile.x, tile.y));
	vec3 mb = vec3(0.88, 0.82, 0.72) * (0.92 + 0.12 * v) - vec3(0.22, 0.2, 0.18) * vein - vec3(0.08) * joint;
	float b1 = smoothstep(0.02, 0.0, abs(d + 0.2) - 0.05);
	float b2 = smoothstep(0.02, 0.0, abs(d + 0.45) - 0.09);
	vec3 col = mix(carpet(p), mb, m);
	col = mix(col, vec3(0.92, 0.66, 0.24), b1 * m);
	col = mix(col, vec3(0.36, 0.035, 0.06), b2 * m);
	// a gold sunburst in the rotunda round the bar: two rings and rays between them
	vec2 q = p - rot_c;
	float qa = atan(q.y, q.x), qr = length(q);
	float ray = smoothstep(0.05, 0.0, abs(sin(qa * 16.0)) * qr - 0.02) * step(8.0, qr) * step(qr, 11.9);
	float circ = smoothstep(0.03, 0.0, abs(qr - 7.9) - 0.05) + smoothstep(0.03, 0.0, abs(qr - 12.0) - 0.06);
	float star = ray;
	col = mix(col, vec3(0.95, 0.7, 0.28), clamp(star + circ, 0.0, 1.0) * m);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.1, m);
	METALLIC = (b1 + star + circ) * m * 0.7;
	SPECULAR = mix(0.15, 0.6, m);
}
""")
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, L)
	fl.mesh = pm
	fl.material_override = m
	c.world.add_child(fl)

## the low coffered ceiling, one plane: cream coffers with amber-lit centres, gold beams and beading, a downlight at
## every crossing; the rotunda is cut out of it (the dome rises there)
static func _ceiling(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\nrender_mode cull_disabled;\n" + WORLD_VARY + """
uniform vec2 hole = vec2(0.0, -2.0);
uniform float hole_r = 12.4;
void fragment() {
	vec2 p = wp.xz;
	if (length(p - hole) < hole_r) discard;
	vec2 g = p / 3.0;
	vec2 f = fract(g) - 0.5;
	float e = max(abs(f.x), abs(f.y));
	float beam = smoothstep(0.41, 0.43, e);
	float bead = smoothstep(0.012, 0.0, abs(e - 0.355));
	float panel = 1.0 - smoothstep(0.3, 0.345, e);
	vec3 col = vec3(0.62, 0.5, 0.36);
	col = mix(col, vec3(0.96, 0.84, 0.64), panel);
	col = mix(col, vec3(0.86, 0.62, 0.26), max(beam, bead));
	vec2 q = (fract(g + 0.5) - 0.5) * 3.0;
	float dl = smoothstep(0.17, 0.12, length(q));
	ALBEDO = col;
	ROUGHNESS = 0.5;
	METALLIC = max(beam, bead) * 0.85;
	EMISSION = vec3(1.0, 0.72, 0.4) * panel * 0.3 + vec3(1.0, 0.88, 0.7) * dl * 7.0;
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

## the four walls in one shader: dark wood wainscot, cream silk panels in gold frames, a lit sconce between every pair,
## gold crown moulding under the ceiling
const WALL := """
void fragment() {
	float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
	float y = wp.y;
	vec2 pf = vec2(fract(u / 3.2), y);
	float inpanel = step(abs(pf.x - 0.5), 0.42) * step(1.35, y) * step(y, 6.15);
	float edge = inpanel * (1.0 - step(abs(pf.x - 0.5), 0.4) * step(1.45, y) * step(y, 6.05));
	vec3 col = vec3(0.86, 0.76, 0.6);
	col *= 0.92 + 0.08 * sin(y * 90.0 + u * 2.0);                 // the silk's sheen
	col = mix(col, vec3(0.9, 0.66, 0.26), edge);
	float wains = step(y, 1.15);
	col = mix(col, vec3(0.2, 0.09, 0.05) * (0.85 + 0.15 * sin(u * 30.0)), wains);
	col = mix(col, vec3(0.92, 0.68, 0.28), step(abs(y - 1.18), 0.04));
	col = mix(col, vec3(0.9, 0.66, 0.26), step(6.35, y));
	// the sconce on each pilaster: a fan of warm light round a gold cup
	vec2 s = vec2((fract(u / 3.2 + 0.5) - 0.5) * 3.2, y - 3.4);
	float cup = smoothstep(0.1, 0.08, length(s * vec2(1.0, 1.6)));
	float fan = smoothstep(1.1, 0.0, length(s * vec2(1.4, 0.8))) * step(0.0, s.y + 0.15);
	ALBEDO = col;
	ROUGHNESS = mix(0.55, 0.3, edge);
	METALLIC = edge * 0.8;
	EMISSION = vec3(1.0, 0.75, 0.45) * (fan * 0.9 + cup * 4.0) + col * 0.06;
}
"""
static func _walls(c: Control) -> void:
	var m := _sh(c, "shader_type spatial;\n" + WORLD_VARY + WALL)
	for sx: float in [-1.0, 1.0]:
		c._box(Vector3(0.4, CEIL, L), Vector3(sx * (W * 0.5 + 0.2), CEIL * 0.5, 0), m)
	c._box(Vector3(W, CEIL, 0.4), Vector3(0, CEIL * 0.5, -L * 0.5 - 0.2), m)
	# the front: glass doors in gold frames under a lit canopy, the name over them
	var gold: Variant = c.flat(GOLD, 0.22, 1.0)
	for sx2: float in [-1.0, 1.0]:
		c._box(Vector3(W * 0.5 - 7.0, CEIL, 0.4), Vector3(sx2 * (W * 0.25 + 3.5), CEIL * 0.5, L * 0.5 + 0.2), m)
	c._box(Vector3(14.0, CEIL - 4.4, 0.4), Vector3(0, 4.4 + (CEIL - 4.4) * 0.5, L * 0.5 + 0.2), m)
	for k in 6:
		var x := -6.0 + k * 2.4
		c._box(Vector3(2.2, 4.2, 0.06), Vector3(x, 2.1, L * 0.5 + 0.1), c.glass(Color(0.9, 0.85, 0.7, 0.18)))
		c._box(Vector3(0.12, 4.4, 0.16), Vector3(x - 1.15, 2.2, L * 0.5 + 0.08), gold)
	c._box(Vector3(14.4, 0.25, 0.3), Vector3(0, 4.35, L * 0.5 + 0.05), gold)
	c._label("NEON CITY GRAND CASINO", Vector3(0, 5.5, L * 0.5 - 0.05), PI, GOLD, 150, 0.012)
	# the rotunda name, round the drum toward the doors
	c._label("NEON  CITY  GRAND  CASINO", Vector3(0, CEIL + 1.25, DOME_C.z + DOME_R + 0.45), 0.0, Color(1.0, 0.84, 0.5), 140, 0.013)

## the rotunda: a drum ringed in gold over the bar, a cove of warm light, and a painted dusk sky in the dome
static func _dome(c: Control) -> void:
	var drum_m := StandardMaterial3D.new()
	drum_m.albedo_color = Color(0.86, 0.76, 0.6)
	drum_m.roughness = 0.45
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
		tm.inner_radius = DOME_R + 0.15
		tm.outer_radius = DOME_R + 0.55
		tm.rings = 64
		band.mesh = tm
		band.position = DOME_C + Vector3(0, yy, 0)
		band.scale = Vector3(1, 0.6, 1)
		band.material_override = c.flat(GOLD, 0.22, 1.0, 0.4)
		c.world.add_child(band)
	var cove := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = DOME_R - 0.1
	ct.outer_radius = DOME_R + 0.1
	ct.rings = 64
	cove.mesh = ct
	cove.position = DOME_C + Vector3(0, CEIL + 2.75, 0)
	cove.material_override = c.flat(Color(1.0, 0.78, 0.5), 0.3, 0.0, 6.0)
	c.world.add_child(cove)
	var sky := _sh(c, "shader_type spatial;\nrender_mode unshaded, cull_front;\nvarying vec3 lp;\nvoid vertex() { lp = VERTEX; }\n" + NOISE + """
void fragment() {
	vec3 d = normalize(lp);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(1.0, 0.7, 0.5), vec3(0.28, 0.5, 0.9), pow(up, 0.55));
	vec2 uv = d.xz / (d.y + 0.35) * 1.7;
	float cl = smoothstep(0.45, 0.82, fbm(uv * 1.4 + vec2(TIME * 0.008, 0.0)));
	col = mix(col, mix(vec3(1.0, 0.82, 0.7), vec3(1.0, 0.97, 0.94), up), cl * 0.8);
	col *= 0.92 + 0.12 * up;
	// a gilt rim where the sky meets the drum
	col = mix(col, vec3(0.95, 0.7, 0.3), smoothstep(0.06, 0.03, d.y));
	ALBEDO = col * 1.05;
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
	# crystal chandeliers down the entry aisle and over the pits
	for at: Vector3 in [Vector3(0, CEIL, 33.0), Vector3(0, CEIL, 25.0), Vector3(0, CEIL, 17.0), Vector3(16.4, CEIL, 12.6), Vector3(16.2, CEIL, -16.2)]:
		c._grand_chandelier(at, 0.3)

## warm light over the floor: a grid of pools (the ceiling's glow and the screens carry the rest)
static func _lights(c: Control) -> void:
	for x: float in [-26.0, -12.0, 12.0, 26.0]:
		for z: float in [-28.0, -10.0, 10.0, 28.0]:
			c._light(Vector3(x, CEIL - 1.0, z), Color(1.0, 0.8, 0.58), 2.4, 17.0)
	c._light(Vector3(0, CEIL - 0.6, 30.0), Color(1.0, 0.82, 0.6), 2.4, 14.0)
	c._light(DOME_C + Vector3(0, CEIL + 1.0, 0), Color(1.0, 0.8, 0.55), 3.0, 18.0)

# --------------------------------------------------------------------------------------------- slots
## [centre, along (unit, the bank's long axis), machines a side, theme]: banks are two rows back to back
static func _slot_layout() -> Array:
	var b: Array = []
	var t := 0
	for z: float in [-21.0, -15.0, -9.0, -3.0, 3.0, 9.0, 15.0, 21.0]:   # inside the loop, left
		b.append([Vector3(-16.5, 0, z), Vector3.RIGHT, 8, t % 6]); t += 1
	for z2: float in [-15.0, 15.0]:
		b.append([Vector3(-8.5, 0, z2), Vector3.RIGHT, 8, t % 6]); t += 1
	for z3: float in [-16.0, -5.5, 5.5, 16.0]:                          # outside the loop, along the left wall
		b.append([Vector3(-30.2, 0, z3), Vector3.BACK, 8, t % 6]); t += 1
	for x: float in [-21.0, -11.5]:                                      # by the doors
		b.append([Vector3(x, 0, 34.0), Vector3.RIGHT, 8, t % 6]); t += 1
	return b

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
		col = mix(col, vec3(1.0, 0.78, 0.3) * 1.3, step(0.965, max(abs(uv.x - 0.5) * 2.0, abs(uv.y - 0.5) * 2.0)));
	}
	ALBEDO = col;
}
"""
const GLOW := """
shader_type spatial;
render_mode shadows_disabled;
uniform float strength = 1.3;
void fragment() { ALBEDO = COLOR.rgb * 0.25; EMISSION = COLOR.rgb * strength; ROUGHNESS = 0.4; }
"""
static var _mats := {}
static func _mat(c: Control, key: String) -> Material:
	if _mats.has(key) and is_instance_valid(_mats[key]):
		return _mats[key]
	var m: Material
	match key:
		"screen": m = _sh(c, SCREEN)
		"glow": m = _sh(c, GLOW)
		"cabinet": m = c.flat(Color(0.05, 0.045, 0.055), 0.22, 0.6)
		"chrome": m = c.flat(Color(0.8, 0.8, 0.82), 0.12, 1.0)
		"leather": m = c.flat(Color(0.42, 0.04, 0.06), 0.45, 0.0)
		"gold": m = c.flat(GOLD, 0.22, 1.0)
	_mats[key] = m
	return m

static func _mesh(kind: String, a := Vector3.ONE) -> Mesh:
	match kind:
		"box":
			var b := BoxMesh.new(); b.size = a; return b
		"quad":
			var q := QuadMesh.new(); q.size = Vector2(a.x, a.y); return q
		"cyl":
			var cy := CylinderMesh.new(); cy.top_radius = a.x; cy.bottom_radius = a.x; cy.height = a.y; cy.radial_segments = 12; cy.rings = 1; return cy
	return null

## one MultiMesh: `rows` are [Transform3D, Color colour, Color custom]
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
	mi.material_override = mat
	c.world.add_child(mi)
	return mi

## the cabinet's parts in the machine's own frame (facing +z, feet at 0): [name, mesh kind, size, local transform, material]
static func _parts() -> Array:
	var tilt := Basis(Vector3.RIGHT, -0.08)
	return [
		["body", "box", Vector3(0.72, 1.0, 0.62), Transform3D(Basis(), Vector3(0, 0.5, 0)), "cabinet"],
		["head", "box", Vector3(0.72, 1.06, 0.32), Transform3D(Basis(), Vector3(0, 1.58, -0.12)), "cabinet"],
		["topbox", "box", Vector3(0.72, 0.42, 0.32), Transform3D(Basis(), Vector3(0, 2.36, -0.12)), "cabinet"],
		["deck", "box", Vector3(0.7, 0.07, 0.3), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.04, 0.17)), "glow"],
		["crest", "box", Vector3(0.72, 0.07, 0.34), Transform3D(Basis(), Vector3(0, 2.6, -0.12)), "glow"],
		["led_l", "box", Vector3(0.035, 1.95, 0.05), Transform3D(Basis(), Vector3(-0.375, 1.3, 0.12)), "glow"],
		["led_r", "box", Vector3(0.035, 1.95, 0.05), Transform3D(Basis(), Vector3(0.375, 1.3, 0.12)), "glow"],
		["screen", "quad", Vector3(0.6, 0.94, 0), Transform3D(tilt, Vector3(0, 1.58, 0.105)), "screen"],
		["topscreen", "quad", Vector3(0.62, 0.34, 0), Transform3D(Basis(), Vector3(0, 2.36, 0.055)), "screen"],
		["seat", "cyl", Vector3(0.21, 0.09, 0), Transform3D(Basis(), Vector3(0, 0.72, 0.66)), "leather"],
		["post", "cyl", Vector3(0.035, 0.68, 0), Transform3D(Basis(), Vector3(0, 0.36, 0.66)), "chrome"],
		["foot", "cyl", Vector3(0.2, 0.03, 0), Transform3D(Basis(), Vector3(0, 0.015, 0.66)), "chrome"],
	]

## machines: [Transform3D (world), theme, seed]; builds every part as one MultiMesh for the lot
static func _machines(c: Control, ms: Array) -> void:
	for p: Array in _parts():
		var rows: Array = []
		for m: Array in ms:
			var xf: Transform3D = m[0] * (p[3] as Transform3D)
			var tc: Color = THEMES[int(m[1])][1]
			var mode := 1.0 if p[0] == "topscreen" else 0.0
			rows.append([xf, tc * ({ "deck": 0.18, "crest": 0.7 }.get(p[0], 1.0) as float), Color(float(m[2]), float(m[1]), mode, 0.0)])
		var mat := _mat(c, String(p[4]))
		var mi := _mm(c, _mesh(String(p[1]), p[2]), rows, mat, p[4] == "glow", p[4] == "screen")
		if p[4] in ["glow", "screen"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## a bank: two rows back to back along `along`, a lit sign over the middle with the game's name and its jackpot
static var _seed := 0
static func _slot_bank(c: Control, at: Vector3, along: Vector3, n: int, theme: int) -> void:
	var across := Vector3.UP.cross(along).normalized()     # the side the first row faces
	var ms: Array = []
	for side: float in [-1.0, 1.0]:
		var face := across * side
		for k in n:
			var p := at + along * ((k - (n - 1) * 0.5) * 0.78) + face * 0.36
			var b := Basis(Vector3.UP, atan2(face.x, face.z))
			_seed += 1
			ms.append([Transform3D(b, p), theme if k % 3 != 2 else (theme + 3) % 6, float(_seed) * 1.37])
			# about one stool in four has someone on it
			if (k * 5 + _seed) % 4 == 0:
				_spots.append([p + face * 0.66 + Vector3(0, 0.22, 0), atan2(-face.x, -face.z), "sit", "", ""])
	_machines(c, ms)
	# the sign: a lit box over the bank, the name both sides, and the progressive meter under it
	var tc: Color = THEMES[theme][1]
	var len := n * 0.78
	var sign_y := 3.45
	var yaw := atan2(across.x, across.z)
	c._box(Vector3(len * 0.62, 0.95, 0.35), at + Vector3(0, sign_y, 0), c.flat(tc.darkened(0.35), 0.3, 0.0, 0.7), null, yaw)
	c._box(Vector3(len * 0.62 + 0.12, 0.08, 0.4), at + Vector3(0, sign_y + 0.51, 0), _mat(c, "gold"), null, yaw)
	c._box(Vector3(len * 0.62 + 0.12, 0.08, 0.4), at + Vector3(0, sign_y - 0.51, 0), _mat(c, "gold"), null, yaw)
	c._box(Vector3(len * 0.5, 0.36, 0.3), at + Vector3(0, sign_y - 0.78, 0), c.flat(Color(0.02, 0.01, 0.01), 0.3), null, yaw)
	for pole: float in [-1.0, 1.0]:
		c._box(Vector3(0.08, 0.6, 0.08), at + along * (pole * len * 0.25) + Vector3(0, 2.95, 0), _mat(c, "chrome"))
	var name: String = THEMES[theme][0]
	var amount := 180000.0 + float((theme * 7919 + _seed * 104729) % 2400000)
	for side2: float in [-1.0, 1.0]:
		var off := across * (side2 * 0.19)
		var t: Variant = c._label(name, at + off + Vector3(0, sign_y + 0.04, 0), yaw + (0.0 if side2 > 0 else PI), Color(1.0, 0.86, 0.5) * 0.5, 84, 0.0085)
		t.outline_size = 10
		t.outline_modulate = Color(0.1, 0.03, 0.0)
		var mt: Variant = c._label("", at + across * (side2 * 0.16) + Vector3(0, sign_y - 0.78, 0), yaw + (0.0 if side2 > 0 else PI), Color(1.0, 0.18, 0.08) * 0.6, 72, 0.0075)
		meters.append([mt, amount, 0.6 + float(theme) * 0.17])
	# the end caps: a lit pillar at each end of the bank
	for e: float in [-1.0, 1.0]:
		c._box(Vector3(0.3, 2.2, 1.4), at + along * (e * (len * 0.5 + 0.2)) + Vector3(0, 1.1, 0), c.flat(Color(0.05, 0.045, 0.055), 0.2, 0.6), null, yaw)
		c._box(Vector3(0.32, 0.1, 1.42), at + along * (e * (len * 0.5 + 0.2)) + Vector3(0, 2.15, 0), c.flat(tc, 0.3, 0.0, 1.0), null, yaw)

## a carousel: machines in a ring facing out round a column carrying a crown and a turning drum sign
static func _carousel(c: Control, at: Vector3, theme: int) -> void:
	var ms: Array = []
	var n := 8
	for k in n:
		var a := TAU * k / n
		var face := Vector3(sin(a), 0, cos(a))
		_seed += 1
		ms.append([Transform3D(Basis(Vector3.UP, a), at + face * 1.45), theme, float(_seed) * 1.37])
		if k % 3 == 0:
			_spots.append([at + face * (1.45 + 0.66) + Vector3(0, 0.22, 0), atan2(-face.x, -face.z), "sit", "", ""])
	_machines(c, ms)
	var tc: Color = THEMES[theme][1]
	c._cyl(0.55, 3.0, at + Vector3(0, 1.5, 0), c.flat(Color(0.05, 0.045, 0.055), 0.2, 0.6))
	c._cyl(1.9, 0.9, at + Vector3(0, 3.6, 0), c.flat(tc.darkened(0.35), 0.3, 0.0, 0.7), null, -1.0, 32)
	c._cyl(1.98, 0.08, at + Vector3(0, 4.08, 0), _mat(c, "gold"), null, -1.0, 32)
	c._cyl(1.98, 0.08, at + Vector3(0, 3.12, 0), _mat(c, "gold"), null, -1.0, 32)
	for k2 in 4:
		var a2 := TAU * k2 / 4.0
		c._label(String(THEMES[theme][0]), at + Vector3(sin(a2), 0, cos(a2)) * 1.92 + Vector3(0, 3.62, 0), a2, Color(1.0, 0.86, 0.5) * 0.5, 64, 0.0075).outline_size = 8
	c._crown(at + Vector3(0, 4.5, 0), 0.6, c.flat(GOLD, 0.25, 1.0, 1.4))

# --------------------------------------------------------------------------------------------- tables
static func _felt(c: Control) -> Material:
	return c.flat(Color(0.03, 0.3, 0.14), 0.92, 0.0)

## a blackjack table facing +z rotated by `yaw`: the felt half-moon, the padded rail, chips, the shoe, the limit sign
static func _blackjack(c: Control, at: Vector3, yaw: float, limit: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	var t: Variant = c._cyl(1.55, 0.1, at + Vector3(0, 0.88, 0), _felt(c), null, -1.0, 32)
	t.scale = Vector3(1.0, 1.0, 0.62)
	t.rotation.y = yaw
	var rail: Variant = c._cyl(1.72, 0.14, at + Vector3(0, 0.84, 0), c.flat(Color(0.05, 0.03, 0.025), 0.5), null, -1.0, 32)
	rail.scale = Vector3(1.0, 1.0, 0.7)
	rail.rotation.y = yaw
	c._cyl(0.3, 0.8, at + Vector3(0, 0.4, 0), c.flat(Color(0.12, 0.06, 0.03), 0.45))
	c._box(Vector3(0.9, 0.06, 0.3), at + b * Vector3(0, 0.95, -0.62), c.flat(Color(0.15, 0.1, 0.06), 0.4))   # chip tray
	for k in 6:
		var a := PI * 0.12 + k * PI * 0.152
		var p := at + b * Vector3(cos(a) * 1.05, 0.945, sin(a) * 0.6)
		c._box(Vector3(0.09, 0.004, 0.13), p, c.flat(Color(0.96, 0.96, 0.93), 0.5), null, yaw + a)
		for s in 2 + k % 3:
			c._cyl(0.035, 0.012, p + b * Vector3(0.14, 0.006 + s * 0.013, 0.08), c.flat([Color(0.9, 0.1, 0.1), Color(0.1, 0.25, 0.9), Color(0.1, 0.1, 0.1), Color(0.1, 0.6, 0.2)][(k + s) % 4], 0.4), null, -1.0, 10)
		if k % 2 == 0:
			c._cyl(0.21, 0.08, at + b * Vector3(cos(a) * 1.95, 0.72, sin(a) * 1.25), _mat(c, "leather"))
			c._cyl(0.035, 0.7, at + b * Vector3(cos(a) * 1.95, 0.35, sin(a) * 1.25), _mat(c, "chrome"))
	# the limit sign on its post at the dealer's left
	var sp := at + b * Vector3(1.35, 0, -0.75)
	c._cyl(0.03, 1.5, sp + Vector3(0, 0.75, 0), _mat(c, "chrome"))
	c._box(Vector3(0.42, 0.26, 0.05), sp + Vector3(0, 1.58, 0), c.flat(Color(0.02, 0.02, 0.03), 0.3), null, yaw)
	c._label(limit, sp + b * Vector3(0, 1.58, 0.03), yaw, Color(1.0, 0.25, 0.1), 40, 0.0055)
	# the dealer, and two players seated
	_spots.append([at + b * Vector3(0, 0, -0.95), yaw, "work_counter", "dealer", ""])
	for k2: int in [1, 4]:
		var a3 := PI * 0.12 + k2 * PI * 0.152
		var seat := b * Vector3(cos(a3) * 1.95, 0.2, sin(a3) * 1.25)
		_spots.append([at + seat, atan2(-seat.x, -seat.z), "sit", "", ""])

static func _craps(c: Control, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	c._box(Vector3(5.4, 0.92, 2.5), at + Vector3(0, 0.46, 0), c.flat(Color(0.18, 0.08, 0.04), 0.4, 0.2), null, yaw)
	c._box(Vector3(5.0, 0.04, 2.1), at + Vector3(0, 0.82, 0), _felt(c), null, yaw)
	for e: float in [-1.0, 1.0]:
		c._box(Vector3(5.4, 0.2, 0.18), at + b * Vector3(0, 1.0, e * 1.2), c.flat(Color(0.05, 0.03, 0.025), 0.5), null, yaw)
		var pl: Variant = c._label("PASS LINE", at + b * Vector3(0, 0.845, e * 0.72), yaw, Color(0.95, 0.95, 0.85), 48, 0.008)
		pl.rotation = Vector3(-PI / 2, yaw + (0.0 if e > 0 else PI), 0)
	c._label("COME", at + b * Vector3(0, 0.845, 0), yaw, Color(0.95, 0.85, 0.3), 60, 0.009).rotation = Vector3(-PI / 2, yaw, 0)
	_spots.append([at + b * Vector3(0, 0, -1.6), yaw, "work_counter", "dealer", ""])
	for k in 4:
		var x := -1.9 + k * 1.25
		_spots.append([at + b * Vector3(x, 0, 1.65), yaw + PI, ["chat", "idle", "chat", "idle"][k], "", ""])

static func _roulette(c: Control, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	if not c._meshy("roulette.glb", at, yaw, 4.4):
		c._box(Vector3(4.2, 0.9, 1.7), at + Vector3(0, 0.45, 0), c.flat(Color(0.18, 0.08, 0.04), 0.4, 0.2), null, yaw)
		c._box(Vector3(4.0, 0.04, 1.5), at + Vector3(0, 0.92, 0), _felt(c), null, yaw)
	_spots.append([at + b * Vector3(-1.4, 0, -1.25), yaw, "work_counter", "dealer", ""])
	_spots.append([at + b * Vector3(0.6, 0, 1.3), yaw + PI, "chat", "", ""])

## the two pits right of the rotunda: blackjack round a podium, then roulette and craps; a hanging sign over each
static func _pits(c: Control) -> void:
	var limits := ["$25 - $2,500", "$15 - $1,000", "$50 - $5,000"]
	for k in 3:
		_blackjack(c, Vector3(12.0 + k * 4.4, 0, 7.6), PI, limits[k])
		_blackjack(c, Vector3(12.0 + k * 4.4, 0, 17.6), 0.0, limits[(k + 1) % 3])
	c._box(Vector3(1.6, 1.1, 0.8), Vector3(16.4, 0.55, 12.6), c.flat(Color(0.12, 0.06, 0.03), 0.4, 0.2))   # the pit podium
	c._box(Vector3(0.6, 0.4, 0.04), Vector3(16.4, 1.3, 12.6), c.flat(Color(0.1, 0.25, 0.45), 0.3, 0.0, 1.5))
	_spots.append([Vector3(16.4, 0, 13.4), PI, "wait", "dealer", "people-beige-suit"])
	_roulette(c, Vector3(12.5, 0, -12.0), 0.0)
	_roulette(c, Vector3(19.5, 0, -12.0), 0.0)
	_craps(c, Vector3(13.0, 0, -20.5), PI)
	_craps(c, Vector3(19.8, 0, -20.5), PI)
	for s: Array in [["BLACKJACK", Vector3(16.4, 4.6, 12.6)], ["ROULETTE  ·  CRAPS", Vector3(16.2, 4.6, -16.2)]]:
		var at: Vector3 = s[1]
		c._box(Vector3(7.0, 1.0, 0.25), at, c.flat(Color(0.32, 0.03, 0.05), 0.4, 0.0, 0.6))
		c._box(Vector3(7.2, 0.08, 0.3), at + Vector3(0, 0.54, 0), _mat(c, "gold"))
		c._box(Vector3(7.2, 0.08, 0.3), at + Vector3(0, -0.54, 0), _mat(c, "gold"))
		for side: float in [-1.0, 1.0]:
			c._label(String(s[0]), at + Vector3(0, 0, side * 0.14), 0.0 if side > 0 else PI, GOLD, 110, 0.009)
		for pole: float in [-2.8, 2.8]:
			c._box(Vector3(0.05, CEIL - at.y - 0.5, 0.05), Vector3(at.x + pole, (CEIL + at.y + 0.5) * 0.5, at.z), _mat(c, "chrome"))
		c._light(at + Vector3(0, -1.4, 0), Color(1.0, 0.86, 0.66), 2.0, 9.0)

# --------------------------------------------------------------------------------------------- the bar
static func _bar(c: Control, at: Vector3) -> void:
	var r := 6.6
	var onyx := _sh(c, "shader_type spatial;\n" + WORLD_VARY + NOISE + """
void fragment() {
	float a = atan(wp.z + 2.0, wp.x);
	vec2 p = vec2(a * 6.6, wp.y);
	float v = fbm(p * vec2(1.2, 2.2));
	float vein = smoothstep(0.03, 0.0, abs(fract(v * 4.0) - 0.5) - 0.02);
	vec3 col = mix(vec3(1.0, 0.62, 0.25), vec3(1.0, 0.85, 0.55), v);
	col = mix(col, vec3(0.45, 0.2, 0.06), vein * 0.6);
	ALBEDO = col * 0.4;
	EMISSION = col * (0.7 + 0.5 * v) * 1.3;
	ROUGHNESS = 0.15;
}
""")
	var front := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = r
	fm.bottom_radius = r
	fm.height = 1.02
	fm.cap_top = false
	fm.cap_bottom = false
	fm.radial_segments = 64
	front.mesh = fm
	front.material_override = onyx
	front.position = at + Vector3(0, 0.56, 0)
	c.world.add_child(front)
	c._cyl(r + 0.03, 0.06, at + Vector3(0, 0.03, 0), _mat(c, "gold"), null, -1.0, 64)
	var top := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.75
	tm.outer_radius = r + 0.45
	tm.rings = 64
	tm.ring_segments = 12
	top.mesh = tm
	top.scale = Vector3(1, 0.07, 1)
	top.position = at + Vector3(0, 1.1, 0)
	top.material_override = c.flat(Color(0.03, 0.025, 0.03), 0.08, 0.2)
	c.world.add_child(top)
	# video poker in the bar top, one at every seat, tilted to the drinker; stools round the outside
	var rows: Array = []
	var n := 18
	for k in n:
		var a := TAU * (k + 0.5) / n
		var out := Vector3(sin(a), 0, cos(a))
		var p := at + out * (r - 0.05) + Vector3(0, 1.16, 0)
		var bs := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.0)
		_seed += 1
		rows.append([Transform3D(bs.scaled(Vector3(0.6, 0.45, 1)), p), Color.WHITE, Color(float(_seed) * 1.37, float(k % 6), 0.0, 0.0)])
		var sp := at + out * (r + 0.85)
		c._cyl(0.22, 0.09, sp + Vector3(0, 0.78, 0), _mat(c, "leather"))
		c._cyl(0.035, 0.76, sp + Vector3(0, 0.38, 0), _mat(c, "chrome"))
		if k % 4 == 1:
			_spots.append([sp + Vector3(0, 0.28, 0), atan2(-out.x, -out.z), "sit", "", ""])
	_mm(c, _mesh("quad", Vector3(0.5, 0.36, 0)), rows, _mat(c, "screen"), false, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the bottle tower in the middle, lit shelves of bottles
	c._cyl(2.2, 4.6, at + Vector3(0, 2.3, 0), c.flat(Color(0.14, 0.08, 0.04), 0.35, 0.2), null, -1.0, 32)
	var bottle_cols := [Color(0.9, 0.55, 0.15), Color(0.3, 0.8, 0.4), Color(0.9, 0.2, 0.3), Color(0.5, 0.7, 1.0), Color(0.95, 0.9, 0.6)]
	var brows: Array = []
	for shelf in 4:
		c._cyl(2.35, 0.05, at + Vector3(0, 1.4 + shelf * 0.8, 0), c.flat(GOLD, 0.2, 1.0, 1.5), null, -1.0, 32)
		for k3 in 22:
			var a3 := TAU * k3 / 22.0 + shelf * 0.3
			brows.append([Transform3D(Basis(), at + Vector3(sin(a3) * 2.25, 1.6 + shelf * 0.8, cos(a3) * 2.25)), bottle_cols[(k3 + shelf) % 5], Color()])
	var bottle := CylinderMesh.new()
	bottle.top_radius = 0.035
	bottle.bottom_radius = 0.06
	bottle.height = 0.32
	bottle.radial_segments = 8
	_mm(c, bottle, brows, _mat(c, "glow"), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c._cyl(2.5, 0.25, at + Vector3(0, 4.7, 0), c.flat(GOLD, 0.2, 1.0, 0.8), null, -1.0, 32)
	c._label("THE GILDED ROUND", at + Vector3(0, 4.7, 2.52), 0.0, Color(0.15, 0.05, 0.0), 56, 0.008)
	for k4 in 2:
		var a4 := PI * 0.15 + k4 * PI * 0.9
		_spots.append([at + Vector3(sin(a4), 0, cos(a4)) * 4.6, a4, "work_counter", "bartender", ""])

# --------------------------------------------------------------------------------------------- around the walls
## the sportsbook: a wall of screens, a ticker under it, three rows of recliners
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
	q.size = Vector2(25.0, 4.6)
	wall.mesh = q
	wall.material_override = m
	wall.position = Vector3(21.0, 3.5, z + 0.06)
	c.world.add_child(wall)
	c._box(Vector3(25.6, 4.9, 0.12), Vector3(21.0, 3.45, z), c.flat(Color(0.02, 0.02, 0.025), 0.3))
	c._label("THE LINE  SPORTSBOOK", Vector3(21.0, 6.55, z + 0.1), 0.0, GOLD, 80, 0.0075)
	var seat: Variant = c.flat(Color(0.36, 0.13, 0.08), 0.45)
	for row in 3:
		var rz := z + 7.0 + row * 2.6
		c._box(Vector3(22.0, 0.75, 0.5), Vector3(21.0, 0.375 + row * 0.18, rz - 0.6), c.flat(Color(0.1, 0.06, 0.035), 0.4))   # the counter in front
		c._box(Vector3(22.0, 0.04, 0.55), Vector3(21.0, 0.77 + row * 0.18, rz - 0.6), c.flat(Color(0.03, 0.025, 0.03), 0.1))
		for k in 14:
			var x := 11.0 + k * 1.55
			c._box(Vector3(0.9, 0.5, 0.9), Vector3(x, 0.25, rz + 0.3), seat)
			c._box(Vector3(0.9, 0.75, 0.25), Vector3(x, 0.75, rz + 0.75), seat)
			if (k + row) % 5 == 1:
				_spots.append([Vector3(x, -0.05, rz + 0.25), PI, "sit", "", ""])
	c._light(Vector3(21.0, 4.0, z + 8.0), Color(0.6, 0.75, 1.0), 1.4, 14.0)

## the high-limit salon behind glass on the right: a gold portal, its own slots and a private table
static func _high_limit(c: Control) -> void:
	var x := 27.4
	var glass: Variant = c.glass(Color(0.85, 0.78, 0.6, 0.18))
	for seg: Array in [[8.0, 17.5], [21.5, 36.0]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		c._box(Vector3(0.08, 3.2, z1 - z0), Vector3(x, 1.6, (z0 + z1) * 0.5), glass)
		c._box(Vector3(0.14, 0.12, z1 - z0), Vector3(x, 3.26, (z0 + z1) * 0.5), _mat(c, "gold"))
		c._box(Vector3(0.18, 0.5, z1 - z0), Vector3(x, 0.25, (z0 + z1) * 0.5), c.flat(Color(0.2, 0.09, 0.05), 0.4))
	for pz: float in [17.5, 21.5]:
		c._box(Vector3(0.5, 4.4, 0.5), Vector3(x, 2.2, pz), _mat(c, "gold"))
	c._box(Vector3(0.5, 0.9, 4.5), Vector3(x, 4.85, 19.5), c.flat(Color(0.08, 0.03, 0.03), 0.3))
	c._label("HIGH LIMIT SALON", Vector3(x - 0.27, 4.85, 19.5), -PI * 0.5, GOLD, 90, 0.008)
	var ms: Array = []
	for k in 8:
		var p := Vector3(34.4, 0, 10.0 + k * 0.9)
		_seed += 1
		ms.append([Transform3D(Basis(Vector3.UP, -PI * 0.5), p), 4, float(_seed) * 1.37])
	_machines(c, ms)
	_blackjack(c, Vector3(31.0, 0, 28.0), -PI * 0.5, "$500 - $25,000")
	c._light(Vector3(31.0, CEIL - 1.0, 22.0), Color(1.0, 0.82, 0.6), 2.0, 12.0)

static func _cashier(c: Control) -> void:
	var z := -L * 0.5
	c._box(Vector3(15.0, 1.15, 1.2), Vector3(-22.0, 0.575, z + 1.4), c.flat(Color(0.2, 0.09, 0.05), 0.35))
	c._box(Vector3(15.0, 0.06, 1.3), Vector3(-22.0, 1.18, z + 1.4), c.flat(Color(0.03, 0.025, 0.03), 0.1))
	for k in 31:
		c._box(Vector3(0.04, 1.9, 0.04), Vector3(-29.4 + k * 0.49, 2.15, z + 1.95), _mat(c, "gold"))
	c._box(Vector3(15.2, 0.12, 0.12), Vector3(-22.0, 3.1, z + 1.95), _mat(c, "gold"))
	c._box(Vector3(15.0, 0.9, 0.2), Vector3(-22.0, 3.7, z + 1.9), c.flat(Color(0.32, 0.03, 0.05), 0.4))
	c._label("CASHIER", Vector3(-22.0, 3.7, z + 2.02), 0.0, GOLD, 110, 0.009)
	for k2 in 3:
		_spots.append([Vector3(-26.0 + k2 * 4.0, 0, z + 0.8), 0.0, "work_counter", "dealer", "civ-business"])
	# the lifts to the residences, the spa and the skydeck
	for k3 in 4:
		var x := -7.5 + k3 * 3.4
		c._box(Vector3(2.4, 3.2, 0.12), Vector3(x, 1.6, z + 0.12), c.flat(GOLD, 0.12, 1.0))
		c._box(Vector3(0.04, 3.2, 0.14), Vector3(x, 1.6, z + 0.13), c.flat(Color(0.12, 0.08, 0.03), 0.4, 0.5))
		c._box(Vector3(2.8, 0.5, 0.2), Vector3(x, 3.6, z + 0.15), c.flat(Color(0.08, 0.05, 0.03), 0.3))
	c._label("RESIDENCES  ·  SPA  ·  SKYDECK", Vector3(-2.4, 3.6, z + 0.27), 0.0, Color(1.0, 0.88, 0.6), 64, 0.008)

## columns where the floor's structure shows: cream, mirror panels, gold capitals; clear of the aisles
static func _columns(c: Control) -> void:
	var cream: Variant = c.flat(Color(0.86, 0.76, 0.6), 0.4)
	var mirror: Variant = c.flat(Color(0.62, 0.5, 0.36), 0.12, 0.55)
	for x: float in [-27.0, 27.0]:
		for z: float in [-24.0, -8.0, 8.0, 24.0]:
			if x > 0.0 and z > 6.0:
				continue   # the salon's glass runs there
			var at := Vector3(x, 0, z)
			c._box(Vector3(1.2, CEIL, 1.2), at + Vector3(0, CEIL * 0.5, 0), cream)
			for k in 4:
				var d := Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, 0, 0.61)
				c._box(Vector3(0.8, 3.6, 0.02), at + Vector3(0, 3.2, 0) + d, mirror, null, k * PI * 0.5)
			c._box(Vector3(1.4, 0.4, 1.4), at + Vector3(0, CEIL - 0.3, 0), _mat(c, "gold"))
			c._box(Vector3(1.36, 0.25, 1.36), at + Vector3(0, 0.125, 0), _mat(c, "gold"))
			c._box(Vector3(1.32, 0.1, 1.32), at + Vector3(0, 1.3, 0), _mat(c, "gold"))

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
	var budget := int(40 * share)
	var order: Array = range(_spots.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa := String(_spots[a][3]) != ""
		var sb := String(_spots[b][3]) != ""
		if sa != sb:
			return sa
		return (a % 2) < (b % 2) if (a % 2) != (b % 2) else a < b)
	var placed := 0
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

## every frame: the progressive jackpots climb (a cent at a time, like the real meters)
static func step(dt: float) -> void:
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
