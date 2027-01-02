extends Node3D
## Blast damage to the region lands' ground, on Voxel Tools (owner, Jan 1, computers only): explosion craters first, then
## cliffs and tunnels ("cliffs and mesas in the lands can be blasted open into caves and tunnels").
## Every blast that meets the ground carves a sphere. On open ground it sits high: a bowl (a crater). Against a steep face
## or inside a cave it is pushed into the rock: an overhanging cave in the cliff, and each blast at its back wall takes it
## deeper — a tunnel. The carving is done in small Voxel Tools patches (VoxelTerrain, Transvoxel smooth mesher) built from
## the land's own heights round the blast; the land's ground (chunked or Terrain3D) cuts a round hole there (the ground
## shader's WF_CRATERS) and the patch wears the same shader (WF_VOXEL: drawn only inside its holes), so it is the same soil
## and rock, scorched round the blast.
## The walk surface knows the carving: floor_at(x, z, h, feet) gives the floor for feet at that height — the crater's
## bowl, a cave's floor under an overhang, the clifftop above it — and wall_at(x, z, feet) tells a walker in a cave that the
## rock ahead is a wall, not a step up onto the clifftop. solid(p) is what rockets and grenades hit, so they fly into caves.
##   available() · ground_variant(shader) · setup(region, ground_mat, camera, span) · blast(at, radius) → bool
##   floor_at(x, z, h, feet = INF) · wall_at(x, z, feet) · solid(p)
## Limits a land visit: MAX_HOLES holes in the ground (the ground shader's array), MAX_CARVES spheres.

const Addons := preload("res://scripts/world/addons.gd")
const MAX := 16               # holes (the ground shader's crater array)
const MAX_CARVES := 96        # spheres (a tunnel is many)
const HOLE_PAD := 2.2         # the ground's hole reaches this far past a sphere
const HOLE_MAX := 9.0         # a hole grows to take its neighbours up to this radius, then a new one opens
const PATCH_HALF := 15.0      # a voxel patch's half size (m): one holds a crater field or a tunnel's first 10 m
const SINK := 0.35            # a crater's sphere centre sits this far (× radius) above the ground: a bowl, not a pit
const BITE := 0.45            # a cave's sphere centre sits this far (× radius) into the rock it hit
const STEEP := 0.9            # rise over run: steeper ground than this is a face, and the blast digs into it
const STEP := 0.35            # a walker steps up this much (operator_player STEP)
const PROBE := 1.5            # a blast this close to rock or ground reaches it

var region: Node              # region_3d: terrain(lx, lz), water_level(), crater_blocked(q, pad)
var ground_mat: ShaderMaterial
var craters: Array = []       # the spheres: {c: Vector3, r: float, patch: int, cave: bool}
var holes: Array = []         # the ground's holes: {xz: Vector2, r: float, patch: int}
var patches: Array = []       # {node: VoxelTerrain, mat: ShaderMaterial, aabb: AABB (engine space), owned: Array[int] hole ids}
var _pending: Array = []      # carves waiting for the patch's blocks to load: {patch: int, c: Vector3, r: float}
var _viewer: Node3D
var _shader_voxel: Shader
var _map_min := Vector2.ZERO
var _t := 0.0

## Voxel Tools loaded (computers); CRATERS=0 in the environment turns them off
static func available() -> bool:
	if OS.get_environment("CRATERS") == "0":
		return false
	return Addons.has("voxels")

## the land's ground shader with the crater hole compiled in (computers only: web and phones keep the plain one)
static func ground_variant(base: Shader) -> Shader:
	var sh := Shader.new()
	sh.code = _with_defines(base.code, ["WF_CRATERS"])
	return sh

static func _with_defines(code: String, defs: Array) -> String:
	var nl := code.find("\n")
	var d := ""
	for x in defs:
		d += "#define %s\n" % x
	return code.substr(0, nl + 1) + d + code.substr(nl + 1)

