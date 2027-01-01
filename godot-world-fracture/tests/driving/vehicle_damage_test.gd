extends Node
## Vehicle damage (driving/vehicle_damage.gd; owner Jan 1 15:20: "vehicle damage, wreckage, whenever a car or vehicle
## crashes, hits something. Glass breaks, windows break, tires pop, tires get shot out, car explosion"), on a real fleet car:
##   a round into a wheel pops it (the car drops on it, pulls, slower); into the windows: crazed, then out; into the body:
##   smoke, fire, the tank — a charred wreck on burst tyres, whoever's driving put out; a crash dents the body and, hard,
##   breaks the glass; a blast takes the cars near it; a tow puts it all right.
##   godot --headless --path godot-world-fracture res://tests/driving/vehicle_damage.tscn
const VD := preload("res://scripts/driving/vehicle_damage.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const Catalog := preload("res://scripts/garage/catalog.gd")
var fails := 0
var wrecked_heard: Array = []

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func vehicle_wrecked(n: Node3D) -> void:
	wrecked_heard.append(n)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _car(at: Vector3) -> Node3D:
	var n := (load(String(Catalog.vehicle("muscle-car").model)) as PackedScene).instantiate() as Node3D
	StreetCar.face_forward(n)
	n.position = at
	add_child(n)
	return n

func _verts(n: Node3D) -> PackedVector3Array:
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func _ready() -> void:
	add_to_group(VD.LISTENERS)
	var a := _car(Vector3(0, 0, 0))
	var sa := StreetCar.new(a, "muscle-car", { "max_speed": 30.0, "acceleration": 8.0, "steering": 1.0, "braking": 12.0 })
	sa.ground_at = func(_x: float, _z: float) -> float: return 0.0
	await _frames(1)
	ok(a.is_in_group(VD.GROUP), "a driven car can be damaged")
	var d: RefCounted = VD.of(a)
	ok(d.box.size.z > 3.0 and d.box.size.z > d.box.size.x, "its shape found: %.1f m long, %.1f wide" % [d.box.size.z, d.box.size.x])
	var inside := a.to_global(d.box.get_center())
	ok(VD.find_at(get_tree(), inside) == d, "a round's end on it finds it")
	ok(VD.find_at(get_tree(), inside + Vector3(20, 0, 0)) == null, "and nothing off it")
	# a tyre shot out
	var parts_before: Transform3D = (a.get_child(0) as Node3D).transform
	ok(d.shot(a.to_global(d.wheel(0)), 30.0) == "tyre", "a round into the front-left wheel: the tyre")
	ok(d.flats[0] and int(a.get_meta("flats", 0)) == 1, "it's flat")
	ok(not (a.get_child(0) as Node3D).transform.is_equal_approx(parts_before), "the car drops on that corner")
	ok(float(a.get_meta("pull", 0.0)) < 0.0, "and pulls to the flat side (%.2f)" % float(a.get_meta("pull", 0.0)))
	# the flat slows the drive: side by side with a sound car, full throttle for 4 s
	var b := _car(Vector3(30, 0, 0))
	var sb := StreetCar.new(b, "muscle-car", { "max_speed": 30.0, "acceleration": 8.0, "steering": 1.0, "braking": 12.0 })
	sb.ground_at = sa.ground_at
	for i in 240:
		sa.step(1.0 / 60.0, 1.0, 0.0, 0.0)
		sb.step(1.0 / 60.0, 1.0, 0.0, 0.0)
	ok(absf(sa.speed) < absf(sb.speed) * 0.93, "on a flat it's slower (%.1f vs %.1f m/s)" % [absf(sa.speed), absf(sb.speed)])
	ok(absf(wrapf(a.rotation.y, -PI, PI)) > 0.02, "and it wanders off straight (%.2f rad)" % a.rotation.y)
	# the glass
	var win: Vector3 = Vector3(d.box.position.x, d.box.position.y + d.box.size.y * 0.75, d.box.get_center().z)
	ok(d.shot(a.to_global(win), 20.0) == "glass", "a round into the side window: glass")
	ok(String(d.panes.values()[0]) == "cracked", "it crazes")
	d.shot(a.to_global(win), 20.0)
	ok(d.panes.values().has("gone") and a.find_children("VDHole_*", "", false, false).size() == 1, "a second round knocks it out")
	# a crash: a dent, the glass
	var v0 := _verts(b)
	var db: RefCounted = VD.of(b)
	db.crash(b.to_global(Vector3(0, db.box.position.y + db.box.size.y * 0.45, db.box.position.z)), 24.0)
	var v1 := _verts(b)
	var moved := 0
	for i in range(0, v0.size(), 7):
		if v0[i].distance_to(v1[i]) > 0.001:
			moved += 1
	ok(moved > 20, "a crash at 24 m/s dents the nose (%d points pressed in)" % moved)
	ok(db.panes.has("front") and db.panes.front == "gone", "and the windscreen goes")
	ok(db.hp < 100.0, "it's hurt (%.0f)" % db.hp)
	# smoke, fire, the tank
	while d.hp >= 50.0:
		d.shot(inside, 40.0)
	ok(d.hp < 50.0 and a.get_node_or_null("VDSmoke") != null, "below half it smokes (%.0f)" % d.hp)
	while d.hp >= 25.0:
		d.shot(inside, 40.0)
	ok(d.burning and a.get_node_or_null("VDFire") != null, "below a quarter it burns")
	ok(not d.wrecked, "not yet gone")
	await get_tree().create_timer(VD.BURN + 0.6).timeout
	ok(d.wrecked and d.events.has("explode"), "then the tank goes")
	ok(wrecked_heard.has(a), "whoever's in it is told (the driver put out)")
	ok(d.flats.count(true) == 4 and not d.panes.values().has("cracked"), "a wreck: burst tyres, no glass")
	var charred := false
	for m in a.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).material_overlay != null:
			charred = true
	ok(charred, "charred")
	sa.step(0.1, 1.0, 0.0, 0.0)
	ok(absf(sa.speed) < absf(sb.speed), "and it won't drive")
	# a blast from a rocket: a third car, near
	var c := _car(Vector3(-8, 0, 0))
	c.add_to_group(VD.GROUP)         # as the street's parked cars are
	VD.blast_all(get_tree(), c.global_position + Vector3(2, 0.5, 0), 4.0)
	var dc: RefCounted = VD.of(c)
	ok(dc.hp < 100.0 and dc.panes.size() >= 4, "a rocket beside a parked car: hurt, its glass out (%.0f, %d panes)" % [dc.hp, dc.panes.size()])
	# the tow
	VD.repair(b)
	await _frames(1)
	var v2 := _verts(b)
	var still := 0
	for i in range(0, v0.size(), 7):
		if v0[i].distance_to(v2[i]) > 0.001:
			still += 1
	ok(still == 0 and not b.has_meta("vdmg") and b.find_children("VD*", "", false, false).is_empty(), "a tow puts it right: its shape back, fresh (%d still pressed, %d VD parts)" % [still, b.find_children("VD*", "", false, false).size()])
	print("vehicle damage: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
