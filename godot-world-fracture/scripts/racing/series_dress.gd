extends Node3D
## What the street championship's routes pass (owner, Dec 5: "use this link to design races in game";
## docs/racing-championship-design.md): track.gd's `feature_ranges` built along the road — the tunnels (lit concrete
## tubes), bridges (deck girders, piers, rails, a cable-stayed span in the city, water under them), the waterfront
## promenade, the towers crowding the chicane, the plaza, the three-level interchange's decks overhead, the construction
## corridor's cranes, the airport's runway and tower, the Grand Prix's pit lane, garages and grandstands, the warehouses,
## the parking garage's floors over the road, the freight yard's containers, the flood channel, the beach, the lighthouse,
## the mountain village, its forest and the summit overlook. Plus what every track has: barriers or guardrails at the
## road's edge, a chequered line where the race ends (its own arch on a sprint), and on the mountain the baked ground.
## Boxes are merged per material in 500 m pieces that draw only near the car (pack_venue.gd's way); repeated people and
## containers are multimeshes. Nothing here collides (pack venues don't): off the road the car slows.

const Track := preload("res://scripts/racing/track.gd")
const PIECE := 500.0
## computers (the desktop renderer): the owner's building shader on the concrete and walls, and shadows from all of it
static var DESKTOP: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
const Grime := preload("res://shaders/building_triplanar_grime.gdshader")
## wall material -> the Poly Haven surface it wears under the owner's grime shader
const GRIME_WALLS := { "concrete": ["concrete_wall_008"], "white": ["grey_plaster"], "dark": ["dirty_concrete"],
	"plaster": ["grey_plaster"], "corrugated": ["corrugated_iron"], "rust": ["factory_wall"], "stone": ["cracked_concrete_wall"] }
const DRAW := 1600.0

var v: Node3D          # pack_venue.gd
var track: Track
var env := ""
var _rng := RandomNumberGenerator.new()
var _mats := {}
## per piece and material: a SurfaceTool the boxes are appended into
var _st := {}
var _people: Array = []
## for tests: how many of each kind were built
var built := {}

func build(venue: Node3D, t: Track) -> void:
	v = venue
	track = t
	env = String(t.def.get("env", "city"))
	_rng.seed = hash(t.id) + 77
	if t.def.has("terrain_data") or _terrain(t) != null:
		_ground()
	_edges()
	_finish_line()
	for f in t.feature_ranges:
		var d0 := float(f[1])
		var d1 := float(f[2])
		built[f[0]] = int(built.get(f[0], 0)) + 1
		match String(f[0]):
			"tunnel": _tunnel(d0, d1)
			"bridge": _bridge(d0, d1)
			"waterfront": _waterfront(d0, d1)
			"towers": _towers(d0, d1)
			"plaza": _plaza(d0, d1)
			"interchange": _interchange(d0, d1)
			"construction": _construction(d0, d1)
			"airport": _airport(d0, d1)
			"pit": _pit(d0, d1)
			"stands": _stands(d0, d1)
			"warehouses": _warehouses(d0, d1)
			"garage": _garage(d0, d1)
			"yard": _yard(d0, d1)
			"channel": _channel(d0, d1)
			"beach": _beach(d0, d1)
			"cliff": pass   # the coast's cliffs run its whole length (_edges)
			"lighthouse": _lighthouse(d0, d1)
			"village": _village(d0, d1)
			"forest": _forest(d0, d1)
			"overlook": _overlook(d0, d1)
	_commit()
	if not _people.is_empty():
		_crowd()

# --------------------------------------------------------------------------------------------- frames and boxes
func _side(d: float) -> Vector3:
	var f := track.dir_at(d)
	return Vector3(f.z, 0, -f.x)

## a frame on the road at `d`: x across (right), y up, z along; `lat` metres across, `up` above the road
func frame(d: float, lat := 0.0, up := 0.0) -> Transform3D:
	var f := track.dir_at(d)
	f = Vector3(f.x, 0, f.z).normalized()
	var s := Vector3(f.z, 0, -f.x)
	return Transform3D(Basis(s, Vector3.UP, f), track.at(d) + s * lat + Vector3(0, up, 0))

func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	if DESKTOP and GRIME_WALLS.has(key):
		var g := _grime(key)
		if g:
			_mats[key] = g
			return g
	var m := StandardMaterial3D.new()
	var spec: Array = {
		"concrete": [Color(0.55, 0.55, 0.53), 0.9, 0.0], "dark": [Color(0.2, 0.2, 0.22), 0.85, 0.0],
		"steel": [Color(0.42, 0.45, 0.5), 0.35, 0.8], "white": [Color(0.9, 0.9, 0.88), 0.6, 0.0],
		"red": [Color(0.78, 0.1, 0.08), 0.5, 0.0], "orange": [Color(0.95, 0.45, 0.08), 0.6, 0.0],
		"yellow": [Color(0.95, 0.78, 0.1), 0.5, 0.2], "glass": [Color(0.25, 0.4, 0.5), 0.1, 0.6],
		"stone": [Color(0.72, 0.68, 0.6), 0.85, 0.0], "rock": [Color(0.38, 0.33, 0.28), 0.95, 0.0],
		"water": [Color(0.03, 0.13, 0.2), 0.08, 0.2], "sand": [Color(0.86, 0.78, 0.58), 0.95, 0.0],
		"wood": [Color(0.45, 0.3, 0.18), 0.85, 0.0], "roof": [Color(0.35, 0.16, 0.12), 0.8, 0.0],
		"plaster": [Color(0.85, 0.8, 0.7), 0.9, 0.0], "corrugated": [Color(0.46, 0.5, 0.52), 0.6, 0.5],
		"rust": [Color(0.5, 0.26, 0.14), 0.8, 0.3], "asphalt": [Color(0.12, 0.12, 0.13), 0.9, 0.0],
		"grass": [Color(0.2, 0.34, 0.14), 0.95, 0.0], "seat": [Color(0.15, 0.3, 0.7), 0.6, 0.0],
	}.get(key, [])
	if DESKTOP and key == "seat":
		spec = [Color(0.17, 0.18, 0.2), 0.45, 0.0]   # moulded grey seats, not a bright blue block
	if not spec.is_empty():
		m.albedo_color = spec[0]
		m.roughness = spec[1]
		m.metallic = spec[2]
	elif key.begins_with("glow:"):
		var c := Color.html(key.substr(5))
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.2
	elif key.begins_with("paint:"):
		m.albedo_color = Color.html(key.substr(6))
		m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	# rock is the scanned cliff face (ground_kit "rock"), not a flat brown
	if key == "rock":
		var gm: Material = preload("res://scripts/world/ground_kit.gd").material("rock")
		if gm:
			_mats[key] = gm
			return gm
	return m

