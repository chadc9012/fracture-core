extends RefCounted
## Ocean Drive (owner, Dec 5: "make neon city like South beach Miami with a touch of the Caribbeans", "make it look like
## these images" — his South Beach picture): Neon City's day street (the "coast" style) opens on the sea side onto the
## beach instead of a second row of buildings. Per tile, out from the sidewalk on side +1:
##   a low white seawall with gaps to the sand, sea oats at its foot, coconut palms in a neat row (the owner's promenade
##   layout: 9 m apart, a 5° lean), the white-coral sand falling gently to the water with a darker damp band, red
##   lifeguard stands, striped umbrellas with loungers and towels, then the sea — clear turquoise over the sand out to deep
##   blue (the owner's ocean_shoreline_water.gdshader with his south_beach preset: coast_water.gd), boats at anchor offshore.
## The other side keeps its buildings, washed in the art-deco pastels (pastel() below; street_slice._buildings) with
## vertical sign fins.

const Beaches := preload("res://scripts/world/beaches.gd")
const Promenade := preload("res://scripts/world/coastal_promenade_layout.gd")
const Switcher := preload("res://scripts/world/destination_switcher.gd")

const SAND_W := 62.0        # wall to waterline
const SEA_W := 900.0
const DROP := 1.6           # the sand falls this far from the wall's foot to the waterline
const WATER_Y := -1.45
## art-deco pastels for the facades (the owner's picture: pink, mint, lemon, powder blue, peach, lilac)
const PASTELS := [Color(1.0, 0.78, 0.8), Color(0.74, 0.95, 0.84), Color(1.0, 0.95, 0.7), Color(0.76, 0.88, 1.0), Color(1.0, 0.84, 0.7), Color(0.86, 0.8, 1.0)]
## the sign fins (original names)
const SIGNS := ["TIDEWATER", "SEAGLASS", "HALCYON", "AURELIA", "SANDPIPER", "MARISOL", "LUMEN", "OCEANA"]

