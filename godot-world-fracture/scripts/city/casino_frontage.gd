extends RefCounted
## The Neon City Grand Casino's street front as a Las Vegas resort (owner, Dec 3 14:21: "i want my casino to look like
## las Vegas"). The podium (casino.glb) and the colour-cycling tower behind it stay; in front of them:
##  - a porte-cochère cantilevered over the sidewalk on gold tie rods: its underside a field of warm bulbs with a chase
##    running through them, a gold fascia with the name, chaser bulbs along its edges
##  - glass doors in gold, a red carpet between brass stanchions and velvet ropes, a valet stand, palms in planters
##  - light washing up the facade
##  - the marquee: a tall sign on the podium roof, broadside to the avenue, an LED board cycling the casino's messages
##    under a bulb-framed name, gold pylons down to the roof
## Nothing stands in the walkway: the canopy hangs from the facade, the ropes and planters keep to the wall.
## Built in the podium's frame: origin on the facade line at its middle, +x toward the road, podium at -x.

const GOLD := Color(0.95, 0.72, 0.32)
const MESSAGES := ["JACKPOTS OVER $10,000,000", "LIVE TONIGHT ON THE SKYDECK", "THE GILDED ROUND · OPEN 24 HOURS",
	"HIGH LIMIT SALON", "THE LINE SPORTSBOOK · EVERY GAME LIVE", "THE GOLDEN LOTUS SPA"]

const BULBS := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec2 count = vec2(40.0, 1.0);
uniform float chase = 1.0;
void fragment() {
	vec2 g = UV * count;
	vec2 f = fract(g) - 0.5;
	float n = floor(g.x) + floor(g.y) * 3.0;
	float on = mix(1.0, 0.35 + 0.65 * step(mod(n - floor(TIME * 9.0), 3.0), 0.5), chase);
	float bulb = smoothstep(0.34, 0.18, length(f));
	vec3 warm = vec3(1.0, 0.82, 0.5);
	ALBEDO = mix(vec3(0.08, 0.05, 0.02), warm * (1.2 + 1.8 * on), bulb);
}
"""

const LED := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float slot = 0.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float scene = mod(floor(t / 5.0), 3.0);
	vec3 col;
	if (scene < 1.0) {
		// gold rays turning round the middle, coins falling
		vec2 p = (uv - 0.5) * vec2(1.4, 1.0);
		float a = atan(p.y, p.x) + t * 0.4;
		col = mix(vec3(0.5, 0.05, 0.08), vec3(1.0, 0.7, 0.2), step(0.5, fract(a / 6.28318 * 16.0)) * 0.6);
		vec2 c = vec2(uv.x * 10.0, uv.y * 6.0 - t * 1.5);
		vec2 ci = floor(c);
		float coin = smoothstep(0.32, 0.25, length(fract(c) - 0.5)) * step(0.6, h2(ci));
		col = mix(col, vec3(1.0, 0.85, 0.3) * 1.4, coin);
	} else if (scene < 2.0) {
		// a stage in lights: beams sweeping over a crowd
		col = vec3(0.04, 0.02, 0.12);
		for (int k = 0; k < 5; k++) {
			float x = 0.2 * float(k) + 0.1 + 0.08 * sin(t * 1.3 + float(k));
			float beam = smoothstep(0.06, 0.0, abs(uv.x - x - (1.0 - uv.y) * 0.3 * sin(t + float(k) * 2.0)));
			col += vec3(0.4 + 0.6 * h2(vec2(float(k), 1.0)), 0.3, 1.0) * beam * (1.0 - uv.y) * 0.9;
		}
		col = mix(col, vec3(0.0), step(0.82, uv.y) * step(0.5, fract(uv.x * 40.0 + sin(uv.x * 30.0) * 0.3)));
	} else {
		// cards fanned on green felt
		col = vec3(0.03, 0.3, 0.14);
		for (int k = 0; k < 5; k++) {
			float a = (float(k) - 2.0) * 0.22 + 0.05 * sin(t);
			vec2 q = uv - vec2(0.5, 0.75);
			q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * q;
			q += vec2(0.0, 0.32);
			float card = step(abs(q.x), 0.09) * step(abs(q.y), 0.14);
			col = mix(col, mix(vec3(0.97), vec3(0.85, 0.1, 0.1), step(abs(q.y + 0.08), 0.03) * step(abs(q.x + 0.05), 0.03)), card);
		}
	}
	col *= 0.85 + 0.15 * step(0.3, fract(uv.y * 120.0));     // the board's LED rows
	ALBEDO = col * 1.3;
}
"""

