extends RefCounted
## The owner's coastal promenade & palm lineup generator (sent Dec 5, coastal_promenade_layout.gd), adapted: the owner's
## version lays palms and props along a hand-drawn Path3D; here the path is found — a line a set distance back from the
## water (marching squares over Beaches' distance-to-water field), chained into curves — and the owner's
## _populate_along_curve places along it exactly as he wrote it (spacing, lateral offset, a random lean, 0.85–1.25 scale).
## Then the promenade itself, per the owner's three beach fronts:
##   south_beach  a wide pale concrete promenade, a low seawall on the sand side, coconut palms in a neat row (lean 5°),
##                lamp posts every prop_spacing, sea-oat tufts at the wall's foot (Neon City)
##   long_beach   a winding grey bike path (yellow centre line) beside a wooden boardwalk, a low rail on the sand side,
##                palm clusters and coastal scrub, lamp posts (Nexus)
##   caribbean    no promenade or props — leaning palms only (lean 14°) along the back of the sand (the isles)
## Gaps where the line runs through a building, a road or under water.

const STYLE := {
	"south_beach": { "back": 62.0, "walk_w": 6.0, "wall": true, "bike": false, "palm_spacing": 9.0, "palm_lateral_offset": 3.6,
		"palm_lean_deg": 5.0, "prop_spacing": 18.0, "prop_lateral_offset": -2.6, "oats": true },
	"long_beach": { "back": 80.0, "walk_w": 3.4, "wall": false, "bike": true, "palm_spacing": 14.0, "palm_lateral_offset": 5.2,
		"palm_lean_deg": 8.0, "prop_spacing": 22.0, "prop_lateral_offset": -4.4, "oats": false, "rail": true, "clusters": true },
	"caribbean": { "back": 40.0, "walk_w": 0.0, "wall": false, "bike": false, "palm_spacing": 11.0, "palm_lateral_offset": 0.0,
		"palm_lean_deg": 14.0, "prop_spacing": 0.0, "prop_lateral_offset": 0.0, "oats": false },
}

# ------------------------------------------------------------------ the path: a line of the distance field

## iso-lines of field f (n×n, cell metres, centred) at level iso, as polylines of local Vector2 (marching squares, the
## segments chained end to end)
static func iso_lines(f: PackedFloat32Array, n: int, span: float, iso: float, valid: Callable) -> Array:
	var cell := span / (n - 1)
	var segs: Array = []
	var P := func(i: float, j: float) -> Vector2:
		return Vector2(i * cell - span * 0.5, j * cell - span * 0.5)
	for j in n - 1:
		for i in n - 1:
			var a := f[j * n + i]
			var b := f[j * n + i + 1]
			var c := f[(j + 1) * n + i + 1]
			var d := f[(j + 1) * n + i]
			var pts: Array = []
			# edges: top (a-b), right (b-c), bottom (d-c), left (a-d)
			if (a < iso) != (b < iso):
				pts.append(P.call(i + (iso - a) / (b - a), j))
			if (b < iso) != (c < iso):
				pts.append(P.call(i + 1, j + (iso - b) / (c - b)))
			if (d < iso) != (c < iso):
				pts.append(P.call(i + (iso - d) / (c - d), j + 1))
			if (a < iso) != (d < iso):
				pts.append(P.call(i, j + (iso - a) / (d - a)))
			if pts.size() >= 2 and valid.call((pts[0] + pts[1]) * 0.5):
				segs.append([pts[0], pts[1]])
			if pts.size() == 4 and valid.call((pts[2] + pts[3]) * 0.5):
				segs.append([pts[2], pts[3]])
	# chain the segments
	var key := func(p: Vector2) -> Vector2i:
		return Vector2i(roundi(p.x * 20.0), roundi(p.y * 20.0))
	var ends := {}
	for si in segs.size():
		for e in 2:
			var k: Vector2i = key.call(segs[si][e])
			if not ends.has(k):
				ends[k] = []
			ends[k].append(si)
	var used := {}
	var lines: Array = []
	for si in segs.size():
		if used.has(si):
			continue
		used[si] = true
		var line: Array = [segs[si][0], segs[si][1]]
		for dir in 2:
			while true:
				var tip: Vector2 = line[line.size() - 1] if dir == 0 else line[0]
				var nxt := -1
				for sj in ends.get(key.call(tip), []):
					if not used.has(sj):
						nxt = sj
						break
				if nxt < 0:
					break
				used[nxt] = true
				var s: Array = segs[nxt]
				var other: Vector2 = s[1] if key.call(s[0]) == key.call(tip) else s[0]
				if dir == 0:
					line.append(other)
				else:
					line.push_front(other)
		lines.append(line)
	return lines

