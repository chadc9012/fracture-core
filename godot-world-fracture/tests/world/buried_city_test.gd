extends Node
## The Buried City's crown at the Vault Gate (world/buried_city.gd; owner Dec 29 20:01 "Yes" to an ancient complex for
## the late story's places), built in the Wastelands as you land there:
##  - it stands round the Vault Gate: a ring of carved walls with gateways, monoliths, the great arch over the portal,
##    the Authority Engine's spire, cover in the court; the Ancient Site keeps a ring of its own
##  - its walls are solid (the land's boxes), but the court's middle — where 52 chapters start — is open ground, and the
##    gateways let you walk in
##  - nothing of it on a road, a race route or a building; nothing of it in another land
##   godot --headless --path godot-world-fracture res://tests/world/buried_city.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "WST"
	v.region_id = "wastelands"
	v.spawn_poi = "vault-gate"
	add_child(v)
	for i in 30:
		await get_tree().process_frame
	var r = v.region
	var bc: Node3D = r._world.get_node_or_null("BuriedCity")
	var site: Node3D = r._world.get_node_or_null("AncientSite")
	ok(bc != null, "the Buried City's crown stands at the Vault Gate")
	ok(site != null, "and the Ancient Site its ring")
	if bc == null:
		get_tree().quit(1)
		return
	var at := Vector2(bc.position.x, bc.position.z)
	var meshes := 0
	var glow := 0
	var lights := 0
	var stack: Array = [bc]
	var top := -1e9
	while stack:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			meshes += 1
			top = maxf(top, (n as MeshInstance3D).global_position.y)
		if n is OmniLight3D:
			lights += 1
		stack.append_array(n.get_children())
	ok(meshes > 150, "built of stone: %d pieces" % meshes)
	ok(lights >= 2, "the arch and the engine glow (%d lights)" % lights)
	var ground := float(r._h(at.x, at.y))
	ok(top - ground > 40.0, "the Authority Engine rises over the sand (%.0f m)" % (top - ground))
	var boxes: Array = r.building_boxes()
	var mine: Array = []
	for b: AABB in boxes:
		var c := Vector2(b.get_center().x, b.get_center().z)
		if c.distance_to(at) < 60.0 and r.extra_boxes.has(b):
			mine.append(b)
	ok(mine.size() >= 18, "its walls, monoliths and cover are solid (%d boxes)" % mine.size())
	# the middle is open: nothing within 8 m of the place
	var mid := AABB(Vector3(at.x - 8, -1000, at.y - 8), Vector3(16, 3000, 16))
	var in_mid := mine.filter(func(b): return (b as AABB).intersects(mid))
	ok(in_mid.is_empty(), "the court's middle is open ground (%d boxes in it)" % in_mid.size())
	# the gateways: from outside the ring, four straight walks in reach the middle without a wall
	var walks := 0
	for k in 16:
		var a := TAU * k / 16.0
		var blocked := false
		for s in range(10, 46, 2):
			var q := at + Vector2(sin(a), cos(a)) * float(s)
			var foot := AABB(Vector3(q.x - 0.4, -1000, q.y - 0.4), Vector3(0.8, 3000, 0.8))
			for b: AABB in mine:
				if b.intersects(foot):
					blocked = true
					break
			if blocked:
				break
		if not blocked:
			walks += 1
	ok(walks >= 3, "ways in through the ring: %d of 16 bearings walk straight to the middle" % walks)
	ok(walks <= 13, "but it is a ring, not a scatter (%d of 16 open)" % walks)
	# the place's operator spawn (the chapters start here) is clear and on the ground
	var op: Vector3 = v.operator.position
	ok(Vector2(op.x, op.z).distance_to(at) < 20.0, "landing at the Vault Gate puts you in the court (%.0f m from the middle)" % Vector2(op.x, op.z).distance_to(at))
	# nothing on a road or a race route (a power line is fine), nothing on a building
	var on_road := 0
	for b: AABB in mine:
		var q := Vector2(b.get_center().x, b.get_center().z)
		for rd in r.m.roads:
			if String(rd.get("cls", "")) == "powerline":
				continue
			var pts: Array = rd.pts
			for i in pts.size() - 1:
				var a2: Vector2 = r._loc(pts[i][0], pts[i][1])
				var b2: Vector2 = r._loc(pts[i + 1][0], pts[i + 1][1])
				var ab := b2 - a2
				var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a2).dot(ab) / ab.length_squared(), 0.0, 1.0)
				if q.distance_to(a2 + ab * t) < float(rd.get("w", 4.0)) * 0.5:
					on_road += 1
	ok(on_road == 0, "no piece on a road or the rally route (%d)" % on_road)
	v.queue_free()
	for i in 3:
		await get_tree().process_frame
	# not in another land
	var v2: Control = ArrivalView.new()
	v2.dest = "NXC"
	v2.region_id = "neon-city"
	v2.spawn_poi = "neon-dealer"
	add_child(v2)
	for i in 20:
		await get_tree().process_frame
	ok(v2.region._world.get_node_or_null("BuriedCity") == null, "Neon City has none of it")
	v2.queue_free()
	print("buried city: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
