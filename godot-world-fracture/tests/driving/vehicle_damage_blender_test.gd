extends Node
## The Blender cars' real parts under fire (driving/vehicle_damage.gd; tools/blender/car_builder.py): every car has its
## panes (Glass_*) and four wheels each with a tyre; a round into a pane crazes that pane and a second takes it out (hidden);
## a round into a wheel squashes that tyre; the tank going takes every pane; a tow puts them all back.
##   godot --headless --path godot-world-fracture res://tests/driving/vehicle_damage_blender.tscn
const VD := preload("res://scripts/driving/vehicle_damage.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const CARS := { "street": 6, "muscle": 4, "offroad": 7 }
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _ready() -> void:
	var x := 0.0
	for key in CARS:
		var path := "res://models/fleet/blender/%s.glb" % key
		ok(ResourceLoader.exists(path), key + ": the model is in the game")
		if not ResourceLoader.exists(path):
			continue
		var n := (load(path) as PackedScene).instantiate() as Node3D
		StreetCar.face_forward(n)
		n.position = Vector3(x, 0, 0)
		x += 12.0
		add_child(n)
		n.add_to_group(VD.GROUP)
		await get_tree().process_frame
		var d: RefCounted = VD.of(n)
		ok(d.real_panes.size() >= CARS[key], "%s: its glass panes found (%d: %s)" % [key, d.real_panes.size(), ", ".join(d.real_panes.keys())])
		ok(d.real_wheels.size() == 4, "%s: its four wheels found" % key)
		ok(d.box.size.z > 4.0 and d.box.size.z < 5.4 and d.box.size.y > 1.2, "%s: car-sized (%.2f long, %.2f high)" % [key, d.box.size.z, d.box.size.y])
		if d.real_wheels.size() == 4:
			var fl: Vector3 = d.wheel(0)
			var rr: Vector3 = d.wheel(3)
			ok(fl.z < rr.z and fl.x < rr.x, "%s: front-left is ahead and to the left of rear-right" % key)
			var ty: Node3D = d.real_wheels[0][1]
			var h0 := ty.scale.y
			ok(d.shot(n.to_global(fl + Vector3(0, 0.05, 0)), 30.0) == "tyre" and d.flats[0], "%s: a round into the front-left wheel pops it" % key)
			ok(ty.scale.y < h0 * 0.9, "%s: that tyre goes flat" % key)
		var side := ""
		for k in d.real_panes:
			if String(k).ends_with("0"):
				side = k
				break
		if side != "":
			var b: AABB = d.real_panes[side][1]
			var at := n.to_global(b.get_center())
			ok(d.shot(at, 20.0) == "glass" and d.panes.get(side, "") == "cracked", "%s: a round into %s crazes it" % [key, side])
			d.shot(at, 20.0)
			ok(not (d.real_panes[side][0] as Node3D).visible, "%s: a second takes it out" % key)
		ok(d.shot(n.to_global(d.box.get_center() + Vector3(0, -d.box.size.y * 0.2, 0)), 30.0) == "body", "%s: a round in the door is the body" % key)
		d.explode()
		var left := 0
		for k in d.real_panes:
			if (d.real_panes[k][0] as Node3D).visible:
				left += 1
		ok(left == 0 and d.wrecked, "%s: the tank takes every pane" % key)
		VD.repair(n)
		await get_tree().process_frame
		var back := 0
		for k in d.real_panes:
			if (d.real_panes[k][0] as Node3D).visible:
				back += 1
		ok(back == d.real_panes.size(), "%s: a tow puts the glass back" % key)
	print("vehicle damage (Blender cars): %d failed" % fails)
	get_tree().quit(1 if fails else 0)
