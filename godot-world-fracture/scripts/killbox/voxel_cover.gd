extends Node3D
## Killbox's rock and concrete cover on Voxel Tools (owner, Jan 1: "Killbox cover — rock and concrete cover in the PvP
## arenas gets chipped and blown through during a match, then resets each round"; computers only).
## Each rock, concrete wall, planter and concrete barrier is a Voxel Tools piece (VoxelTerrain, 25 cm voxels, Transvoxel
## smooth mesher) in the arena's own surface for its kind, drawn triplanar. A round that hits it bites a chip out at the
## impact; a rocket or grenade blows a hole the size of its blast. What is gone is gone for everything at once: each
## piece keeps a cell grid of what is left at the voxels' own 25 cm (so a hole you can see is a hole a round goes through),
## merged into boxes that stand in `arena.carved[id]` for its one box, so the operator's bolts, the bots' sight lines and
## every mover pass through the holes. `reset()` at each round's start
## rebuilds every piece whole.
##   available() · takes(kind, dress) · add(cover row, top, material) · chip(at, normal) · blast(at, radius) → bool
##   reset() · changed (true after a carve until the view syncs its obstacles)

const Addons := preload("res://scripts/world/addons.gd")
const VOX := 0.25              # metres a voxel
const CELL := 0.25             # metres a collision cell (the voxel size: the holes match)
const CHIP := 0.3              # a round's bite (m radius): a burst on one spot wears through a 50 cm cell
const KINDS := ["rock", "wall", "planter", "barrier"]

var arena: RefCounted          # killbox/arena.gd: carved, cover_box
var pieces: Array = []         # {id, kind, box: AABB, shape: Array[Vector4] (rock spheres; empty: the box), node, mat,
                               #  cells: PackedByteArray, n: Vector3i, carves: Array[Vector4], built: bool, pending: Array}
var changed := false
var _viewer: Node3D
var _rows: Array = []          # what add() was given, for reset(): [cover row, top, material]

## Voxel Tools loaded (computers); VOXCOVER=0 turns it off
static func available() -> bool:
	if OS.get_environment("VOXCOVER") == "0":
		return false
	return Addons.has("voxels")

## the kinds this takes, in an arena dressed `dress` (the canyon's walls are HESCO: filled sandbag baskets, not concrete)
static func takes(kind: String, dress: String) -> bool:
	if kind not in KINDS:
		return false
	if kind == "wall" and dress == "canyon":
		return false
	return true

func setup(a: RefCounted) -> void:
	arena = a
	_viewer = Addons.make("VoxelViewer") as Node3D
	if _viewer:
		# one viewer over the arena's centre sees every piece (view distance in voxels: 512 = 128 m)
		_viewer.set("view_distance", 512)
		_viewer.set("requires_collisions", false)
		add_child(_viewer)

## a cover row standing on `top`, drawn in `mat` (the arena's material for the kind)
func add(c: Dictionary, top: float, mat: Material) -> void:
	_rows.append([c, top, mat])
	_build(c, top, mat)

func _build(c: Dictionary, top: float, mat: Material) -> void:
	var box := AABB(Vector3(float(c.x) - float(c.w) / 2.0, top, float(c.z) - float(c.d) / 2.0), Vector3(float(c.w), float(c.h), float(c.d)))
	var kind := String(c.kind)
	var shape: Array[Vector4] = []
	if kind == "rock":
		# a boulder: three to five overlapping spheres inside its box, the same every round (seeded by its id)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(String(c.get("id", "")) + "rock")
		var s := box.size
		var ctr := box.get_center()
		var k := 3 + rng.randi() % 3
		for i in k:
			var rr := minf(s.y * (0.5 + rng.randf() * 0.15), minf(s.x, s.z) * (0.42 + rng.randf() * 0.1))
			var off := Vector3((rng.randf() - 0.5) * (s.x - rr * 1.6), 0.0, (rng.randf() - 0.5) * (s.z - rr * 1.6))
			shape.append(Vector4(ctr.x + off.x, box.position.y + rr * (0.8 + rng.randf() * 0.2), ctr.z + off.z, rr))
	var n := Vector3i(maxi(1, int(ceil(box.size.x / CELL))), maxi(1, int(ceil(box.size.y / CELL))), maxi(1, int(ceil(box.size.z / CELL))))
	var cells := PackedByteArray()
	cells.resize(n.x * n.y * n.z)
	for iy in n.y:
		for iz in n.z:
			for ix in n.x:
				cells[(iy * n.z + iz) * n.x + ix] = 1 if _in_shape(shape, box, _cell_centre(box, n, ix, iy, iz)) else 0
	var vt := Addons.make("VoxelTerrain") as Node3D
	var gen: Resource = Addons.make("VoxelGeneratorFlat") as Resource
	var mesher: Resource = Addons.make("VoxelMesherTransvoxel") as Resource
	var node: Node3D = null
	if vt and gen and mesher:
		gen.set("channel", 1)
		gen.set("height", -100000.0)          # all air: the piece is added once its blocks load
		vt.set("generator", gen)
		vt.set("mesher", mesher)
		var stream: Resource = Addons.make("VoxelStreamMemory") as Resource
		if stream:
			vt.set("stream", stream)
		vt.set("generate_collisions", false)   # the arena's boxes are the solid (cells)
		vt.set("mesh_block_size", 16)
		vt.set("max_view_distance", 512)       # in voxels (the node is scaled: 128 m)
		var lo := box.position - Vector3.ONE * (VOX * 3.0)
		vt.position = lo
		vt.scale = Vector3.ONE * VOX
		var size_v := (box.size + Vector3.ONE * (VOX * 6.0)) / VOX
		vt.set("bounds", AABB(Vector3.ZERO, size_v.ceil()))
		vt.set("material_override", _triplanar(mat))
		vt.name = "Cover_%s" % String(c.get("id", kind))
		add_child(vt)
		node = vt
	pieces.append({id = String(c.get("id", "")), kind = kind, box = box, shape = shape, node = node, cells = cells, n = n,
		carves = [], built = false, pending = []})

