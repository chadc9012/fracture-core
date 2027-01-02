extends Node3D
## Explosion craters in the region lands (owner, Jan 1: Voxel Tools, "explosion craters" first; computers only).
## A blast on open ground carves a bowl: a small Voxel Tools patch (VoxelTerrain, Transvoxel smooth mesher) is built from
## the land's own heights round the blast, a sphere is carved out of it, and the land's ground (chunked or Terrain3D) cuts
## a round hole there (terrain3d.gdshader WF_CRATERS). The patch wears the same ground shader (WF_VOXEL: UV from the world
## position, drawn only inside its holes), so it is the same soil, grass and rock. The walking surface drops into the same
## sphere (floor_at, region_3d _ground), so the operator, bots and cars go down into the crater.
##   available() · setup(region, ground_mat, camera) · blast(at, radius) → bool · floor_at(x, z, h) → h
## Limits: MAX craters a land visit (the ground shader's array); later blasts only shake the ground.

const Addons := preload("res://scripts/world/addons.gd")
const MAX := 16
const HOLE_PAD := 2.2        # the ground's hole reaches this far past the crater's rim
const PATCH_PAD := 3.0       # the voxel patch reaches this far past the hole (the ring that joins the two surfaces)
const SINK := 0.35           # the carving sphere's centre sits this far (× radius) above the ground: a bowl, not a pit

var region: Node             # region_3d: terrain(lx, lz) the bare ground height
var ground_mat: ShaderMaterial
var craters: Array = []      # {c: Vector3 sphere centre, r: float, hole: float, patch: int}
var patches: Array = []      # {node: VoxelTerrain, mat: ShaderMaterial, aabb: AABB (engine space), owned: Array[int]}
var _pending: Array = []     # carves waiting for the patch's blocks to load: {patch: int, c: Vector3, r: float}
var _viewer: Node3D
var _shader_ground: Shader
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
	_shader_ground = mat.shader
	_shader_voxel = Shader.new()
	# the voxel patch's shader: the plain ground shader's code with both defines
	var plain: String = (load("res://shaders/terrain3d.gdshader") as Shader).code
	_shader_voxel.code = _with_defines(plain, ["WF_CRATERS", "WF_VOXEL"])
	# Voxel Tools loads a VoxelTerrain's blocks only near a VoxelViewer: one rides with the camera
	_viewer = Addons.make("VoxelViewer") as Node3D
	if _viewer:
		_viewer.set("view_distance", 256)
		_viewer.set("requires_collisions", false)
		(cam if cam else self).add_child(_viewer)
	_push_ground()

## a blast at `at` (region-local) of blast radius `radius`: a crater where it meets open ground. False when it doesn't
## (in the air, over water, off the map, the land's crater budget spent).
func blast(at: Vector3, radius: float) -> bool:
	if craters.size() >= MAX or region == null:
		return false
	var h: float = region.call("terrain", at.x, at.z)
	var floor_now := floor_at(at.x, at.z, h)
	if at.y > floor_now + maxf(1.5, radius * 0.4):
		return false                          # an airburst: nothing reaches the ground
	if h < float(region.call("water_level")) + 0.3:
		return false                          # the sea / a lake takes it
	if region.has_method("crater_blocked") and region.call("crater_blocked", Vector2(at.x, at.z), clampf(radius * 0.5, 1.2, 4.0) + HOLE_PAD):
		return false                          # a road or a building there: their meshes would hang over the hole
	var r := clampf(radius * 0.5, 1.2, 4.0)
	var c := Vector3(at.x, minf(at.y, floor_now) + r * SINK, at.z)
	var hole := r + HOLE_PAD
	# a patch that already holds this hole takes the crater; else a new patch round it
	var pi := -1
	for i in patches.size():
		var a: AABB = patches[i].aabb
		if at.x - hole >= a.position.x and at.x + hole <= a.end.x and at.z - hole >= a.position.z and at.z + hole <= a.end.z:
			pi = i
			break
	if pi < 0:
		pi = _new_patch(at, hole + PATCH_PAD, r)
		if pi < 0:
			return false
	craters.append({c = c, r = r, hole = hole, patch = pi})
	patches[pi].owned.append(craters.size() - 1)
	# carve every patch the sphere reaches (a crater near a patch's edge bites the neighbour too)
	for i in patches.size():
		var a: AABB = patches[i].aabb
		if a.grow(r).has_point(c):
			_pending.append({patch = i, c = c, r = r})
	_push_ground()
	_push_patch(pi)
	_try_carves()
	return true

