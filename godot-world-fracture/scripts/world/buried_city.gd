extends RefCounted
## The Buried City's crown, at the Vault Gate in the Wastelands (owner, Dec 29: "Make sure main storyline connects to the
## world"; 20:01 "Yes" to an ancient complex for the late story's places). Fifty-two chapters of the late story — the
## Threshold Chamber, the Council Chamber, the Authority Engine, the Hall of Accord — are fought at the Vault Gate, and
## until now it was a portal on open sand. The land is a heightmap (no digging), so the city that is buried shows where
## its top breaks the sand: a sunken court ringed by carved precursor walls, four colossal monoliths round it, the great
## arch over the gate's portal, the Authority Engine's lattice spire rising behind, toppled columns and slabs for cover,
## light shafts and dust in the court. Smaller, the Ancient Site keeps a ring of monoliths and broken walls.
## The look is the owner's pictures 06 and 08 (docs/reference/world-dec6): weathered stone slabs with glyphs glowing
## cyan, a stone arch, light shafts; blocky precursor monoliths and a lattice spire. Our own names only.
## Built by region_flora.gd landmark_fx (every view of the land, free roam and the missions); its walls, monoliths, piers
## and cover go into `region.extra_boxes`. The court's middle (where the chapters start) is left open ground, and no wall
## stands on a road, a race route or a building.
const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const Dress := preload("res://scripts/explore/ruin_dress.gd")

const STONE := Color(0.64, 0.56, 0.46)
const DARK := Color(0.34, 0.3, 0.27)
const SAND_TOP := Color(0.8, 0.69, 0.5)
const GLOW := Color(0.35, 0.85, 1.0)
## the sites: the place, how big, what stands there
const SITES := {
	"vault-gate": { "r": 30.0, "wall_h": [8.5, 13.0], "monoliths": 4, "mono_h": [20.0, 27.0], "arch": true, "spire": true, "cover": 9, "shafts": 3 },
	"wl-ancient-site": { "r": 20.0, "wall_h": [4.0, 7.5], "monoliths": 6, "mono_h": [9.0, 15.0], "arch": false, "spire": false, "cover": 5, "shafts": 1 },
}

## builds the sites of `region` (only the Wastelands have them); `portal` (local x, z, yaw) is where landmark_fx stood the
## Vault Gate's portal, the arch goes over it. Returns the roots built (tests)
static func build(region: Node, portal := Vector3.INF) -> Array:
	var out: Array = []
	if String(region.map_id) != "wastelands":
		return out
	for p in region.m.pois:
		var pid := String(p.id)
		if not SITES.has(pid):
			continue
		var at: Vector2 = region._loc(p.x, p.z)
		out.append(_site(region, pid, at, SITES[pid], portal if pid == "vault-gate" else Vector3.INF))
	return out

