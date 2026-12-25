extends Node3D
## Look-dev for the window rooms (interior_rooms.gdshaderinc): a Nexus building with the street's facade material and the
## standalone interior_mapping.gdshader on two quads (modern / sci-fi tech bay), from a fixed camera. Not a test.
##   NIGHT=1 OUT=/tmp/r.png xvfb-run godot --rendering-driver opengl3 --resolution 1170x540 --path . res://tests/tools/_rooms_shot.tscn
const Street := preload("res://scripts/city/street_slice.gd")
var n := 0
func _ready():
	var night := OS.get_environment("NIGHT") == "1"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.25, 0.45, 0.8) if not night else Color(0.01, 0.015, 0.04)
	ps.sky_horizon_color = Color(0.75, 0.8, 0.85) if not night else Color(0.05, 0.05, 0.1)
	ps.ground_horizon_color = ps.sky_horizon_color
	sky.sky_material = ps
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0 if not night else 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.2
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	sun.light_energy = 1.4 if not night else 0.05
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.25, 0.25, 0.26)
	g.material_override = gm
	add_child(g)
	var b: Node3D = load("res://models/buildings/" + (OS.get_environment("BLDG") if OS.get_environment("BLDG") != "" else "city-limestone-mid.glb")).instantiate()
	add_child(b)
	var aabb := AABB()
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()) if aabb.size != Vector3.ZERO else (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
	var sc := 28.0 / maxf(aabb.size.y, 0.01)
	b.scale = Vector3.ONE * sc
	b.position = Vector3(-aabb.get_center().x * sc, -aabb.position.y * sc, -aabb.get_center().z * sc)
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for si in m3.mesh.get_surface_count():
			var src := m3.get_active_material(si) as StandardMaterial3D
			if src and src.albedo_texture:
				var m: ShaderMaterial = Street._night_facade_material(src)
				m.set_shader_parameter("night", 1.0 if night else 0.0)
				m3.set_surface_override_material(si, m)
	for k in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(10, 14)
		q.mesh = qm
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/interior_mapping.gdshader")
		m.set_shader_parameter("room_atlas", load("res://textures/interior_atlas.png"))
		m.set_shader_parameter("room_mask", load("res://textures/interior_atlas_mask.png"))
		m.set_shader_parameter("cols", 3.0)
		m.set_shader_parameter("rows", 4.0)
		m.set_shader_parameter("quad_size", Vector2(10, 14))
		m.set_shader_parameter("scifi", float(k))
		m.set_shader_parameter("night", 1.0 if night else 0.0)
		m.set_shader_parameter("seed", 3.0 + k)
		q.material_override = m
		add_child(q)
		q.position = Vector3(-22.0 + k * 44.0, 7.0, 12.0)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	var size: Vector3 = aabb.size * sc
	cam.position = Vector3(-9.0, 6.0, size.z * 0.5 + 30.0)
	cam.look_at(Vector3(0, 11.0, 0))
func _process(_d):
	n += 1
	if n == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
