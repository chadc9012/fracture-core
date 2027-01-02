extends RefCounted
## Frontier landforms (owner, Nov 28: "Create more terrain like Shangri-la frontier"): the big, bright fantasy-MMO land
## that anime's world is built from, in the regions' own rock — forests of sheer stone spires with grass and trees on
## their caps, natural stone arches, a gorge between cliff walls glittering with crystal, islets hanging in the air and
## pouring waterfalls, falls stepping down terraces. Generic landforms, nothing of the show's own places.
##
## Every piece is built from region data at load like region_board.gd's: whole groups fold into one mesh per material
## (a spire forest is two draws), the spires' and arches' feet are boxes in `r.extra_boxes` so the operator walks round
## them, and each group marks a board spot (look-dev: `eye:board:<name>`). `build(r, rng)` places the set per map.

const WaterfallFX := preload("res://scripts/vfx/waterfall_fx.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Flora := preload("res://scripts/region_flora.gd")
const Board := preload("res://scripts/region_board.gd")
const Set := preload("res://scripts/vfx/fracture_set.gd")

## per map: what the frontier adds (rock colour, cap colour, how much of each)
const LANDS := {
	"veridan": {"rock": Color(0.58, 0.57, 0.5), "cap": Color(0.27, 0.37, 0.15), "spires": 22, "arches": 2, "islets": 4, "terraces": 1, "gorge": ""},
	"eldergrove": {"rock": Color(0.55, 0.55, 0.48), "cap": Color(0.26, 0.36, 0.14), "spires": 18, "arches": 2, "islets": 3, "terraces": 1, "gorge": ""},
	"riverdale": {"rock": Color(0.6, 0.58, 0.52), "cap": Color(0.3, 0.39, 0.17), "spires": 12, "arches": 1, "islets": 2, "terraces": 1, "gorge": ""},
	"solara": {"rock": Color(0.74, 0.54, 0.34), "cap": Color(0.78, 0.62, 0.4), "spires": 16, "arches": 3, "islets": 0, "terraces": 0, "gorge": "amber"},
	"frostspire": {"rock": Color(0.5, 0.53, 0.58), "cap": Color(0.92, 0.95, 1.0), "spires": 14, "arches": 1, "islets": 0, "terraces": 0, "gorge": "ice"},
	"frostveil": {"rock": Color(0.5, 0.53, 0.58), "cap": Color(0.92, 0.95, 1.0), "spires": 12, "arches": 1, "islets": 0, "terraces": 0, "gorge": "ice"},
	"crystal-badlands": {"rock": Color(0.36, 0.33, 0.4), "cap": Color(0.28, 0.34, 0.18), "spires": 16, "arches": 2, "islets": 4, "terraces": 0, "gorge": "violet"},
	"azure-isles": {"rock": Color(0.62, 0.6, 0.55), "cap": Color(0.25, 0.38, 0.16), "spires": 10, "arches": 2, "islets": 2, "terraces": 0, "gorge": ""},
}

const GORGE_COLS := {"ice": Color(0.45, 0.85, 1.0), "violet": Color(0.7, 0.35, 1.0), "amber": Color(1.0, 0.7, 0.3)}

static func build(r: Node, rng: RandomNumberGenerator) -> void:
	var land: Dictionary = LANDS.get(String(r.map_id), {})
	if land.is_empty():
		return
	var before: int = r._world.get_child_count()
	r.set_meta("frontier_clear", [])
	var rock := rock_material(land.rock, land.cap)
	var cap := cap_material(land.cap)
	var half: float = r.span() * 0.5
	# the spire forest: one cluster in the most open quarter of the map
	if int(land.spires) > 0:
		var c := _open_quarter(r, rng, half)
		spire_forest(r, c, half * 0.22, int(land.spires), rock, cap, land, rng)
		Board.spot(r, "spires", c, 120.0)
	# the islets hang over the spire forest's edge and the open land, falls pouring off them
	for i in int(land.islets):
		var at := Board._open_spot(r, Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)) * half, 160.0, 50.0)
		islet(r, at, rng.randf_range(16.0, 30.0), rng.randf_range(70.0, 130.0), rock, cap, rng)
		_clear(r, at, 30.0)
		if i == 0:
			Board.spot(r, "islet", at, 90.0)
	for i in int(land.arches):
		var at := Board._open_spot(r, Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7)) * half, 150.0, 60.0)
		arch(r, at, rng.randf_range(40.0, 70.0), rng.randf() * TAU, rock, cap, rng)
		if i == 0:
			Board.spot(r, "arch", at, 40.0)
	for i in int(land.terraces):
		var at := Board._open_spot(r, Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * half, 150.0, 70.0)
		terraces(r, at, rock, cap, rng)
		Board.spot(r, "terraces", at, 40.0)
	if String(land.gorge) != "":
		var at := Board._open_spot(r, Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * half, 200.0, 90.0)
		gorge(r, at, rng.randf() * PI, rock, GORGE_COLS[land.gorge], rng)
		Board.spot(r, "gorge", at, 40.0)
	_clear_trees(r, r.get_meta("frontier_clear", []), before)