static func build(s: Node, k: int, root: Node3D) -> void:
	var half: float = s.ROAD_W * 0.5 + s.WALK_W
	var L: float = s.LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + k * 37
	var preset := Switcher.apply_biome_for_tag("south_beach")
	var sand_col: Color = preset.sand
	# --- the sand: a gentle slope from the wall's foot to the waterline and on under the water
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the dry beach, the berm's face (a step down a few metres above the tide line), the swash slope, the shelf
	var xs := [0.0, 4.0, 14.0, 30.0, SAND_W - 14.0, SAND_W - 9.0, SAND_W, SAND_W + 20.0, SAND_W + 60.0, SAND_W + 140.0]
	var ys := [0.0, -0.15, -0.45, -0.7, -0.88, WATER_Y + 0.22, WATER_Y - 0.05, WATER_Y - 1.4, WATER_Y - 4.0, WATER_Y - 12.0]
	for i in xs.size() - 1:
		var x0: float = half + 0.6 + xs[i]
		var x1: float = half + 0.6 + xs[i + 1]
		var a := Vector3(x0, ys[i], -L * 0.5)
		var b := Vector3(x1, ys[i + 1], -L * 0.5)
		var c := Vector3(x1, ys[i + 1], L * 0.5)
		var d := Vector3(x0, ys[i], L * 0.5)
		for v in [a, b, c, a, c, d]:
			st.set_uv(Vector2(v.x, v.z) * 0.25)
			st.add_vertex(v)
	st.generate_normals()
	var sand := MeshInstance3D.new()
	sand.mesh = st.commit()
	# the owner's shoreline terrain shader (Dec 6) keyed to the sea's level, his South Beach sand and wet band (Dec 5)
	var shore_m: ShaderMaterial = preload("res://scripts/world/coast_water.gd").sand_material(WATER_Y, sand_col)
	shore_m.set_shader_parameter("wet_band_height", float(Switcher.for_land("neon-city").get("wet_band", 0.22)))
	sand.material_override = shore_m
	sand.name = "Beach"
	root.add_child(sand)
	# --- the sea
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(SEA_W, L)
	pm.subdivide_width = 256          # (his note: enough subdivision for the swell to roll onto the beach smoothly)
	pm.subdivide_depth = 128
	sea.mesh = pm
	sea.position = Vector3(half + 0.6 + SAND_W - 6.0 + SEA_W * 0.5, WATER_Y, 0)
	# the owner's ocean & shoreline foam shader (Dec 6), his South Beach preset
	sea.material_override = preload("res://scripts/world/coast_water.gd").material("neon-city", false)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.name = "Sea"
	root.add_child(sea)
	preload("res://scripts/vfx/planar_reflection.gd").water(sea)   # true reflections on a graphics card (owner, Dec 25)
	# --- the seawall, with a gap to the sand every 40 m
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.93, 0.92, 0.88)
	wall.roughness = 0.8
	var z := -L * 0.5
	while z < L * 0.5:
		var seg := minf(34.0, L * 0.5 - z)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.55, 0.95, seg)
		mi.mesh = bm
		mi.material_override = wall
		mi.position = Vector3(half + 0.3, 0.3, z + seg * 0.5)
		root.add_child(mi)
		z += seg + 6.0
	# --- along the sand: palms (the owner's 9 m spacing, 5° lean), sea oats, stands, umbrellas, loungers, towels
	var palm_xf: Array[Transform3D] = []
	var oat_xf: Array[Transform3D] = []
	z = -L * 0.5 + 4.0
	while z < L * 0.5:
		var lean := Basis(Vector3.BACK, deg_to_rad(rng.randf_range(-5.0, 5.0))) * Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(-5.0, 5.0)))
		palm_xf.append(Transform3D(lean.rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), Vector3(half + 3.4, -0.1, z)))
		z += 9.0
	for i in 140:
		var p := Vector3(half + 1.3 + rng.randf() * 3.5, -0.05, rng.randf_range(-L * 0.5, L * 0.5))
		oat_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), p))
	_palms(root, palm_xf)
	var om := StandardMaterial3D.new()
	om.vertex_color_use_as_albedo = true
	om.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mm(root, Promenade._oats_mesh(), oat_xf, om)
	var face_sea := Basis(Vector3.UP, PI * 0.5)       # the stands' +z turned to +x
	var stands: Array[Transform3D] = []
	var umb: Array = [[], [], [], []]
	var lou: Array = [[], [], [], []]
	var towels: Array = [[], [], [], []]
	z = -L * 0.5 + 25.0
	while z < L * 0.5 - 10.0:
		var sx := half + 0.6 + SAND_W * 0.62
		stands.append(Transform3D(face_sea, Vector3(sx, _sand_y(sx - half - 0.6, xs, ys), z)))
		# a cluster round each stand
		for u in 6 + rng.randi() % 5:
			var ux := half + 0.6 + rng.randf_range(12.0, SAND_W * 0.72)
			var uz := z + rng.randf_range(-28.0, 28.0)
			var ci := rng.randi() % 4
			var y := _sand_y(ux - half - 0.6, xs, ys)
			(umb[ci] as Array).append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(ux, y - 0.1, uz)))
			if rng.randf() < 0.6:
				for sd in [-0.9, 0.9]:
					(lou[ci] as Array).append(Transform3D(face_sea.rotated(Vector3.UP, PI), Vector3(ux + 0.6, _sand_y(ux + 0.6 - half - 0.6, xs, ys), uz + sd)))
			else:
				for t in 2:
					(towels[(ci + t) % 4] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(ux + 1.8, y + 0.02, uz + (t - 0.5) * 2.2)))
		z += 55.0
	var red := Beaches.tower_mesh(Color(0.86, 0.16, 0.12), Color(0.96, 0.96, 0.94))
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 0.7
	_mm(root, red, stands, tm)
	var ucols := [[Color(0.98, 0.84, 0.3), Color(0.3, 0.75, 0.85)], [Color(0.95, 0.45, 0.7), Color(0.97, 0.97, 0.95)],
		[Color(0.35, 0.7, 0.95), Color(0.97, 0.97, 0.95)], [Color(0.6, 0.9, 0.5), Color(0.98, 0.84, 0.3)]]
	var pads := [Color(0.95, 0.4, 0.6), Color(0.3, 0.75, 0.85), Color(0.98, 0.84, 0.3), Color(0.6, 0.85, 0.45)]
	var towel_cols := [Color(0.95, 0.35, 0.65), Color(0.55, 0.9, 0.4), Color(0.75, 0.45, 0.95), Color(0.98, 0.8, 0.25)]
	for ci in 4:
		var um := StandardMaterial3D.new()
		um.vertex_color_use_as_albedo = true
		um.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mm(root, Beaches.umbrella_mesh(ucols[ci][0], ucols[ci][1]), _typed(umb[ci]), um)
		var lm := StandardMaterial3D.new()
		lm.vertex_color_use_as_albedo = true
		_mm(root, Beaches.lounger_mesh(pads[ci]), _typed(lou[ci]), lm)
		var tw := StandardMaterial3D.new()
		tw.albedo_color = towel_cols[ci]
		tw.roughness = 0.95
		var tb := BoxMesh.new()
		tb.size = Vector3(1.0, 0.03, 1.9)
		_mm(root, tb, _typed(towels[ci]), tw)
	# --- beachgoers (GTA 6's crowded Vice City sand, the owner's South Beach picture): people standing in twos and threes
	# by the umbrellas and down at the water's edge, in summer colours (crowd.gd's bystanders, one draw call)
	var spots: Array = []
	z = -L * 0.5 + 6.0
	while z < L * 0.5 - 6.0:
		var group := 1 + rng.randi() % 3
		var gx := half + 0.6 + rng.randf_range(10.0, SAND_W + 2.0)
		var gz := z + rng.randf_range(-4.0, 4.0)
		for g in group:
			var px := gx + rng.randf_range(-1.5, 1.5)
			var pz := gz + rng.randf_range(-1.5, 1.5)
			spots.append([Vector3(px, _sand_y(px - half - 0.6, xs, ys) - 0.18, pz), rng.randf() * TAU])
		z += rng.randf_range(5.0, 11.0)
	var people = load("res://scripts/city/crowd.gd").new()
	root.add_child(people)
	people.place(spots, 300 + k)
	summer(people)
	# --- boats at anchor offshore (the fleet's speedboat; never built here)
	const BOAT := "res://models/fleet/craft/corsair-speedboat.glb"
	if ResourceLoader.exists(BOAT):
		for b in 3:
			var node := (load(BOAT) as PackedScene).instantiate() as Node3D
			var bb := Beaches._aabb_of(node)
			var kk := 10.0 / maxf(maxf(bb.size.x, bb.size.z), 0.01)
			node.scale = Vector3.ONE * kk
			node.position = Vector3(half + SAND_W + rng.randf_range(70.0, 190.0), WATER_Y - bb.position.y * kk - bb.size.y * kk * 0.2, rng.randf_range(-L * 0.45, L * 0.45))
			node.rotation.y = rng.randf() * TAU
			root.add_child(node)