static func _flat(c: Color, rough := 0.5, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func _sm(code: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

static func _box(p: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = mat
	p.add_child(mi)
	return mi

static func _quad(p: Node3D, size: Vector2, at: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = at
	mi.rotation = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

static func _cyl(p: Node3D, r: float, a: Vector3, b: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 10
	mi.mesh = c
	var d := (b - a).normalized()
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, d, x.cross(d)), (a + b) * 0.5)
	mi.material_override = mat
	p.add_child(mi)

static func _label(p: Node3D, text: String, at: Vector3, yaw: float, c: Color, size: int, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 12
	l.outline_modulate = Color(0.12, 0.04, 0.0)
	l.shaded = false
	l.double_sided = false
	l.position = at
	l.rotation.y = yaw
	p.add_child(l)
	return l

## facade: the podium's street face (x = facade line, z = its middle); toward_road: +1 or -1 in world x; size: the podium
## (x = width along the street, y = height, z = depth)
static func build(parent: Node3D, facade: Vector3, toward_road: float, size: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "CasinoFrontage"
	root.position = facade
	root.rotation.y = 0.0 if toward_road > 0.0 else PI
	parent.add_child(root)
	var gold := _flat(GOLD, 0.22, 1.0, 0.25)
	var half_w := minf(size.x * 0.5 - 0.3, 8.0)
	var top := size.y
	# --- the porte-cochère
	var cy := 6.5
	var depth := 6.2
	_box(root, Vector3(depth, 0.5, half_w * 2.0), Vector3(depth * 0.5, cy + 0.25, 0), _flat(Color(0.12, 0.08, 0.05), 0.5, 0.3))
	_box(root, Vector3(0.35, 1.3, half_w * 2.0 + 0.3), Vector3(depth, cy + 0.2, 0), gold)
	var under := _sm(BULBS, { "count": Vector2(half_w * 2.0 * 2.2, depth * 2.2), "chase": 0.6 })
	_quad(root, Vector2(half_w * 2.0 - 0.3, depth - 0.3), Vector3(depth * 0.5, cy - 0.02, 0), Vector3(PI * 0.5, PI * 0.5, 0), under)
	for e: float in [cy + 0.95, cy - 0.55]:
		_quad(root, Vector2(half_w * 2.0 + 0.3, 0.16), Vector3(depth + 0.18, e, 0), Vector3(0, PI * 0.5, 0), _sm(BULBS, { "count": Vector2((half_w * 2.0 + 0.3) * 3.0, 1.0) }))
	_label(root, "NEON CITY GRAND CASINO", Vector3(depth + 0.19, cy + 0.2, 0), PI * 0.5, Color(1.0, 0.8, 0.45) * 1.3, 120, 0.0075)
	for z: float in [-half_w + 0.8, -half_w * 0.33, half_w * 0.33, half_w - 0.8]:
		_cyl(root, 0.05, Vector3(0.1, cy + 4.2, z), Vector3(depth - 0.2, cy + 0.5, z), gold)
		_box(root, Vector3(0.3, 0.5, 0.3), Vector3(0.15, cy + 4.2, z), gold)
	# --- the doors, the carpet, the ropes, the valet stand
	# the doors: dark glass mirroring the street, the casino's warm lights glimpsed through it
	var door_glass := _sm("""
shader_type spatial;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 u = vec2(wp.z, wp.y);
	vec3 inside = mix(vec3(0.5, 0.3, 0.12), vec3(0.08, 0.05, 0.03), smoothstep(0.3, 3.0, u.y));
	vec2 g = u * vec2(1.3, 1.6);
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5;
	float bokeh = smoothstep(0.32, 0.2, length(f)) * step(0.55, h(cell)) * step(2.4, u.y);
	inside += vec3(1.0, 0.75, 0.42) * bokeh * 0.8;
	ALBEDO = vec3(0.015);
	METALLIC = 0.5;
	ROUGHNESS = 0.04;
	EMISSION = inside * 0.6;
}
""")
	for k in 5:
		var z2 := -4.0 + k * 2.0
		_box(root, Vector3(0.04, 4.2, 1.9), Vector3(0.12, 2.1, z2), door_glass)
		_box(root, Vector3(0.14, 4.4, 0.12), Vector3(0.14, 2.2, z2 - 1.0), gold)
	_box(root, Vector3(0.14, 0.14, 10.2), Vector3(0.14, 4.35, 0), gold)
	_box(root, Vector3(4.2, 0.03, 5.0), Vector3(2.2, 0.2, 0), _flat(Color(0.55, 0.03, 0.06), 0.9))
	var brass := _flat(Color(0.9, 0.7, 0.35), 0.25, 1.0)
	var velvet := _flat(Color(0.55, 0.02, 0.06), 0.6)
	for side: float in [-1.0, 1.0]:
		for k2 in 4:
			var at := Vector3(0.9 + k2 * 1.2, 0.2, side * 2.75)
			_cyl(root, 0.035, at, at + Vector3(0, 0.95, 0), brass)
			if k2 < 3:
				_cyl(root, 0.025, at + Vector3(0, 0.85, 0), at + Vector3(1.2, 0.85, 0), velvet)
	_box(root, Vector3(0.6, 1.1, 0.5), Vector3(4.6, 0.75, -4.2), _flat(Color(0.12, 0.06, 0.03), 0.4))
	_box(root, Vector3(0.7, 0.06, 0.6), Vector3(4.6, 1.33, -4.2), gold)
	# palms in gold planters just past the canopy's ends (under it their fronds vanished into it), lit from below
	var palm_path := "res://models/city/palm.glb"
	for z3: float in [-half_w - 1.4, half_w + 1.4]:
		_box(root, Vector3(1.4, 0.8, 1.4), Vector3(1.0, 0.4, z3), gold)
		if ResourceLoader.exists(palm_path):
			var palm := (load(palm_path) as PackedScene).instantiate() as Node3D
			var holder := Node3D.new()
			holder.add_child(palm)
			var bb := _aabb(palm)
			var s := 6.0 / maxf(bb.size.y, 0.01)   # below the 6.5 m canopy, so the crowns show
			palm.scale = Vector3.ONE * s
			palm.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s)
			holder.position = Vector3(1.0, 0.8, z3)
			holder.rotation.y = z3
			root.add_child(holder)
			var up := OmniLight3D.new()
			up.position = Vector3(1.6, 1.2, z3)
			up.light_color = Color(1.0, 0.85, 0.6)
			up.light_energy = 2.0
			up.omni_range = 9.0
			root.add_child(up)
	# --- light washing up the facade and pooling under the canopy
	for z4: float in [-half_w * 0.6, 0.0, half_w * 0.6]:
		var o := OmniLight3D.new()
		o.position = Vector3(1.6, cy - 1.2 if z4 == 0.0 else 1.0, z4)
		o.light_color = Color(1.0, 0.8, 0.55)
		o.light_energy = 3.0 if z4 == 0.0 else 2.0
		o.omni_range = 11.0 if z4 == 0.0 else 9.0
		root.add_child(o)
	# --- the marquee on the roof, broadside to the avenue at the podium's near end
	var mz := -half_w - 0.4
	var mx := -size.z * 0.3
	var bw := 11.0
	var b0 := top + 6.0
	var bh := 13.0
	for lx: float in [mx - bw * 0.42, mx + bw * 0.42]:
		_box(root, Vector3(0.9, b0 + bh - top, 0.9), Vector3(lx, (top + b0 + bh) * 0.5, mz), gold)
	_box(root, Vector3(bw + 0.6, bh + 0.6, 0.7), Vector3(mx, b0 + bh * 0.5, mz), _flat(Color(0.06, 0.04, 0.03), 0.3, 0.4))
	var led := _sm(LED)
	for f: float in [-1.0, 1.0]:
		_quad(root, Vector2(bw, bh * 0.62), Vector3(mx, b0 + bh * 0.31, mz + f * 0.37), Vector3(0, 0.0 if f > 0 else PI, 0), led)
	# the name box over the board, framed in bulbs, and the message line under the picture
	var ny2 := b0 + bh * 0.81
	_box(root, Vector3(bw + 1.4, bh * 0.36, 1.0), Vector3(mx, ny2, mz), _flat(Color(0.35, 0.03, 0.06), 0.4, 0.0, 0.5))
	var msgs: Array = []
	for f2: float in [-1.0, 1.0]:
		var zf := mz + f2 * 0.52
		var yaw := 0.0 if f2 > 0 else PI
		for e3: float in [ny2 + bh * 0.18 - 0.1, ny2 - bh * 0.18 + 0.1]:
			_quad(root, Vector2(bw + 1.4, 0.22), Vector3(mx, e3, zf), Vector3(0, yaw, 0), _sm(BULBS, { "count": Vector2((bw + 1.4) * 3.0, 1.0) }))
		_label(root, "NEON CITY", Vector3(mx, ny2 + 1.2, zf + f2 * 0.01), yaw, Color(1.0, 0.9, 0.7) * 1.6, 220, 0.009)
		_label(root, "GRAND CASINO", Vector3(mx, ny2 - 0.9, zf + f2 * 0.01), yaw, Color(1.0, 0.82, 0.4) * 1.9, 300, 0.012)
		var m := _label(root, MESSAGES[0], Vector3(mx, b0 + bh * 0.62 * 0.12, mz + f2 * 0.4), yaw, Color(1.0, 0.95, 0.8) * 1.5, 150, 0.009)
		msgs.append(m)
	root.set_meta("messages", msgs)
	return root

## every frame with the street's clock: the board's message changes every five seconds with its picture
static func step(root: Node3D, t: float) -> void:
	if root == null or not root.has_meta("messages"):
		return
	var text: String = MESSAGES[int(t / 5.0) % MESSAGES.size()]
	for l: Label3D in root.get_meta("messages"):
		if l.text != text:
			l.text = text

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
