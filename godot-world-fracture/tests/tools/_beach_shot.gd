extends Node
## Look-dev for the beaches (owner, Dec 3: "how do the beaches look"): a land on foot, standing on its "beach" land
## cover (or, once scripts/world/beaches.gd has run, its sand) a few metres from the water, looking out to sea; AIR=<m>
## puts a drone out over the water looking back at the beach. Prints what the beaches put on the sand. Not a test.
##   OUT=beach.png REGION=thalassia [PICK=0] [FRAMES=120] xvfb-run godot --rendering-driver opengl3 \
##     --resolution 1170x540 --path godot-world-fracture res://tests/tools/_beach_shot.tscn
## PICK chooses among the beach spots found (sorted, spread over the land); prints how many there are.
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	load("res://scripts/world/weather.gd").forced = OS.get_environment("WEATHER") if OS.get_environment("WEATHER") != "" else "clear"
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "thalassia"
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var reg: Node = v.region
	var span: float = reg._span
	var spots: Array = []
	var step := span / 120.0
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]
	for gi in 120:
		for gj in 120:
			var x := -span * 0.5 + (gi + 0.5) * step
			var z := -span * 0.5 + (gj + 0.5) * step
			if reg.over_water(x, z):
				continue
			if reg.shore_n > 0:
				# the sand the beaches baked (scripts/world/beaches.gd), on the dry part
				if reg.Beaches.sand_at(reg, x, z) < 0.7 or reg.ground(x, z) > reg.water_level() + 2.5:
					continue
			elif reg.cover_at(x, z) != "beach":
				continue
			for d: Vector2 in dirs:
				if reg.over_water(x + d.x * 25.0, z + d.y * 25.0) and reg.over_water(x + d.x * 60.0, z + d.y * 60.0):
					spots.append({ "p": Vector2(x, z), "d": d })
					break
	print("beach spots: ", spots.size(), " things ", reg.beach_things, " promenade ", reg.promenade)
	if spots.is_empty():
		get_tree().quit(1)
		return
	# spread the picks: every Nth spot
	var pick := int(OS.get_environment("PICK")) if OS.get_environment("PICK") != "" else 0
	var s: Dictionary = spots[(pick * maxi(1, spots.size() / 6)) % spots.size()]
	var back := float(OS.get_environment("BACK")) if OS.get_environment("BACK") != "" else 10.0
	var p: Vector2 = s.p - (s.d as Vector2) * back
	var op: Node3D = v.operator
	op.position = Vector3(p.x, reg.ground(p.x, p.y) + 0.1, p.y)
	op.heading = atan2(s.d.x, s.d.y)
	op.cam_yaw = op.heading + PI
	print("at ", op.position, " facing ", s.d, " water ", reg.water_level(), " night ", reg.is_night())
	var n := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 120
	for i in n:
		await get_tree().process_frame
	if OS.get_environment("PROM") != "" and not (reg.promenade.get("at", []) as Array).is_empty():
		# over a promenade, looking along it (the owner's promenade layout, Dec 5)
		var at: Array = reg.promenade.at[int(OS.get_environment("PROM")) % reg.promenade.at.size()]
		var m: Vector3 = at[0]
		var tg: Vector3 = (at[1] as Vector3).normalized()
		var sd := Vector3.UP.cross(tg).normalized()
		var lo: bool = reg.ground(m.x + sd.x * 8.0, m.z + sd.z * 8.0) < reg.ground(m.x - sd.x * 8.0, m.z - sd.z * 8.0)
		var sea := sd if lo else -sd
		op.position = m + Vector3.UP * 0.1
		for i in 4:
			await get_tree().process_frame
		var cam: Camera3D = reg.camera()
		op.set_process(false)
		op.set_physics_process(false)
		for i in 4:
			cam.global_position = m - tg * 30.0 + sea * 26.0 + Vector3.UP * 20.0
			cam.look_at(m + tg * 20.0 + Vector3.UP * 2.0)
			await get_tree().process_frame
		print("prom cam ", cam.global_position, " at ", m)
	elif OS.get_environment("AIR") != "":
		# a drone view out over the water, looking back at the beach
		var h := float(OS.get_environment("AIR"))
		var cam: Camera3D = reg.camera()
		op.set_process(false)
		op.set_physics_process(false)
		var at: Vector2 = s.p + (s.d as Vector2) * h * 2.2
		var look := Vector3(s.p.x, reg.ground(s.p.x, s.p.y), s.p.y) - Vector3(s.d.x, 0, s.d.y) * 15.0
		for i in 4:
			cam.global_position = Vector3(at.x, maxf(reg.ground(at.x, at.y), reg.water_level()) + h, at.y)
			cam.look_at(look)
			await get_tree().process_frame
	if OS.get_environment("SUNLOOK") != "":
		# into the sun (the cinematic pass's sun rays and flare, Dec 25): the camera turned toward it, a little below
		var cam: Camera3D = reg.camera()
		op.set_process(false)
		op.set_physics_process(false)
		v.set_process(false)          # the view's own camera follow
		v.set_physics_process(false)
		var sun: DirectionalLight3D = null
		for dl in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			if sun == null or (dl as DirectionalLight3D).light_energy > sun.light_energy:
				sun = dl
		if sun:
			var to_sun := sun.global_transform.basis.z.normalized()
			for i in 6:
				cam.global_position = op.global_position + Vector3(0, float(OS.get_environment("SUNLOOK")), 0) - Vector3(to_sun.x, 0, to_sun.z).normalized() * 4.0
				cam.look_at(cam.global_position + to_sun * 100.0 + Vector3(0, -4.0, 0))
				await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("wrote ", OS.get_environment("OUT"))
	get_tree().quit(0)
