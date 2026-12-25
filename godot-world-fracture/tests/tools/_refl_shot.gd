extends Node3D
## Look-dev for the planar reflections (planar_reflection.gd): the owner's sea material on a water plane with a pier,
## coloured posts and a palm-ish column on it, a wall mirror on a back wall with a figure in front, under a sky; render on
## the desktop renderer (OUT=, MIRROR=1 frames the mirror). Not a test.
const PR := preload("res://scripts/vfx/planar_reflection.gd")
var _n := 0
func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	pm.subdivide_width = 64
	pm.subdivide_depth = 64
	sea.mesh = pm
	sea.material_override = preload("res://scripts/world/coast_water.gd").material("azure-isles")
	add_child(sea)
	var bed := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(200, 200)
	bed.mesh = bm
	bed.position.y = -3.0
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.9, 0.85, 0.7)
	bed.material_override = sand
	add_child(bed)
	PR.water(sea)
	for i in 6:
		var post := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.2, 6.0 + i, 1.2)
		post.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.from_hsv(i / 6.0, 0.8, 0.95)
		post.material_override = m
		post.position = Vector3(-12 + i * 5, (6.0 + i) * 0.5 - 2.0, -25)
		add_child(post)
	# the mirror room off to the side
	var wall := MeshInstance3D.new()
	var wbm := BoxMesh.new()
	wbm.size = Vector3(8, 4, 0.3)
	wall.mesh = wbm
	wall.position = Vector3(40, 2, -6.2)
	add_child(wall)
	var floor_m := MeshInstance3D.new()
	var fbm := BoxMesh.new()
	fbm.size = Vector3(10, 0.2, 10)
	floor_m.mesh = fbm
	floor_m.position = Vector3(40, 0.2, -2)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.5, 0.35, 0.25)
	floor_m.material_override = fmat
	add_child(floor_m)
	PR.mirror(self, Vector3(40, 2.0, -6.0), Vector3(3, 2.4, 0.05), Vector3(0, 0, 1), 12.0)
	var fig := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	fig.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.9, 0.2, 0.15)
	fig.material_override = fm
	fig.position = Vector3(40.8, 1.3, -3.5)
	add_child(fig)
	var cam := Camera3D.new()
	add_child(cam)
	if OS.get_environment("MIRROR") != "":
		cam.look_at_from_position(Vector3(39.2, 1.7, 0.5), Vector3(40, 1.7, -6), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(0, 3, 12), Vector3(0, 0.5, -20), Vector3.UP)
	cam.current = true
func _process(_d: float) -> void:
	_n += 1
	if _n == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		print("wrote ", OS.get_environment("OUT"))
		get_tree().quit()