## the forest stood thick round the new rock and hid it from the ground: every tree instance (the multimeshes built before
## the landforms) inside a landform's clearing is scaled to nothing, so each stands in a glade with a view to it
static func _clear_trees(r: Node, circles: Array, before: int) -> void:
	if circles.is_empty():
		return
	for i in mini(before, r._world.get_child_count()):
		var mmi := r._world.get_child(i) as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		for k in mm.instance_count:
			var t := mmi.transform * mm.get_instance_transform(k)
			for c: Vector3 in circles:
				if Vector2(t.origin.x - c.x, t.origin.z - c.y).length() < c.z:
					mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
					break

static func _clear(r: Node, at: Vector2, rad: float) -> void:
	var a: Array = r.get_meta("frontier_clear", [])
	a.append(Vector3(at.x, at.y, rad))
	r.set_meta("frontier_clear", a)

## the quarter of the map with the fewest places in it (the forest needs room), its middle pulled a little inward
static func _open_quarter(r: Node, rng: RandomNumberGenerator, half: float) -> Vector2:
	var best := Vector2.ZERO
	var best_n := 1 << 30
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c: Vector2 = q * half * 0.5
		var n := 0
		for p in r.m.pois:
			if (r._loc(p.x, p.z) as Vector2).distance_to(c) < half * 0.4:
				n += 1
		if n < best_n and not r.over_water(c.x, c.y):
			best_n = n
			best = c
	return Board._open_spot(r, best, half * 0.2, 60.0)

# ------------------------------------------------------------------------------------------------ the spire forest

## sheer pinnacles 50-190 m tall, close together, each narrowing at the waist and bulging at its beds, leaning a little,
## a grass cap draped over the lip and a few trees on top; the whole forest is one rock mesh and one cap mesh
static func spire_forest(r: Node, c: Vector2, rad: float, n: int, rock: Material, cap: Material, land: Dictionary, rng: RandomNumberGenerator) -> void:
	var rs := SurfaceTool.new()
	rs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops: Array[Transform3D] = []
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < n and tries < n * 12:
		tries += 1
		var a := rng.randf() * TAU
		var d := rad * sqrt(rng.randf())
		var at := c + Vector2(cos(a), sin(a)) * d
		var sr := rng.randf_range(7.0, 16.0)
		if r.over_water(at.x, at.y) or not Board._clear_of_places(r, at, sr + 26.0):
			continue
		var crowd := false
		for p in placed:
			if Vector2(p.x, p.z).distance_to(at) < (p.y + sr) * 1.15:
				crowd = true
				break
		if crowd:
			continue
		placed.append(Vector3(at.x, sr, at.y))
		# taller in the middle of the forest
		var mid := 1.0 - d / rad
		var h := rng.randf_range(50.0, 110.0) + mid * rng.randf_range(20.0, 80.0)
		var top := _spire(r, rs, cs, at, sr, h, rng)
		r.extra_boxes.append(AABB(Vector3(at.x - sr * 0.8, top.y - h - 10.0, at.y - sr * 0.8), Vector3(sr * 1.6, h + 10.0, sr * 1.6)))
		_clear(r, at, sr + 14.0)
		# a few trees on the cap
		if String(land.get("gorge", "")) != "ice":
			for k in rng.randi_range(1, 3):
				var o := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * sr
				tops.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(8.0, 14.0)), top + Vector3(o.x, -0.5, o.y)))
	_add(r, rs, rock, true)
	_add(r, cs, cap, false)
	var lods := Flora.tree_lods("broadleaf", 1.0)
	if not lods.is_empty() and not tops.is_empty():
		r._multimesh(lods[1][0], tops, null, 2200.0, false)

