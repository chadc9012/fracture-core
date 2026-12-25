extends Node3D
## Look-dev for the owner's Operator armour shader (shaders/operator_armor_compat.gdshader): the same operator twice in
## daylight — left the body's old material (two-sided Meshy StandardMaterial), right the armour shader. Not a test.
##   OUT=/tmp/a.png [FRAME=cipher] [BODY=male] [ARMOUR=<set>] xvfb-run godot --rendering-driver opengl3 --resolution 1170x540 --path . res://tests/tools/_armor_shot.tscn
const Rig := preload("res://scripts/character/character_rig.gd")
const Store := preload("res://scripts/character/character_store.gd")
var n := 0
func _ready():
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.28, 0.42, 0.62)
	ps.sky_horizon_color = Color(0.66, 0.72, 0.8)
	sky.sky_material = ps
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.55
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.95
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 150, 0)
	sun.light_energy = 2.2
	sun.light_color = Color("#FFF2DC")
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.3, 0.31)
	gm.roughness = 0.85
	g.material_override = gm
	add_child(g)
	var look := Store.default_look()
	if OS.get_environment("FRAME") != "": look.frame = OS.get_environment("FRAME")
	if OS.get_environment("BODY") != "": look.body = OS.get_environment("BODY")
	if OS.get_environment("ARMOUR") != "": look.armour_set = OS.get_environment("ARMOUR")
	for k in 2:
		var r: Node3D = Rig.new()
		add_child(r)
		r.build(look, false)
		r.position = Vector3(-0.55 + k * 1.1, 0, 0)
		r.rotation.y = PI + 0.45
		if k == 0:
			for mi in r._body_meshes:
				for si in (mi as MeshInstance3D).mesh.get_surface_count():
					(mi as MeshInstance3D).set_surface_override_material(si, Rig._two_sided((mi as MeshInstance3D).mesh.surface_get_material(si)))
	var cam := Camera3D.new()
	cam.fov = 34
	add_child(cam)
	cam.position = Vector3(0, 1.15, -3.6)
	cam.look_at(Vector3(0, 1.0, 0))
func _process(_d):
	n += 1
	if n == 15:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