## a polyline into a Curve3D on the ground (smoothed: every 3rd point, the rest is the grid's wobble)
static func curve_of(r: Node, line: Array) -> Curve3D:
	var c := Curve3D.new()
	for k in range(0, line.size(), 3):
		var p: Vector2 = line[k]
		c.add_point(Vector3(p.x, r._h(p.x, p.y), p.y))
	if line.size() % 3 != 1:
		var p: Vector2 = line[line.size() - 1]
		c.add_point(Vector3(p.x, r._h(p.x, p.y), p.y))
	c.bake_interval = 1.0
	return c

# ------------------------------------------------------------------ the owner's lineup

## the owner's _populate_along_curve (his code; the transforms are returned for a MultiMesh, the ground's height is the
## land's under each point instead of his fixed ground_y)
static func populate_along_curve(r: Node, curve: Curve3D, total_len: float, spacing: float, lateral_offset: float,
		max_lean_deg: float, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var count := maxi(int(floor(total_len / maxf(spacing, 0.5))), 1)
	for i in range(count):
		var dist := minf(float(i) * spacing, total_len)
		var world_pt := curve.sample_baked(dist, true)
		var tangent := curve.sample_baked_with_rotation(dist, true).basis.z.normalized()
		var side := Vector3.UP.cross(tangent).normalized()
		var pos := world_pt + side * lateral_offset
		pos.y = r._h(pos.x, pos.z)
		var up := Vector3.UP
		if max_lean_deg > 0.0:
			var lean := deg_to_rad(rng.randf_range(-max_lean_deg, max_lean_deg))
			up = up.rotated(tangent, lean).normalized()
		var fwd := tangent.slide(up).normalized()
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		var right := fwd.cross(up).normalized()
		fwd = up.cross(right).normalized()
		var scale_f := rng.randf_range(0.85, 1.25)
		var basis := Basis(right, up, fwd).rotated(up, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale_f)
		out.append(Transform3D(basis, pos))
	return out

# ------------------------------------------------------------------ building it on a land

## lay the land's promenades. Returns {lines, metres, palms, lamps, oats} (for the test and the look-dev tool)
static func build(r: Node, biome: String) -> Dictionary:
	var info := { "lines": 0, "metres": 0.0, "palms": 0, "lamps": 0, "oats": 0, "at": [] }
	if not STYLE.has(biome) or r.shore_dist.is_empty():
		return info
	var st: Dictionary = STYLE[biome]
	var n: int = r.shore_n
	var span: float = r._span
	var water: float = r._water
	var clear: PackedByteArray = r._clearings()
	var Beaches = r.Beaches
	# the line runs where the ground is dry, not steep, not in a building's or a road's ground
	var valid := func(p: Vector2) -> bool:
		if absf(p.x) > span * 0.47 or absf(p.y) > span * 0.47:
			return false
		if r._h(p.x, p.y) < water + 0.6 or clear[r._cell(p.x, p.y)] == 1:
			return false
		return absf(r._h(p.x + 2.0, p.y) - r._h(p.x - 2.0, p.y)) + absf(r._h(p.x, p.y + 2.0) - r._h(p.x, p.y - 2.0)) < 1.6
	# right behind the sand: the back edge of the beaches' sand mask (the owner's pictures: the walk runs along the top of
	# the beach, the sand in front of it), not a fixed distance (on a bluff coast that put it up on the hill)
	var lines := iso_lines(r.shore, n, span, 0.42, valid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.map_id + ":promenade")
	var palm_xf: Array[Transform3D] = []
	var lamp_xf: Array[Transform3D] = []
	var oat_xf: Array[Transform3D] = []
	var path_st := SurfaceTool.new()
	path_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deco_st := SurfaceTool.new()      # walls, rails, the bike path's line
	deco_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_path := false
	for line in lines:
		if line.size() < 12:
			continue       # a scrap: not a promenade
		var curve := curve_of(r, line)
		var total := curve.get_baked_length()
		if total < 40.0:
			continue
		info.lines += 1
		info.metres += total
		var mid := curve.sample_baked(total * 0.5, true)
		(info.at as Array).append([mid, curve.sample_baked_with_rotation(total * 0.5, true).basis.z])
		if float(st.walk_w) > 0.0:
			any_path = _ribbons(r, curve, total, st, path_st, deco_st) or any_path
		for t in populate_along_curve(r, curve, total, float(st.palm_spacing), float(st.palm_lateral_offset), float(st.palm_lean_deg), rng):
			if r._space_claim(t.origin.x, t.origin.z, 1.8):
				palm_xf.append(t)
				# Long Beach's palm clusters: one or two more close by
				if bool(st.get("clusters", false)):
					for c in rng.randi() % 3:
						var o := t.origin + Vector3(rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-3.0, 3.0))
						o.y = r._h(o.x, o.z)
						if r._space_claim(o.x, o.z, 1.5):
							palm_xf.append(Transform3D(t.basis.rotated(Vector3.UP, rng.randf() * TAU), o))
		if float(st.prop_spacing) > 0.0:
			for t in populate_along_curve(r, curve, total, float(st.prop_spacing), float(st.prop_lateral_offset), 0.0, rng):
				lamp_xf.append(Transform3D(Basis(), t.origin))
		if bool(st.oats):
			for t in populate_along_curve(r, curve, total, 2.2, -float(st.walk_w) * 0.5 - 1.2, 10.0, rng):
				if rng.randf() < 0.7:
					oat_xf.append(t)
	if any_path:
		path_st.generate_normals()
		var pm := StandardMaterial3D.new()
		pm.vertex_color_use_as_albedo = true
		pm.roughness = 0.85
		var mi := MeshInstance3D.new()
		mi.mesh = path_st.commit()
		mi.material_override = pm
		mi.name = "Promenade"
		r._world.add_child(mi)
		deco_st.generate_normals()
		var dm := StandardMaterial3D.new()
		dm.vertex_color_use_as_albedo = true
		dm.roughness = 0.8
		var di := MeshInstance3D.new()
		di.mesh = deco_st.commit()
		di.material_override = dm
		di.name = "PromenadeEdge"
		r._world.add_child(di)
	if not palm_xf.is_empty():
		_palms(r, palm_xf)
		info.palms = palm_xf.size()
	if not lamp_xf.is_empty():
		r._multimesh(_lamp_mesh(), lamp_xf, _vc_mat(0.5), 500.0)
		info.lamps = lamp_xf.size()
	if not oat_xf.is_empty():
		var om := _vc_mat(0.9)
		om.cull_mode = BaseMaterial3D.CULL_DISABLED
		r._multimesh(_oats_mesh(), oat_xf, om, 220.0, false)
		info.oats = oat_xf.size()
	return info