static var _noise: NoiseTexture2D
static var _wall_only: ImageTexture
## the owner's building shader (shaders/building_triplanar_grime.gdshader, Dec 6 17:07) on a wall: the Poly Haven surface,
## his world-space grime heavier toward the ground, the zone mask all wall (these boxes have no windows or trim of their own)
func _grime(key: String) -> ShaderMaterial:
	return grime_material(key)

static var _grime_cache := {}
static func grime_material(key: String) -> ShaderMaterial:
	if _grime_cache.has(key):
		return _grime_cache[key]
	var spec: Array = GRIME_WALLS[key]
	var base := "res://textures/pbr/%s" % spec[0]
	if not ResourceLoader.exists(base + "_diff.jpg"):
		return null
	if _noise == null:
		var fn := FastNoiseLite.new()
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		_noise.noise = fn
		var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
		img.fill(Color(1, 0, 0))
		_wall_only = ImageTexture.create_from_image(img)   # R = wall, no trim (G) or glass (B)
	var m := ShaderMaterial.new()
	m.shader = Grime
	m.set_shader_parameter("wall_albedo_tex", load(base + "_diff.jpg"))
	if ResourceLoader.exists(base + "_nor.jpg"):
		m.set_shader_parameter("wall_normal_tex", load(base + "_nor.jpg"))
	m.set_shader_parameter("grime_noise_tex", _noise)
	m.set_shader_parameter("zone_mask_tex", _wall_only)
	# his UV is base_uv = UV * uv_scale * 6; the faces carry metres, so one texture tile ~2.5 m
	m.set_shader_parameter("uv_scale", 0.066)
	_grime_cache[key] = m
	return m

## a box `size` (x across, y up, z along) at the frame `t`, offset by `off` in it
func box(size: Vector3, t: Transform3D, mat: String, off := Vector3.ZERO) -> void:
	var xf := Transform3D(t.basis, t.origin + t.basis * off)
	var k := Vector2i(int(floor(xf.origin.x / PIECE)), int(floor(xf.origin.z / PIECE)))
	var key := [k, mat]
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
	var org := Vector3((k.x + 0.5) * PIECE, 0, (k.y + 0.5) * PIECE)
	if DESKTOP:
		# real-metre UVs on every face, so the owner's building shader's wall texture keeps its size on any box
		_metre_box(_st[key], size, Transform3D(xf.basis, xf.origin - org))
		return
	var bm := _box_mesh()
	var scaled := Transform3D(xf.basis.scaled_local(size), xf.origin - org)
	(_st[key] as SurfaceTool).append_from(bm, 0, scaled)