## the arena's material, drawn triplanar in world space (the voxel mesh has no UVs): ~1.6 m a tile
static func _triplanar(mat: Material) -> Material:
	if mat is BaseMaterial3D:
		var m := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
		m.uv1_triplanar_sharpness = 4.0
		return m
	return mat

static func _cell_centre(box: AABB, n: Vector3i, ix: int, iy: int, iz: int) -> Vector3:
	var sz := box.size / Vector3(n)
	return box.position + Vector3((ix + 0.5) * sz.x, (iy + 0.5) * sz.y, (iz + 0.5) * sz.z)

static func _in_shape(shape: Array, box: AABB, p: Vector3) -> bool:
	if shape.is_empty():
		return box.has_point(p)
	for s in shape:
		if Vector3(s.x, s.y, s.z).distance_to(p) < s.w:
			return true
	return false

# ------------------------------------------------------------------------------------------------ damage
## a round landing at `at` on a piece's face: a chip out of it, at the first rock or concrete in from the face (the
## collision cell still stands where earlier chips have bitten in, so each round of a burst digs a little deeper)
func chip(at: Vector3, normal: Vector3) -> bool:
	var p := at - normal * CHIP * 0.4
	for _i in 20:
		if not _bitten(p):
			break
		p -= normal * 0.06
	return _carve(p, CHIP)

## inside an earlier carve of any piece
func _bitten(p: Vector3) -> bool:
	for pc in pieces:
		if not (pc.box as AABB).grow(0.5).has_point(p):
			continue
		for cv in pc.carves:
			if Vector3(cv.x, cv.y, cv.z).distance_to(p) < cv.w * 0.85:
				return true
	return false

## a blast at `at` of blast radius `radius`: a hole through every piece it reaches
func blast(at: Vector3, radius: float) -> bool:
	return _carve(at, clampf(radius * 0.45, 0.6, 2.2))

func _carve(c: Vector3, r: float) -> bool:
	var any := false
	for p in pieces:
		var b: AABB = p.box
		# sphere against box
		var q := Vector3(clampf(c.x, b.position.x, b.end.x), clampf(c.y, b.position.y, b.end.y), clampf(c.z, b.position.z, b.end.z))
		if q.distance_to(c) > r:
			continue
		p.carves.append(Vector4(c.x, c.y, c.z, r))
		p.pending.append(Vector4(c.x, c.y, c.z, r))
		var n: Vector3i = p.n
		var gone := false
		var cells: PackedByteArray = p.cells
		# only the cells the sphere can reach
		var sz := b.size / Vector3(n)
		var lo := ((c - Vector3.ONE * r - b.position) / sz).floor()
		var hi := ((c + Vector3.ONE * r - b.position) / sz).ceil()
		for iy in range(maxi(0, int(lo.y)), mini(n.y, int(hi.y) + 1)):
			for iz in range(maxi(0, int(lo.z)), mini(n.z, int(hi.z) + 1)):
				for ix in range(maxi(0, int(lo.x)), mini(n.x, int(hi.x) + 1)):
					var i := (iy * n.z + iz) * n.x + ix
					if cells[i] == 1 and _cell_centre(b, n, ix, iy, iz).distance_to(c) < r:
						cells[i] = 0
						gone = true
		p.cells = cells
		if gone:
			arena.carved[p.id] = boxes_of(p)
			changed = true
		any = true
	_apply_pending()
	return any