func setup(reg: Node, mat: ShaderMaterial, cam: Camera3D, span: float) -> void:
	region = reg
	ground_mat = mat
	_map_min = Vector2(-span * 0.5, -span * 0.5)
	_shader_voxel = Shader.new()
	var plain: String = (load("res://shaders/terrain3d.gdshader") as Shader).code
	_shader_voxel.code = _with_defines(plain, ["WF_CRATERS", "WF_VOXEL"])
	# Voxel Tools loads a VoxelTerrain's blocks only near a VoxelViewer: one rides with the camera
	_viewer = Addons.make("VoxelViewer") as Node3D
	if _viewer:
		_viewer.set("view_distance", 256)
		_viewer.set("requires_collisions", false)
		(cam if cam else self).add_child(_viewer)
	_push_ground()

# ------------------------------------------------------------------------------------------------ the blast
## a blast at `at` (region-local) of blast radius `radius`: a crater, a cave or a tunnel's next bite where it meets ground or
## rock. False when it doesn't (in the air, over water, on a road or by a building, the land's budget spent).
func blast(at: Vector3, radius: float) -> bool:
	if region == null or craters.size() >= MAX_CARVES:
		return false
	var h := _h(at.x, at.z)
	if h < float(region.call("water_level")) + 0.3 and at.y < h + PROBE:
		return false                          # the sea / a lake takes it
	# which way the rock is: probes round the blast that are inside ground or rock
	var inward := Vector3.ZERO
	var near := false
	for d in [Vector3.DOWN, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
			Vector3(1, -1, 0).normalized(), Vector3(-1, -1, 0).normalized(), Vector3(0, -1, 1).normalized(), Vector3(0, -1, -1).normalized()]:
		if solid(at + d * PROBE):
			inward += d
			near = true
	if not near:
		return false                          # an airburst: nothing reaches the ground
	inward = inward.normalized() if inward.length() > 0.01 else Vector3.DOWN
	var r := clampf(radius * 0.5, 1.2, 4.0)
	if region.has_method("crater_blocked") and region.call("crater_blocked", Vector2(at.x, at.z), r + HOLE_PAD):
		return false                          # a road or a building there: their meshes would hang over the hole
	# open ground (the rock below the blast, a gentle slope, the sky above): a bowl. A face, an overhang, a cave: a bite into
	# the rock it hit.
	var g := _grad(at.x, at.z)
	var in_cave := at.y < h - 1.0
	var face := g.length() > STEEP or in_cave or inward.y > -0.75
	var c: Vector3
	if face:
		c = at + inward * r * BITE
	else:
		c = Vector3(at.x, minf(at.y, floor_at(at.x, at.z, h, at.y + 0.5)) + r * SINK, at.z)
	return _carve(c, r, face)

func _carve(c: Vector3, r: float, cave: bool) -> bool:
	var xz := Vector2(c.x, c.z)
	var reach := r + HOLE_PAD
	# the ground's hole: an existing one takes it (growing), else a new one
	var hi := -1
	for i in holes.size():
		var ho: Dictionary = holes[i]
		var need: float = (ho.xz as Vector2).distance_to(xz) + reach
		if need <= ho.r:
			hi = i
			break
		if need <= HOLE_MAX and (ho.xz as Vector2).distance_to(xz) < ho.r and _patch_holds(int(ho.patch), ho.xz, need):
			ho.r = need
			hi = i
			break
	if hi < 0:
		if holes.size() >= MAX:
			return false
		var pi := -1
		for i in patches.size():
			if _patch_holds(i, xz, reach):
				pi = i
				break
		if pi < 0:
			pi = _new_patch(xz)
			if pi < 0:
				return false
		holes.append({xz = xz, r = reach, patch = pi})
		hi = holes.size() - 1
		patches[pi].owned.append(hi)
	var home := int(holes[hi].patch)
	craters.append({c = c, r = r, patch = home, cave = cave})
	# carve every patch the sphere reaches (near a patch's edge it bites the neighbour too)
	for i in patches.size():
		if (patches[i].aabb as AABB).grow(r).has_point(c):
			_pending.append({patch = i, c = c, r = r})
	_push_ground()
	for i in patches.size():
		_push_patch(i)
	_try_carves()
	return true

func _patch_holds(pi: int, xz: Vector2, rad: float) -> bool:
	var a: AABB = patches[pi].aabb
	return xz.x - rad >= a.position.x and xz.x + rad <= a.end.x and xz.y - rad >= a.position.z and xz.y + rad <= a.end.z