## six faces of a `size` box at `t`, UV in metres along each face
func _metre_box(st: SurfaceTool, size: Vector3, t: Transform3D) -> void:
	var h := size * 0.5
	# each face: its normal axis, and the two axes across it
	for f in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.BACK],
			[Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD], [Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var c := n * h
		var hu := (u * h).length()
		var hw := (w * h).length()
		var q := [c - u * hu - w * hw, c + u * hu - w * hw, c + u * hu + w * hw, c - u * hu + w * hw]
		var uv := [Vector2(0, 0), Vector2(hu * 2.0, 0), Vector2(hu * 2.0, -hw * 2.0), Vector2(0, -hw * 2.0)]
		var wn := (t.basis * n).normalized()
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(wn)
			st.set_uv(uv[i] + Vector2(t.origin.x + t.origin.z, t.origin.y) * 0.37)
			st.add_vertex(t * (q[i] as Vector3))

var _bm: BoxMesh
func _box_mesh() -> BoxMesh:
	if _bm == null:
		_bm = BoxMesh.new()
		_bm.size = Vector3.ONE
		_bm.material = StandardMaterial3D.new()   # (append_from copies it; the merged surface takes its own)
	return _bm

## a box between two world points (a cable, a rail), `thick` across
func beam(a: Vector3, b: Vector3, thick: float, mat: String) -> void:
	var dir := b - a
	var len := dir.length()
	if len < 0.01:
		return
	var z := dir / len
	var x := z.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var y := x.cross(z).normalized()
	box(Vector3(thick, thick, len), Transform3D(Basis(x, y, z), (a + b) * 0.5), mat)

func _commit() -> void:
	var pieces := {}
	for key in _st:
		var k: Vector2i = key[0]
		if not pieces.has(k):
			pieces[k] = ArrayMesh.new()
		var st: SurfaceTool = _st[key]
		if DESKTOP:
			st.generate_tangents()
		st.set_material(_mat(String(key[1])))
		st.commit(pieces[k])
	for k: Vector2i in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = pieces[k]
		mi.position = Vector3((k.x + 0.5) * PIECE, 0, (k.y + 0.5) * PIECE)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if DESKTOP else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = DRAW
		mi.visibility_range_end_margin = 100.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
	_st.clear()

func _each(d0: float, d1: float, step: float, fn: Callable) -> void:
	var d := d0
	while d < d1:
		fn.call(d)
		d += step

func _hw() -> float:
	return track.width * 0.5

## which side of the road is the outside (away from the middle of the course): +1 right, -1 left
func _outside(d0: float, d1: float) -> float:
	var mid := (d0 + d1) * 0.5
	var b := track.bounds()
	var centre := Vector3(b.get_center().x, 0, b.get_center().y)
	var c := track.at(mid)
	return -1.0 if (centre - c).dot(_side(mid)) > 0.0 else 1.0

func _ground_y(p: Vector3) -> float:
	return v.terrain_y(p) if env == "mountain" else float(v._base_y())

# --------------------------------------------------------------------------------------------- every track
## the road's edge: concrete barriers through the city (gaps where a tunnel or the pit lane has its own walls), steel
## guardrail on posts on the coast and the mountain; on the coast the land drops to the sea in rock cliffs
func _edges() -> void:
	var hw := _hw()
	var rail := env == "coast" or env == "mountain"
	var d := 0.0
	var step := 8.0
	while d < track.length - 1.0:
		var t := frame(d)
		for s: float in [-1.0, 1.0]:
			if track.in_feature(d, ["tunnel", "garage"]):
				continue
			if s > 0.0 and track.in_feature(d, ["pit"]):
				continue
			if rail:
				if int(d / step) % 2 == 0:
					box(Vector3(0.15, 0.9, 0.15), t, "steel", Vector3(s * (hw + 3.4), 0.45, 0))
				box(Vector3(0.08, 0.32, step + 0.1), t, "steel", Vector3(s * (hw + 3.4), 0.75, 0))
			else:
				# a jersey barrier: a wide foot and a narrow top
				box(Vector3(0.6, 0.35, step + 0.05), t, "concrete", Vector3(s * (hw + 0.9), 0.18, 0))
				box(Vector3(0.25, 0.55, step + 0.05), t, "concrete", Vector3(s * (hw + 0.9), 0.62, 0))
		if env == "coast":
			# the cliffs under the coast land (pack_venue lays the land 90 m out either side at the road's height)
			var c := track.at(d)
			if c.y > 1.2 and not track.in_feature(d, ["bridge"]):
				for s: float in [-1.0, 1.0]:
					var hgt := c.y - 2.5 + 1.0
					box(Vector3(2.0, hgt, step + 0.2), t, "rock", Vector3(s * (hw + 92.0), -2.5 - hgt * 0.5 + 0.1, 0))
		d += step

## the chequered line where the race ends: across the road at the start (a lap), or its own arch with FINISH on it
## (a sprint)
func _finish_line() -> void:
	var at: float = track.finish if track.open() else float(track.def.start)
	var t := frame(at)
	var w := track.width
	var cols := int(w / 1.0)
	for i in cols:
		for j in 2:
			box(Vector3(1.0, 0.02, 1.0), t, "white" if (i + j) % 2 == 0 else "dark", Vector3(-w * 0.5 + 0.5 + i, 0.06, j - 0.5))
	if not track.open():
		return
	for s: float in [-1.0, 1.0]:
		box(Vector3(0.8, 9.0, 0.8), t, "steel", Vector3(s * (w * 0.5 + 2.0), 4.5, 0))
	box(Vector3(w + 4.8, 2.2, 0.5), t, "white", Vector3(0, 9.0, 0))
	for i in int(w + 4):
		box(Vector3(1.0, 1.0, 0.52), t, "dark", Vector3(-w * 0.5 - 1.5 + i, 8.5 + (i % 2), 0))
	var lbl := Label3D.new()
	lbl.text = "FINISH"
	lbl.font_size = 160
	lbl.pixel_size = 0.02
	lbl.outline_size = 24
	lbl.modulate = Color(1.0, 0.9, 0.2)
	lbl.transform = Transform3D(t.basis.rotated(Vector3.UP, PI), t.origin + Vector3(0, 11.2, 0))
	add_child(lbl)
	built["finish_arch"] = 1

# --------------------------------------------------------------------------------------------- the mountain's ground
static var _terrain_cache := {}

## the baked ground (tools/make_street_series.py `terrain`): {x0, z0, cell, nx, nz, h: PackedInt32Array} or null
static func _terrain(t: Track) -> Variant:
	if _terrain_cache.has(t.id):
		return _terrain_cache[t.id]
	var src: Dictionary = preload("res://scripts/racing/track_pack.gd").source(t.id)
	var o: Variant = src.get("terrain", null)
	if not (o is Dictionary):
		_terrain_cache[t.id] = null
		return null
	var nx := int(o.nx)
	var nz := int(o.nz)
	var raw := Marshalls.base64_to_raw(String(o.data)).decompress(nx * nz * 2, FileAccess.COMPRESSION_GZIP)
	var h := PackedInt32Array()
	h.resize(nx * nz)
	for i in nx * nz:
		h[i] = raw.decode_s16(i * 2)
	var r := { "x0": float(o.x0), "z0": float(o.z0), "cell": float(o.cell), "nx": nx, "nz": nz, "h": h }
	_terrain_cache[t.id] = r
	return r

## the ground's height at `p` on the mountain (bilinear in the baked grid; off it, the road's height)
static func terrain_y(t: Track, p: Vector3) -> float:
	var o: Variant = _terrain(t)
	if o == null:
		return t.height_at(p)
	var fx := (p.x - float(o.x0)) / float(o.cell)
	var fz := (p.z - float(o.z0)) / float(o.cell)
	var ix := clampi(int(floor(fx)), 0, int(o.nx) - 2)
	var iz := clampi(int(floor(fz)), 0, int(o.nz) - 2)
	var h: PackedInt32Array = o.h
	var nx := int(o.nx)
	var a := h[iz * nx + ix]
	var b := h[iz * nx + ix + 1]
	var c := h[(iz + 1) * nx + ix]
	var e := h[(iz + 1) * nx + ix + 1]
	if mini(mini(a, b), mini(c, e)) == -32768:
		return t.height_at(p) + 120.0
	var tx := clampf(fx - ix, 0.0, 1.0)
	var tz := clampf(fz - iz, 0.0, 1.0)
	return lerpf(lerpf(a, b, tx), lerpf(c, e, tx), tz) * 0.1

## the baked ground as a mesh in 32-cell tiles that draw near the car: rock with a slope-dependent tint (grass and pine
## needles on the gentle ground, bare rock on the steep)
func _ground() -> void:
	var o: Variant = _terrain(track)
	if o == null:
		return
	var nx := int(o.nx)
	var nz := int(o.nz)
	var cell := float(o.cell)
	var h: PackedInt32Array = o.h
	var mat: Material = preload("res://scripts/world/ground_kit.gd").material("grass")
	if mat == null:
		var vm := StandardMaterial3D.new()
		vm.vertex_color_use_as_albedo = true
		vm.roughness = 0.95
		mat = vm
	var T := 32
	var tiles := 0
	for tz in range(0, nz - 1, T):
		for tx in range(0, nx - 1, T):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var org := Vector3(float(o.x0) + (tx + T * 0.5) * cell, 0, float(o.z0) + (tz + T * 0.5) * cell)
			var any := false
			for iz in range(tz, mini(tz + T, nz - 1)):
				for ix in range(tx, mini(tx + T, nx - 1)):
					var q := [h[iz * nx + ix], h[iz * nx + ix + 1], h[(iz + 1) * nx + ix], h[(iz + 1) * nx + ix + 1]]
					if q.has(-32768):
						continue
					var p00 := Vector3(float(o.x0) + ix * cell, q[0] * 0.1, float(o.z0) + iz * cell) - org
					var p10 := Vector3(p00.x + cell, q[1] * 0.1, p00.z)
					var p01 := Vector3(p00.x, q[2] * 0.1, p00.z + cell)
					var p11 := Vector3(p00.x + cell, q[3] * 0.1, p00.z + cell)
					var n := (p01 - p00).cross(p10 - p00).normalized()
					var steep := clampf((1.0 - n.y) * 3.0, 0.0, 1.0)
					var col := Color(0.24, 0.3, 0.16).lerp(Color(0.42, 0.36, 0.3), steep)
					st.set_color(col)
					st.set_normal(n)
					for vv in [p00, p10, p01, p10, p11, p01]:
						st.add_vertex(vv)
					any = true
			if not any:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.position = org
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 2400.0
			mi.visibility_range_end_margin = 150.0
			add_child(mi)
			tiles += 1
	built["terrain_tiles"] = tiles

# --------------------------------------------------------------------------------------------- the stretches
## a lit concrete tube: walls, a roof, strip lights both sides, portals at each end (rock heaped over it on the coast
## and the mountain, a planted deck over it in the city)
func _tunnel(d0: float, d1: float) -> void:
	var hw := _hw()
	var glow := "glow:#ffcf8a" if env != "city" else "glow:#ff3aa8"
	var step := 6.0
	_each(d0, d1, step, func(d: float) -> void:
		var t := frame(d)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.8, 7.2, step + 0.3), t, "concrete", Vector3(s * (hw + 1.6), 3.6, 0))
			box(Vector3(0.25, 0.25, step * 0.7), t, glow, Vector3(s * (hw + 1.0), 5.4, 0))
		box(Vector3(track.width + 4.4, 0.8, step + 0.3), t, "dark", Vector3(0, 7.4, 0))
		if env == "coast" or env == "mountain":
			box(Vector3(track.width + 24.0, 6.0 + _rng.randf() * 5.0, step + 1.0), t, "rock", Vector3(_rng.randf_range(-3, 3), 10.0, 0))
		elif env == "city":
			box(Vector3(track.width + 30.0, 0.6, step + 0.3), t, "grass", Vector3(0, 8.0, 0)))
	for d: float in [d0, d1]:
		var t := frame(d)
		box(Vector3(track.width + 10.0, 3.2, 1.6), t, "concrete", Vector3(0, 9.0, 0))
		for s: float in [-1.0, 1.0]:
			box(Vector3(4.0, 10.6, 1.6), t, "concrete", Vector3(s * (hw + 3.6), 5.3, 0))
		box(Vector3(track.width + 6.0, 0.4, 0.3), t, glow, Vector3(0, 7.6, -0.9))

