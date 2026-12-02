extends RefCounted
## Fracture Isle: the battle royale's own island (owner, Dec 1: "a battle royale like Call of Duty, Fortnite, Battlefield",
## a new island with named spots). Pure: a seed in, the island out — the height field, the sea, the named spots, the
## roads between them, the building lots and the trees. island_view.gd draws it; tests/royale/island_test.gd checks it.
##
## 1.6 km across, a coast all the way round, hills in the north with Signal Hill on top, a river valley with Hollow Dam.
## The named spots sit where they always do (players learn the island), each with its kind of buildings:
##   Port Veyra (the city: towers and blocks on a grid, south coast) · Fort Ridgeback (the military base: hangars,
##   barracks, a control tower) · Saltmarsh (a fishing town, west coast) · Rustwater Docks (warehouses and cranes, east
##   coast) · Greenfield Farms (barns and silos) · Pinecrest Lodge (cabins in the pines) · Quarry Nine (a pit, sheds) ·
##   Hollow Dam (the dam wall and its works) · Signal Hill (the radio mast).

const SPAN := 1600.0
const N := 161                 # height samples a side (10 m apart)
const SEA := 0.0
const FLOOR_H := 3.4           # one storey

## id, name, kind, x, z (metres from the island's centre), radius, the level it is graded to (0 = the ground there)
const SPOTS := [
	["port-veyra", "Port Veyra", "city", 40.0, 400.0, 165.0, 4.0],
	["fort-ridgeback", "Fort Ridgeback", "base", 420.0, 30.0, 130.0, 0.0],
	["saltmarsh", "Saltmarsh", "town", -450.0, 140.0, 105.0, 3.0],
	["rustwater-docks", "Rustwater Docks", "docks", 430.0, 330.0, 90.0, 3.0],
	["greenfield", "Greenfield Farms", "farm", -250.0, -40.0, 115.0, 0.0],
	["pinecrest", "Pinecrest Lodge", "lodge", -330.0, -370.0, 80.0, 0.0],
	["quarry-nine", "Quarry Nine", "quarry", 150.0, -200.0, 95.0, 0.0],
	["hollow-dam", "Hollow Dam", "dam", 320.0, -370.0, 75.0, 0.0],
	["signal-hill", "Signal Hill", "hill", -40.0, -460.0, 45.0, 0.0],
	# (Dec 1, owner: "a forest like area") the old wood: trees close together, undergrowth, fallen trunks, a ranger hut
	["thornwood", "Thornwood", "forest", -120.0, -250.0, 105.0, 0.0],
]

var seed := 7
var heights := PackedFloat32Array()
var spots: Array = []          # { id, name, kind, p: Vector2, r, level }
var roads: Array = []          # PackedVector2Array each, centre lines
var lots: Array = []           # { p: Vector2, w, d, floors, kind, yaw, spot }
var trees: Array = []          # Vector3 (x, ground, z)
## Thornwood's own: the dense trees (Vector3), bushes (Vector3) and fallen trunks ([Vector3, yaw])
var wood_trees: Array = []
var bushes: Array = []
var logs: Array = []
## cover across the spots (owner, Dec 1: "obstacles that you use for cover"): { p: Vector2, kind, yaw }
##   barrier (a concrete jersey barrier) · sandbags · container (a shipping container) · crates (a stack) · wreck (a
##   burnt-out car) · dumpster (a step up to the low roofs) · rock
var cover: Array = []
## the city's heart: towers of 14-22 storeys (the owner: "a few taller buildings in the city")
const SKYSCRAPERS := 4
var _noise := FastNoiseLite.new()
var _warp := FastNoiseLite.new()

func _init(s := 7) -> void:
	seed = s
	_noise.seed = s
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 5
	_noise.frequency = 0.0021
	_warp.seed = s + 11
	_warp.frequency = 0.0035
	for sp in SPOTS:
		spots.append({ "id": sp[0], "name": sp[1], "kind": sp[2], "p": Vector2(sp[3], sp[4]), "r": sp[5], "level": sp[6] })
	_heights()
	_grade_spots()
	_roads()
	_lots()
	_trees()
	_wood()
	_cover()