## one spire into the rock and cap tools; returns the middle of its cap
static func _spire(r: Node, rs: SurfaceTool, cs: SurfaceTool, at: Vector2, sr: float, h: float, rng: RandomNumberGenerator) -> Vector3:
	const N := 14
	var prof := [[-8.0, 1.3], [0.0, 1.22], [0.12, 1.0], [0.3, 0.86], [0.45, 0.76], [0.58, 0.82], [0.72, 0.92], [0.86, 0.88], [0.96, 0.98], [1.0, 1.02]]
	var low := INF
	for k in 8:
		var t := TAU * k / 8.0
		low = minf(low, r._h(at.x + cos(t) * sr, at.y + sin(t) * sr))
	var base := Vector3(at.x, low - 2.0, at.y)
	var lean := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.0, 0.08) * h
	var ph := rng.randf() * TAU
	var v0: int = int(rs.get_meta("n", 0))
	var rings: Array = []
	for li in prof.size():
		var y: float = float(prof[li][0]) if li == 0 else float(prof[li][0]) * h
		var f := clampf(y / h, 0.0, 1.0)
		var ring: Array[Vector3] = []
		for k in N:
			var t := TAU * k / N
			var rr: float = sr * float(prof[li][1]) * (0.86 + 0.1 * sin(t * 3.0 + ph + li * 0.7) + 0.06 * sin(t * 7.0 + li * 1.9) + rng.randf_range(-0.04, 0.04))
			var p := base + Vector3(cos(t) * rr + lean.x * f * f, y, sin(t) * rr + lean.y * f * f)
			ring.append(p)
			rs.set_uv(Vector2(float(k) / N, f))
			rs.add_vertex(p)
		rings.append(ring)
	for li in prof.size() - 1:
		for k in N:
			var a0: int = v0 + li * N + k
			var a1: int = v0 + li * N + (k + 1) % N
			var b0: int = v0 + (li + 1) * N + k
			var b1: int = v0 + (li + 1) * N + (k + 1) % N
			rs.add_index(a0)
			rs.add_index(a1)
			rs.add_index(b0)
			rs.add_index(a1)
			rs.add_index(b1)
			rs.add_index(b0)
	rs.set_meta("n", v0 + prof.size() * N)
	# the cap: grass draped over the lip (a skirt a little out and down) and a low dome over the top
	var lip: Array = rings[rings.size() - 1]
	var mid := Vector3.ZERO
	for p in lip:
		mid += p
	mid /= float(N)
	var c0: int = int(cs.get_meta("n", 0))
	for p in lip:
		var out: Vector3 = (p - mid) * 1.06 + mid + Vector3(0, -2.2, 0)
		cs.add_vertex(out)
	for p in lip:
		cs.add_vertex((p - mid) * 1.04 + mid + Vector3(0, 0.6, 0))
	var top := mid + Vector3(0, sr * 0.22, 0)
	cs.add_vertex(top)
	for k in N:
		var a0: int = c0 + k
		var a1: int = c0 + (k + 1) % N
		var b0: int = c0 + N + k
		var b1: int = c0 + N + (k + 1) % N
		cs.add_index(a0)
		cs.add_index(a1)
		cs.add_index(b0)
		cs.add_index(a1)
		cs.add_index(b1)
		cs.add_index(b0)
		cs.add_index(c0 + 2 * N)
		cs.add_index(b0)
		cs.add_index(b1)
	cs.set_meta("n", c0 + 2 * N + 1)
	return top

static func _add(r: Node, st: SurfaceTool, mat: Material, shadow: bool) -> MeshInstance3D:
	if int(st.get_meta("n", 0)) == 0:
		return null
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r._world.add_child(mi)
	return mi