# ------------------------------------------------------------------------------------------------ the walk surface
## the floor under (x, z) for feet at `feet` (INF: the top), given the ground's height `h` there: the ground, a crater's
## bowl, a cave's floor under the rock, the rock above a cave — the highest of these within a step of the feet
func floor_at(x: float, z: float, h: float, feet := INF) -> float:
	var air := _air(x, z)
	if air.is_empty():
		return h
	# the tops of solid: the ground (unless a carving opens it) and every air gap's floor
	var tops: Array[float] = []
	var open := false
	for a in air:
		if a.x < h and a.y >= h - 0.05:
			open = true                       # the ground itself is carved through here
	if not open:
		tops.append(h)
	for a in air:
		if a.x < h:
			tops.append(a.x)
	if tops.is_empty():
		return h
	var best := -INF
	var low := INF
	for t in tops:
		low = minf(low, t)
		if t <= feet + STEP and t > best:
			best = t
	return best if best > -INF else low

## the rock ahead is a wall for a walker in a cave (its feet at `feet`): solid at the body's middle, a carving near
func wall_at(x: float, z: float, feet: float) -> bool:
	if craters.is_empty():
		return false
	var mid := Vector3(x, feet + 0.9, z)
	if not solid(mid):
		return false
	for cr in craters:
		if cr.cave and (cr.c as Vector3).distance_to(mid) < float(cr.r) + 3.0:
			return true
	return false

## inside ground or rock (below the land's surface and outside every carving)
func solid(p: Vector3) -> bool:
	if p.y >= _h(p.x, p.z):
		return false
	for cr in craters:
		if (cr.c as Vector3).distance_squared_to(p) < float(cr.r) * float(cr.r):
			return false
	return true

## the air gaps the spheres open in the column at (x, z), merged: [Vector2(bottom, top)]
func _air(x: float, z: float) -> Array:
	var iv: Array = []
	for cr in craters:
		var c: Vector3 = cr.c
		var r: float = cr.r
		var d2 := (x - c.x) * (x - c.x) + (z - c.z) * (z - c.z)
		if d2 < r * r:
			var s := sqrt(r * r - d2)
			iv.append(Vector2(c.y - s, c.y + s))
	if iv.size() < 2:
		return iv
	iv.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out: Array = [iv[0]]
	for k in range(1, iv.size()):
		var last: Vector2 = out[-1]
		if iv[k].x <= last.y:
			out[-1] = Vector2(last.x, maxf(last.y, iv[k].y))
		else:
			out.append(iv[k])
	return out

func _h(x: float, z: float) -> float:
	return float(region.call("terrain", x, z))

func _grad(x: float, z: float) -> Vector2:
	return Vector2(_h(x + 1.5, z) - _h(x - 1.5, z), _h(x, z + 1.5) - _h(x, z - 1.5)) / 3.0

# ------------------------------------------------------------------------------------------------ the voxel patches
func _new_patch(xz: Vector2) -> int:
	var vt := Addons.make("VoxelTerrain") as Node3D
	var gen: Resource = Addons.make("VoxelGeneratorImage") as Resource
	var mesher: Resource = Addons.make("VoxelMesherTransvoxel") as Resource
	if vt == null or gen == null or mesher == null:
		return -1
	var s := int(ceil(PATCH_HALF * 2.0)) + 2     # voxels a side (1 m voxels)
	var x0 := floorf(xz.x - s * 0.5)
	var z0 := floorf(xz.y - s * 0.5)
	var lo := INF
	var hi := -INF
	var hs := PackedFloat32Array()
	hs.resize(s * s)
	for j in s:
		for i in s:
			var v := _h(x0 + i, z0 + j)
			hs[j * s + i] = v
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var y0 := floorf(lo - 10.0)                     # room under the lowest ground for craters and a tunnel's floor
	var yr := maxf(hi - y0 + 2.0, 1.0)
	var img := Image.create_empty(s, s, false, Image.FORMAT_RF)
	for j in s:
		for i in s:
			img.set_pixel(i, j, Color((hs[j * s + i] - y0) / yr, 0, 0))
	gen.set("image", img)
	gen.set("blur_enabled", false)
	gen.set("channel", 1)                           # SDF
	gen.set("height_start", y0)
	gen.set("height_range", yr)
	vt.set("generator", gen)
	vt.set("mesher", mesher)
	var stream: Resource = Addons.make("VoxelStreamMemory") as Resource
	if stream:
		vt.set("stream", stream)
	vt.set("generate_collisions", false)            # the walk surface is region_3d's (floor_at / wall_at)
	vt.set("mesh_block_size", 16)
	vt.set("bounds", AABB(Vector3(0, y0 - 4.0, 0), Vector3(s, yr + 8.0, s)))
	vt.position = Vector3(x0, 0.0, z0)
	vt.name = "Carve%d" % patches.size()
	var mat := ShaderMaterial.new()
	mat.shader = _shader_voxel
	vt.set("material_override", mat)
	add_child(vt)
	patches.append({node = vt, mat = mat, aabb = AABB(Vector3(x0, y0, z0), Vector3(s, yr, s)), owned = []})
	return patches.size() - 1