# --------------------------------------------------------------------------------------------- the land
## the raw land before the spots are graded: an island mask with a ragged coast, hills rising north, a valley
func raw(x: float, z: float) -> float:
	var r := Vector2(x, z).length() / (SPAN * 0.5)
	var coast := 0.82 + 0.08 * _warp.get_noise_2d(x, z)
	var land := 1.0 - smoothstep(coast - 0.12, coast, r)            # 1 inland, 0 at sea
	var hills := (_noise.get_noise_2d(x, z) * 0.5 + 0.5)
	var north := clampf(-z / (SPAN * 0.5), 0.0, 1.0)                  # higher to the north
	var h := 2.0 + 16.0 * hills + 46.0 * north * north * hills
	# the river valley down from the dam to the east coast
	var valley := absf(z + 370.0 - (x - 320.0) * 0.15)
	h -= 10.0 * (1.0 - smoothstep(20.0, 70.0, valley)) * smoothstep(250.0, 400.0, x)
	# Signal Hill: the island's crown
	h += 38.0 * exp(-Vector2(x + 40.0, z + 460.0).length_squared() / (2.0 * 120.0 * 120.0))
	return lerpf(-14.0, h, land)

func _idx(i: int, j: int) -> int:
	return j * N + i

func _heights() -> void:
	heights.resize(N * N)
	for j in N:
		for i in N:
			var x := (float(i) / (N - 1) - 0.5) * SPAN
			var z := (float(j) / (N - 1) - 0.5) * SPAN
			heights[_idx(i, j)] = raw(x, z)

## each spot graded flat to one level (its own ground, or the level given), eased out at its edge
func _grade_spots() -> void:
	for s in spots:
		var p: Vector2 = s.p
		var lvl: float = s.level if float(s.level) > 0.0 else maxf(raw(p.x, p.y), 2.5)
		if s.kind == "quarry":
			lvl = maxf(raw(p.x, p.y) - 9.0, 1.5)                      # the pit
		if s.kind == "hill":
			lvl = raw(p.x, p.y)
		s.level = lvl
		var rr: float = s.r
		for j in N:
			for i in N:
				var x := (float(i) / (N - 1) - 0.5) * SPAN
				var z := (float(j) / (N - 1) - 0.5) * SPAN
				var d := Vector2(x, z).distance_to(p)
				if d > rr * 1.5:
					continue
				var k := 1.0 - smoothstep(rr * 0.85, rr * 1.5, d)
				var at := _idx(i, j)
				heights[at] = lerpf(heights[at], lvl, k)