## the spires' rock: vertical flutes worn down the faces and thin beds across them, darker low down and in the flutes,
## the cap colour creeping over ledges that face up; fine detail fades with distance (Flora's rock read as plaid from afar)
static func rock_material(col: Color, moss: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform vec3 col : source_color;
uniform vec3 moss : source_color;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float ang = atan(wn.z, wn.x);
	float around = (wp.x * wn.z - wp.z * wn.x);
	float far = clamp(length(VERTEX) / 400.0, 0.0, 1.0);
	// flutes run down the faces but only a few times taller than wide: stretched 50:1 (the old 0.02) they read as poured
	// taffy from the ground (region-vs-reference pass, Jan 2, Solara's spires against its key art)
	float flute = vn(vec2(around * 0.35, wp.y * 0.09)) * 0.6 + vn(vec2(around * 1.3, wp.y * 0.3)) * 0.4 * (1.0 - far);
	// the beds are what the eye reads first on weathered sandstone: uneven thickness, a thin dark parting under each
	// harder bed, the harder beds paler and standing out
	float bh = wp.y * 0.55 + vn(vec2(around * 0.04, wp.y * 0.02)) * 3.0;
	float bed = 0.5 + 0.5 * sin(bh) * 0.6 + 0.2 * sin(bh * 2.7 + 1.3);
	float part = smoothstep(0.9, 0.99, fract(bh / 6.2832 + vn(vec2(around * 0.1, 0.0)) * 0.15));
	float hard = step(0.55, vn(vec2(floor(bh / 6.2832), 3.0)));
	float grit = vn(vec2(around * 4.0, wp.y * 4.0)) * (1.0 - far);
	float shade = 0.74 + 0.22 * flute;
	shade *= (0.86 + 0.2 * bed + 0.1 * hard) * (1.0 - 0.35 * part * (1.0 - far));
	shade *= 0.93 + 0.14 * grit;
	shade *= mix(0.75, 1.0, smoothstep(0.0, 40.0, wp.y));
	vec3 c = col * shade;
	float up = smoothstep(0.45, 0.8, wn.y) * (0.6 + 0.4 * vn(wp.xz * 0.2));
	c = mix(c, moss * (0.8 + 0.3 * flute), up);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("moss", Vector3(moss.r, moss.g, moss.b))
	return m

## grass (or snow, or dust) on the caps: a soft two-tone with patches, darker in the folds
static func cap_material(col: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform vec3 col : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float n = vn(wp.xz * 0.08) * 0.6 + vn(wp.xz * 0.5) * 0.3 + vn(wp.xz * 3.0) * 0.1;
	ALBEDO = col * (0.75 + 0.35 * n);
	SPECULAR = 0.2;
	ROUGHNESS = 0.95;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	return m

# ------------------------------------------------------------------------------------------------ arches

## a natural stone arch: two thick legs rising out of the ground and a span between them, thinning toward the keystone,
## swept as rings along a curve; grass along its back
static func arch(r: Node, at: Vector2, width: float, yaw: float, rock: Material, cap: Material, rng: RandomNumberGenerator) -> void:
	var dir := Vector2(cos(yaw), sin(yaw))
	var a := at - dir * width * 0.5
	var b := at + dir * width * 0.5
	var ga: float = r._h(a.x, a.y)
	var gb: float = r._h(b.x, b.y)
	var rise := width * rng.randf_range(0.55, 0.8)
	var thick := width * rng.randf_range(0.11, 0.16)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 12
	const SEG := 26
	var side := Vector3(-dir.y, 0, dir.x)
	var pts: Array[Vector3] = []
	for i in SEG + 1:
		var t := float(i) / SEG
		# legs a little splayed: the curve runs past its feet into the ground
		var x := lerpf(-0.56, 0.56, t)
		var y := rise * (1.0 - pow(absf(x) / 0.5, 2.2)) + lerpf(ga, gb, t) - 4.0
		pts.append(Vector3(at.x, 0, at.y) + Vector3(dir.x, 0, dir.y) * x * width + Vector3(0, y, 0))
	for i in pts.size():
		var t := float(i) / SEG
		var tang := (pts[mini(i + 1, SEG)] - pts[maxi(i - 1, 0)]).normalized()
		var nrm := tang.cross(side).normalized()
		var rr := thick * (1.0 + 0.9 * pow(absf(t - 0.5) * 2.0, 2.0)) * (0.92 + rng.randf_range(-0.05, 0.05))
		for k in N:
			var th := TAU * k / N
			var off := side * cos(th) * rr * 1.25 + nrm * sin(th) * rr
			st.set_uv(Vector2(float(k) / N, t))
			st.add_vertex(pts[i] + off * (1.0 + 0.08 * sin(th * 3.0 + i)))
	for i in SEG:
		for k in N:
			var a0 := i * N + k
			var a1 := i * N + (k + 1) % N
			var b0 := (i + 1) * N + k
			var b1 := (i + 1) * N + (k + 1) % N
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a1)
			st.add_index(a1)
			st.add_index(b0)
			st.add_index(b1)
	st.set_meta("n", 1)
	_add(r, st, rock, true)
	# grass along the back of the span
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4, SEG - 3):
		var p := pts[i]
		var tang := (pts[i + 1] - pts[i - 1]).normalized()
		var nrm := tang.cross(side).normalized()
		var rr := thick * (1.0 + 0.9 * pow(absf(float(i) / SEG - 0.5) * 2.0, 2.0))
		cs.add_vertex(p + nrm * rr * 1.02 + side * rr * 1.0)
		cs.add_vertex(p + nrm * rr * 1.08)
		cs.add_vertex(p + nrm * rr * 1.02 - side * rr * 1.0)
	for i in SEG - 8:
		for k in 2:
			var a0 := i * 3 + k
			var b0 := (i + 1) * 3 + k
			cs.add_index(a0)
			cs.add_index(b0)
			cs.add_index(a0 + 1)
			cs.add_index(a0 + 1)
			cs.add_index(b0)
			cs.add_index(b0 + 1)
	cs.set_meta("n", 1)
	_add(r, cs, cap, false)
	_clear(r, at, width * 0.75)
	# the legs block the way
	for foot in [a, b]:
		var gy: float = r._h(foot.x, foot.y)
		r.extra_boxes.append(AABB(Vector3(foot.x - thick * 1.3, gy - 2.0, foot.y - thick * 1.3), Vector3(thick * 2.6, rise * 0.6, thick * 2.6)))