## a deck on girders, rails both sides, piers down to the ground or the water; in the city a cable-stayed span (two
## pylons, fans of stays); water under it
func _bridge(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0, d1, 6.0, func(d: float) -> void:
		var t := frame(d)
		box(Vector3(track.width + 2.0, 1.6, 6.3), t, "concrete", Vector3(0, -1.0, 0))
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.6, 2.2, 6.3), t, "steel", Vector3(s * (hw * 0.6), -2.6, 0))
			box(Vector3(0.12, 1.1, 6.1), t, "steel", Vector3(s * (hw + 0.5), 0.55, 0)))
	if env == "mountain" or env == "coast":
		# a steel through-truss over the gorge (the owner's trail reference, Dec 6): top chords 6 m up, verticals every
		# 8 m, the diagonals alternating, cross-bracing overhead
		var step := 8.0
		var k := 0
		var d := d0
		while d + step <= d1 + 0.01:
			for s: float in [-1.0, 1.0]:
				var a0 := track.at(d) + _side(d) * s * (hw + 1.2)
				var a1 := track.at(d + step) + _side(d + step) * s * (hw + 1.2)
				var up := Vector3(0, 6.0, 0)
				beam(a0, a0 + up, 0.35, "steel")
				beam(a0 + up, a1 + up, 0.45, "steel")
				beam(a0 + (up if k % 2 == 0 else Vector3.ZERO), a1 + (Vector3.ZERO if k % 2 == 0 else up), 0.3, "steel")
			var l := track.at(d) + _side(d) * -(hw + 1.2) + Vector3(0, 6.0, 0)
			var r := track.at(d) + _side(d) * (hw + 1.2) + Vector3(0, 6.0, 0)
			beam(l, r, 0.3, "steel")
			k += 1
			d += step
		var dl := track.at(d) + _side(d) * -(hw + 1.2)
		var dr := track.at(d) + _side(d) * (hw + 1.2)
		beam(dl, dl + Vector3(0, 6.0, 0), 0.35, "steel")
		beam(dr, dr + Vector3(0, 6.0, 0), 0.35, "steel")
		built["truss"] = k
	var c0 := track.at(d0)
	_each(d0 + 20.0, d1 - 10.0, 55.0, func(d: float) -> void:
		var t := frame(d)
		var top := track.at(d).y - 1.8
		var bot := _ground_y(track.at(d)) - 50.0 if env == "mountain" else float(v._base_y()) - 0.5
		var hgt := maxf(top - bot, 1.0)
		box(Vector3(track.width * 0.8, hgt, 3.0), t, "concrete", Vector3(0, -1.8 - hgt * 0.5, 0)))
	if env != "mountain":
		# the water under the span: 120 m either side of it
		_each(d0 - 40.0, d1 + 40.0, 20.0, func(d: float) -> void:
			var t := frame(d)
			var y := float(v._base_y()) + 0.06 - track.at(d).y
			box(Vector3(240.0, 0.05, 20.5), t, "water", Vector3(0, y, 0)))
	if env == "city" or env == "highway-night":
		var span := d1 - d0
		for k in [0.3, 0.7]:
			var dp: float = d0 + span * k
			var t := frame(dp)
			var top := t.origin + Vector3(0, 46.0, 0)
			for s: float in [-1.0, 1.0]:
				box(Vector3(1.6, 46.0, 1.6), t, "white", Vector3(s * (hw + 1.5), 23.0, 0))
			box(Vector3(track.width + 4.6, 1.6, 1.6), t, "white", Vector3(0, 44.0, 0))
			for j in 7:
				for dir: float in [-1.0, 1.0]:
					var dd: float = dp + dir * (12.0 + j * 14.0)
					if dd < d0 or dd > d1:
						continue
					for s: float in [-1.0, 1.0]:
						var anchor := track.at(dd) + _side(dd) * s * (hw + 1.5)
						beam(top + _side(dp) * s * (hw + 1.5), anchor + Vector3(0, 1.0, 0), 0.18, "white")
	built["bridge_from"] = c0