## the ground at a point (bilinear over the samples)
func height(x: float, z: float) -> float:
	var fx := clampf((x / SPAN + 0.5) * (N - 1), 0.0, N - 1.001)
	var fz := clampf((z / SPAN + 0.5) * (N - 1), 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := heights[_idx(i, j)]
	var b := heights[_idx(i + 1, j)]
	var c := heights[_idx(i, j + 1)]
	var d := heights[_idx(i + 1, j + 1)]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

func is_sea(x: float, z: float) -> bool:
	return height(x, z) < SEA - 0.3

func spot(id: String) -> Dictionary:
	for s in spots:
		if s.id == id:
			return s
	return {}

## the spot a point lies in, or {}
func spot_at(p: Vector2) -> Dictionary:
	for s in spots:
		if p.distance_to(s.p) <= float(s.r):
			return s
	return {}

# --------------------------------------------------------------------------------------------- roads
## a ring road through every spot in turn round the island, and spurs across the middle; each road follows the land in
## 20 m steps, kept out of the sea, and the ground under it is eased to the road's line
func _roads() -> void:
	var ring := ["port-veyra", "rustwater-docks", "fort-ridgeback", "hollow-dam", "signal-hill", "pinecrest", "saltmarsh", "port-veyra"]
	for k in ring.size() - 1:
		roads.append(_road(spot(ring[k]).p, spot(ring[k + 1]).p))
	for pair in [["port-veyra", "greenfield"], ["greenfield", "quarry-nine"], ["quarry-nine", "fort-ridgeback"], ["greenfield", "saltmarsh"], ["quarry-nine", "signal-hill"], ["greenfield", "thornwood"]]:
		roads.append(_road(spot(pair[0]).p, spot(pair[1]).p))
	for rd in roads:
		_ease_under(rd)

func _road(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := maxi(2, int(a.distance_to(b) / 20.0))
	var side := (b - a).orthogonal().normalized()
	for k in n + 1:
		var t := float(k) / n
		var p := a.lerp(b, t) + side * sin(t * PI) * 40.0 * _warp.get_noise_1d(a.x + b.y)
		# out of the sea: pull the point inland towards the centre until it stands on land
		var guard := 0
		while is_sea(p.x, p.y) and guard < 30:
			p = p.lerp(Vector2.ZERO, 0.04)
			guard += 1
		pts.append(p)
	return pts

func _ease_under(rd: PackedVector2Array) -> void:
	# per segment, only the samples round it
	var cell := SPAN / (N - 1)
	var best := {}       # sample index -> [distance, road height]
	for k in rd.size() - 1:
		var a: Vector2 = rd[k]
		var b: Vector2 = rd[k + 1]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(14, 14)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(14, 14)
		for j in range(maxi(0, int((lo.y / SPAN + 0.5) * (N - 1))), mini(N, int((hi.y / SPAN + 0.5) * (N - 1)) + 2)):
			for i in range(maxi(0, int((lo.x / SPAN + 0.5) * (N - 1))), mini(N, int((hi.x / SPAN + 0.5) * (N - 1)) + 2)):
				var q := Vector2((float(i) / (N - 1) - 0.5) * SPAN, (float(j) / (N - 1) - 0.5) * SPAN)
				var c := Geometry2D.get_closest_point_to_segment(q, a, b)
				var d := q.distance_to(c)
				var at := _idx(i, j)
				if d < 14.0 and (not best.has(at) or d < float(best[at][0])):
					best[at] = [d, height(c.x, c.y)]
	for at in best:
		var d: float = best[at][0]
		heights[at] = lerpf(heights[at], float(best[at][1]), 0.6 * (1.0 - d / 14.0))
	_index_road(rd)

## road segments by 40 m cell, for near_road
var _seg_cells := {}
func _index_road(rd: PackedVector2Array) -> void:
	for k in rd.size() - 1:
		var a: Vector2 = rd[k]
		var b: Vector2 = rd[k + 1]
		for cx in range(int(floor(minf(a.x, b.x) / 40.0)) - 1, int(floor(maxf(a.x, b.x) / 40.0)) + 2):
			for cz in range(int(floor(minf(a.y, b.y) / 40.0)) - 1, int(floor(maxf(a.y, b.y) / 40.0)) + 2):
				var key := Vector2i(cx, cz)
				if not _seg_cells.has(key):
					_seg_cells[key] = []
				_seg_cells[key].append([a, b])

func near_road(p: Vector2, within: float) -> bool:
	var cx := int(floor(p.x / 40.0))
	var cz := int(floor(p.y / 40.0))
	var reach := int(ceil(within / 40.0))
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			for sg in _seg_cells.get(Vector2i(cx + dx, cz + dz), []):
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) < within:
					return true
	return false

# --------------------------------------------------------------------------------------------- buildings
func _lot(s: Dictionary, p: Vector2, w: float, d: float, floors: int, kind: String, yaw := 0.0) -> void:
	for o in lots:
		var op: Vector2 = o.p
		if absf(op.x - p.x) < (float(o.w) + w) * 0.5 + 4.0 and absf(op.y - p.y) < (float(o.d) + d) * 0.5 + 4.0:
			return     # overlaps a lot already there
	if near_road(p, maxf(w, d) * 0.5 + 6.0) or is_sea(p.x, p.y):
		return
	lots.append({ "p": p, "w": w, "d": d, "floors": floors, "kind": kind, "yaw": yaw, "spot": s.id })

func _lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 5
	for s in spots:
		var c: Vector2 = s.p
		var r: float = s.r
		match String(s.kind):
			"city":
				# a grid of blocks: the tall ones in the middle
				var step := 34.0
				var n := int(r / step)
				# the skyscrapers first, round the very middle: the first SKYSCRAPERS blocks that fit, 14-22 storeys
				var tall := 0
				for g in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(0, 2), Vector2i(2, 0)]:
					if tall >= SKYSCRAPERS:
						break
					var before := lots.size()
					_lot(s, c + Vector2(g.x * step, g.y * step), 24.0, 24.0, rng.randi_range(14, 22), "skyscraper")
					if lots.size() > before:
						tall += 1
				for gx in range(-n, n + 1):
					for gz in range(-n, n + 1):
						var p := c + Vector2(gx * step, gz * step) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
						var d := p.distance_to(c) / r
						if d > 0.92:
							continue
						var fl := int(clampf(lerpf(9.0, 2.0, d) + rng.randf_range(-1.5, 1.5), 2.0, 10.0))
						_lot(s, p, rng.randf_range(16, 22), rng.randf_range(14, 20), fl, "tower" if fl >= 6 else "block")
			"base":
				for k in 4:
					_lot(s, c + Vector2(-60 + k * 38, -55), 30, 20, 2, "hangar")
				for k in 5:
					_lot(s, c + Vector2(-70 + k * 28, 35), 20, 10, 2, "barracks")
				_lot(s, c + Vector2(70, 10), 9, 9, 6, "tower")
				_lot(s, c + Vector2(40, -10), 16, 14, 3, "block")
			"town", "docks", "farm", "lodge", "quarry", "dam", "forest":
				var count: int = { "town": 16, "docks": 9, "farm": 6, "lodge": 7, "quarry": 4, "dam": 3, "forest": 2 }[String(s.kind)]
				var kind: String = { "town": "house", "docks": "warehouse", "farm": "barn", "lodge": "cabin", "quarry": "shed", "dam": "works", "forest": "cabin" }[String(s.kind)]
				var tries := 0
				var made := 0
				while made < count and tries < count * 20:
					tries += 1
					var a := rng.randf() * TAU
					var p := c + Vector2(cos(a), sin(a)) * rng.randf_range(r * 0.15, r * 0.85)
					var before := lots.size()
					match kind:
						"house":
							_lot(s, p, rng.randf_range(10, 14), rng.randf_range(9, 12), rng.randi_range(2, 3), kind, rng.randf() * TAU)
						"warehouse":
							_lot(s, p, rng.randf_range(24, 34), rng.randf_range(16, 22), 2, kind)
						"barn":
							_lot(s, p, rng.randf_range(16, 22), rng.randf_range(12, 16), 2, kind)
						"cabin":
							_lot(s, p, rng.randf_range(8, 11), rng.randf_range(7, 9), 1, kind, rng.randf() * TAU)
						_:
							_lot(s, p, rng.randf_range(10, 16), rng.randf_range(8, 12), rng.randi_range(1, 2), kind)
					if lots.size() > before:
						made += 1
			"hill":
				_lot(s, c + Vector2(14, 0), 8, 8, 2, "shed")

