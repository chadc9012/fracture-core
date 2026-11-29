extends Node
## look-dev: every face a body can wear (catalog faces) or every person of a roster, one portrait each, saved as
## OUT_<n>.png for a contact sheet: OUT=dir/prefix [BODY=male|female] [ROSTER=nexus|neon|…] [OUTFIT=id] [FROM=i] [N=count]
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const NpcStreet := preload("res://scripts/npc/npc_street.gd")
const People := preload("res://scripts/npc/people.gd")
func _ready() -> void:
	var w := Node3D.new()
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.36, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.85)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env; w.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 20, 0); sun.light_energy = 1.3; w.add_child(sun)
	var looks: Array = []
	var names: Array = []
	if OS.has_environment("ROSTER"):
		for p: Dictionary in People.roster(OS.get_environment("ROSTER")):
			looks.append(NpcStreet.look_for(p))
			names.append(String(p.id))
	else:
		var body := OS.get_environment("BODY") if OS.has_environment("BODY") else "female"
		for f: Dictionary in Catalog.faces(body):
			var lk := Store.clean({"frame": "cipher", "body": body, "face": String(f.id), "outfit": OS.get_environment("OUTFIT")}, true)
			looks.append(lk)
			names.append(String(f.id))
	var from := int(OS.get_environment("FROM")) if OS.has_environment("FROM") else 0
	var n := int(OS.get_environment("N")) if OS.has_environment("N") else looks.size()
	var ms: Array = []
	for i in range(from, mini(from + n, looks.size())):
		var m: Node3D = Player.new()
		w.add_child(m)
		m.position = Vector3((i - from) * 3.0, 0, 0)
		m.civilian = true
		m.build(looks[i])
		m.cam_yaw = PI
		ms.append([m, names[i]])
		for hide in ["Neck", "Head"]:      # [HIDE=Neck,Head]: look-dev without a part
			if OS.get_environment("HIDE").contains(hide):
				for h in m.find_children(hide, "MeshInstance3D", true, false):
					(h as Node3D).visible = false
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 30
	for k in 16:
		for e in ms:
			(e[0] as Node3D).call("step", 0.05, Vector2.ZERO, Vector2.ZERO, false, false)
		await get_tree().process_frame
	for e in ms:
		var m: Node3D = e[0]
		var head := 1.5
		var hm := m.find_children("Head", "MeshInstance3D", true, false)
		if hm.size():
			head = (hm[0] as Node3D).global_transform.origin.y
			var ab: AABB = (hm[0] as MeshInstance3D).get_aabb()
			head = ((hm[0] as Node3D).global_transform * ab.get_center()).y
		cam.position = m.position + Vector3(0, head - 0.05, 1.3)
		cam.look_at(m.position + Vector3(0, head - 0.12, 0))
		if OS.has_environment("FULL"):      # [FULL=1]: the whole body
			cam.position = m.position + Vector3(0, 1.0, 4.2)
			cam.look_at(m.position + Vector3(0, 0.9, 0))
		for k in 3:
			for e2 in ms:
				(e2[0] as Node3D).call("step", 0.05, Vector2.ZERO, Vector2.ZERO, false, false)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), e[1]])
	get_tree().quit()