static func _vc_mat(rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	return m

## the path's ribbons along the curve: the walk (and Long Beach's bike path beside it) as quads a few cm over the ground,
## the seawall or the rail on the sand side
static func _ribbons(r: Node, curve: Curve3D, total: float, st: Dictionary, path: SurfaceTool, deco: SurfaceTool) -> bool:
	var w := float(st.walk_w)
	var concrete := Color(0.86, 0.84, 0.8)
	var boards := Color(0.42, 0.3, 0.2)
	var asphalt := Color(0.36, 0.37, 0.4)
	var step := 1.5
	var k := 0.0
	var prev: Dictionary = {}
	var drew := false
	while k <= total:
		var p := curve.sample_baked(k, true)
		var tan := curve.sample_baked_with_rotation(k, true).basis.z.normalized()
		var side := Vector3.UP.cross(tan).normalized()     # toward the sea or the land: the field's slope decides
		# the sand side: where the ground is lower
		var lo: bool = r._h(p.x + side.x * 6.0, p.z + side.z * 6.0) < r._h(p.x - side.x * 6.0, p.z - side.z * 6.0)
		var sea := side if lo else -side
		var y: float = r._h(p.x, p.z) + 0.14
		var cur := { "p": Vector3(p.x, y, p.z), "sea": sea }
		if not prev.is_empty() and (prev.p as Vector3).distance_to(cur.p) < 4.0 and absf((prev.p as Vector3).y - y) < 1.2:
			var a: Vector3 = prev.p
			var b: Vector3 = cur.p
			var sa: Vector3 = prev.sea
			var sb: Vector3 = cur.sea
			if bool(st.bike):
				# Long Beach: the boardwalk on the land side, the bike path on the sea side, a yellow centre line
				_quad(path, a - sa * w, b - sb * w, b, a, boards)
				_quad(path, a, b, b + sb * w, a + sa * w, asphalt)
				_quad(deco, a + sa * (w * 0.5 - 0.06) + Vector3.UP * 0.02, b + sb * (w * 0.5 - 0.06) + Vector3.UP * 0.02,
					b + sb * (w * 0.5 + 0.06) + Vector3.UP * 0.02, a + sa * (w * 0.5 + 0.06) + Vector3.UP * 0.02, Color(0.95, 0.8, 0.2))
				if bool(st.get("rail", false)):
					_wall(deco, a + sa * (w + 0.1), b + sb * (w + 0.1), 0.9, 0.08, Color(0.75, 0.76, 0.78))
			else:
				_quad(path, a - sa * w * 0.5, b - sb * w * 0.5, b + sb * w * 0.5, a + sa * w * 0.5, concrete)
				if bool(st.wall):
					# South Beach's low seawall along the sand side, a coping on top
					_wall(deco, a + sa * (w * 0.5 + 0.25), b + sb * (w * 0.5 + 0.25), 0.75, 0.5, Color(0.92, 0.9, 0.86))
			drew = true
		prev = cur
		k += step
	return drew

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)