# ------------------------------------------------------------------------------------------------ islets

## an islet hanging `alt` metres over the land: a grassy top, roots of rock hanging under it, two falls pouring off its
## lip into mist (the fall fades out long before the ground — spray, not a column), a few trees on top
static func islet(r: Node, at: Vector2, rad: float, alt: float, rock: Material, cap: Material, rng: RandomNumberGenerator) -> void:
	var g: float = r._h(at.x, at.y)
	var root := Node3D.new()
	root.position = Vector3(at.x, g + alt, at.y)
	var body := Board._sky_island(rad, rng)
	body.material_override = rock
	root.add_child(body)
	var top := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = rad * 0.92
	cyl.bottom_radius = rad * 1.0
	cyl.height = 1.6
	cyl.radial_segments = 18
	top.mesh = cyl
	top.material_override = cap
	top.position.y = 0.4
	root.add_child(top)
	var lods := Flora.tree_lods("broadleaf", 1.0)
	if not lods.is_empty():
		for k in rng.randi_range(2, 4):
			var t := MeshInstance3D.new()
			t.mesh = lods[1][0]
			var o := Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.55, 0.55)) * rad
			t.position = Vector3(o.x, 1.0, o.y)
			t.scale = Vector3.ONE * rng.randf_range(9.0, 15.0)
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(t)
	for j in 2:
		var a := rng.randf() * TAU
		var drop := alt * rng.randf_range(0.35, 0.55)
		var fall := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(3.0, 6.0), drop)
		fall.mesh = q
		fall.material_override = _spray_fall_material()
		fall.position = Vector3(cos(a) * rad * 0.95, -drop * 0.5 + 0.6, sin(a) * rad * 0.95)
		fall.rotation.y = atan2(cos(a), sin(a))
		root.add_child(fall)
		if j == 0:
			Sound.emitter(root, "waterfall", fall.position, -4.0, 80.0)
	r._world.add_child(root)

