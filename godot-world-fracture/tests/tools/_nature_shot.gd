extends Node
## Look-dev for the Dec 5 environment pass: a land on foot, the camera on one of its waterfalls (the board's "falls0"..),
## a boulder pile (Flora.talus) or out over its trees. Not a test.
##   OUT=x.png REGION=veridan LOOK=falls|talus|trees [PICK=0] [DIST=30] [FRAMES=150] xvfb-run godot --resolution 1170x540 \
##     --path godot-world-fracture res://tests/tools/_nature_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d

func _ready() -> void:
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = _env("REGION", "veridan")
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var reg: Node = v.region
	var n := int(_env("FRAMES", "60"))
	for i in n:
		await get_tree().process_frame
	var op: Node3D = v.operator
	op.set_process(false)
	op.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	(reg._world as Node3D).add_child(cam)
	cam.current = true
	var dist := float(_env("DIST", "30"))
	# SHOTS: "falls:0,talus:0,talus:5" — one picture each into OUT_<kind><pick>.png
	for spec in _env("SHOTS", _env("LOOK", "falls") + ":" + _env("PICK", "0")).split(","):
		var kp := spec.split(":")
		var look := kp[0]
		var pick := int(kp[1]) if kp.size() > 1 else 0
		var target := Vector3.ZERO
		var from := Vector3.ZERO
		if look == "falls":
			# the plunges themselves (waterfall_fx.gd foot nodes), looked at from out in front and a little up
			var feet: Array = (reg._world as Node).find_children("FallFoot", "Node3D", true, false)
			print("falls: ", feet.size())
			if feet.is_empty():
				continue
			var f: Node3D = feet[pick % feet.size()]
			var fp: Vector3 = f.global_position
			var par: Node3D = f.get_parent()
			var out := Vector2(fp.x - par.global_position.x, fp.z - par.global_position.z)
			var spots: Dictionary = reg.get_meta("board_spots", {})
			var best := INF
			for k in spots:
				var sp: Vector3 = spots[k]
				var dd := Vector2(sp.x - fp.x, sp.z - fp.z).length()
				if dd < best:
					best = dd
					out = Vector2(fp.x - sp.x, fp.z - sp.z)
			out = out.normalized()
			target = fp + Vector3(0, 7.0, 0)
			var cp := Vector2(fp.x, fp.z) + out * dist
			from = Vector3(cp.x, maxf(reg.ground(cp.x, cp.y), fp.y) + 6.0, cp.y)
		elif look == "talus":
			var ts: Array = reg.get_meta("talus_spots", [])
			print("talus piles: ", ts.size())
			if ts.is_empty():
				continue
			var t: Vector3 = ts[pick % ts.size()]
			target = t + Vector3(0, 0.8, 0)
			# from whichever side is lowest (out over the water or the open ground, not inside the hill behind it)
			var cp := Vector2(t.x, t.z)
			var low := INF
			for k in 8:
				var a := float(k) * TAU / 8.0
				var q := Vector2(t.x, t.z) + Vector2(cos(a), sin(a)) * dist * 0.6
				var qh: float = reg.ground(q.x, q.y)
				if qh < low:
					low = qh
					cp = q
			from = Vector3(cp.x, maxf(reg.ground(cp.x, cp.y), reg.water_level()) + 5.0, cp.y)
		else:
			continue
		for i in 8:
			cam.global_position = from
			cam.look_at(target)
			await get_tree().process_frame
		var out := "%s_%s%d.png" % [OS.get_environment("OUT").trim_suffix(".png"), look, pick]
		get_viewport().get_texture().get_image().save_png(out)
		print("wrote ", out, " camera ", from, " -> ", target, " water ", reg.water_level())
	get_tree().quit(0)