## a low wall (or a rail: thin) from a to b, h high, t thick, sunk a little into the ground
static func _wall(st: SurfaceTool, a: Vector3, b: Vector3, h: float, t: float, col: Color) -> void:
	var dir := (b - a)
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var n := Vector3.UP.cross(dir.normalized()) * t * 0.5
	var lo := Vector3.UP * -0.3
	var hi := Vector3.UP * h
	_quad(st, a + n + lo, b + n + lo, b + n + hi, a + n + hi, col)
	_quad(st, b - n + lo, a - n + lo, a - n + hi, b - n + hi, col)
	_quad(st, a + n + hi, b + n + hi, b - n + hi, a - n + hi, col.lightened(0.08))

static func _palms(r: Node, xf: Array[Transform3D]) -> void:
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
		r._multimesh(mesh, out, null, 800.0)
	sc.free()

## a promenade lamp: a slim dark post, an arm, a warm lantern
static func _lamp_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.09
	post.height = 4.6
	post.radial_segments = 6
	st.append_from(_tint(post, Color(0.2, 0.22, 0.24)), 0, Transform3D(Basis(), Vector3(0, 2.3, 0)))
	var head := BoxMesh.new()
	head.size = Vector3(0.36, 0.42, 0.36)
	st.append_from(_tint(head, Color(1.0, 0.9, 0.65)), 0, Transform3D(Basis(), Vector3(0, 4.75, 0)))
	st.generate_normals()
	return st.commit()

## sea oats / dune grass: a tuft of thin blades
static func _oats_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 7:
		var a := TAU * b / 7.0
		var lean := Vector3(cos(a), 0, sin(a)) * 0.25
		var base := Vector3(cos(a), 0, sin(a)) * 0.08
		var tip := base + lean + Vector3.UP * (0.7 + 0.25 * sin(a * 3.0))
		var s := Vector3(-sin(a), 0, cos(a)) * 0.035
		st.set_color(Color(0.62, 0.62, 0.4))
		st.add_vertex(base - s)
		st.set_color(Color(0.62, 0.62, 0.4))
		st.add_vertex(base + s)
		st.set_color(Color(0.86, 0.8, 0.56))
		st.add_vertex(tip)
	st.generate_normals()
	return st.commit()

static func _tint(mesh: Mesh, col: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	var arr := st.commit_to_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(col)
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
