extends Node
## Look-dev for the lands' look pass (owner, Jan 2 13:48 "Do what you can do"): REGION's arrival, the operator turned
## to YAW (degrees) and PITCH, a shot after the world settles. Not a test; it never saves the profile.
##   OUT=look.png REGION=eldergrove [YAW=0] [PITCH=-5] [AHEAD=0] xvfb-run -a godot --resolution 1280x720 \
##     --path godot-world-fracture res://tests/tools/_land_look_shot.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")

func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d

func _ready() -> void:
	# no GPU here: frames aren't drawn while the world settles, only the last few before the shot (needs --fixed-fps 60;
	# take this out if the lands get GPU particles)
	RenderingServer.render_loop_enabled = false
	var v: Control = ArrivalView.new()
	v.region_id = _env("REGION", "eldergrove")
	add_child(v)
	for i in 10:
		await get_tree().process_frame
	var yaw := deg_to_rad(float(_env("YAW", "0")))
	var ahead := float(_env("AHEAD", "0"))
	if ahead != 0.0:
		var p: Vector3 = v.operator.position + Vector3(-sin(yaw), 0, -cos(yaw)) * ahead
		v.operator.position = Vector3(p.x, v.region.ground(p.x, p.z), p.z)
	if _env("DUMP", "") != "":
		var op: Vector3 = v.operator.position
		for d in [0.0, 3.0, 6.0]:
			var q := op + Vector3(0, 0, d)
			print("COVER ", d, " ", v.region.cover_at(q.x, q.z), " grass_here ", v.region._grass_here(q.x, q.z))
	if _env("DUMP", "") != "":
		for i in 150:
			await get_tree().process_frame
		var op2: Vector3 = v.operator.position
		for mi in v.find_children("*", "GeometryInstance3D", true, false):
			var gi := mi as GeometryInstance3D
			if not gi.visible or not gi.is_visible_in_tree():
				continue
			var ab: AABB = gi.get_aabb() if gi is VisualInstance3D else AABB()
			ab = gi.global_transform * ab
			if ab.has_point(Vector3(op2.x, ab.get_center().y, op2.z + 4.0)) and ab.position.y < op2.y + 2.0 and ab.end.y > op2.y - 3.0:
				var mat: Material = gi.material_override
				var mi3 := gi as MeshInstance3D
				if mat == null and mi3 and mi3.mesh and mi3.mesh.get_surface_count() > 0:
					mat = mi3.mesh.surface_get_material(0)
				var desc := ""
				if mat is ShaderMaterial and (mat as ShaderMaterial).shader:
					desc = (mat as ShaderMaterial).shader.code.substr(0, 160).replace("\n", " ")
				elif mat is StandardMaterial3D:
					desc = "std " + str((mat as StandardMaterial3D).albedo_color)
				print("UNDER ", gi.name, " ", ab.size, " ", (mi3.mesh.get_class() if mi3 and mi3.mesh else ""), " | ", desc)
		var cam3: Camera3D = v.region.get_viewport().get_camera_3d() if v.region.get_viewport() else null
		var cp: Vector3 = cam3.global_position if cam3 else op2
		print("CAM ", cp)
		for g2 in v.find_children("*", "GeometryInstance3D", true, false):
			var gg := g2 as GeometryInstance3D
			if not gg.is_visible_in_tree():
				continue
			var ab3: AABB = gg.global_transform * gg.get_aabb()
			if ab3.grow(1.0).has_point(cp) or (ab3.get_center().distance_to(cp) < 12.0 and ab3.size.length() < 200.0):
				if gg.name.begins_with("@MeshInstance3D@28"):
					var mm3 := (gg as MeshInstance3D).mesh
					var m0: Material = gg.material_override if gg.material_override else (mm3.surface_get_material(0) if mm3 and mm3.get_surface_count() > 0 else null)
					print("   mesh ", mm3.get_class() if mm3 else "", " mat ", (m0 as StandardMaterial3D).albedo_color if m0 is StandardMaterial3D else m0, " pos ", gg.global_position, " meta ", gg.get_meta_list(), " idx ", gg.get_index())
				print("NEAR ", gg.get_class(), " ", gg.name, " ", ab3.size, " parent ", gg.get_parent().name, " script ", (gg.get_parent().get_script().resource_path if gg.get_parent().get_script() else "-"))
		for vi in v.find_children("*", "VisualInstance3D", true, false):
			if vi is GeometryInstance3D:
				continue
			var ab2: AABB = (vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb()
			if ab2.grow(2.0).has_point(Vector3(op2.x, op2.y + 0.5, op2.z)):
				var par: Node = vi.get_parent()
				print("UNDER-OTHER ", vi.get_class(), " ", vi.name, " ", ab2.size, " at ", par.get_path(), " script ", (par.get_script().resource_path if par.get_script() else "-"), " pos ", (vi as Node3D).global_position, " op ", op2)
				if vi is OmniLight3D:
					print("   energy ", (vi as OmniLight3D).light_energy, " range ", (vi as OmniLight3D).omni_range, " atten ", (vi as OmniLight3D).omni_attenuation, " col ", (vi as OmniLight3D).light_color)
		get_tree().quit(0)
		return
	for hn in _env("HIDE", "").split(",", false):
		for nd in v.find_children(hn + "*", "Node3D", true, false):
			(nd as Node3D).visible = false
			print("HID ", nd.name)
	v.operator.cam_yaw = yaw
	v.operator.cam_pitch = deg_to_rad(float(_env("PITCH", "-5")))
	v.operator.heading = yaw + PI
	for i in int(_env("FRAMES", "120")):
		await get_tree().process_frame
	# FLOWER=1: stand the operator beside the wildflowers' nearest drift, facing it
	if _env("FLOWER", "") != "":
		for gf in v.find_children("GrassField", "", true, false):
			if gf.flower_field and gf.flower_field.multimesh.instance_count > 0:
				var mm = gf.flower_field.multimesh
				var best := Vector3.ZERO
				var bd := INF
				for k in mm.instance_count:
					var o: Vector3 = mm.get_instance_transform(k).origin
					var dd := o.distance_to(v.operator.position)
					if dd > 6.0 and dd < bd:
						bd = dd
						best = o
				var back: Vector3 = (v.operator.position - best)
				back.y = 0
				back = back.normalized() * 6.0
				var stand: Vector3 = best + back
				v.operator.position = Vector3(stand.x, v.region.ground(stand.x, stand.z), stand.z)
				var yaw2 := atan2(back.x, back.z)
				v.operator.cam_yaw = yaw2
				v.operator.heading = yaw2 + PI
				print("FLOWER at ", best, " from ", bd)
		for i in 90:
			await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	for gf in v.find_children("GrassField", "", true, false):
		print("GRASS lush ", gf.lush, " flowers ", gf.flowers.size(), " drawn ", gf.flowers_drawn, " blades ", gf.multimesh.instance_count)
	get_viewport().get_texture().get_image().save_png(_env("OUT", "/tmp/look.png"))
	print("wrote ", _env("OUT", "/tmp/look.png"))
	get_tree().quit(0)
