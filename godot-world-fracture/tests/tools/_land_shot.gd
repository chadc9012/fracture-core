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
