extends Node3D
## Look-dev for the far crowd's vertex-animation walkers (tools/bake_vat.gd, shaders/crowd_vat.gdshader): the eight
## baked people, four each, in a MultiMesh with their own stride phase. Not a test.
var n := 0
func _ready():
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.7)
	e.ambient_light_color = Color(0.7, 0.72, 0.75)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.light_energy = 1.8
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	g.mesh = pm
	add_child(g)
	var ids := ["civ-tee", "people-beige-suit", "people-hoodie-backpack", "people-grey-suit", "civ-business", "people-crop-jeans", "people-sundress", "people-leather-jacket"]
	for k in ids.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var src: ArrayMesh = load("res://models/vat/%s.res" % ids[k])
		if OS.get_environment("WALK") == "1":
			var mesh := src.duplicate() as ArrayMesh
			var m := (src.surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
			m.set_shader_parameter("walking", 1.0)
			m.set_shader_parameter("span", Vector2(-30.0, 30.0))
			mesh.surface_set_material(0, m)
			src = mesh
		mm.mesh = src
		mm.instance_count = 2
		for i in 2:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 if i == 0 else -PI * 0.5), Vector3(-7.0 + k * 2.0, 0, i * 3.0)))
			mm.set_instance_custom_data(i, Color(float(k * 2 + i) * 0.13, 1.0, 1.3, 0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.position = Vector3(0, 2.0, 14)
	cam.look_at(Vector3(0, 0.9, 1.5))
func _process(_d):
	n += 1
	if n == 20:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