static func _site(region: Node, pid: String, at: Vector2, s: Dictionary, portal: Vector3) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = pid.hash()
	var base: float = region._h(at.x, at.y)
	var root := Node3D.new()
	root.name = "BuriedCity" if pid == "vault-gate" else "AncientSite"
	root.position = Vector3(at.x, 0, at.y)
	region._world.add_child(root)
	var stone := Kit.masonry(STONE, 1.3, 2.8, 0.9, 0.0, 0.62, 1.0, SAND_TOP)
	var dark := Kit.masonry(DARK, 1.1, 2.4, 0.9, 0.0, 0.5, 1.0, SAND_TOP)
	var glow := Kit.glyph(GLOW, 2.6)
	var boxes: Array = []        # in the root's frame (no rotation: just offset by `at`)
	var blds: Array = region.building_boxes()
	var R: float = s.r
	var gy := func(lx: float, lz: float) -> float: return region._h(at.x + lx, at.y + lz)
	var clear := func(lx: float, lz: float, pad: float) -> bool: return _clear(region, at + Vector2(lx, lz), pad, blds)

	# ---- the ring of carved walls, gates at the four quarters (toward the portal first)
	var gate0 := 0.0
	if portal != Vector3.INF:
		gate0 = atan2(portal.x - at.x, portal.z - at.y)
	var segs := 20 if pid == "vault-gate" else 14
	for k in segs:
		var a := gate0 + TAU * (k + 0.5) / segs
		var q := fposmod(a - gate0, PI * 0.5)
		if q < TAU / segs * 0.9 or q > PI * 0.5 - TAU / segs * 0.9:
			continue                                   # a gateway
		var c := Vector2(sin(a), cos(a)) * (R + 1.5)
		if not clear.call(c.x, c.y, 4.0):
			continue
		var w := TAU * (R + 1.5) / segs * 0.96
		var broken := rng.randf() < 0.3
		var h: float = rng.randf_range(s.wall_h[0], s.wall_h[1]) * (rng.randf_range(0.35, 0.6) if broken else 1.0)
		var y0: float = minf(gy.call(c.x, c.y), minf(gy.call(c.x + cos(a) * w * 0.5, c.y - sin(a) * w * 0.5), gy.call(c.x - cos(a) * w * 0.5, c.y + sin(a) * w * 0.5))) - 0.8
		# its carved face looks in, at the court
		Kit.carved_wall(root, w, h + 0.8, Vector3(c.x, y0, c.y), a + PI, stone, dark, glow, rng)
		# a sand drift banked against its outside
		Kit.slab(root, Vector3(w * 0.8, 1.4, 3.0), Vector3(c.x + sin(a) * 2.2, y0 + 0.5, c.y + cos(a) * 2.2), dark, 0.4, a)
		boxes.append(_box_rot(Vector3(c.x, y0, c.y), Vector3(w, h + 0.8, 2.4), a))

	# ---- the colossal monoliths, outside the ring at the diagonals (picture 08: stacked weathered slabs, a glyph seam)
	var nm: int = s.monoliths
	for k in nm:
		var a := gate0 + TAU * (k + 0.5) / nm
		var c := Vector2(sin(a), cos(a)) * (R + (9.0 if pid == "vault-gate" else 6.0))
		if not clear.call(c.x, c.y, 5.0):
			continue
		var h: float = rng.randf_range(s.mono_h[0], s.mono_h[1])
		_monolith(root, Vector3(c.x, gy.call(c.x, c.y) - 1.0, c.y), h, a, stone, dark, glow, rng)
		var wd := clampf(h * 0.22, 2.6, 5.6)
		boxes.append(_box_rot(Vector3(c.x, gy.call(c.x, c.y) - 1.0, c.y), Vector3(wd, h, wd * 0.8), a))

	# ---- the great arch over the Vault Gate's portal (picture 06)
	if bool(s.arch) and portal != Vector3.INF:
		var pl := Vector2(portal.x - at.x, portal.z - at.y)
		var yaw := portal.y
		var fy: float = minf(gy.call(pl.x, pl.y), gy.call(pl.x + 5.0, pl.y)) - 0.4
		var arch := Node3D.new()
		arch.position = Vector3(pl.x, fy, pl.y)
		arch.rotation.y = yaw
		root.add_child(arch)
		for sx in [-1.0, 1.0]:
			for c in 8:
				var hh := 2.0
				Kit.slab(arch, Vector3(2.8 - (c % 2) * 0.2, hh - 0.06, 3.0 - (c % 2) * 0.2), Vector3(sx * 6.4, hh * (c + 0.5), 0), stone, 0.12)
			Kit.slab(arch, Vector3(0.14, 13.0, 0.08), Vector3(sx * 6.4, 7.5, 1.55), glow, 0.0, 0.0, false)
			Kit.slab(arch, Vector3(3.4, 0.9, 3.6), Vector3(sx * 6.4, 16.4, 0), dark, 0.12)
			var pw := Vector3(sx * 6.4, 0, 0).rotated(Vector3.UP, yaw)
			boxes.append(_box_rot(Vector3(pl.x + pw.x, fy, pl.y + pw.z), Vector3(2.8, 17.0, 3.0), yaw))
		Kit.slab(arch, Vector3(17.0, 2.2, 3.4), Vector3(0, 17.9, 0), stone, 0.15)
		Kit.slab(arch, Vector3(12.0, 0.1, 0.08), Vector3(0, 16.7, 1.72), glow, 0.0, 0.0, false)
		var crest := Kit.slab(arch, Vector3(5.0, 1.8, 2.4), Vector3(2.4, 19.8, 0), dark, 0.12)
		crest.rotation.z = -0.1
		Dress.vines(arch, Vector3(-8.0, 16.8, 1.75), Vector3(8.0, 16.8, 1.75), 10, 3.5, "solara", rng)   # dry roots in the desert
		var ol := OmniLight3D.new()
		ol.light_color = GLOW
		ol.light_energy = 2.4
		ol.omni_range = 16.0
		ol.position = Vector3(0, 8.0, 2.0)
		arch.add_child(ol)
		# two glyph monoliths flanking it, the picture's pair
		for sx in [-1.0, 1.0]:
			var mp := Vector3(sx * 11.0, 0, 3.5).rotated(Vector3.UP, yaw)
			var mc := Vector2(pl.x + mp.x, pl.y + mp.z)
			if clear.call(mc.x, mc.y, 2.0):
				_monolith(root, Vector3(mc.x, gy.call(mc.x, mc.y) - 0.6, mc.y), rng.randf_range(9.0, 11.5), yaw, stone, dark, glow, rng, true)
				boxes.append(_box_rot(Vector3(mc.x, gy.call(mc.x, mc.y) - 0.6, mc.y), Vector3(2.4, 11.0, 2.0), yaw))

	# ---- the Authority Engine: a lattice spire behind the court, opposite the gate, its core glowing (picture 08)
	if bool(s.spire):
		var c := Vector2(sin(gate0 + PI), cos(gate0 + PI)) * (R + 16.0)
		for tries in 6:
			if clear.call(c.x, c.y, 7.0):
				break
			c = c.rotated(0.35)
		_spire(root, Vector3(c.x, gy.call(c.x, c.y) - 0.5, c.y), 46.0, stone, dark, glow)
		boxes.append(AABB(Vector3(c.x - 5.0, gy.call(c.x, c.y) - 0.5, c.y - 5.0), Vector3(10.0, 12.0, 10.0)))

	# ---- in the court: toppled columns and slabs to fight from, never on its middle (the chapters start there)
	for i in int(s.cover):
		var a := rng.randf() * TAU
		var d := rng.randf_range(R * 0.38, R * 0.82)
		var c := Vector2(sin(a), cos(a)) * d
		if not clear.call(c.x, c.y, 1.5):
			continue
		var y: float = gy.call(c.x, c.y)
		if i % 3 == 0:
			# a column snapped and lying
			var len := rng.randf_range(5.0, 8.0)
			var drum := Kit.slab(root, Vector3(1.8, 1.8, len), Vector3(c.x, y + 0.7, c.y), stone, 0.5, rng.randf() * TAU)
			boxes.append(_box_rot(Vector3(c.x, y - 0.2, c.y), Vector3(1.8, 1.8, len), drum.rotation.y))
		elif i % 3 == 1:
			# a column's stump, glyph band and all
			Kit.column(root, Vector3(c.x, y - 0.3, c.y), 0.9, 6.0, stone, dark, glow, rng.randf_range(1.6, 3.2))
			boxes.append(AABB(Vector3(c.x - 1.3, y - 0.3, c.y - 1.3), Vector3(2.6, 3.2, 2.6)))
		else:
			# a fallen slab, tilted into the sand
			var sl := Kit.slab(root, Vector3(rng.randf_range(3.5, 5.0), 1.0, rng.randf_range(2.0, 3.0)), Vector3(c.x, y + 0.5, c.y), dark, 0.2, rng.randf() * TAU)
			sl.rotation.z = rng.randf_range(0.25, 0.45)
			boxes.append(_box_rot(Vector3(c.x, y - 0.3, c.y), Vector3(4.5, 1.9, 2.6), sl.rotation.y))
	Kit.rubble(root, Vector3(0, base, 0), R * 0.9, 26 if pid == "vault-gate" else 14, stone, rng, 0.7)

	# ---- light from above into the court, dust hanging in it
	for i in int(s.shafts):
		var a := gate0 + TAU * i / maxf(1.0, float(s.shafts)) + 0.6
		var b := Vector3(sin(a) * R * 0.45, base, cos(a) * R * 0.45)
		Kit.light_shaft(root, b + Vector3(-6.0, 34.0, 4.0), b, 2.5, 4.5, Color(1.0, 0.92, 0.75), 0.35)
	Kit.dust(root, Vector3(0, base + 4.0, 0), Vector3(R * 0.8, 4.0, R * 0.8), Color(0.9, 0.8, 0.62), 160 if pid == "vault-gate" else 80)

	# its walls into the land's (the root has no rotation: offset by `at`)
	for b: AABB in boxes:
		region.extra_boxes.append(AABB(b.position + Vector3(at.x, 0, at.y), b.size))
	root.set_meta("boxes", boxes.size())
	return root

