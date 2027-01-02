extends RefCounted
## Pre-fractured cover, the way Control's Northlight engine does it (owner, Jan 2, a Remedy breakdown reel: "break these
## videos down and add what needs to be added"). A destructible box is cut ahead of time into chunks on a grid, each
## chunk joined to its face neighbours. A hit damages the chunks round the impact (falling off with distance); a chunk
## whose health runs out breaks its joints and comes loose. Then every chunk that no longer has a path of joints down to
## a chunk standing on the ground has lost its support and falls too — shoot out the foot of a barrier and the part
## above it drops. What is left is the cover: `bounds()` is the box the movers and bolts see, and when too little is
## left (`gone()`) the rest gives way.
## Control's three layers, which gunplay.gd draws from these rules: the big pieces are the chunks themselves (thrown as
## bodies), the small ones are particles by material (`MATERIALS`), and the surface keeps marks where rounds landed.
## Pure rules, no nodes: fracture_test.gd.

const CELL := 0.3             # metres: a chunk's target edge
const MAX_AXIS := 10          # chunks along one side at most
const SPLASH := 0.55          # metres: a round's damage reaches this far from the impact
const LEFT := 0.3             # under this share of chunks left, the rest gives way

## how each material breaks (the reel's "wood, metal and concrete, each with its own effects"):
## hp_k: chunk toughness · bits: small fragments a hit throws · bit: their size (m) · long: splinter stretch (1 = cubes)
## dust: how much smoke a break raises (0..1) · sparks: spark count a hit strikes · bit_col / dust_col: their colours
## (null: the cover's own) · mark: the surface mark's colour · sound: the impact sound family
const MATERIALS := {
	"wood":     { "hp_k": 0.8, "bits": 7, "bit": 0.05, "long": 4.0, "dust": 0.25, "sparks": 0,
		"bit_col": Color(0.55, 0.4, 0.24), "dust_col": Color(0.6, 0.5, 0.38, 0.4), "mark": Color(0.16, 0.1, 0.05), "sound": "wood" },
	"concrete": { "hp_k": 1.0, "bits": 9, "bit": 0.06, "long": 1.0, "dust": 0.85, "sparks": 1,
		"bit_col": null, "dust_col": Color(0.72, 0.71, 0.68, 0.5), "mark": Color(0.2, 0.2, 0.2), "sound": "concrete" },
	"metal":    { "hp_k": 2.2, "bits": 3, "bit": 0.035, "long": 1.5, "dust": 0.0, "sparks": 10,
		"bit_col": Color(0.55, 0.56, 0.58), "dust_col": Color(0.3, 0.3, 0.32, 0.25), "mark": Color(0.78, 0.78, 0.8), "sound": "metal" },
	"glass":    { "hp_k": 0.35, "bits": 12, "bit": 0.03, "long": 1.2, "dust": 0.0, "sparks": 0,
		"bit_col": Color(0.75, 0.88, 0.95, 0.7), "dust_col": Color(0.9, 0.95, 1.0, 0.2), "mark": Color(0.85, 0.92, 1.0), "sound": "glass" },
}

var box: AABB
var n: Vector3i
var material := "concrete"
var hp: PackedFloat32Array     # per chunk; <= 0 means loose
var total := 0

static func grid(size: Vector3) -> Vector3i:
	return Vector3i(clampi(int(round(size.x / CELL)), 1, MAX_AXIS), clampi(int(round(size.y / CELL)), 1, MAX_AXIS),
		clampi(int(round(size.z / CELL)), 1, MAX_AXIS))

static func mat(name: String) -> Dictionary:
	return MATERIALS.get(name, MATERIALS.concrete)

## `cover_hp`: the cover's whole health, shared out so that wearing away every chunk costs about that much
func _init(b: AABB, cover_hp: float, material_name := "concrete") -> void:
	box = b
	material = material_name if MATERIALS.has(material_name) else "concrete"
	n = grid(b.size)
	total = n.x * n.y * n.z
	hp = PackedFloat32Array()
	hp.resize(total)
	var each := cover_hp / float(total) * 2.5 * float(mat(material).hp_k)
	for i in total:
		hp[i] = each

func idx(x: int, y: int, z: int) -> int:
	return x + n.x * (y + n.y * z)

func coords(i: int) -> Vector3i:
	return Vector3i(i % n.x, (i / n.x) % n.y, i / (n.x * n.y))

func cell_size() -> Vector3:
	return box.size / Vector3(n)

func centre(i: int) -> Vector3:
	var c := coords(i)
	return box.position + cell_size() * (Vector3(c) + Vector3(0.5, 0.5, 0.5))

func cell_box(i: int) -> AABB:
	var s := cell_size()
	return AABB(box.position + s * Vector3(coords(i)), s)

func alive(i: int) -> bool:
	return hp[i] > 0.0

func alive_count() -> int:
	var k := 0
	for i in total:
		if hp[i] > 0.0:
			k += 1
	return k

## damage at `at`: the nearest chunk takes it all, the others within `radius` a share that falls with distance.
## Returns the chunks it broke loose (their joints gone).
func hit(at: Vector3, dmg: float, radius := SPLASH) -> PackedInt32Array:
	var out := PackedInt32Array()
	var near := -1
	var best := INF
	for i in total:
		if hp[i] <= 0.0:
			continue
		var d := cell_box(i).get_center().distance_to(at)
		if d < best:
			best = d
			near = i
	if near < 0:
		return out
	for i in total:
		if hp[i] <= 0.0:
			continue
		var d := _dist_to_cell(i, at)
		var k := 1.0 if i == near else (1.0 - d / radius if d < radius else 0.0)
		if k <= 0.0:
			continue
		hp[i] -= dmg * k
		if hp[i] <= 0.0:
			out.append(i)
	return out

func _dist_to_cell(i: int, p: Vector3) -> float:
	var b := cell_box(i)
	var q := Vector3(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.y, b.end.y), clampf(p.z, b.position.z, b.end.z))
	return q.distance_to(p)

## the chunks still standing that no chain of joints ties to the ground row any more: they fall. Marks them loose and
## returns them (bottom first, so they tumble in order)
func unsupported() -> PackedInt32Array:
	var seen := PackedByteArray()
	seen.resize(total)
	var stack: Array[int] = []
	for x in n.x:
		for z in n.z:
			var i := idx(x, 0, z)
			if hp[i] > 0.0:
				seen[i] = 1
				stack.append(i)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		var c := coords(i)
		for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var o: Vector3i = c + d
			if o.x < 0 or o.y < 0 or o.z < 0 or o.x >= n.x or o.y >= n.y or o.z >= n.z:
				continue
			var j := idx(o.x, o.y, o.z)
			if seen[j] == 0 and hp[j] > 0.0:
				seen[j] = 1
				stack.append(j)
	var out := PackedInt32Array()
	for y in n.y:
		for z in n.z:
			for x in n.x:
				var i := idx(x, y, z)
				if hp[i] > 0.0 and seen[i] == 0:
					hp[i] = 0.0
					out.append(i)
	return out

## the box round what is left (the movers' and bolts' cover box); an empty AABB when nothing is
func bounds() -> AABB:
	var out := AABB()
	var first := true
	for i in total:
		if hp[i] > 0.0:
			var b := cell_box(i)
			out = b if first else out.merge(b)
			first = false
	return out

## too little left to stand: the rest gives way
func gone() -> bool:
	return alive_count() <= int(floor(float(total) * LEFT))