# --------------------------------------------------------------------------------------------- trees
## pines and broadleaves wherever the land is above the beach, out of the spots, off the roads; thick in the north
func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + 3
	var x := -SPAN * 0.5
	while x < SPAN * 0.5:
		var z := -SPAN * 0.5
		while z < SPAN * 0.5:
			var p := Vector2(x + rng.randf_range(-7, 7), z + rng.randf_range(-7, 7))
			var h := height(p.x, p.y)
			var dense := 0.5 + 0.5 * _warp.get_noise_2d(p.x * 1.7, p.y * 1.7) + clampf(-p.y / SPAN, 0.0, 0.5)
			if h > 2.5 and rng.randf() < dense * 0.55 and spot_at(p).is_empty() and not near_road(p, 9.0):
				var near_spot := false
				for s in spots:
					if p.distance_to(s.p) < float(s.r) * 1.15:
						near_spot = true
				if not near_spot:
					trees.append(Vector3(p.x, h, p.y))
			z += 14.0
		x += 14.0

# --------------------------------------------------------------------------------------------- Thornwood
## the old wood: a tree every 6-9 m through the whole spot (not just its edge), bushes under them, trunks down across
## the paths — the trees and trunks are cover (island_view.gd gives them boxes)
func _wood() -> void:
	var s := spot("thornwood")
	var c: Vector2 = s.p
	var r: float = s.r
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 13 + 1
	var x := c.x - r
	while x < c.x + r:
		var z := c.y - r
		while z < c.y + r:
			var p := Vector2(x + rng.randf_range(-3, 3), z + rng.randf_range(-3, 3))
			var dd := p.distance_to(c)
			if dd < r and not near_road(p, 6.0) and not _on_lot(p, 3.0):
				var h := height(p.x, p.y)
				if rng.randf() < 0.82:
					wood_trees.append(Vector3(p.x, h, p.y))
				if rng.randf() < 0.55:
					var b := p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
					bushes.append(Vector3(b.x, height(b.x, b.y), b.y))
			z += 7.5
		x += 7.5
	for k in 22:
		var a := rng.randf() * TAU
		var p := c + Vector2(cos(a), sin(a)) * rng.randf_range(10, r * 0.9)
		if not near_road(p, 5.0) and not _on_lot(p, 4.0):
			logs.append([Vector3(p.x, height(p.x, p.y), p.y), rng.randf() * TAU])