## a box (in the root's frame) round a footprint `size` turned by `yaw`, standing on `foot`
static func _box_rot(foot: Vector3, size: Vector3, yaw: float) -> AABB:
	var c := absf(cos(yaw))
	var sn := absf(sin(yaw))
	var ex := size.x * c + size.z * sn
	var ez := size.x * sn + size.z * c
	return AABB(Vector3(foot.x - ex * 0.5, foot.y, foot.z - ez * 0.5), Vector3(ex, size.y, ez))

## open ground for a piece at `q` (region-local): no building within `pad`, no road or race route (a power line is fine)
static func _clear(region: Node, q: Vector2, pad: float, blds: Array) -> bool:
	var foot := AABB(Vector3(q.x - pad, -1000, q.y - pad), Vector3(pad * 2.0, 3000, pad * 2.0))
	for b: AABB in blds:
		if b.intersects(foot):
			return false
	for r in region.m.roads:
		if String(r.get("cls", "")) == "powerline":
			continue
		var hw := float(r.get("w", 4.0)) * 0.5 + pad
		var pts: Array = r.pts
		for i in pts.size() - 1:
			var a: Vector2 = region._loc(pts[i][0], pts[i][1])
			var b: Vector2 = region._loc(pts[i + 1][0], pts[i + 1][1])
			var ab := b - a
			var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if q.distance_to(a + ab * t) < hw:
				return false
	return true

