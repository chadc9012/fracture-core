extends RefCounted
## The old stone out in the lands, dressed after the owner's picture 06 (docs/reference/world-dec6, jungle ruins): what
## grows on the tops of the stones in each land (moss, snow, drifted sand, ash, weed), vines hanging off lintels and
## ledges, standing monoliths carved with glowing cyan glyphs, glow plants at their feet and a shaft of sun. Used by the
## cave mouths (cave_mouths.gd) and the dungeons' gateways (dungeon_entrances.gd). Look only: no names on any of it.

const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")

## the ancients' glyph light (picture 06's cyan), the same in every land so the marks read as one people's
const GLYPH := Color(0.32, 0.9, 1.0)
## what settles on the tops of the stones, by land
const TOP := { "veridan": Color(0.17, 0.22, 0.1), "swamps": Color(0.15, 0.2, 0.1), "frostspire": Color(0.9, 0.94, 1.0),
	"solara": Color(0.86, 0.72, 0.52), "ember": Color(0.2, 0.18, 0.18), "thalassia": Color(0.16, 0.3, 0.24), "": Color(0.32, 0.31, 0.29) }
## what hangs: green vines where things grow, dry roots in the desert, kelp under the sea; none on the ice or the lava
const HANG := { "veridan": Color(0.16, 0.3, 0.08), "swamps": Color(0.18, 0.28, 0.1), "solara": Color(0.36, 0.27, 0.18),
	"thalassia": Color(0.12, 0.32, 0.18), "": Color(0.18, 0.3, 0.1) }
## lands where the glow plants grow
const BLOOM := ["veridan", "swamps", "thalassia"]

static func land_key(land: String) -> String:
	return land if TOP.has(land) else ""

## the land's stone with its growth on every upward face (the masonry shader's top layer)
static func stone(land: String, tint: Color, ground := 0.0, tile := 3.0) -> Material:
	# (0.5: moss in patches on the tops, the grey stone still reading — at 0.85 a whole Veridan gateway went lime green)
	return Kit.masonry(tint.lerp(Color(0.5, 0.5, 0.48), 0.35 if land in ["veridan", "swamps"] else 0.0), clampf(tile * 0.55, 0.9, 1.9), tile * 1.25, 0.88, ground, 0.5, 1.0, TOP[land_key(land)])

static func hangs(land: String) -> bool:
	return HANG.has(land) or land == ""