## carves whose blocks are in memory now
func _try_carves() -> void:
	var left: Array = []
	for p in _pending:
		var vt: Node3D = patches[p.patch].node
		var tool: Object = vt.call("get_voxel_tool")
		var c: Vector3 = p.c - vt.position
		var box := AABB(c - Vector3.ONE * (p.r + 1.0), Vector3.ONE * (p.r + 1.0) * 2.0)
		if tool and tool.call("is_area_editable", box):
			tool.call("set_channel", 1)         # the SDF (the tool starts on the TYPE channel)
			tool.call("set_mode", 1)            # MODE_REMOVE
			tool.call("do_sphere", c, p.r)
		else:
			left.append(p)
	_pending = left

## the ground's holes, and each patch's own (its drawn area)
func _push_ground() -> void:
	if ground_mat == null:
		return
	ground_mat.set_shader_parameter("craters", _hole_array(range(holes.size())))
	ground_mat.set_shader_parameter("crater_n", holes.size())

func _push_patch(pi: int) -> void:
	var pm: ShaderMaterial = patches[pi].mat
	var owned: Array = patches[pi].owned
	pm.set_shader_parameter("craters", _hole_array(owned))
	pm.set_shader_parameter("crater_n", owned.size())
	pm.set_shader_parameter("vox_map_min", _map_min)
	pm.set_shader_parameter("crater_pad", 0.35)
	# its spheres (the nearest 32 to the patch's centre)
	var a: AABB = patches[pi].aabb
	var ctr := a.get_center()
	var mine: Array = craters.filter(func(cr) -> bool: return a.grow(float(cr.r)).has_point(cr.c))
	mine.sort_custom(func(x, y) -> bool: return (x.c as Vector3).distance_squared_to(ctr) < (y.c as Vector3).distance_squared_to(ctr))
	var arr := PackedVector4Array()
	arr.resize(32)
	for k in mini(mine.size(), 32):
		arr[k] = Vector4(mine[k].c.x, mine[k].c.y, mine[k].c.z, mine[k].r)
	pm.set_shader_parameter("carves", arr)
	pm.set_shader_parameter("carve_n", mini(mine.size(), 32))
	_copy_ground(pm)

func _hole_array(ids: Array) -> PackedVector4Array:
	var arr := PackedVector4Array()
	arr.resize(MAX)
	for k in mini(ids.size(), MAX):
		var ho: Dictionary = holes[ids[k]]
		arr[k] = Vector4(ho.xz.x, ho.xz.y, ho.r, 0.0)
	return arr

## the patch follows the ground's look (palette, weather, grass reach, its baked normals and shade — the shader lets them
## go on the carved rock)
func _copy_ground(pm: ShaderMaterial) -> void:
	if ground_mat == null or ground_mat.shader == null:
		return
	for u in ground_mat.shader.get_shader_uniform_list():
		var nm: String = u.name
		if nm in ["craters", "crater_n", "crater_pad", "carves", "carve_n"]:
			continue
		var v = ground_mat.get_shader_parameter(nm)
		if v != null:
			pm.set_shader_parameter(nm, v)

func _process(dt: float) -> void:
	if not _pending.is_empty():
		_try_carves()
	_t += dt
	if _t >= 0.5:
		_t = 0.0
		for i in patches.size():
			_copy_ground(patches[i].mat)
