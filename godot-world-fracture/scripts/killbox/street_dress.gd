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

const PALM := "res://models/city/palm.glb"
const SHOPS := ["KAIJU RAMEN", "NOVA OPTICS", "PULSE ARCADE", "HOLO HAUS", "CHROME & CO", "NIGHT MARKET", "SYNTH BAR", "VOLT CAFE",
	"ORBIT TICKETS", "DATA DUMPLING", "VELVET SALON", "GRID GAMES", "AFTERHOURS", "NEON NOODLE", "STATIC RECORDS", "LUMEN TECH"]
const CARS := ["res://models/fleet/street-racer-lod.glb", "res://models/fleet/muscle-car-lod.glb", "res://models/fleet/volt-hatch.glb", "res://models/fleet/luxury-sedan.glb"]
const VAN := "res://models/fleet/tech-transport.glb"

const GROUND := """
shader_type spatial;
uniform vec4 street = vec4(-56.0, -5.0, 56.0, 5.0);      // the vehicle street: x0, z0, x1, z1
uniform vec4 plaza = vec4(-14.0, -14.0, 14.0, 14.0);
uniform float avenue_x = 30.0;                            // the avenues run along z at |x| > this
uniform vec3 neon_a : source_color = vec3(1.0, 0.2, 0.75);
uniform vec3 neon_b : source_color = vec3(0.2, 0.85, 1.0);
uniform sampler2D interiors : filter_nearest;             // 1 inside a building (its floor is stone), 0 outside
uniform vec4 interiors_rect = vec4(-56.0, -46.0, 112.0, 92.0);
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
	bool on_street = p.y > street.y && p.y < street.w;
	bool on_avenue = abs(p.x) > avenue_x && abs(p.x) < 55.0 && abs(p.y) < 44.0;
	bool on_plaza = p.x > plaza.x && p.x < plaza.z && p.y > plaza.y && p.y < plaza.w && !on_street;
	float n = vn(p * 0.4) * 0.6 + vn(p * 2.0) * 0.4;
	vec3 col;
	float rough;
	float gloss = 0.0;
	if (inside > 0.5) {
		// polished stone tiles inside: black and white, a gold pin line
		// large polished slabs in warm grey, a darker border band every third, faint veining
		vec2 t = p / 1.2;
		float band = step(0.5, mod(floor(t.x / 3.0) + floor(t.y / 3.0), 2.0));
		col = mix(vec3(0.42, 0.4, 0.38), vec3(0.3, 0.29, 0.28), band * 0.6) * (0.92 + 0.12 * h21(floor(t))) * (0.9 + 0.12 * vn(p * 2.5));
		vec2 f = abs(fract(t) - 0.5);
		col = mix(col, vec3(0.8, 0.62, 0.3), aa(0.485 - max(f.x, f.y)) * 0.6 * (1.0 - smoothstep(0.03, 0.1, fw)));
		rough = 0.12;
		gloss = 0.6;
	} else if (on_street || on_avenue) {
		// asphalt: dark, grainy, lines painted on it
		col = vec3(0.045, 0.045, 0.055) * (0.8 + 0.4 * vn(p * 6.0)) * (0.9 + 0.2 * n);
		rough = 0.5;
		float paint = 0.0;
		vec3 pc = vec3(0.85, 0.85, 0.8);
		if (on_street) {
			float cz = abs(p.y);
			paint += aa(abs(cz - 0.18) - 0.06) * step(abs(p.x), 55.0);            // the double yellow
			pc = cz < 0.4 ? vec3(0.95, 0.75, 0.15) : pc;
			paint += aa(abs(cz - 2.5) - 0.06) * step(0.5, fract(p.x / 6.0));        // the lane dashes
			paint += aa(abs(cz - 4.6) - 0.08);                                      // the edge lines
			// the crosswalks at the plaza mouths
			float zebra = step(abs(abs(p.x) - 16.0), 2.0) * step(0.5, fract(p.y / 1.2)) * step(cz, 4.4);
			paint = max(paint, zebra);
			pc = zebra > 0.5 ? vec3(0.9, 0.9, 0.88) : pc;
		} else {
			float ax = abs(p.x) - (avenue_x + 12.5);
			paint += aa(abs(ax) - 0.07) * step(0.5, fract(p.y / 6.0));
		}
		col = mix(col, pc * 0.8, clamp(paint, 0.0, 1.0) * (1.0 - smoothstep(0.05, 0.2, fw)));
		gloss = 1.0;
	} else {
		// paving: sidewalks, the plaza and the spawn courts in 1 m slabs (the plaza in a fan of lighter stone)
		vec2 t = p / (on_plaza ? 1.2 : 1.0);
		vec2 f = abs(fract(t) - 0.5);
		float joint = aa(0.47 - max(f.x, f.y));
		vec3 slab = on_plaza ? vec3(0.32, 0.3, 0.34) : vec3(0.2, 0.2, 0.23);
		col = slab * (0.94 + 0.1 * h21(floor(t))) * (0.9 + 0.16 * n);
		col = mix(col, col * 0.45, joint * (1.0 - smoothstep(0.03, 0.12, fw)));
		if (on_plaza) {
			float ring = aa(abs(length(p) - 11.0) - 0.15) + aa(abs(length(p) - 6.5) - 0.1);
			col = mix(col, vec3(0.75, 0.75, 0.8), clamp(ring, 0.0, 1.0) * 0.6);
		}
		rough = 0.6;
		gloss = 0.55;
	}
	// rain: puddles where the ground dips, and every wet surface mirrors the neon round it
	float puddle = smoothstep(0.58, 0.7, vn(p * 0.28 + 13.0) * 0.7 + vn(p * 1.3) * 0.3) * gloss * (1.0 - inside);
	vec3 V = normalize(wp - CAMERA_POSITION_WORLD);
	float fres = 0.05 + 0.95 * pow(1.0 - clamp(-V.y, 0.0, 1.0), 4.0);
	vec2 r = p + V.xz / max(-V.y, 0.08) * 3.0;
	vec3 glow = mix(neon_a, neon_b, smoothstep(0.3, 0.7, vn(r * 0.05))) * smoothstep(0.45, 0.8, vn(r * 0.11 + 4.0));
	col = mix(col, col * 0.35, puddle);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.04, puddle);
	METALLIC = 0.2 * gloss;
	SPECULAR = 0.6;
	EMISSION = glow * fres * (0.25 * gloss + 1.1 * puddle) + vec3(1.0, 0.85, 0.6) * 0.04 * inside;
}
"""

