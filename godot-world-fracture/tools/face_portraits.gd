extends Node
## The heritage picker's portraits (scripts/character/heritage.gd, the creator's HERITAGE step): every named face in
## data/character.json, head and shoulders under the creator's studio light, saved as textures/ui/faces/<id>.jpg
## (240 x 300). Re-run when the faces or heads change:
##   xvfb-run godot --resolution 480x600 --path godot-world-fracture res://tools/face_portraits.tscn
const Catalog := preload("res://scripts/character/catalog.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const Wardrobe := preload("res://scripts/character/wardrobe.gd")

func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 600)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.085, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.64, 0.7)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.94, 0.86)
	key.light_energy = 2.0
	key.rotation = Vector3(deg_to_rad(-30), deg_to_rad(-30), 0)
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.6, 0.85, 1.0)
	rim.light_energy = 1.6
	rim.rotation = Vector3(deg_to_rad(-15), deg_to_rad(150), 0)
	world.add_child(rim)
	var rig := Rig.new()
	rig.hair_shells = 4
	world.add_child(rig)
	var cam := Camera3D.new()
	cam.fov = 24
	world.add_child(cam)
	cam.current = true
	for body in ["male", "female"]:
		for f: Dictionary in Catalog.faces(body):
			var look := Store.apply_face(Store.clean({ "frame": "cipher", "body": body }), String(f.id))
			rig.build(Wardrobe.civ(look))
			rig.rotation.y = -0.25
			for i in 12:
				await get_tree().process_frame
			var hp: Vector3 = rig.head_world()
			# head_world() is the head's base: the face is a hand above it
			cam.position = hp + Vector3(0, 0.12, 0.9)
			cam.look_at(hp + Vector3(0, 0.1, 0))
			for i in 4:
				await get_tree().process_frame
			var img := vp.get_texture().get_image()
			img.resize(240, 300, Image.INTERPOLATE_LANCZOS)
			img.save_jpg("res://textures/ui/faces/%s.jpg" % String(f.id), 0.86)
			print("portrait ", f.id)
	get_tree().quit(0)