## a fall that thins to spray as it drops (the board's islet falls never reach the ground): waterfall_fx.gd's sheet
static func _spray_fall_material() -> ShaderMaterial:
	return WaterfallFX.sheet(true)

# ------------------------------------------------------------------------------------------------ terraces

## falls stepping down a stair of three grassy shelves into a pool of mist
static func terraces(r: Node, at: Vector2, rock: Material, cap: Material, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	var dir := Vector2(cos(rng.randf() * TAU), sin(rng.randf() * TAU)).normalized()
	var base: float = Board._rise(r, at, 30.0)
	for k in 3:
		var p := at - dir * (k * 22.0)
		var rad := 30.0 - k * 6.0
		var h := base + 18.0 + (2 - k) * 0.0 + k * 16.0
		var top := Board._mesa(r, root, p, rad, h, rock, rng)
		var lid := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = rad * 0.82
		cyl.bottom_radius = rad * 0.84
		cyl.height = 1.0
		lid.mesh = cyl
		lid.material_override = cap
		lid.position = Vector3(p.x, top + 0.3, p.y)
		root.add_child(lid)
		# the fall off this shelf's front, toward the next one down
		var fp := p + dir * rad * 0.8
		var gy: float = r._h(fp.x, fp.y) if k == 0 else top - 16.0
		var drop := maxf(top - gy, 6.0)
		var fall := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(6.0, 9.0), drop)
		fall.mesh = q
		fall.material_override = Board._fall_material()
		fall.position = Vector3(fp.x, top - drop * 0.5, fp.y)
		fall.rotation.y = atan2(dir.x, dir.y)
		root.add_child(fall)
		WaterfallFX.foot(root, Vector3(fp.x + dir.x * 1.5, top - drop, fp.y + dir.y * 1.5), q.size.x)
		Sound.emitter(root, "waterfall", fall.position, -2.0, 70.0)
		r.extra_boxes.append(AABB(Vector3(p.x - rad * 0.7, top - h - 4.0, p.y - rad * 0.7), Vector3(rad * 1.4, h + 4.0, rad * 1.4)))
	_clear(r, at - dir * 22.0, 70.0)
	var mist := Board._mist(Color(0.9, 0.95, 1.0), 12.0)
	var mp := at + dir * 34.0
	mist.position = Vector3(mp.x, r._h(mp.x, mp.y) + 1.0, mp.y)
	root.add_child(mist)
	r._world.add_child(root)

# ------------------------------------------------------------------------------------------------ the crystal gorge

## two long cliff walls 40-70 m high facing each other across a 40 m floor, both built of overlapping spires so their
## faces are fluted, crystal clusters glowing along the floor and the walls' feet
static func gorge(r: Node, at: Vector2, yaw: float, rock: Material, col: Color, rng: RandomNumberGenerator) -> void:
	var dir := Vector2(cos(yaw), sin(yaw))
	var side := Vector2(-dir.y, dir.x)
	var rs := SurfaceTool.new()
	rs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var p := at + dir * (i * 16.0 - 64.0) + side * s * (26.0 + rng.randf_range(0.0, 6.0))
			var sr := rng.randf_range(10.0, 14.0)
			var h := rng.randf_range(40.0, 70.0) * (1.0 - absf(i - 4) * 0.05)
			_spire(r, rs, cs, p, sr, h, rng)
			r.extra_boxes.append(AABB(Vector3(p.x - sr * 0.7, r._h(p.x, p.y) - 4.0, p.y - sr * 0.7), Vector3(sr * 1.4, h, sr * 1.4)))
	_add(r, rs, rock, true)
	_add(r, cs, rock, false)
	_clear(r, at, 90.0)
	var holder := Node3D.new()
	r._world.add_child(holder)
	var ground := func(x: float, z: float) -> float: return r._h(x, z)
	for i in 5:
		var p := at + dir * (i * 30.0 - 60.0) + side * rng.randf_range(-12.0, 12.0)
		Set.crystals(holder, Vector3(p.x, r._h(p.x, p.y), p.y), rng.randf_range(6.0, 11.0), rng.randi_range(6, 10), col, rng, ground)
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 2.5
	glow.omni_range = 60.0
	glow.position = Vector3(at.x, r._h(at.x, at.y) + 8.0, at.y)
	holder.add_child(glow)