## the walking height at (x, z) given the ground's height there: down into any crater's bowl
func floor_at(x: float, z: float, h: float) -> float:
	for cr in craters:
		var c: Vector3 = cr.c
		var d2 := (x - c.x) * (x - c.x) + (z - c.z) * (z - c.z)
		var r: float = cr.r
		if d2 < r * r:
			h = minf(h, c.y - sqrt(r * r - d2))
	return h

func _new_patch(at: Vector3, half: float, r: float) -> int:
	var vt := Addons.make("VoxelTerrain") as Node3D
	var gen: Resource = Addons.make("VoxelGeneratorImage") as Resource
	var mesher: Resource = Addons.make("VoxelMesherTransvoxel") as Resource
	if vt == null or gen == null or mesher == null:
		return -1
	var s := int(ceil(half * 2.0)) + 2        # voxels a side (1 m voxels)
	var x0 := floorf(at.x - s * 0.5)
	var z0 := floorf(at.z - s * 0.5)
	# the land's heights under the patch, one sample a voxel
	var lo := INF
	var hi := -INF
	var hs := PackedFloat32Array()
	hs.resize(s * s)
	for j in s:
		for i in s:
			var v: float = region.call("terrain", x0 + i, z0 + j)
			hs[j * s + i] = v
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var y0 := floorf(lo - r * 2.0 - 2.0)
	var yr := maxf(hi - y0 + 2.0, 1.0)
	var img := Image.create_empty(s, s, false, Image.FORMAT_RF)
	for j in s:
		for i in s:
			img.set_pixel(i, j, Color((hs[j * s + i] - y0) / yr, 0, 0))
	gen.set("image", img)
	gen.set("blur_enabled", false)
	gen.set("channel", 1)                      # SDF
	gen.set("height_start", y0)
	gen.set("height_range", yr)
	vt.set("generator", gen)
	vt.set("mesher", mesher)
	var stream: Resource = Addons.make("VoxelStreamMemory") as Resource
	if stream:
		vt.set("stream", stream)
	vt.set("generate_collisions", false)       # the walk surface is region_3d's (floor_at)
	vt.set("mesh_block_size", 16)
	vt.set("bounds", AABB(Vector3(0, y0 - 4.0, 0), Vector3(s, yr + 8.0, s)))
	vt.position = Vector3(x0, 0.0, z0)
	vt.name = "Crater%d" % patches.size()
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
	var arr := _hole_array(range(craters.size()))
	ground_mat.set_shader_parameter("craters", arr)
	ground_mat.set_shader_parameter("crater_n", craters.size())

func _push_patch(pi: int) -> void:
	var pm: ShaderMaterial = patches[pi].mat
	var owned: Array = patches[pi].owned
	pm.set_shader_parameter("craters", _hole_array(owned))
	pm.set_shader_parameter("crater_n", owned.size())
	pm.set_shader_parameter("vox_map_min", _map_min)
	pm.set_shader_parameter("crater_pad", 0.35)
	_copy_ground(pm)

func _hole_array(ids: Array) -> PackedVector4Array:
	var arr := PackedVector4Array()
	arr.resize(MAX)
	for k in mini(ids.size(), MAX):
		var cr: Dictionary = craters[ids[k]]
		arr[k] = Vector4(cr.c.x, cr.c.z, cr.hole, 0.0)
	return arr

## the patch follows the ground's look (palette, weather, grass reach) — but not its baked normals, which are of the
## ground before the blast
func _copy_ground(pm: ShaderMaterial) -> void:
	if ground_mat == null or ground_mat.shader == null:
		return
	for u in ground_mat.shader.get_shader_uniform_list():
		var nm: String = u.name
		if nm in ["craters", "crater_n", "crater_pad"]:
			continue
		var v = ground_mat.get_shader_parameter(nm)
		if v != null:
			pm.set_shader_parameter(nm, v)
	pm.set_shader_parameter("bake_on", 0.0)
	pm.set_shader_parameter("occ_amt", 0.0)

func _process(dt: float) -> void:
	if not _pending.is_empty():
		_try_carves()
	_t += dt
	if _t >= 0.5:
		_t = 0.0
		for i in patches.size():
			_copy_ground(patches[i].mat)