## summer colours for a crowd (crowd.gd): swimwear and beach shirts, not city jackets
static func summer(c: Node) -> void:
	var mat: ShaderMaterial = c.get("_mat")
	if mat == null:
		return
	var bright := [Color(0.98, 0.45, 0.45), Color(0.2, 0.75, 0.8), Color(0.98, 0.85, 0.3), Color(0.96, 0.96, 0.94), Color(0.95, 0.5, 0.75),
		Color(0.4, 0.8, 0.45), Color(0.98, 0.6, 0.3), Color(0.55, 0.7, 0.98), Color(0.9, 0.3, 0.35), Color(0.3, 0.5, 0.85)]
	mat.set_shader_parameter("jackets", PackedVector3Array(bright.map(func(k: Color) -> Vector3: return Vector3(k.r, k.g, k.b))))
	mat.set_shader_parameter("trousers", PackedVector3Array([Vector3(0.2, 0.35, 0.6), Vector3(0.9, 0.88, 0.82), Vector3(0.95, 0.5, 0.4), Vector3(0.25, 0.6, 0.55), Vector3(0.12, 0.14, 0.2), Vector3(0.8, 0.7, 0.5)]))

static func _typed(a: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for t in a:
		out.append(t)
	return out

static func _sand_y(x: float, xs: Array, ys: Array) -> float:
	for i in xs.size() - 1:
		if x <= float(xs[i + 1]):
			return lerpf(float(ys[i]), float(ys[i + 1]), (x - float(xs[i])) / maxf(float(xs[i + 1]) - float(xs[i]), 0.01))
	return float(ys[ys.size() - 1])

static func _mm(root: Node3D, mesh: Mesh, xf: Array[Transform3D], mat: Material) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	root.add_child(mmi)

static func _palms(root: Node3D, xf: Array[Transform3D]) -> void:
	const PALM := "res://models/city/palm.glb"
	if not ResourceLoader.exists(PALM):
		return
	var sc := (load(PALM) as PackedScene).instantiate()
	var mis := sc.find_children("*", "MeshInstance3D", true, false)
	if not mis.is_empty():
		var mesh: Mesh = (mis[0] as MeshInstance3D).mesh
		var bb := mesh.get_aabb()
		var sk := 11.0 / maxf(bb.size.y, 0.01)
		var lift := Vector3(-(bb.position.x + bb.size.x * 0.5), -bb.position.y, -(bb.position.z + bb.size.z * 0.5)) * sk
		var out: Array[Transform3D] = []
		for t in xf:
			out.append(Transform3D(t.basis.scaled(Vector3.ONE * sk), t.origin + t.basis * lift))
		_mm(root, mesh, out, null)
	sc.free()

## the sand: the owner's south_beach albedo with fine grain, wind ripples and a few footprint pits; darker and glossy
## along the damp band at the waterline (his beach_shore recipe)
static func _sand_material(col: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec3 sand : source_color;
uniform float water_y = -1.45;
varying vec3 wp;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.103)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = wp.xz;
	float grain = vn(w * 9.0) * 0.5 + vn(w * 23.0) * 0.5;
	float ripple = sin(w.x * 1.5 + w.y * 0.6 + vn(w * 0.2) * 5.0);
	float pits = smoothstep(0.75, 0.9, vn(w * 1.3)) * 0.06;
	vec3 c = sand * (0.95 + 0.04 * ripple + 0.08 * (grain - 0.5) - pits);
	float rel = wp.y - water_y;
	float warp = vn(w * 0.09 + vec2(TIME * 0.05, 0.0)) * 0.16 + vn(w * 0.4) * 0.05;
	float swash = 0.07 + 0.11 * (0.5 + 0.5 * sin(TIME * 0.45 + vn(w * 0.03) * 6.0)) + warp;
	float wet = 1.0 - smoothstep(swash, swash + 0.22, rel);
	c = mix(c, c * vec3(0.66, 0.63, 0.6), wet);
	float damp = (1.0 - smoothstep(swash + 0.22, 0.8, rel)) * smoothstep(0.3, 0.7, vn(w * 0.3) + 0.25);
	c *= 1.0 - 0.14 * damp;
	float edge = 1.0 - smoothstep(0.0, 0.035 + 0.02 * vn(w * 2.0), abs(rel - swash));
	float fresh = 0.5 + 0.5 * cos(TIME * 0.45 + vn(w * 0.03) * 6.0);
	c = mix(c, vec3(0.94, 0.96, 0.97), edge * (0.35 + 0.5 * fresh) * smoothstep(0.2, 0.6, vn(w * 1.3 + 4.0) + 0.3));
	if (rel < 0.0) {
		float ca = vn(w * 0.85 + vec2(TIME * 0.35, TIME * 0.2));
		float cb = vn(w * 1.1 - vec2(TIME * 0.27, -TIME * 0.31) + 3.7);
		c += vec3(0.5, 0.58, 0.56) * pow(1.0 - abs(ca - cb) * 2.0, 6.0) * (1.0 - smoothstep(0.0, 4.0, -rel)) * 0.6;
	}
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.9, 0.55, damp), 0.18, wet);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("sand", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("water_y", WATER_Y)
	return m

## a facade washed in a pastel (the textures multiplied by it), and a vertical sign fin on its front with a name
static func pastel(b: Node3D, i: int, side: float, size: Vector3) -> void:
	var col: Color = PASTELS[i % PASTELS.size()]
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			var src := m3.get_active_material(si) as StandardMaterial3D
			if src == null:
				continue
			var d := src.duplicate() as StandardMaterial3D
			d.albedo_color = src.albedo_color * col
			m3.set_surface_override_material(si, d)
	if i % 2 == 0:
		# the sign fin: a tall slab standing off the facade's corner, the name down it
		var fin := MeshInstance3D.new()
		var fb := BoxMesh.new()
		var fh := minf(size.y * 0.55, 14.0)
		fb.size = Vector3(0.5, fh, 2.2)
		fin.mesh = fb
		var fm := StandardMaterial3D.new()
		fm.albedo_color = (PASTELS[(i + 2) % PASTELS.size()] as Color).lightened(0.3)
		fin.material_override = fm
		fin.position = b.position + Vector3(-side * (size.z * 0.5 + 1.2), size.y * 0.5 + 1.0, -size.x * 0.3)
		b.get_parent().add_child(fin)
		var name: String = SIGNS[(i / 2) % SIGNS.size()]
		var lab := Label3D.new()
		lab.text = "\n".join(name.split(""))
		lab.font_size = 96
		lab.pixel_size = fh / (name.length() * 110.0)
		lab.modulate = Color(0.2, 0.55, 0.65)
		lab.outline_size = 0
		lab.position = fin.position + Vector3(-side * 0.27, 0, 0)
		lab.rotation.y = -side * PI * 0.5
		b.get_parent().add_child(lab)