static func _leaf_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _box(st: SurfaceTool, c: Vector3, s: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var h := s * 0.5
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o := n * h
		var du := u * h
		var dv := v * h
		var q := [o - du - dv, o + du - dv, o + du + dv, o - du + dv]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(b * n)
			st.add_vertex(c + b * q[i])

## vines hanging from a ledge: `count` strands spread along `a`→`b`, each up to `max_len` long, built as one mesh
static func vines(p: Node3D, a: Vector3, b: Vector3, count: int, max_len: float, land: String, rng: RandomNumberGenerator) -> MeshInstance3D:
	if not hangs(land):
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var top := a.lerp(b, (i + rng.randf_range(0.1, 0.9)) / count) + Vector3(0, 0, rng.randf_range(-0.2, 0.2))
		var length := rng.randf_range(0.35, 1.0) * max_len
		var seg := 0.32
		var at := top
		var sway := rng.randf() * TAU
		var k := 0
		while at.y > top.y - length:
			var nx := at + Vector3(sin(sway + k * 0.7) * 0.05, -seg, cos(sway + k * 0.5) * 0.04)
			_box(st, (at + nx) * 0.5, Vector3(0.05, seg + 0.02, 0.05), 0.0)
			# leaves: small flat pads along the strand, thinning toward the end
			if rng.randf() < 0.85 - 0.5 * (top.y - at.y) / length:
				var lw := rng.randf_range(0.16, 0.3)
				_box(st, at + Vector3(rng.randf_range(-0.08, 0.08), -0.1, 0.03), Vector3(lw, lw * 0.75, 0.025), rng.randf() * TAU)
			at = nx
			k += 1
		# a moss beard where the strand hangs from
		_box(st, top + Vector3(0, -0.06, 0), Vector3(0.38, 0.14, 0.2), rng.randf() * TAU)
	var mi := MeshInstance3D.new()
	mi.name = "Vines"
	mi.mesh = st.commit()
	mi.material_override = _leaf_mat(HANG.get(land, HANG[""]))
	p.add_child(mi)
	return mi

## a standing monolith, its point chamfered, a column of glyphs glowing down its face (+z); returns its footprint box
static func monolith(p: Node3D, at: Vector3, h: float, yaw: float, mat: Material, rng: RandomNumberGenerator, lean := 0.0) -> AABB:
	var n := Node3D.new()
	n.name = "Monolith"
	n.position = at
	n.rotation = Vector3(lean, yaw, rng.randf_range(-0.04, 0.04))
	p.add_child(n)
	var w := h * 0.2
	var d := w * 0.62
	Kit.slab(n, Vector3(w * 1.3, 0.5, d * 1.3), Vector3(0, 0.1, 0), mat, 0.08)
	Kit.slab(n, Vector3(w, h, d), Vector3(0, h * 0.5, 0), mat, 0.1)
	var cap := Kit.slab(n, Vector3(w * 0.72, w * 0.72, d * 0.96), Vector3(0, h, 0), mat, 0.06)
	cap.rotation.z = PI * 0.25
	# the glyphs: a carved column of marks, each a few strokes of light
	# (1.3: at 2.6 the strokes burned out to white under the tonemap; the picture's are cyan)
	var g := Kit.glyph(GLYPH, 1.3)
	var marks := int(clampf(h / 1.3, 3, 7))
	for m in marks:
		var cy := h * 0.88 - (m + 0.5) * (h * 0.72 / marks)
		var s := w * 0.32
		var z := d * 0.5 + 0.015
		match rng.randi() % 5:
			0:	# a diamond
				for k in 4:
					var bar := Kit.slab(n, Vector3(0.05, s * 0.75, 0.03), Vector3(0, cy, z) + Vector3(cos(k * PI * 0.5) * s * 0.27, sin(k * PI * 0.5) * s * 0.27, 0), g, 0.0, 0.0, false)
					bar.rotation.z = PI * 0.25 + k * PI * 0.5
			1:	# a chevron over a bar
				for sx in [-1.0, 1.0]:
					var bar := Kit.slab(n, Vector3(0.05, s * 0.6, 0.03), Vector3(sx * s * 0.18, cy + s * 0.12, z), g, 0.0, 0.0, false)
					bar.rotation.z = sx * 0.7
				Kit.slab(n, Vector3(s * 0.8, 0.05, 0.03), Vector3(0, cy - s * 0.25, z), g, 0.0, 0.0, false)
			2:	# an eye: a ring of four strokes and a dot
				Kit.slab(n, Vector3(s * 0.7, 0.05, 0.03), Vector3(0, cy + s * 0.22, z), g, 0.0, 0.0, false)
				Kit.slab(n, Vector3(s * 0.7, 0.05, 0.03), Vector3(0, cy - s * 0.22, z), g, 0.0, 0.0, false)
				Kit.slab(n, Vector3(0.05, s * 0.44, 0.03), Vector3(-s * 0.35, cy, z), g, 0.0, 0.0, false)
				Kit.slab(n, Vector3(0.05, s * 0.44, 0.03), Vector3(s * 0.35, cy, z), g, 0.0, 0.0, false)
				Kit.slab(n, Vector3(0.1, 0.1, 0.03), Vector3(0, cy, z), g, 0.0, 0.0, false)
			3:	# a stem with two branches
				Kit.slab(n, Vector3(0.05, s * 0.9, 0.03), Vector3(0, cy, z), g, 0.0, 0.0, false)
				for sx in [-1.0, 1.0]:
					var bar := Kit.slab(n, Vector3(s * 0.4, 0.05, 0.03), Vector3(sx * s * 0.17, cy + s * 0.12 * sx, z), g, 0.0, 0.0, false)
					bar.rotation.z = sx * 0.4
			_:	# two bars and a cross-stroke
				for sx in [-1.0, 1.0]:
					Kit.slab(n, Vector3(0.05, s * 0.7, 0.03), Vector3(sx * s * 0.22, cy, z), g, 0.0, 0.0, false)
				Kit.slab(n, Vector3(s * 0.62, 0.05, 0.03), Vector3(0, cy, z), g, 0.0, 0.0, false)
	# a glowing crack running down from the lowest mark
	var crack := Kit.slab(n, Vector3(0.03, h * 0.18, 0.03), Vector3(w * 0.12, h * 0.12, d * 0.5 + 0.015), g, 0.0, 0.0, false)
	crack.rotation.z = 0.25
	var o := OmniLight3D.new()
	o.light_color = GLYPH
	o.light_energy = 0.9
	o.omni_range = h * 0.6
	o.position = Vector3(0, h * 0.55, d + 0.6)
	o.shadow_enabled = false
	n.add_child(o)
	var r := w * 0.7
	return AABB(at - Vector3(r, 0, r), Vector3(r * 2, h + w * 0.5, r * 2))

## glow plants: thin stalks with a lit bud, clumped round `center` (only where things grow)
static func glow_plants(p: Node3D, center: Vector3, radius: float, count: int, land: String, rng: RandomNumberGenerator) -> MeshInstance3D:
	if not land in BLOOM and land != "":
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var buds := SurfaceTool.new()
	buds.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var c := center + Vector3(rng.randf_range(-radius, radius), 0, rng.randf_range(-radius, radius))
		for k in rng.randi_range(3, 6):
			var hgt := rng.randf_range(0.25, 0.7)
			var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			_box(st, c + off + Vector3(0, hgt * 0.5, 0), Vector3(0.025, hgt, 0.025), 0.0)
			_box(buds, c + off + Vector3(0, hgt + 0.03, 0), Vector3(0.07, 0.09, 0.07), rng.randf() * TAU)
		# a broad leaf or two at the clump's foot
		for k in 2:
			_box(st, c + Vector3(rng.randf_range(-0.2, 0.2), 0.06, rng.randf_range(-0.2, 0.2)), Vector3(0.5, 0.02, 0.16), rng.randf() * TAU)
	var mi := MeshInstance3D.new()
	mi.name = "GlowPlants"
	mi.mesh = st.commit()
	mi.material_override = _leaf_mat(HANG.get(land, HANG[""]).lightened(0.1))
	p.add_child(mi)
	var bm := MeshInstance3D.new()
	bm.mesh = buds.commit()
	bm.material_override = Kit.glyph(GLYPH, 2.0)
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(bm)
	return mi