## the shop glass at street level: a lit interior behind mullions, shelves and people as soft silhouettes, a sign band
const STORE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 sign_col : source_color = vec3(1.0, 0.2, 0.75);
uniform float seed = 0.0;
uniform float len = 10.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float u = uv.x * len;
	float y = 1.0 - uv.y;                       // 0 at the pavement, 1 at the top of the sign band
	float shop = floor(u / 5.0);
	float su = fract(u / 5.0);
	vec3 lit = mix(tint, vec3(h21(vec2(shop, seed + 2.0)), h21(vec2(shop, seed + 4.0)), h21(vec2(shop, seed + 6.0))), 0.35) * (0.55 + 0.45 * h21(vec2(shop, seed)));
	vec3 c = vec3(0.02);
	float e = 0.0;
	vec3 em = vec3(0.0);
	if (y < 0.78) {
		// glass: the shop behind it, brighter up top (ceiling lights), shelves, shoppers, a dark kick plate
		float gy = y / 0.78;
		float mull = step(0.96, fract(su * 3.0)) + step(su, 0.02) + step(0.98, su);
		float kick = step(gy, 0.08);
		float shelf = step(0.5, fract(gy * 6.0)) * step(gy, 0.7) * step(0.3, h21(vec2(floor(su * 9.0), shop + seed)));
		float person = smoothstep(0.06, 0.0, abs(fract(su * 2.0 + h21(vec2(shop, 3.0))) - 0.5) - 0.05) * step(gy, 0.55) * step(0.5, h21(vec2(shop, seed + 9.0)));
		em = lit * (0.35 + 0.65 * gy) * (1.0 - 0.45 * shelf) * (1.0 - 0.8 * person);
		em *= (1.0 - mull) * (1.0 - kick);
		c = mix(vec3(0.03), vec3(0.6, 0.6, 0.62), mull);
	} else {
		// the sign band: the shop's colour behind its name (the name itself is a Label3D)
		float band = smoothstep(0.78, 0.8, y) * (1.0 - smoothstep(0.98, 1.0, y));
		vec3 sc = mix(sign_col, vec3(h21(vec2(shop, 1.0)), h21(vec2(shop, 2.0)), h21(vec2(shop, 7.0))) * 0.8 + 0.2, 0.5);
		em = sc * band * 0.7;
		c = vec3(0.04);
	}
	ALBEDO = c;
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
	EMISSION = em * 0.95;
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
			var m := _mat(STORE, { "tint": Color(1.0, 0.82, 0.58).lerp(trim[k % trim.size()], 0.25), "sign_col": trim[k % trim.size()], "seed": float(k) * 3.7, "len": len })
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(len, minf(4.1, wall_h - 0.3))
			mi.mesh = q
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(mi)
			mi.global_transform = Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), (a + b) * 0.5 + face * 0.17 + Vector3(0, minf(4.1, wall_h - 0.3) * 0.5, 0))
			view.signs.append(mi)
			# the names along the sign band, one shop per 5 m
			var n := int(len / 5.0)
			for s in n:
				var t := (s + 0.5) / maxf(n, 1)
				var lab := Label3D.new()
				lab.text = SHOPS[(k * 5 + s) % SHOPS.size()]
				lab.font_size = 64
				lab.pixel_size = 0.0075
				lab.modulate = Color(1, 1, 1) * 1.6
				lab.outline_size = 12
				lab.outline_modulate = (trim[(k + s) % trim.size()] as Color)
				lab.shaded = false
				lab.double_sided = false
				world.add_child(lab)
				lab.global_transform = Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), a.lerp(b, t) + face * 0.2 + Vector3(0, minf(4.1, wall_h - 0.3) * 0.885, 0))
				view.signs.append(lab)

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
	_mm(world, _cyl(0.85, 0.55, 0.95), _flat(Color(0.22, 0.22, 0.25), 0.7), planters)
	_glb_mm(world, PALM, palms, 7.5)
	# benches facing the street, holo ad columns at the plaza corners
	var benches: Array = []
	for x3 in [-36.0, -8.0, 8.0, 36.0]:
		for s4: float in [-1.0, 1.0]:
			var bp := Vector3(x3, y0, s4 * 7.2)
			if free.call(bp, 1.2):
				benches.append(Transform3D(Basis(Vector3.UP, 0.0 if s4 < 0 else PI), bp + Vector3(0, 0.45, 0)))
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
