extends SceneTree
## Killbox's destructible rock and concrete cover (killbox/voxel_cover.gd): rounds chip it, blasts blow through it, the
## arena's boxes follow (so bolts, sight lines and movers pass the holes), each round starts whole.
const Arena := preload("res://scripts/killbox/arena.gd")
const VoxelCover := preload("res://scripts/killbox/voxel_cover.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	if not c:
		failed += 1
	print(("ok   " if c else "FAIL ") + what)

## a ray from `from` along `dir` meets one of `boxes` within `dist`
static func blocked(boxes: Array, from: Vector3, dir: Vector3, dist: float) -> bool:
	for b in boxes:
		var p: Variant = (b as AABB).intersects_ray(from, dir)
		if p != null and from.distance_to(p) < dist:
			return true
	return false

func _init() -> void:
	ok(VoxelCover.available(), "available on this computer")
	ok(VoxelCover.takes("wall", "") and VoxelCover.takes("rock", "forest") and VoxelCover.takes("barrier", "canyon"), "rock and concrete kinds are taken")
	ok(not VoxelCover.takes("wall", "canyon") and not VoxelCover.takes("crate", "") and not VoxelCover.takes("pillar", ""), "not the canyon's HESCO walls, crates or the pillars that hold roofs")
	var arena := Arena.new("verdant-ruins")
	ok(arena.ok(), "the Verdant Ruins arena loads")
	var wall: Dictionary = {}
	var rock: Dictionary = {}
	for c in arena.def.cover:
		if c.kind == "wall" and wall.is_empty():
			wall = c
		if c.kind == "rock" and rock.is_empty():
			rock = c
	var vc: Node3D = VoxelCover.new()
	root.add_child(vc)
	vc.setup(arena)
	var top_w: float = maxf(arena.surface_at(float(wall.x), float(wall.z)), 0.0)
	var top_r: float = maxf(arena.surface_at(float(rock.x), float(rock.z)), 0.0)
	vc.add(wall, top_w, StandardMaterial3D.new())
	vc.add(rock, top_r, StandardMaterial3D.new())
	var wp: Dictionary = vc.pieces[0]
	var rp: Dictionary = vc.pieces[1]
	ok(wp.node != null and (wp.node as Node).get_class() == "VoxelTerrain", "the wall is a Voxel Tools piece")
	ok(VoxelCover.cells_left(wp) == wp.n.x * wp.n.y * wp.n.z, "the wall starts whole (%d cells)" % VoxelCover.cells_left(wp))
	ok(VoxelCover.cells_left(rp) > 0 and VoxelCover.cells_left(rp) < rp.n.x * rp.n.y * rp.n.z, "the rock is a boulder, not its box (%d of %d cells)" % [VoxelCover.cells_left(rp), rp.n.x * rp.n.y * rp.n.z])
	var b: AABB = wp.box
	# which way the wall is thin: shoot across that
	var thin_x := b.size.x < b.size.z
	var across := Vector3(1, 0, 0) if thin_x else Vector3(0, 0, 1)
	var mid := b.get_center()
	var from := mid - across * 6.0
	ok(blocked(arena.boxes(), from, across, 12.0), "a shot across the wall meets it")
	# a round chips it
	var face := mid - across * (b.size.x if thin_x else b.size.z) * 0.5
	var before := VoxelCover.cells_left(wp)
	ok(vc.chip(face, -across), "a round on the face chips it")
	ok(VoxelCover.cells_left(wp) >= before - 12 and blocked(arena.boxes(), from, across, 12.0), "one chip is a bite, not a hole (%d → %d cells)" % [before, VoxelCover.cells_left(wp)])
	for i in 16:
		vc.chip(face + Vector3(0, (i % 4) * 0.1 - 0.15, 0), -across)
	ok(VoxelCover.cells_left(wp) < before, "a burst of rounds on one spot wears it away (%d → %d cells)" % [before, VoxelCover.cells_left(wp)])
	ok(vc.changed and arena.carved.has(String(wall.id)), "the arena's boxes follow the wear")
	ok(not blocked(arena.boxes(), from, across, 12.0), "... and 16 rounds on one spot bore a way through for the next")
	vc.reset()
	ok(blocked(arena.boxes(), from, across, 12.0), "(reset for the rocket)")
	wp = vc.pieces[0]
	b = wp.box
	# a rocket blows through
	ok(vc.blast(face, 6.0), "a rocket against the wall blows into it")
	ok(not blocked(arena.boxes(), from, across, 12.0), "a shot through the hole passes now")
	var side := mid + Vector3(0, 0, 1) * (b.size.z * 0.4) if thin_x else mid + Vector3(1, 0, 0) * (b.size.x * 0.4)
	ok(blocked(arena.boxes(), side - across * 6.0, across, 12.0), "the wall still stands beside the hole")
	# the voxels: built, then carved
	var t := 0
	while (not wp.built or not (wp.pending as Array).is_empty()) and t < 600:
		await process_frame
		t += 1
	ok(wp.built and (wp.pending as Array).is_empty(), "the voxels are built and carved (%d frames)" % t)
	var vt: Node3D = wp.node
	var tool: Object = vt.call("get_voxel_tool")
	tool.call("set_channel", 1)
	var hole: float = tool.call("get_voxel_f", ((mid - vt.position) / VoxelCover.VOX).round())
	var solid: float = tool.call("get_voxel_f", ((side - vt.position) / VoxelCover.VOX).round())
	ok(hole > 0.0 and solid < 0.0, "voxels: air in the hole (%.2f), concrete beside it (%.2f)" % [hole, solid])
	# a new round: whole again
	vc.reset()
	ok(arena.carved.is_empty() and vc.pieces.size() == 2, "a new round rebuilds every piece")
	ok(blocked(arena.boxes(), from, across, 12.0), "... and the wall blocks the shot again")
	print("voxel_cover: %d failed" % failed)
	quit(1 if failed else 0)