## the waterfront: a stone promenade, a railing, lamps, and the water beyond on the outside of the course
func _waterfront(d0: float, d1: float) -> void:
	var hw := _hw()
	var s := _outside(d0, d1)
	_each(d0, d1, 10.0, func(d: float) -> void:
		var t := frame(d)
		box(Vector3(10.0, 0.25, 10.3), t, "stone", Vector3(s * (hw + 7.0), 0.05, 0))
		box(Vector3(0.12, 1.0, 10.2), t, "steel", Vector3(s * (hw + 12.0), 0.7, 0))
		var y := float(v._base_y()) - 1.0 - track.at(d).y
		box(Vector3(260.0, 0.05, 10.5), t, "water", Vector3(s * (hw + 12.2 + 130.0), y, 0))
		box(Vector3(0.6, 2.2, 10.3), t, "stone", Vector3(s * (hw + 12.3), -0.9, 0))
		if int(d / 10.0) % 3 == 0:
			box(Vector3(0.18, 6.0, 0.18), t, "steel", Vector3(s * (hw + 11.0), 3.0, 0))
			box(Vector3(0.5, 0.25, 0.5), t, "glow:#ffe2a8" if env != "city" else "glow:#7fe9ff", Vector3(s * (hw + 11.0), 6.0, 0)))

## the city closing in: the realistic city's buildings (models/buildings, as on the Grand Prix) shoulder to shoulder
## both sides, nearer than the venue's scatter puts them
func _towers(d0: float, d1: float) -> void:
	var kinds := [["city-glass-tower", 70.0, 110.0], ["city-hq-glass", 34.0, 46.0], ["city-res-tower", 50.0, 72.0],
		["city-hotel-tower", 55.0, 85.0], ["city-artdeco", 38.0, 52.0], ["city-limestone-mid", 26.0, 34.0]]
	var groups := {}
	_each(d0, d1, 34.0, func(d: float) -> void:
		for s: float in [-1.0, 1.0]:
			var k: Array = kinds[_rng.randi() % kinds.size()]
			var off := _hw() + 22.0 + _rng.randf() * 10.0
			var c := track.at(d) + _side(d) * s * off
			if track.distance_to_road(c, off) < off - 4.0:
				continue
			if not groups.has(k[0]):
				groups[k[0]] = []
			var hgt := _rng.randf_range(float(k[1]), float(k[2]))
			var f := track.dir_at(d)
			(groups[k[0]] as Array).append(Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)).scaled(Vector3.ONE * hgt), Vector3(c.x, float(v._base_y()) - 0.3, c.z)))
			)
	for k in groups:
		var m: Mesh = v._model("res://models/buildings/%s" % k)
		if m == null:
			for xf: Transform3D in groups[k]:
				var hb := xf.basis.get_scale().y
				box(Vector3(22, hb, 22), Transform3D(xf.basis.orthonormalized(), xf.origin), "glass", Vector3(0, hb * 0.5, 0))
			continue
		v._multi(m, groups[k], 600.0, DRAW)

## Neon Plaza: a paved square either side of the line, lit pylons, a ring sign over the road
func _plaza(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0, d1, 10.0, func(d: float) -> void:
		var t := frame(d)
		for s: float in [-1.0, 1.0]:
			box(Vector3(36.0, 0.2, 10.3), t, "stone", Vector3(s * (hw + 21.0), 0.02, 0))
		if int(d / 10.0) % 4 == 0:
			for s: float in [-1.0, 1.0]:
				box(Vector3(1.0, 12.0, 1.0), t, "glow:#ff3aa8" if s > 0 else "glow:#3ad8ff", Vector3(s * (hw + 8.0), 6.0, 0)))
	var mid := frame((d0 + d1) * 0.5)
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		var r := hw + 6.0
		var p0 := mid.origin + mid.basis.x * cos(a) * r + Vector3(0, 12.0 + sin(a) * r * 0.4, 0)
		var p1 := mid.origin + mid.basis.x * cos(b) * r + Vector3(0, 12.0 + sin(b) * r * 0.4, 0)
		beam(p0, p1, 0.5, "glow:#ff3aa8")

## the three-level interchange: decks crossing over the road and ramps running beside it below, on round piers
func _interchange(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0 + 30.0, d1, 110.0, func(d: float) -> void:
		var t := frame(d)
		var ang := deg_to_rad(_rng.randf_range(55.0, 80.0))
		var deck := Transform3D(t.basis.rotated(Vector3.UP, ang), t.origin + Vector3(0, 11.0 + _rng.randf() * 4.0, 0))
		box(Vector3(14.0, 1.3, 160.0), deck, "concrete", Vector3.ZERO)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.4, 1.0, 160.0), deck, "concrete", Vector3(s * 6.8, 1.1, 0))
		for k: float in [-60.0, -30.0, 30.0, 60.0]:
			var p := deck.origin + deck.basis.z * k
			if track.distance_to_road(p, hw + 6.0) < hw + 4.0:
				continue
			var hgt := deck.origin.y - float(v._base_y())
			box(Vector3(2.4, hgt, 2.4), Transform3D(Basis(), p), "concrete", Vector3(0, -hgt * 0.5, 0)))
	_each(d0, d1, 10.0, func(d: float) -> void:
		var t := frame(d)
		var low := float(v._base_y()) + 6.0 - track.at(d).y
		for s: float in [-1.0, 1.0]:
			box(Vector3(12.0, 1.0, 10.3), t, "concrete", Vector3(s * (hw + 18.0), low, 0))
			if int(d / 10.0) % 4 == 0:
				box(Vector3(1.8, 6.0, 1.8), t, "concrete", Vector3(s * (hw + 18.0), low - 3.5, 0)))

