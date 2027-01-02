extends SceneTree
## Voxel Tools explosion craters (world/craters.gd): a blast on open ground carves a bowl you walk down into, the ground
## shader cuts the hole, airbursts and water leave nothing, the land's budget holds.
const Craters := preload("res://scripts/world/craters.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	if not c:
		failed += 1
	print(("ok   " if c else "FAIL ") + what)

class FakeLand extends Node3D:
	func terrain(x: float, z: float) -> float:
		return 10.0 + 0.05 * x
	func water_level() -> float:
		return -3.0
	func crater_blocked(q: Vector2, pad: float) -> bool:
		return q.distance_to(Vector2(100.0, 100.0)) < 4.0 + pad   # "a road" at (100, 100)

func _init() -> void:
	ok(Craters.available(), "available on this computer")
	var land := FakeLand.new()
	root.add_child(land)
	var cam := Camera3D.new()
	root.add_child(cam)
	await process_frame
	var mat := ShaderMaterial.new()
	mat.shader = Craters.ground_variant(load("res://shaders/terrain3d.gdshader"))
	ok(mat.shader.code.contains("#define WF_CRATERS"), "the land's ground shader gets the crater hole")
	var plain: String = (load("res://shaders/terrain3d.gdshader") as Shader).code
	ok(not plain.begins_with("shader_type spatial;\n#define"), "the plain shader (web, phones) has no crater code compiled in")
	var cr: Node3D = Craters.new()
	land.add_child(cr)
	cr.setup(land, mat, cam, 1000.0)
	var at := Vector3(20.0, 11.0, 5.0)
	var before: float = cr.floor_at(at.x, at.z, land.terrain(at.x, at.z))
	ok(cr.blast(at, 6.0), "a rocket on open ground makes a crater")
	var after: float = cr.floor_at(at.x, at.z, land.terrain(at.x, at.z))
	ok(after < before - 1.0, "the walking ground drops into it (%.2f → %.2f m)" % [before, after])
	ok(absf(cr.floor_at(at.x + 9.0, at.z, land.terrain(at.x + 9.0, at.z)) - land.terrain(at.x + 9.0, at.z)) < 0.001, "the ground past the rim is untouched")
	ok(cr.patches.size() == 1 and cr.patches[0].node.get_class() == "VoxelTerrain", "a Voxel Tools patch is built round it")
	ok(mat.get_shader_parameter("crater_n") == 1, "the ground shader is told to cut the hole")
	# the carve lands once the patch's blocks are generated
	var t := 0
	while not cr._pending.is_empty() and t < 600:
		await process_frame
		t += 1
	ok(cr._pending.is_empty(), "the sphere is carved (%d frames)" % t)
	var vt: Node3D = cr.patches[0].node
	var tool: Object = vt.call("get_voxel_tool")
	tool.call("set_channel", 1)
	var inside: float = tool.call("get_voxel_f", Vector3(at.x, ceilf(after) + 1.0, at.z) - vt.position)
	var below: float = tool.call("get_voxel_f", Vector3(at.x, floorf(after) - 2.0, at.z) - vt.position)
	ok(inside > 0.0, "inside the bowl is air now (sdf %.2f)" % inside)
	ok(below < 0.0, "under the bowl's floor is still ground (sdf %.2f)" % below)
	ok(cr.blast(Vector3(at.x + 1.0, after, at.z), 4.0), "a second blast in the crater joins the same patch")
	ok(cr.patches.size() == 1, "... without a new patch")
	ok(not cr.blast(Vector3(-50.0, 40.0, 0.0), 6.0), "an airburst leaves no crater")
	ok(not cr.blast(Vector3(101.0, land.terrain(101.0, 100.0), 100.0), 6.0), "no crater on a road or under a building")
	for i in 30:
		cr.blast(Vector3(-300.0 + i * 30.0, 0.0, 200.0), 5.0)
	ok(cr.holes.size() == Craters.MAX, "the land's budget of holes holds at %d" % Craters.MAX)
	await _cliff(cam)
	print("craters: %d failed" % failed)
	quit(1 if failed else 0)

## a land with a cliff: flat at 10 m for x < 0, a 30 m rock face over x 0..2, a plateau at 40 m
class CliffLand extends Node3D:
	func terrain(x: float, _z: float) -> float:
		return 10.0 + 15.0 * clampf(x, 0.0, 2.0)
	func water_level() -> float:
		return -3.0

func _cliff(cam: Camera3D) -> void:
	var land := CliffLand.new()
	root.add_child(land)
	await process_frame
	var mat := ShaderMaterial.new()
	mat.shader = Craters.ground_variant(load("res://shaders/terrain3d.gdshader"))
	var cr: Node3D = Craters.new()
	land.add_child(cr)
	cr.setup(land, mat, cam, 1000.0)
	var at := Vector3(-0.5, 15.0, 0.0)          # a rocket into the face, 5 m up it
	ok(cr.blast(at, 6.0), "a rocket into a cliff face digs in")
	var c0: Vector3 = cr.craters[0].c
	var r: float = cr.craters[0].r
	ok(cr.craters[0].cave and c0.x > at.x + 0.5, "... as a cave: the sphere pushed into the rock (%.2f → %.2f)" % [at.x, c0.x])
	ok(not cr.solid(c0) and cr.solid(c0 + Vector3(r + 1.0, 0, 0)), "the cave is air, the rock behind it is still rock")
	var top := land.terrain(c0.x, 0.0)
	ok(absf(cr.floor_at(c0.x, 0.0, top) - top) < 0.01, "from above, the clifftop over the cave is still the ground")
	var cave_floor: float = cr.floor_at(c0.x, 0.0, top, c0.y - r + 0.3)
	ok(absf(cave_floor - (c0.y - r)) < 0.05, "from inside, the cave's floor is the ground (%.2f)" % cave_floor)
	ok(cr.wall_at(c0.x + r + 1.0, 0.0, cave_floor), "walking on into the rock is a wall, not a step up onto the clifftop")
	ok(not cr.wall_at(-6.0, 0.0, 10.0), "out on the open ground there is no wall")
	# the next rocket flies in and hits the back wall: the tunnel goes deeper
	var back := c0 + Vector3(r - 0.4, 0.0, 0.0)
	ok(cr.blast(back, 6.0), "a rocket against the cave's back wall digs on")
	var c1: Vector3 = cr.craters[1].c
	ok(c1.x > c0.x + 1.5, "... deeper into the cliff: a tunnel (%.2f → %.2f)" % [c0.x, c1.x])
	ok(not cr.solid(Vector3(c0.x + r, c0.y, 0.0)), "the old back wall is open now")
	var t := 0
	while not cr._pending.is_empty() and t < 600:
		await process_frame
		t += 1
	ok(cr._pending.is_empty(), "the cave and tunnel are carved in the voxels (%d frames)" % t)
	var vt: Node3D = cr.patches[int(cr.craters[0].patch)].node
	var tool: Object = vt.call("get_voxel_tool")
	tool.call("set_channel", 1)
	var inside: float = tool.call("get_voxel_f", Vector3(roundf(c0.x), roundf(c0.y), 0.0) - vt.position)
	var above: float = tool.call("get_voxel_f", Vector3(roundf(c0.x), roundf(c0.y + r + 2.0), 0.0) - vt.position)
	ok(inside > 0.0 and above < 0.0, "voxels: air in the cave (%.2f), rock in its roof (%.2f) — an overhang" % [inside, above])
