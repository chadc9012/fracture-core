extends Node
## Look-dev for a land on foot (realism pass, Dec 6): ArrivalView on REGION, the operator at the land's stand point, a
## camera EYE metres up looking along YAW degrees (0 = -z) PITCH degrees up. NOHDRI=1 for the painted sky alone; FOCUS=mouth|gate frames the cave mouth or the dungeon gateway. Not a test.
##   OUT=a.png REGION=solara YAW=30 PITCH=8 xvfb-run godot --path . res://tests/tools/_land_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _ready() -> void:
	if OS.get_environment("NOTAA") != "":
		get_viewport().use_taa = false
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = OS.get_environment("REGION")
	add_child(v)
	for i in 30:
		await get_tree().process_frame
	var op: Node3D = v.operator
	var yaw := deg_to_rad(float(OS.get_environment("YAW")))
	var pitch := deg_to_rad(float(OS.get_environment("PITCH")))
	var eye := op.position + Vector3(0, float(OS.get_environment("EYE")) if OS.get_environment("EYE") != "" else 6.0, 0)
	var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	v.look_from(eye, eye + dir * 50.0)
	# FOCUS=mouth / gate: frame the land's cave mouth or dungeon gateway from 16 m out in front of it, a little up
	var focus := OS.get_environment("FOCUS")
	var site: Dictionary = v.mouth if focus == "mouth" else v.gate if focus == "gate" else {}
	if not site.is_empty():
		var n: Node3D = site.node
		var fwd := (n.transform.basis * Vector3(0, 0, 1)).normalized()
		var at: Vector3 = n.position + Vector3(0, 3.0, 0)
		v.look_from(at + fwd * 16.0 + Vector3(0, 3.5, 0) + n.transform.basis.x * 4.0, at)
	# WORKS=n: frame the land's n-th working yard (working_machines.gd) from 30 m off, up a little
	if OS.get_environment("WORKS") != "" and v.region.works.size() > 0:
		var wk: Node3D = v.region.works[int(OS.get_environment("WORKS")) % v.region.works.size()]
		var tgt := wk.global_position + Vector3(0, 4, 0)
		v.look_from(tgt + wk.global_transform.basis * Vector3(10, 6, 26), tgt)
	# CAVE=n: the steepest face within 70 m of the operator takes n rockets, each flying level at it from 16 m out (through
	# the air the earlier ones carved) until it meets rock; the camera looks into the cave
	if OS.get_environment("CAVE") != "":
		var rg: Node = v.region
		var best := Vector3.ZERO
		var best_s := 0.0
		for j in 36:
			for i in 36:
				var q := op.position + Vector3((i - 18) * 4.0, 0.0, (j - 18) * 4.0)
				var gx: float = rg.terrain(q.x + 1.5, q.z) - rg.terrain(q.x - 1.5, q.z)
				var gz: float = rg.terrain(q.x, q.z + 1.5) - rg.terrain(q.x, q.z - 1.5)
				var sl := Vector2(gx, gz).length() / 3.0
				if sl > best_s and not rg.crater_blocked(Vector2(q.x, q.z), 6.0):
					best_s = sl
					best = q
		var gx2: float = rg.terrain(best.x + 1.5, best.z) - rg.terrain(best.x - 1.5, best.z)
		var gz2: float = rg.terrain(best.x, best.z + 1.5) - rg.terrain(best.x, best.z - 1.5)
		var down := Vector3(-gx2, 0.0, -gz2).normalized()
		var foot := best + down * 6.0
		var y0: float = rg.terrain(foot.x, foot.z) + 1.6
		var from := Vector3(foot.x, y0, foot.z) + down * 10.0
		print("CAVE face slope ", best_s, " at ", best)
		for k in int(OS.get_environment("CAVE")):
			var p := from
			for st in 400:
				p = from - down * (st * 0.1)
				if p.y < rg.terrain(p.x, p.z) and not rg.carved(p):
					break
			print("CAVE ", k, " hit ", p, " ", rg.crater(p, 8.0))
		for i in 90:
			await get_tree().process_frame
		v.look_from(from + Vector3(0, 1.0, 0) + down * 4.0, from - down * 16.0)
	# CRATER=n: n rocket blasts on the ground 18 m ahead (world/craters.gd), the camera looking down at them
	if OS.get_environment("CRATER") != "":
		var flat := Vector3(dir.x, 0.0, dir.z).normalized()
		var hit := op.position + flat * 18.0
		for k in int(OS.get_environment("CRATER")):
			var p := hit + Vector3(cos(k * 2.1), 0.0, sin(k * 2.1)) * (3.5 if k > 0 else 0.0)
			p.y = v.region.ground(p.x, p.z)
			print("CRATER ", k, " ", v.region.crater(p, 8.0))
		for i in 90:
			await get_tree().process_frame
		v.look_from(eye, hit + Vector3(0, -1.0, 0))
	for i in 20:
		await get_tree().process_frame
	if OS.get_environment("DUMPENV") != "":
		for we in v.find_children("*", "WorldEnvironment", true, false):
			var e: Environment = (we as WorldEnvironment).environment
			print("ENV tonemap ", e.tonemap_mode, " exp ", e.tonemap_exposure, " white ", e.tonemap_white, " glow ", e.glow_enabled, " ", e.glow_intensity, " fog ", e.fog_enabled, " ", e.fog_density, " vfog ", e.volumetric_fog_enabled, " ssao ", e.ssao_enabled, " ssil ", e.ssil_enabled, " ssr ", e.ssr_enabled, " adj ", e.adjustment_enabled, " c ", e.adjustment_contrast, " s ", e.adjustment_saturation, " amb ", e.ambient_light_energy, " sky ", e.background_mode)
		for sun in v.find_children("*", "DirectionalLight3D", true, false):
			print("SUN ", sun.name, " e ", (sun as DirectionalLight3D).light_energy, " rot ", (sun as Node3D).rotation_degrees)
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