## the construction corridor: orange barriers and cones at the edge, steel frames going up, tower cranes over them
func _construction(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0, d1, 4.0, func(d: float) -> void:
		var t := frame(d)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.5, 0.9, 3.6), t, "orange" if int(d / 4.0) % 2 == 0 else "white", Vector3(s * (hw - 0.4), 0.45, 0)))
	_each(d0 + 40.0, d1, 120.0, func(d: float) -> void:
		var s := 1.0 if _rng.randf() < 0.5 else -1.0
		var t := frame(d, s * (hw + 38.0))
		t.origin.y = float(v._base_y())
		var floors := 6 + _rng.randi() % 8
		for f in floors:
			box(Vector3(30.0, 0.5, 24.0), t, "concrete", Vector3(0, 3.6 * (f + 1), 0))
		for cx: float in [-14.0, -5.0, 5.0, 14.0]:
			for cz: float in [-11.0, 0.0, 11.0]:
				box(Vector3(0.6, 3.6 * floors, 0.6), t, "steel", Vector3(cx, 1.8 * floors, cz))
		var crane := Transform3D(t.basis, t.origin + t.basis.z * 18.0)
		var hgt := 3.6 * floors + 22.0
		box(Vector3(2.0, hgt, 2.0), crane, "yellow", Vector3(0, hgt * 0.5, 0))
		box(Vector3(1.4, 1.6, 60.0), crane.rotated_local(Vector3.UP, _rng.randf() * TAU), "yellow", Vector3(0, hgt, 14.0))
		box(Vector3(3.0, 3.0, 4.0), crane, "dark", Vector3(0, hgt - 2.5, 0)))

## the airport approach: a runway beside the road with its edge lights, a hangar row and the control tower
func _airport(d0: float, d1: float) -> void:
	var s := _outside(d0, d1)
	var hw := _hw()
	_each(d0, d1, 30.0, func(d: float) -> void:
		var t := frame(d)
		var y := float(v._base_y()) + 0.04 - track.at(d).y
		box(Vector3(60.0, 0.05, 30.5), t, "asphalt", Vector3(s * (hw + 140.0), y, 0))
		box(Vector3(1.0, 0.06, 14.0), t, "white", Vector3(s * (hw + 140.0), y + 0.02, 0))
		for e: float in [-1.0, 1.0]:
			box(Vector3(0.5, 0.5, 0.5), t, "glow:#7fb8ff", Vector3(s * (hw + 140.0) + e * 29.0, y + 0.3, 0)))
	var mid := frame((d0 + d1) * 0.5, s * (hw + 230.0))
	mid.origin.y = float(v._base_y())
	box(Vector3(6.0, 38.0, 6.0), mid, "concrete", Vector3(0, 19.0, 0))
	box(Vector3(12.0, 5.0, 12.0), mid, "glass", Vector3(0, 40.5, 0))
	box(Vector3(13.0, 0.8, 13.0), mid, "dark", Vector3(0, 43.4, 0))
	for k in 4:
		box(Vector3(46.0, 16.0, 40.0), mid, "corrugated", Vector3(-70.0 + k * 50.0, 8.0, 70.0))
		box(Vector3(40.0, 12.0, 0.4), mid, "dark", Vector3(-70.0 + k * 50.0, 6.0, 49.9))

## the Grand Prix's pit lane on the right of the pit straight: its own road, the pit wall, the team garages
func _pit(d0: float, d1: float) -> void:
	var hw := _hw()
	var teams := ["#d81e2c", "#1e64d8", "#f0c419", "#16a34a", "#f97316", "#7c3aed", "#e5e7eb", "#0ea5e9"]
	_each(d0, d1, 8.0, func(d: float) -> void:
		var t := frame(d)
		box(Vector3(14.0, 0.06, 8.2), t, "asphalt", Vector3(hw + 9.0, 0.02, 0))
		box(Vector3(0.2, 0.07, 8.2), t, "white", Vector3(hw + 4.0, 0.03, 0))
		box(Vector3(0.6, 1.2, 8.1), t, "white", Vector3(hw + 1.5, 0.6, 0))
		box(Vector3(0.1, 2.0, 8.1), t, "steel", Vector3(hw + 1.5, 2.2, 0)))
	var k := 0
	_each(d0 + 20.0, d1 - 20.0, 13.0, func(d: float) -> void:
		var t := frame(d)
		box(Vector3(12.0, 6.0, 12.0), t, "white", Vector3(hw + 22.0, 3.0, 0))
		if DESKTOP:
			# (owner, Dec 6 17:07: no flat colour blocks) a grimy roller door, the team's colour a thin sign band over it
			box(Vector3(0.3, 4.0, 10.0), t, "corrugated", Vector3(hw + 15.9, 2.0, 0))
			box(Vector3(0.35, 0.6, 10.0), t, "paint:" + String(teams[(int(d / 13.0)) % teams.size()]), Vector3(hw + 15.9, 4.4, 0))
		else:
			box(Vector3(0.3, 4.6, 10.0), t, "paint:" + String(teams[(int(d / 13.0)) % teams.size()]), Vector3(hw + 15.9, 2.4, 0))
		box(Vector3(12.6, 0.4, 12.6), t, "dark", Vector3(hw + 22.0, 6.2, 0)))
	# the start grid's boxes on the straight, two by two
	for g in 16:
		var d := float(track.def.start) - 8.0 - (g / 2) * 7.0
		var t := frame(d, 3.0 if g % 2 == 0 else -3.0)
		box(Vector3(2.4, 0.03, 0.2), t, "white", Vector3(0, 0.06, 1.0))
	built["garages"] = k

## grandstands on the outside: stepped tiers under a roof, full of people
func _stands(d0: float, d1: float) -> void:
	var s := _outside(d0, d1)
	if track.in_feature((d0 + d1) * 0.5, ["pit"]):
		s = -1.0    # the pit is on the right; the main stand faces it from the left
	var hw := _hw()
	_each(d0, d1, 6.0, func(d: float) -> void:
		var t := frame(d)
		for k in 10:
			var off := hw + 8.0 + k * 1.1
			box(Vector3(1.1, 0.55 * (k + 1), 6.2), t, "concrete", Vector3(s * off, 0.275 * (k + 1), 0))
			box(Vector3(0.9, 0.3, 6.1), t, "seat", Vector3(s * off, 0.55 * (k + 1) + 0.15, 0))
			if _rng.randf() < 0.85:
				for j in 4:
					_people.append(frame(d - 2.25 + j * 1.5, s * off, 0.55 * (k + 1) + 0.55))
		box(Vector3(14.0, 0.4, 6.3), t, "white", Vector3(s * (hw + 13.0), 10.5, 0))
		if int(d / 6.0) % 3 == 0:
			box(Vector3(0.4, 10.5, 0.4), t, "steel", Vector3(s * (hw + 19.5), 5.25, 0)))