## what is left of a piece as boxes (its cells merged: runs along x, then those stacked along z, then along y)
static func boxes_of(p: Dictionary) -> Array[AABB]:
	var n: Vector3i = p.n
	var b: AABB = p.box
	var sz := b.size / Vector3(n)
	var cells: PackedByteArray = p.cells
	# runs along x per (y, z)
	var runs := {}     # Vector3i(x0, x1, y) → Array of z
	for iy in n.y:
		for iz in n.z:
			var ix := 0
			while ix < n.x:
				if cells[(iy * n.z + iz) * n.x + ix] == 0:
					ix += 1
					continue
				var x0 := ix
				while ix < n.x and cells[(iy * n.z + iz) * n.x + ix] == 1:
					ix += 1
				var key := Vector3i(x0, ix, iy)
				if not runs.has(key):
					runs[key] = []
				runs[key].append(iz)
	# stack consecutive z into slabs, then stack equal slabs up the y
	var slabs := {}    # Vector4i(x0, x1, z0, z1) → Array of y
	for key in runs:
		var zs: Array = runs[key]
		zs.sort()
		var k := 0
		while k < zs.size():
			var z0: int = zs[k]
			var z1 := z0 + 1
			k += 1
			while k < zs.size() and int(zs[k]) == z1:
				z1 += 1
				k += 1
			var sk := Vector4i(key.x, key.y, z0, z1)
			if not slabs.has(sk):
				slabs[sk] = []
			slabs[sk].append(key.z)
	var out: Array[AABB] = []
	for sk in slabs:
		var ys: Array = slabs[sk]
		ys.sort()
		var k := 0
		while k < ys.size():
			var y0: int = ys[k]
			var y1 := y0 + 1
			k += 1
			while k < ys.size() and int(ys[k]) == y1:
				y1 += 1
				k += 1
			out.append(AABB(b.position + Vector3(sk.x * sz.x, y0 * sz.y, sk.z * sz.z), Vector3((sk.y - sk.x) * sz.x, (y1 - y0) * sz.y, (sk.w - sk.z) * sz.z)))
	return out

## the solid left, for tests and the view: the count of cells standing
static func cells_left(p: Dictionary) -> int:
	var k := 0
	for v in (p.cells as PackedByteArray):
		k += v
	return k

# ------------------------------------------------------------------------------------------------ the voxels
func _process(_dt: float) -> void:
	_apply_pending()

## each piece is added once its blocks are in memory, then its carves land in order
func _apply_pending() -> void:
	for p in pieces:
		var vt: Node3D = p.node
		if vt == null:
			continue
		var tool: Object = vt.call("get_voxel_tool")
		if tool == null:
			continue
		var bv: AABB = vt.get("bounds")
		if not p.built:
			if not tool.call("is_area_editable", AABB(bv.position, bv.size)):
				continue
			tool.call("set_channel", 1)
			tool.call("set_mode", 0)          # MODE_ADD
			var shape: Array = p.shape
			if shape.is_empty():
				# the box pasted as a buffer: -1 inside, +1 outside, so its surface falls between voxels (do_box leaves the
				# edge voxels at exactly 0, and a carve just under a face then leaves a paper-thin flap over the hole)
				var b: AABB = p.box
				var buf: Object = Addons.make("VoxelBuffer")
				var size := Vector3i(bv.size)
				buf.call("create", size.x, size.y, size.z)
				buf.call("fill_f", 1.0, 1)
				var v0 := Vector3i(_v(vt, b.position).round())
				var v1 := Vector3i(_v(vt, b.end).round())
				buf.call("fill_area_f", -1.0, v0, v1, 1)
				tool.call("paste", Vector3i(bv.position), buf, 1 << 1)
			else:
				for s in shape:
					tool.call("do_sphere", _v(vt, Vector3(s.x, s.y, s.z)), s.w / VOX)
			p.built = true
		if (p.pending as Array).is_empty():
			continue
		tool.call("set_channel", 1)
		tool.call("set_mode", 1)              # MODE_REMOVE
		for cv in p.pending:
			tool.call("do_sphere", _v(vt, Vector3(cv.x, cv.y, cv.z)), cv.w / VOX)
		p.pending = []

## a world point in the piece's voxel space
static func _v(vt: Node3D, w: Vector3) -> Vector3:
	return (w - vt.position) / VOX

# ------------------------------------------------------------------------------------------------ rounds
## every piece whole again (a new round): the voxels rebuilt, the arena's boxes back to one each
func reset() -> void:
	for p in pieces:
		if p.node:
			(p.node as Node).queue_free()
		arena.carved.erase(p.id)
	pieces.clear()
	for row in _rows:
		_build(row[0], row[1], row[2])
	changed = true
