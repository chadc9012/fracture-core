extends Node
## look-dev for the Jan 2 videos work: the garage's WHEELS tab (swoop + rim carousel), and a street barrier shot up
## (chunks, marks, the shrunken cover). Writes PNGs to the folder in the first user arg.
const GarageView := preload("res://scripts/garage/garage_view.gd")
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
var out := "/tmp"

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	var g = GarageView.new()
	g.size = Vector2(1280, 720)
	add_child(g)
	for i in 3:
		await get_tree().process_frame
	g.group = "WHEELS"
	g._set_focus("WHEELS")
	g._refresh()
	var last: Dictionary = g._rims[3] if g._rims.size() > 3 else g._rims[0]
	g.order.add(g.state, String(last.id))
	g._apply_preview()
	for i in 100:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/garage_wheels.png")
	g.queue_free()
	await get_tree().process_frame
	# the barrier
	var w := Node3D.new()
	add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.68)
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.66)
	env.environment.ambient_light_energy = 0.8
	w.add_child(env)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.28, 0.28, 0.3)
	ground.material_override = gm
	w.add_child(ground)
	var p := Player.new()
	add_child(p)
	p.bounds = Rect2(-200, -200, 400, 400)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var boxes: Array[AABB] = []
	p.obstacles = boxes
	var gp := Gunplay.new()
	add_child(gp)
	await get_tree().process_frame
	gp.setup(p, p.obstacles)
	var covers := []
	for k in 2:
		var crate := k == 1
		var size := Vector3(1.2, 1.05, 1.2) if crate else Vector3(0.65, 0.95, 2.6)
		var at := Vector3(-1.4 + k * 2.6, 0, 0)
		var node := Node3D.new()
		node.position = at
		w.add_child(node)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.42, 0.3, 0.18) if crate else Color(0.5, 0.5, 0.48)
		mi.material_override = m
		mi.position.y = size.y * 0.5
		node.add_child(mi)
		var box := AABB(at - Vector3(size.x * 0.5, 0, size.z * 0.5), size)
		p.obstacles.append(box)
		var t = gp.add_cover(box, node, 90.0 if crate else 220.0, p.obstacles.size() - 1, m.albedo_color, "wood" if crate else "concrete")
		t.set_meta("bands", [[size.y * 0.5, 0.1, Color(0.3, 0.2, 0.12)]] if crate else [[size.y * 0.72, 0.12, Color(0.95, 0.7, 0.1)]])
		covers.append(t)
	# the barrier: rounds walked along its near face and into its foot; the crate: a few rounds
	var bar = covers[0]
	for k in 7:
		var hit := Vector3(-1.4 + 0.325, 0.15 + (k % 3) * 0.3, -1.0 + k * 0.12)
		gp._mark(bar, hit, Vector3(1, 0, 0))
		gp.material_hit("concrete", hit, Vector3(1, 0, 0), Color(0.5, 0.5, 0.48))
		gp.fracture_hit(bar, hit, 26.0, 0.55, Vector3(-1, 0, 0))
	var cr = covers[1]
	for k in 5:
		var hit := Vector3(1.2 - 0.6, 0.35 + k * 0.12, -0.3 + k * 0.15)
		gp._mark(cr, hit, Vector3(-1, 0, 0))
		gp.material_hit("wood", hit, Vector3(-1, 0, 0), Color(0.42, 0.3, 0.18))
		gp.fracture_hit(cr, hit, 14.0, 0.55, Vector3(1, 0, 0))
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(0.0, 1.6, 3.6)
	cam.look_at(Vector3(-0.2, 0.5, -0.3))
	cam.current = true
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/cover_break.png")
	get_tree().quit()