## the crowd: one small multimesh body per seat taken, in shirt colours
func _crowd() -> void:
	# a body is a box (12 triangles): a full Grand Prix stand seats thousands
	var cm: PrimitiveMesh = BoxMesh.new()
	(cm as BoxMesh).size = Vector3(0.45, 1.1, 0.35)
	if DESKTOP:
		# a rounded body, not a box (owner, Dec 6 17:07: blocky stands read as an early-2000s game)
		var cap := CapsuleMesh.new()
		cap.radius = 0.21
		cap.height = 1.1
		cap.radial_segments = 8
		cap.rings = 2
		cm = cap
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	cm.material = mat
	var groups := {}
	for t: Transform3D in _people:
		var k := Vector2i(int(floor(t.origin.x / PIECE)), int(floor(t.origin.z / PIECE)))
		if not groups.has(k):
			groups[k] = []
		(groups[k] as Array).append(t)
	var shirts := [Color(0.85, 0.15, 0.15), Color(0.15, 0.35, 0.85), Color(0.95, 0.85, 0.2), Color(0.95, 0.95, 0.95), Color(0.1, 0.1, 0.12), Color(0.2, 0.65, 0.3)]
	if DESKTOP:
		# everyday clothes: muted, mostly dark, the odd team colour
		shirts = [Color(0.12, 0.12, 0.14), Color(0.22, 0.24, 0.3), Color(0.55, 0.53, 0.5), Color(0.75, 0.74, 0.7), Color(0.3, 0.2, 0.15), Color(0.6, 0.12, 0.12), Color(0.15, 0.25, 0.45), Color(0.4, 0.42, 0.32)]
	for k: Vector2i in groups:
		var list: Array = groups[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = cm
		mm.instance_count = list.size()
		var org := Vector3((k.x + 0.5) * PIECE, 0, (k.y + 0.5) * PIECE)
		for i in list.size():
			var t: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(Basis(), t.origin - org))
			mm.set_instance_color(i, shirts[_rng.randi() % shirts.size()])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = org
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 900.0
		add_child(mmi)
	built["crowd"] = _people.size()

## warehouse blocks either side: corrugated walls, roller doors, a roof light, sodium lamps on the street
func _warehouses(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0, d1, 46.0, func(d: float) -> void:
		for s: float in [-1.0, 1.0]:
			if _rng.randf() < 0.15:
				continue
			var t := frame(d, s * (hw + 24.0 + _rng.randf() * 6.0))
			t.origin.y = float(v._base_y())
			var hgt := _rng.randf_range(9.0, 15.0)
			box(Vector3(30.0, hgt, 40.0), t, "corrugated" if _rng.randf() < 0.6 else "rust", Vector3(0, hgt * 0.5, 0))
			box(Vector3(30.4, 0.6, 40.4), t, "dark", Vector3(0, hgt + 0.3, 0))
			for k in 2:
				box(Vector3(0.2, 5.0, 6.0), t, "steel", Vector3(-s * 15.05, 2.5, -10.0 + k * 20.0))
			box(Vector3(0.3, 0.3, 4.0), t, "glow:#ffb347", Vector3(-s * 15.2, 6.0, 0)))
	_each(d0, d1, 30.0, func(d: float) -> void:
		var t := frame(d)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.18, 7.0, 0.18), t, "steel", Vector3(s * (hw + 2.0), 3.5, 0))
			box(Vector3(0.6, 0.25, 0.6), t, "glow:#ffb347", Vector3(s * (hw + 1.4), 7.0, 0)))

## the parking garage: its floors over the road (the road climbs through it), columns either side, the walls of the
## outer bays, strip lights under each floor
func _garage(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0, d1, 8.0, func(d: float) -> void:
		var t := frame(d)
		var floor_base := float(v._base_y()) - track.at(d).y
		for lv in [1, 2, 3]:
			var y: float = floor_base + 4.2 * lv
			if y < 3.4:
				continue      # the floor the road is on (or under it)
			box(Vector3(track.width + 24.0, 0.45, 8.2), t, "concrete", Vector3(0, y, 0))
			box(Vector3(track.width * 0.6, 0.12, 0.6), t, "glow:#d8f0ff", Vector3(0, y - 0.3, 0))
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.7, 12.6, 0.7), t, "concrete", Vector3(s * (hw + 2.0), floor_base + 6.3, 0))
			box(Vector3(0.3, 1.1, 8.2), t, "concrete", Vector3(s * (hw + 12.0), floor_base + 4.2 * 3 + 0.5, 0))
			# the bays: parked cars as low boxes in a row
			if _rng.randf() < 0.6:
				box(Vector3(2.0, 1.3, 4.4), t, "paint:" + ["#8b0000", "#1f2937", "#e5e7eb", "#1e3a8a", "#6b7280"][_rng.randi() % 5], Vector3(s * (hw + 7.0), 0.65, 0)))

## the freight yard: containers stacked two and three high in rows, a gantry crane straddling a row
func _yard(d0: float, d1: float) -> void:
	var hw := _hw()
	var cols := ["#b91c1c", "#1d4ed8", "#15803d", "#ca8a04", "#7c2d12", "#0f766e", "#9ca3af"]
	_each(d0, d1, 14.0, func(d: float) -> void:
		for s: float in [-1.0, 1.0]:
			for row in 3:
				var t := frame(d, s * (hw + 8.0 + row * 3.2))
				t.origin.y = float(v._base_y())
				var n := 1 + _rng.randi() % 3
				for k in n:
					box(Vector3(2.44, 2.59, 12.2), t, "paint:" + String(cols[_rng.randi() % cols.size()]), Vector3(0, 1.3 + k * 2.6, 0)))
	var t := frame((d0 + d1) * 0.5)
	t.origin.y = float(v._base_y())
	for s: float in [-1.0, 1.0]:
		for z: float in [-8.0, 8.0]:
			box(Vector3(1.2, 20.0, 1.2), t, "yellow", Vector3(s * (hw + 14.0), 10.0, z))
	box(Vector3(track.width + 30.0, 2.0, 2.0), t, "yellow", Vector3(0, 20.0, -8.0))
	box(Vector3(track.width + 30.0, 2.0, 2.0), t, "yellow", Vector3(0, 20.0, 8.0))