func _on_lot(p: Vector2, pad: float) -> bool:
	for l in lots:
		if absf(p.x - l.p.x) < float(l.w) * 0.5 + pad and absf(p.y - l.p.y) < float(l.d) * 0.5 + pad:
			return true
	return false

# --------------------------------------------------------------------------------------------- cover
func _put(p: Vector2, kind: String, yaw: float, pad := 3.5) -> bool:
	if is_sea(p.x, p.y) or _on_lot(p, pad):
		return false
	for o in cover:
		if Vector2(o.p).distance_to(p) < 3.2:
			return false
	cover.append({ "p": p, "kind": kind, "yaw": yaw })
	return true

## what each kind of spot is strewn with, so there is always something to get behind: the city's streets get wrecks,
## barriers and dumpsters against the buildings; the base sandbags, barriers and containers; the docks containers in
## rows and crate stacks; the towns and farms wrecks and crates; the quarry and the hill rocks and crates; the roads a
## wreck now and then
func _cover() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 17 + 9
	for s in spots:
		var c: Vector2 = s.p
		var r: float = s.r
		var mix: Dictionary = {
			"city": { "wreck": 26, "barrier": 22, "dumpster": 18, "crates": 10 },
			"base": { "sandbags": 22, "barrier": 16, "container": 10, "crates": 8 },
			"docks": { "container": 26, "crates": 14, "barrier": 6 },
			"town": { "wreck": 8, "crates": 8, "dumpster": 6 },
			"farm": { "crates": 10, "wreck": 4, "rock": 4 },
			"lodge": { "crates": 5, "rock": 6 },
			"quarry": { "rock": 14, "crates": 8, "container": 4 },
			"dam": { "barrier": 8, "crates": 6 },
			"hill": { "rock": 8, "sandbags": 4 },
			"forest": { "rock": 10, "crates": 3 },
		}.get(String(s.kind), {})
		for kind in mix:
			var want: int = mix[kind]
			var tries := 0
			var made := 0
			while made < want and tries < want * 25:
				tries += 1
				var p: Vector2
				var yaw := rng.randf() * TAU
				if kind == "dumpster" and not lots.is_empty():
					# against a building in this spot: the step up onto its first-floor ledge or a low roof
					var mine := lots.filter(func(l): return l.spot == s.id)
					if mine.is_empty():
						break
					var l: Dictionary = mine[rng.randi() % mine.size()]
					# the back or the front wall (never the ±x sides: the outside stair climbs one of them), off the door
					var side: int = [0, 2][rng.randi() % 2]
					var hw := float(l.w) * 0.5 + 1.2
					var hd := float(l.d) * 0.5 + 1.0
					var along := rng.randf_range(0.25, 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)
					p = Vector2(l.p) + (Vector2(along * hw, hd) if side == 0 else Vector2(along * hw, -hd))
					yaw = 0.0 if side % 2 == 0 else PI * 0.5
					if is_sea(p.x, p.y) or near_road(p, 4.0):
						continue
					cover.append({ "p": p, "kind": kind, "yaw": yaw })
					made += 1
					continue
				if kind == "container" and String(s.kind) == "docks":
					# in rows along the quay
					var row := made % 4
					p = c + Vector2(-40.0 + (made / 4) * 8.0, -30.0 + row * 16.0) + Vector2(rng.randf_range(-1, 1), 0)
					yaw = PI * 0.5
				else:
					var a := rng.randf() * TAU
					p = c + Vector2(cos(a), sin(a)) * rng.randf_range(6.0, r * 0.95)
				if kind == "wreck" and String(s.kind) == "city":
					yaw = (PI * 0.5 if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.3, 0.3)   # along the streets, askew
				if _put(p, kind, yaw):
					made += 1
	# a wreck on the open road now and then
	for rd in roads:
		for k in range(3, rd.size() - 3, 9):
			if rng.randf() < 0.5:
				var q: Vector2 = rd[k] + (rd[k + 1] - rd[k]).orthogonal().normalized() * rng.randf_range(-3.0, 3.0)
				_put(q, "wreck", (rd[k + 1] - rd[k]).angle() + rng.randf_range(-0.4, 0.4))