## a monolith: stacked slabs, each a little off the one under it, a cap, a glyph seam up the face (`glyphs`: the
## picture-06 kind, the glyphs carved down its face)
static func _monolith(p: Node3D, at: Vector3, h: float, yaw: float, stone: Material, dark: Material, glow: Material, rng: RandomNumberGenerator, glyphs := false) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	p.add_child(n)
	var w := clampf(h * 0.22, 2.0, 5.6)
	var y := 0.0
	var parts := 3 if h > 14.0 else 2
	for k in parts:
		var ph := h / parts * rng.randf_range(0.85, 1.1)
		if k == parts - 1:
			ph = h - y
		var sw := w * (1.0 - 0.08 * k) * rng.randf_range(0.9, 1.05)
		var b := Kit.slab(n, Vector3(sw, ph, sw * 0.78), Vector3(rng.randf_range(-0.3, 0.3) * k, y + ph * 0.5, rng.randf_range(-0.2, 0.2) * k), stone if k % 2 == 0 else dark, 0.18)
		b.rotation.z = rng.randf_range(-0.02, 0.02)
		y += ph
	Kit.slab(n, Vector3(w * 0.9, h * 0.05, w * 0.7), Vector3(0.2, h + h * 0.02, 0), dark, 0.2).rotation.z = rng.randf_range(-0.12, 0.12)
	# the glyph seam: a lit line up the face, and on the small ones glyph marks down it
	Kit.slab(n, Vector3(0.16, h * 0.82, 0.06), Vector3(0, h * 0.45, w * 0.39 + 0.03), glow, 0.0, 0.0, false)
	if glyphs:
		for g in 6:
			var gq := Kit.slab(n, Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.25, 0.6), 0.05), Vector3(rng.randf_range(-0.4, 0.4), h * (0.25 + g * 0.11), w * 0.39 + 0.04), glow, 0.0, 0.0, false)
			gq.rotation.z = rng.randf_range(-0.4, 0.4)

## the Authority Engine: a stepped base, four lattice legs tapering up with cross ties, platforms, a glowing core
static func _spire(p: Node3D, at: Vector3, h: float, stone: Material, dark: Material, glow: Material) -> void:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	for k in 3:
		var w := 10.0 - k * 2.4
		Kit.slab(n, Vector3(w, 4.0, w), Vector3(0, 2.0 + k * 4.0, 0), stone if k % 2 == 0 else dark, 0.15)
	var y0 := 12.0
	var steps := 12
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var r0 := lerpf(3.2, 0.7, t0)
		var r1 := lerpf(3.2, 0.7, t1)
		var ya := y0 + (h - y0) * t0
		var yb := y0 + (h - y0) * t1
		for c in 4:
			var ang := PI * 0.25 + c * PI * 0.5
			var pa := Vector3(cos(ang) * r0, ya, sin(ang) * r0)
			var pb := Vector3(cos(ang) * r1, yb, sin(ang) * r1)
			_beam(n, pa, pb, 0.32, dark)
			# a tie across to the next leg every other step
			if i % 2 == 0:
				var ang2 := ang + PI * 0.5
				_beam(n, pa, Vector3(cos(ang2) * r0, ya, sin(ang2) * r0), 0.18, dark)
		if i % 4 == 2:
			Kit.slab(n, Vector3(r0 * 2.6, 0.35, r0 * 2.6), Vector3(0, ya, 0), stone, 0.08)
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.9
	cm.height = h - y0 - 2.0
	core.mesh = cm
	core.material_override = glow
	core.position = Vector3(0, y0 + (h - y0 - 2.0) * 0.5, 0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(core)
	var ol := OmniLight3D.new()
	ol.light_color = GLOW
	ol.light_energy = 3.0
	ol.omni_range = 26.0
	ol.position = Vector3(0, y0 + 6.0, 0)
	n.add_child(ol)

static func _beam(p: Node3D, a: Vector3, b: Vector3, th: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var l := a.distance_to(b)
	bm.size = Vector3(th, th, l)
	mi.mesh = bm
	mi.material_override = mat
	var dir := (b - a).normalized()
	mi.transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT), (a + b) * 0.5)
	p.add_child(mi)
