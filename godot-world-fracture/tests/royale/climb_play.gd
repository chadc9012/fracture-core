extends Node
## Into and up Fracture Isle's buildings (owner, Dec 1: "buildings climb able like COD and buildings you can enter"),
## the operator's own movement on royale_view.gd's island, frame stepped by hand: walk up a block's outside stair to the
## first landing, through its door and across the storey's floor indoors; climb a warehouse's ladder onto its roof; step
## in at a ground-floor door; get behind a crate stack and up onto it; the skyscrapers and Thornwood are there.
## Run: godot --headless --path . res://tests/royale/climb_play.tscn

const RoyaleView := preload("res://scripts/killbox/royale_view.gd")
var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

## walk with the camera facing `dir` (world, flat) for `s` seconds
func _walk(v: Node, dir: Vector3, s: float) -> void:
	v.operator.cam_yaw = atan2(-dir.x, -dir.z)
	v.controls.move = Vector2(0, 1)
	var t := 0.0
	while t < s:
		v._process(0.05)
		t += 0.05
	v.controls.move = Vector2.ZERO

func _ready() -> void:
	var v := RoyaleView.new()
	v.drop_in = false
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.controls.scripted = true
	v.match_state.bring = false
	for e in v.enemies.enemies:
		e.target.take(99999.0)     # no squad to trip over: this is about the buildings
	var gen = v.region.gen
	check("Port Veyra has its skyscrapers (%s storeys)" % str(v.region.buildings.filter(func(b): return b.kind == "skyscraper").map(func(b): return b.floors)), v.region.buildings.filter(func(b): return b.kind == "skyscraper" and b.floors >= 14).size() >= 3)
	check("Thornwood: %d trees close together, %d bushes, %d fallen trunks" % [gen.wood_trees.size(), gen.bushes.size(), gen.logs.size()], gen.wood_trees.size() > 120 and gen.bushes.size() > 60 and gen.logs.size() >= 10)
	var kinds := {}
	for c in gen.cover:
		kinds[c.kind] = int(kinds.get(c.kind, 0)) + 1
	check("cover across the spots: %s" % str(kinds), gen.cover.size() >= 200 and kinds.size() >= 7)
	# the stair: a 3+ storey block, from its ground landing up the first flight
	var blk: Node3D = null
	for b in v.region.buildings:
		if b.climb == "stair" and b.kind == "block" and b.rotation.y == 0.0:
			blk = b
			break
	var steps := int(ceil(float(blk.storey) / 0.33))   # destructible.gd STEP_RISE
	var flight := steps * 0.3
	# from the ground a few metres out, up the steps to the stair's foot (the ground can fall away under the building)
	var foot: Vector3 = blk.to_global(Vector3(float(blk.w) * 0.5 + 0.15 + 0.5, 0.0, -(flight * 0.5 + 1.6 + 0.34 * ceil(float(blk.stair_drop + 0.1) / 0.3) + 1.2)))
	v.operator.position = Vector3(foot.x, v.region.ground(foot.x, foot.z) + 0.05, foot.z)
	v._refresh_boxes()
	_walk(v, Vector3(0, 0, 1), 6.0)
	var up: float = v.operator.position.y - blk.global_position.y
	check("up the outside stair to the first landing (%.1f m up, storey %.1f)" % [up, blk.storey], absf(up - float(blk.storey)) < 0.4)
	# along the landing to the door, then in
	_walk(v, Vector3(0, 0, 1), 1.0)
	_walk(v, Vector3(-1, 0, 0), 2.5)
	var inside: Vector3 = blk.to_local(v.operator.position)
	check("through the door and onto the storey's floor indoors (%.1f, %.1f, %.1f local)" % [inside.x, inside.y, inside.z], inside.x < float(blk.w) * 0.5 - 0.5 and absf(inside.y - float(blk.storey)) < 0.4)
	# the ladder: a warehouse at the docks
	var wh: Node3D = null
	for b in v.region.buildings:
		if not b.ladders.is_empty():
			wh = b
			break
	var lf: Vector3 = wh.to_global(wh.ladders[0].at)
	var out: Vector3 = (wh.global_transform.basis * Vector3(wh.ladders[0].out)).normalized()
	var stand := lf + out * 0.8
	v.operator.position = Vector3(stand.x, v.region.ground(stand.x, stand.z), stand.z)
	v._refresh_boxes()
	v._process(0.05)
	check("by the ladder, CLIMB is offered", String(v.controls.prompt_label.text) == "CLIMB" if "prompt_label" in v.controls else not v._ladder_near().is_empty())
	v.controls._enter = true
	v._process(0.05)
	check("ENTER takes the ladder", not v._ladder.is_empty())
	v.controls.move = Vector2(0, 1)
	for i in 160:
		v._process(0.05)
		if v._ladder.is_empty():
			break
	v.controls.move = Vector2.ZERO
	for i in 4:
		v._process(0.05)
	var roof: float = wh.global_position.y + float(wh.floors) * float(wh.storey)
	check("up the ladder and onto the roof (%.1f m, roof %.1f)" % [v.operator.position.y, roof], v._ladder.is_empty() and absf(v.operator.position.y - roof) < 0.5 and wh.to_local(v.operator.position).x < float(wh.w) * 0.5)
	# in at a ground-floor door
	var house: Node3D = v.region.buildings.filter(func(b): return b.rotation.y == 0.0 and b.kind in ["block", "house"])[2]
	var door: Vector3 = house.to_global(Vector3(-float(house.w) * 0.5 + (float(house.w) / maxi(1, int(round(float(house.w) / 4.0)))) * (int(round(float(house.w) / 4.0)) / 2 + 0.5), 0, float(house.d) * 0.5 + 2.5))
	v.operator.position = Vector3(door.x, v.region.ground(door.x, door.z), door.z)
	v._refresh_boxes()
	_walk(v, Vector3(0, 0, -1), 2.0)
	var hl: Vector3 = house.to_local(v.operator.position)
	check("in through a ground-floor door (%.1f m inside the front wall)" % (float(house.d) * 0.5 - hl.z), hl.z < float(house.d) * 0.5 - 1.0 and absf(hl.y) < 0.4)
	# cover: up onto a crate stack (mantle), from behind it
	var cr: Dictionary = gen.cover.filter(func(c): return c.kind == "crates")[0]
	var cp: Vector2 = cr.p
	var h: float = gen.height(cp.x, cp.y)
	v.operator.position = Vector3(cp.x + 0.7, h, cp.y + 2.6)
	v._refresh_boxes()
	v.operator.cam_yaw = 0.0
	v.controls.move = Vector2(0, 1)
	v.controls._jump = true
	for i in 30:
		v._process(0.05)
		if i == 12:
			v.controls._jump = true
	v.controls.move = Vector2.ZERO
	check("onto a crate stack (%.1f m above the ground)" % (v.operator.position.y - h), v.operator.position.y - h > 1.2)
	print("climb play: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
