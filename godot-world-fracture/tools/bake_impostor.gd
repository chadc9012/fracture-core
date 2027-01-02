extends SceneTree
## Bakes a tree's angle impostor (Jan 1 2027, the optimisation reel "GTA6 trees are fake": far forests are flat cut-outs
## that show the right side of the tree from wherever you look). Eight views of the full Meshy tree, 45 degrees apart,
## into one 4x2 atlas (models/foliage/<kind>-impostor.png) plus <kind>-impostor.json: the billboard's size in tree
## heights and the silhouette (band profile) of every view together, so the billboard mesh is cut to the leaf shape.
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --script res://tools/bake_impostor.gd -- conifer broadleaf birch
const CELL := 512
const VIEWS := 8
const BANDS := 16

func _initialize() -> void:
	var kinds: PackedStringArray = OS.get_cmdline_user_args()
	for kind in kinds:
		await _bake(kind)
	quit()

func _bake(kind: String) -> void:
	var scene := load("res://models/foliage/%s.glb" % kind) as PackedScene
	var tree := scene.instantiate() as Node3D
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(tree)
	# fit: foot at y = 0, centred in x / z, 1 unit tall (the same fit Flora.glb_mesh makes)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var par := mi.get_parent()
		while par and par != tree:
			xf = (par as Node3D).transform * xf
			par = par.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k := 1.0 / box.size.y
	tree.scale = Vector3.ONE * k
	tree.position = Vector3(-(box.position.x + box.size.x * 0.5) * k, -box.position.y * k, -(box.position.z + box.size.z * 0.5) * k)
	var wide := maxf(box.size.x, box.size.z) * k
	var side := maxf(1.0, wide) * 1.04
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = side
	cam.position = Vector3(0, side * 0.5 - side * 0.02, 5.0)
	vp.add_child(cam)
	cam.make_current()
	var atlas := Image.create(CELL * 4, CELL * 2, false, Image.FORMAT_RGBA8)
	for v in VIEWS:
		pivot.rotation.y = deg_to_rad(45.0 * v)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		atlas.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((v % 4) * CELL, (v / 4) * CELL))
	atlas.save_png("res://models/foliage/%s-impostor.png" % kind)
	var meta := { "side": side, "views": VIEWS, "cell": CELL, "y0": -0.02 * side, "bands": BANDS }
	var f := FileAccess.open("res://models/foliage/%s-impostor.json" % kind, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta))
	f.close()
	print("baked ", kind, " side ", side)
	vp.queue_free()