## the flood channel: a concrete channel of dark water under the road, its banks, rails over the crossing
func _channel(d0: float, d1: float) -> void:
	var mid := (d0 + d1) * 0.5
	var t := frame(mid)
	var g := Transform3D(t.basis.rotated(Vector3.UP, PI * 0.5), Vector3(t.origin.x, float(v._base_y()), t.origin.z))
	box(Vector3(26.0, 0.05, 420.0), g, "water", Vector3(0, 0.05, 0))
	for s: float in [-1.0, 1.0]:
		box(Vector3(2.0, 2.4, 420.0), g, "concrete", Vector3(s * 14.0, 1.2, 0))
	_each(mid - 20.0, mid + 20.0, 4.0, func(d: float) -> void:
		var f := frame(d)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.12, 1.1, 4.1), f, "steel", Vector3(s * (_hw() + 0.4), 0.55, 0)))

## the beach: sand on the sea side, palms, lifeguard towers
func _beach(d0: float, d1: float) -> void:
	var s := _outside(d0, d1)
	var hw := _hw()
	_each(d0, d1, 70.0, func(d: float) -> void:
		var t := frame(d)
		var y := -track.at(d).y
		box(Vector3(2.4, 0.3, 2.4), t, "white", Vector3(s * (hw + 40.0), y + 3.0, 0))
		for k: float in [-0.9, 0.9]:
			box(Vector3(0.2, 3.0, 0.2), t, "wood", Vector3(s * (hw + 40.0) + k, y + 1.5, k))
		box(Vector3(2.8, 0.15, 2.8), t, "red", Vector3(s * (hw + 40.0), y + 4.6, 0)))
	var palm: Mesh = v._palm_mesh()
	var xf: Array = []
	_each(d0, d1, 18.0, func(d: float) -> void:
		var c := track.at(d) + _side(d) * (-s) * (hw + 8.0 + _rng.randf() * 10.0)
		xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.5)), Vector3(c.x, track.at(d).y - 0.3, c.z))))
	v._multi(palm, xf, 600.0, DRAW)

## the lighthouse on the point of the hairpin: a white tower in red bands, the lantern lit
func _lighthouse(d0: float, d1: float) -> void:
	var mid := (d0 + d1) * 0.5
	var s := _outside(d0, d1)
	var t := frame(mid, s * (_hw() + 30.0))
	for k in 8:
		box(Vector3(5.0 - k * 0.3, 3.5, 5.0 - k * 0.3), t, "red" if k % 2 == 1 else "white", Vector3(0, 1.75 + k * 3.5, 0))
	box(Vector3(3.4, 3.0, 3.4), t, "glow:#fff3c4", Vector3(0, 29.5, 0))
	box(Vector3(4.2, 0.6, 4.2), t, "dark", Vector3(0, 31.3, 0))
	box(Vector3(12.0, 4.0, 8.0), t, "white", Vector3(0, 2.0, 9.0))

## the mountain village at the start: houses with pitched roofs and lit windows, either side
func _village(d0: float, d1: float) -> void:
	var hw := _hw()
	_each(d0 - 120.0, d1, 22.0, func(d: float) -> void:
		for s: float in [-1.0, 1.0]:
			if _rng.randf() < 0.25:
				continue
			var t := frame(d, s * (hw + 12.0 + _rng.randf() * 6.0))
			t.origin.y = _ground_y(t.origin) + 0.1
			var w := _rng.randf_range(7.0, 10.0)
			var hgt := _rng.randf_range(5.0, 7.0)
			box(Vector3(w, hgt, 9.0), t, "plaster", Vector3(0, hgt * 0.5, 0))
			for r: float in [-1.0, 1.0]:
				var roof := Transform3D(t.basis * Basis(Vector3.FORWARD, r * 0.6), t.origin + t.basis * Vector3(r * w * 0.25, hgt + 1.3, 0))
				box(Vector3(w * 0.62, 0.35, 9.6), roof, "roof")
			box(Vector3(0.1, 1.2, 1.6), t, "glow:#ffcf7a", Vector3(-s * w * 0.51, hgt * 0.55, -2.0))
			box(Vector3(0.1, 1.2, 1.6), t, "glow:#ffcf7a", Vector3(-s * w * 0.51, hgt * 0.55, 2.0)))

## the forest approach: pines crowding the road
func _forest(d0: float, d1: float) -> void:
	var m: Mesh = v._cards("conifer")
	var xf: Array = []
	_each(d0, d1, 5.0, func(d: float) -> void:
		for s: float in [-1.0, 1.0]:
			var off := _hw() + 5.0 + _rng.randf() * 30.0
			var c := track.at(d) + _side(d) * s * off
			var sc := _rng.randf_range(12.0, 20.0) if m else _rng.randf_range(0.9, 1.5)
			xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(c.x, _ground_y(c) - 0.3, c.z))))
	v._multi(m if m else v._pine_mesh(), xf, 600.0, DRAW)

## the summit overlook: a stone terrace past the line with a wall at its edge, flagpoles
func _overlook(d0: float, d1: float) -> void:
	var s := _outside(d0, d1)
	_each(d0, d1, 8.0, func(d: float) -> void:
		var t := frame(d)
		box(Vector3(26.0, 0.4, 8.2), t, "stone", Vector3(s * (_hw() + 13.0), 0.0, 0))
		box(Vector3(0.8, 1.1, 8.2), t, "stone", Vector3(s * (_hw() + 26.0), 0.55, 0))
		if int(d / 8.0) % 2 == 0:
			box(Vector3(0.12, 9.0, 0.12), t, "white", Vector3(s * (_hw() + 24.0), 4.5, 0))
			box(Vector3(0.05, 1.4, 2.2), t, "red", Vector3(s * (_hw() + 24.0), 8.2, 1.1)))
