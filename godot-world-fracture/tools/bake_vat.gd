extends Node
## Vertex animation textures for the far crowd (owner, Jan 1: "Vertex Animation texture"). For each of the street's Meshy
## people (catalog.gd PEOPLE) the walk clip is stepped through FRAMES poses; at each, every vertex of every surface is
## skinned on the CPU (bone global pose x bind pose, by its weights) into the model's own space, and written to a texture:
## one texel per vertex per frame (RGB = position inside the walk's bounding box, 8 bits an axis: ~8 mm on a person —
## the crowd is only drawn far off). Saved, uncompressed, as models/vat/<id>.res (a VatCrowd resource: the static mesh
## whose materials carry each surface's offset into the texture, the texture, the box, the frame count and the clip length)
## for shaders/crowd_vat.gdshader to play back with no skeleton, animation player or script per person.
##   godot --headless --path . res://tools/bake_vat.tscn        (a scene, so the project's autoloads exist)

const FRAMES := 24
const WIDTH := 1024
const Catalog := preload("res://scripts/character/catalog.gd")

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://models/vat"))
	var ids: Array = []
	for body in ["male", "female"]:
		for id in Catalog.PEOPLE[body]:
			ids.append(String(id))
	var made := 0
	for id in ids:
		if bake(id):
			made += 1
	print("VAT baked %d of %d" % [made, ids.size()])
	get_tree().quit()

## the skinned positions of every vertex of `mi`'s surface `si`, in `root`'s space, at the pose the skeleton holds now
static func _skinned(mi: MeshInstance3D, si: int, root: Node3D) -> PackedVector3Array:
	var arr := mi.mesh.surface_get_arrays(si)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	out.resize(verts.size())
	var to_root := root.global_transform.affine_inverse()
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var skin := mi.skin
	if sk == null or skin == null or arr[Mesh.ARRAY_BONES] == null:
		var xf := to_root * mi.global_transform
		for i in verts.size():
			out[i] = xf * verts[i]
		return out
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)          # 4 or 8 influences a vertex
	# each bind's skinning matrix: the bone's global pose (skeleton space) x the bind pose
	var mats: Array[Transform3D] = []
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		if bone < 0:
			bone = sk.find_bone(skin.get_bind_name(b))
		mats.append(sk.get_bone_global_pose(maxi(bone, 0)) * skin.get_bind_pose(b))
	var sk_to_root := to_root * sk.global_transform
	for i in verts.size():
		var v := verts[i]
		var acc := Vector3.ZERO
		var wsum := 0.0
		for k in per:
			var w := weights[i * per + k]
			if w <= 0.0:
				continue
			acc += (mats[bones[i * per + k]] * v) * w
			wsum += w
		out[i] = sk_to_root * (acc / wsum if wsum > 0.0 else v)
	return out

func bake(id: String) -> bool:
	# the crowd's decimated copy (tools/make_crowd_lod.py, ~3k triangles, rig and walk kept) when there is one; the
	# materials always come from the full model
	var full := Catalog.model_path(id)
	var path := "res://models/vat/src/%s.glb" % id
	if not ResourceLoader.exists(path):
		path = full
	if not ResourceLoader.exists(path):
		return false
	var full_mats: Array = []
	var fr := (load(full) as PackedScene).instantiate() as Node3D
	for fm: MeshInstance3D in fr.find_children("*", "MeshInstance3D", true, false):
		for si in fm.mesh.get_surface_count():
			full_mats.append(fm.get_active_material(si))
	fr.free()
	var root := (load(path) as PackedScene).instantiate() as Node3D
	add_child(root)
	var ap := root.find_children("*", "AnimationPlayer", true, false)
	if ap.is_empty():
		root.queue_free()
		return false
	var anim := ap[0] as AnimationPlayer
	var clip := ""
	for n in anim.get_animation_list():
		if String(n).to_lower().contains("walk"):
			clip = String(n)
			break
	if clip == "":
		root.queue_free()
		return false
	var length := anim.get_animation(clip).length
	var meshes: Array = root.find_children("*", "MeshInstance3D", true, false)
	# the surfaces, each with its base index into the texture's vertex numbering
	var surfs: Array = []     # [mi, si, base, count]
	var total := 0
	for mi: MeshInstance3D in meshes:
		for si in mi.mesh.get_surface_count():
			var n := (mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			surfs.append([mi, si, total, n])
			total += n
	var rows := ceili(float(total) / WIDTH)
	# pose by pose
	anim.play(clip)
	var poses: Array = []      # FRAMES x PackedVector3Array (all surfaces in order)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for f in FRAMES:
		anim.seek(length * float(f) / FRAMES, true)
		var all := PackedVector3Array()
		for s in surfs:
			all.append_array(_skinned(s[0], s[1], root))
		for v in all:
			lo = lo.min(v)
			hi = hi.max(v)
		poses.append(all)
	var size := (hi - lo).max(Vector3.ONE * 0.001)
	var img := Image.create(WIDTH, rows * FRAMES, false, Image.FORMAT_RGB8)
	for f in FRAMES:
		var all: PackedVector3Array = poses[f]
		for i in all.size():
			var q: Vector3 = (all[i] - lo) / size
			img.set_pixel(i % WIDTH, f * rows + i / WIDTH, Color(q.x, q.y, q.z))
	var tex := ImageTexture.create_from_image(img)
	# the static mesh: the same surfaces without their bones, each with a crowd material pointing at its base
	var out := ArrayMesh.new()
	var sh: Shader = load("res://shaders/crowd_vat.gdshader")
	for s in surfs:
		var mi: MeshInstance3D = s[0]
		var arr := mi.mesh.surface_get_arrays(s[1])
		arr[Mesh.ARRAY_BONES] = null
		arr[Mesh.ARRAY_WEIGHTS] = null
		arr[Mesh.ARRAY_VERTEX] = poses[0].slice(s[2], s[2] + s[3])
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var src := mi.get_active_material(s[1]) as StandardMaterial3D
		var k := surfs.find(s)
		if k < full_mats.size() and full_mats[k] is StandardMaterial3D:
			src = full_mats[k]
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("vat", tex)
		m.set_shader_parameter("base", int(s[2]))
		m.set_shader_parameter("width", WIDTH)
		m.set_shader_parameter("rows", rows)
		m.set_shader_parameter("frames", FRAMES)
		m.set_shader_parameter("box_min", lo)
		m.set_shader_parameter("box_size", size)
		m.set_shader_parameter("clip_len", length)
		if src:
			m.set_shader_parameter("albedo_tex", src.albedo_texture)
			m.set_shader_parameter("albedo", src.albedo_color)
		out.surface_set_material(out.get_surface_count() - 1, m)
	var res := {"mesh": out, "frames": FRAMES, "clip_len": length, "verts": total, "box_min": lo, "box_size": size}
	var save_path := "res://models/vat/%s.res" % id
	ResourceSaver.save(out, save_path, ResourceSaver.FLAG_COMPRESS)
	print("VAT %s: %d verts, %d surfaces, %dx%d texture, walk %.2f s, box %s" % [id, total, surfs.size(), WIDTH, rows * FRAMES, length, size])
	root.queue_free()
	return res.mesh != null
