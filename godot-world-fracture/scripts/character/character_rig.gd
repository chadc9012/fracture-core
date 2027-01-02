extends Node3D
## An operator built from a look (character_store.gd): the frame's body for the chosen type, the cut head skinned onto the body's
## skeleton (sculpted, retinted, marked and bearded by its generated skin shader), the hairstyle and gear riding the Head bone,
## and the body's idle playing. Rebuild by calling build() again.

const Catalog := preload("res://scripts/character/catalog.gd")
const ContactShadow := preload("res://scripts/vfx/contact_shadow.gd")
const FaceMorphs := preload("res://scripts/character/face_morphs.gd")
const SkinShader := preload("res://scripts/character/skin_shader.gd")
const Outfits := preload("res://scripts/character/outfits.gd")
const HairBuilder := preload("res://scripts/character/hair_builder.gd")
const StandIdle := preload("res://scripts/character/stand_idle.gd")
const WorkIdle := preload("res://scripts/character/work_idle.gd")
const ActionLayer := preload("res://scripts/character/action_layer.gd")
const CombatClips := preload("res://scripts/character/combat_clips.gd")

var look: Dictionary = {}
var body_root: Node3D
var skeleton: Skeleton3D
var head_mesh: MeshInstance3D
var hair_mesh: MeshInstance3D
var mh_head := false            # the head is a MakeHuman one (scripts/mh_head.py): its own eyes, brows and lashes
## loose-strand shells over a built hairstyle (hair_shell_material): set before build() where the camera is close
## (character_creator.gd, title.gd, tools/face_portraits.gd); 0 in the crowds, where it would only cost
var hair_shells := 0
var _body_meshes: Array = []
## a Meshy armour body (catalog.gd armour_body): its own clothes in its own texture, no painted outfit
var real_body := false
var anim: AnimationPlayer
## the combat animation layer over the clips (action_layer.gd): swings, dodges, reloads, hits, deaths, the guard
var action: Node
## where the head sits on this body (body skeleton space), for framing a camera
var head_point := Vector3(0, 1.6, 0)

## nobody fills the screen (owner, Nov 11 — an NPC standing where the camera was showed only a face across the whole
## view): a person the camera is inside, or right against, is hidden until it is clear; the clothing store's turntable
## and the creator stand far enough off never to trip it
var _cam_hidden := false
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var d := cam.global_position - global_position
	var flat := Vector2(d.x, d.z).length()
	var inside := flat < 0.45 * maxf(scale.x, 0.01) and d.y > -0.3 and d.y < 2.2 * maxf(scale.y, 0.01)
	if inside != _cam_hidden:
		_cam_hidden = inside
		for c in get_children():
			if c is Node3D:
				(c as Node3D).visible = not inside
var _head_bone := -1

## the head bone's world position as it animates (for a camera that follows the face)
func head_world() -> Vector3:
	if skeleton and _head_bone >= 0:
		return skeleton.global_transform * skeleton.get_bone_global_pose(_head_bone).origin
	return global_transform * head_point

static func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f:
			return f
	return null

static func _bone(sk: Skeleton3D, suffix: String) -> int:
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if nm.ends_with(suffix) and not (suffix == "Head" and nm.contains("HeadTop")):
			return i
	return -1

func build(new_look: Dictionary, animate := true) -> void:
	look = new_look
	for c in get_children():
		c.free()
	mh_head = false
	hair_mesh = null
	neck_mesh = null
	var hero := Catalog.hero_model(look)
	var armour := String(look.get("armour_set", ""))
	var ps: PackedScene = load(hero if hero != "" else Catalog.body_path(look.frame, look.body, bool(look.get("civ", false)), armour))
	body_root = ps.instantiate()
	add_child(body_root)
	# the soft dark patch where they meet the ground (vfx/contact_shadow.gd): the phone has no ambient occlusion
	if not bool(look.get("no_contact", false)):
		ContactShadow.person(self)
	skeleton = _find(body_root, "Skeleton3D")
	anim = _find(body_root, "AnimationPlayer")
	_body_meshes = body_root.find_children("*", "MeshInstance3D", true, false)   # the body itself, before the head and hair join
	# Destiny-style modular armour (armour_parts.gd): each slot's piece from the set it shows, on this one skeleton
	helmet_on = false
	if skeleton and hero == "" and look.get("armour_parts") is Dictionary:
		_assemble_armour(look.armour_parts)
	if not bool(look.get("civ", false)):
		for mi: MeshInstance3D in _body_meshes:
			for si in mi.mesh.get_surface_count():
				var src := mi.get_active_material(si)
				var am := _armor_material(src)
				mi.set_surface_override_material(si, am if am else _two_sided(src))
	if anim and skeleton and anim.has_animation("idle"):
		StandIdle.install(anim, skeleton)
		WorkIdle.install(anim, skeleton)
	# a coat's tails and any loose chain sway in the wind and trail the body (owner, Dec 25)
	if skeleton:
		preload("res://scripts/character/cloth_sway.gd").attach(skeleton)
	_body_key = hero if hero != "" else Catalog.body_path(look.frame, look.body, bool(look.get("civ", false)), armour)
	if anim and animate and anim.has_animation("idle"):
		anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		anim.play("idle")
	if not skeleton:
		return
	action = ActionLayer.new()
	action.name = "ActionLayer"
	skeleton.add_child(action)
	var hb := _bone(skeleton, "Head")
	_head_bone = hb
	if hb >= 0:
		head_point = skeleton.get_bone_global_rest(hb).origin
	if hero != "":
		return    # a whole Meshy character: its own face, hair and clothes
	real_body = Catalog.is_real_body(ps.resource_path)
	var before := skeleton.get_children()
	_attach_head(hb)
	if helmet_on:
		# the helmet covers the face: the operator's head and what sits on it (hair, hats, glasses) are hidden, the neck stays
		# the neck stays, in the dark undersuit a helmet's wearer has under it
		var under := StandardMaterial3D.new()
		under.albedo_color = Color(0.07, 0.075, 0.085)
		under.roughness = 0.85
		if skeleton.find_children("NeckTube", "MeshInstance3D", true, false).is_empty():
			_real_neck(hb)      # a MakeHuman head brings its own neck, hidden with it: the helmet still needs one under it
		for c in skeleton.get_children():
			if c in before or c.name == "HelmetMount":
				continue
			if c == head_mesh or (c is BoneAttachment3D and (c as BoneAttachment3D).bone_idx == hb):
				(c as Node3D).visible = false
			elif c is BoneAttachment3D:
				for m in c.find_children("NeckTube", "MeshInstance3D", true, false):
					(m as MeshInstance3D).material_override = under
					(m as MeshInstance3D).scale = Vector3(1.35, 1.0, 1.35)     # the undersuit's collar, fuller than a bare neck
	if real_body:
		# the armour body's bare skin (neck, hands) turned to the face's tone, unless the armour covers the hands: there
		# the tint would learn the gloves as skin
		if not Catalog.armour_covers_skin(armour, ps.resource_path):
			_tint_real_skin()
	elif bool(look.get("civ", false)) and String(look.get("body", "")) != "robot":
		dress(String(look.get("outfit", "")))

## Modular armour: the base body keeps the regions its set supplies; each other set's body (or a helmet character) gives
## its regions as a cut piece bound onto this skeleton with its own binds turned into this skeleton's bone frames
const ArmourParts := preload("res://scripts/character/armour_parts.gd")
var helmet_on := false
var armour_pieces: Array = []      # the cut pieces added (tests)

func _assemble_armour(looks: Dictionary) -> void:
	armour_pieces.clear()
	var body := String(look.get("body", "male"))
	var base := ArmourParts.base_set(looks)
	if base == "":
		return
	var plan := ArmourParts.plan(looks)
	var base_regions: Array = (plan.get(base, []) as Array).duplicate()
	if base_regions.size() < 3:
		base_regions.append("head")     # the collar scraps the Head bone carries stay with the base
		for mi: MeshInstance3D in _body_meshes:
			if mi.skin and mi.mesh:
				mi.mesh = ArmourParts.cut(mi.mesh, mi.skin, skeleton, base_regions)
	for s in plan:
		if s != base:
			_add_piece(Catalog.armour_body(String(s), body), plan[s])
	var hs := String(looks.get("helmet", ""))
	if hs != "" and ArmourParts.HELMETS.has(hs):
		helmet_on = _add_helmet(Catalog.model_path(String(ArmourParts.HELMETS[hs])))

## a helmet: the Head-bone region of a whole Meshy character, baked rigid into that character's head-bone space and
## carried on this body's Head bone (a helmet does not bend; the characters' own rigs differ in scale and bone names, and
## skinning their head onto this skeleton threw it to pieces)
const HELMET_H := 0.34     # m: a helmet's height, the size a donor's is fitted to when its rig is scaled oddly
func _add_helmet(path: String) -> bool:
	var hb := _bone(skeleton, "Head")
	if path == "" or not ResourceLoader.exists(path) or hb < 0:
		return false
	var root: Node = (load(path) as PackedScene).instantiate()
	var dsk: Skeleton3D = _find(root, "Skeleton3D")
	var out := ArrayMesh.new()
	var donor_rest := Transform3D.IDENTITY
	var donor_scale := 1.0
	var donor_neck := Vector3(INF, 0, 0)
	for src: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if src.skin == null or src.mesh == null:
			continue
		var head_bind := -1
		for i in src.skin.get_bind_count():
			var nm := String(src.skin.get_bind_name(i))
			if nm == "" and dsk:
				nm = dsk.get_bone_name(src.skin.get_bind_bone(i))
			if nm.ends_with("Head") and not nm.contains("Top"):
				head_bind = i
		if head_bind < 0:
			continue
		var bind: Transform3D = src.skin.get_bind_pose(head_bind)
		donor_rest = bind.affine_inverse()
		donor_scale = bind.basis.get_scale().x
		for i in src.skin.get_bind_count():
			if String(src.skin.get_bind_name(i)).ends_with("Neck"):
				donor_neck = bind * src.skin.get_bind_pose(i).affine_inverse().origin     # the neck joint in head space
		var cut := ArmourParts.cut(src.mesh, src.skin, dsk, ["head", "neck"], 3)
		for si in cut.get_surface_count():
			var arr := cut.surface_get_arrays(si)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			# only the vertices the helmet's triangles use, moved into the head bone's space
			var remap := {}
			var nv := PackedVector3Array()
			var nn := PackedVector3Array()
			var nuv := PackedVector2Array()
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var tang: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			var nt := PackedFloat32Array()
			var ni := PackedInt32Array()
			for k in idx:
				if not remap.has(k):
					remap[k] = nv.size()
					nv.append(bind * v[k])
					if not nrm.is_empty():
						nn.append((bind.basis * nrm[k]).normalized())
					if not uv.is_empty():
						nuv.append(uv[k])
					if not tang.is_empty():
						var tv := (bind.basis * Vector3(tang[k * 4], tang[k * 4 + 1], tang[k * 4 + 2])).normalized()
						nt.append_array([tv.x, tv.y, tv.z, tang[k * 4 + 3]])
				ni.append(remap[k])
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = nv
			na[Mesh.ARRAY_INDEX] = ni
			if not nn.is_empty():
				na[Mesh.ARRAY_NORMAL] = nn
			if not nuv.is_empty():
				na[Mesh.ARRAY_TEX_UV] = nuv
			if not nt.is_empty():
				na[Mesh.ARRAY_TANGENT] = nt
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			out.surface_set_material(out.get_surface_count() - 1, _two_sided(src.get_active_material(si) if src.mesh.get_surface_count() == cut.get_surface_count() else cut.surface_get_material(si)))
	root.free()
	if out.get_surface_count() == 0:
		return false
	var mi := MeshInstance3D.new()
	mi.name = "Helmet_" + path.get_file().get_basename()
	mi.mesh = out
	# the donor's head frame turned into this body's, and fitted to a helmet's size if the donor rig is scaled oddly
	var aabb := out.get_aabb()
	var k := 1.0 / maxf(donor_scale, 0.0001)      # the donor's head space may be in its rig's units (centimetres)
	if aabb.size.y * k > HELMET_H * 1.8 or aabb.size.y * k < HELMET_H * 0.45:
		k = HELMET_H / maxf(aabb.size.y, 0.0001)
	var turn := skeleton.get_bone_global_rest(hb).basis.orthonormalized().inverse() * donor_rest.basis.orthonormalized()
	var basis := turn.scaled_local(Vector3.ONE * k)
	# seated by the neck: the donor's neck joint put on this body's, so the helmet meets the collar whatever the two rigs'
	# head-to-neck lengths
	var at := Vector3.ZERO
	var ni := _bone(skeleton, "Neck")
	if donor_neck.x != INF and ni >= 0:
		var hr := skeleton.get_bone_global_rest(hb)
		var body_neck := Transform3D(hr.basis.orthonormalized(), hr.origin).affine_inverse() * skeleton.get_bone_global_rest(ni).origin
		at = body_neck - basis * donor_neck
		if at.length() > 0.25:
			at = Vector3.ZERO      # a rig too odd to trust: stay on the head joint
	mi.transform = Transform3D(basis, at)
	var att := BoneAttachment3D.new()
	att.name = "HelmetMount"
	att.bone_idx = hb
	skeleton.add_child(att)
	att.add_child(mi)
	armour_pieces.append(mi)
	return true

## a piece's binds that name bones this skeleton lacks (a donor with finger bones on a base without them) are moved to
## the nearest of their parents that it has, with that parent's bind: unknown binds threw the hands into shreds
static func _piece_skin(skin: Skin, dsk: Skeleton3D, sk: Skeleton3D) -> Skin:
	if skin == null or dsk == null:
		return skin
	var by_name := {}
	for i in skin.get_bind_count():
		by_name[String(skin.get_bind_name(i))] = i
	var out: Skin = null
	for i in skin.get_bind_count():
		var nm := String(skin.get_bind_name(i))
		if nm == "" or (nm.contains("mixamorig") and sk.find_bone(nm) >= 0):
			continue
		var b := dsk.find_bone(nm)
		if b < 0:
			continue
		# a finger goes to its hand, a Meshy helper bone (Bone_0xx: twist and segment bones, arbitrary names that another
		# body may use for something else entirely) to the nearest Mixamo bone up its own chain
		var anc := dsk.get_bone_parent(b)
		while anc >= 0 and not (dsk.get_bone_name(anc).contains("mixamorig") and sk.find_bone(dsk.get_bone_name(anc)) >= 0):
			anc = dsk.get_bone_parent(anc)
		if anc < 0:
			continue
		var an := dsk.get_bone_name(anc)
		if out == null:
			out = skin.duplicate()
		out.set_bind_name(i, an)
		out.set_bind_pose(i, skin.get_bind_pose(by_name[an]) if by_name.has(an) else dsk.get_bone_global_rest(anc).affine_inverse())
	return out if out != null else skin

func _add_piece(path: String, regions: Array) -> int:
	if path == "" or not ResourceLoader.exists(path):
		return 0
	var root: Node = (load(path) as PackedScene).instantiate()
	var dsk: Skeleton3D = _find(root, "Skeleton3D")
	var n := 0
	for src: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if src.skin == null or src.mesh == null:
			continue
		var cut := ArmourParts.cut(src.mesh, src.skin, dsk, regions)
		if cut.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Armour_%s_%s" % [path.get_file().get_basename(), "_".join(regions)]
		mi.mesh = cut
		mi.skin = _align_binds(_piece_skin(src.skin, dsk, skeleton), dsk, skeleton)
		skeleton.add_child(mi)
		mi.skeleton = mi.get_path_to(skeleton)
		_body_meshes.append(mi)
		armour_pieces.append(mi)
		n += 1
	root.free()
	return n

## a real body's own skin (neck, arms, hands) turned to the face's tone: the person it came from has their own, and a
## pale face on dark hands, or the reverse, read as two people. Skin texels are scaled from the body's own lit skin tone
## to the face's, keeping their shading; the clothes and armour are left as they are
const REAL_SKIN_SHADER := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool has_normal = false;
uniform vec3 from_tone = vec3(0.5, 0.35, 0.28);
uniform vec3 to_tone = vec3(0.5, 0.35, 0.28);
void fragment() {
	// a sharper mip: Meshy's atlas is hundreds of small islands, and the blurred mips mixed skin into the fabric beside it
	vec3 c = texture(albedo_tex, UV, -0.75).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / (mx + 1e-4);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float k = smoothstep(0.015, 0.05, c.r - c.b) * smoothstep(0.1, 0.2, sat) * (1.0 - smoothstep(0.8, 0.9, sat)) * smoothstep(0.012, 0.035, l) * step(c.b, c.g + 0.04);
	// no darker than a deep shadow on the body's own skin: near-black fabric with a warm cast took the skin ratio
	float own_l = dot(from_tone, vec3(0.3, 0.59, 0.11));
	k *= smoothstep(0.25 * own_l, 0.45 * own_l, l);
	vec3 ratio = to_tone / max(from_tone, vec3(0.01));
	ALBEDO = mix(c, clamp(c * ratio, 0.0, 1.0), k);
	ROUGHNESS = mix(0.8, 0.55, k);
	SPECULAR = mix(0.3, 0.5, k);
	if (has_normal) { NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = mix(0.45, 0.8, k); }
}
"""
static var _real_shader: Shader

func _tint_real_skin() -> void:
	if _tex_skin == null:
		return
	if _real_shader == null:
		_real_shader = Shader.new()
		_real_shader.code = REAL_SKIN_SHADER
	for mi: MeshInstance3D in _body_meshes:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var std := mi.mesh.surface_get_material(si) as StandardMaterial3D
			if std == null or std.albedo_texture == null:
				continue
			var own: Variant = _limb_skin(mi, si, std)
			if own == null:
				continue
			# the armour shader does the skin match itself (operator_armor_compat.gdshader `tone_skin`)
			var cur := mi.get_surface_override_material(si) as ShaderMaterial
			if cur and cur.shader == _armor_shader:
				var o2 := (own as Color).srgb_to_linear()
				var t2 := (_tex_skin as Color).srgb_to_linear()
				cur.set_shader_parameter("tone_skin", true)
				cur.set_shader_parameter("from_tone", Vector3(o2.r, o2.g, o2.b))
				cur.set_shader_parameter("to_tone", Vector3(t2.r, t2.g, t2.b))
				continue
			var sm := ShaderMaterial.new()
			sm.shader = _real_shader
			sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			if std.normal_enabled and std.normal_texture:
				sm.set_shader_parameter("normal_tex", std.normal_texture)
				sm.set_shader_parameter("has_normal", true)
			var o := (own as Color).srgb_to_linear()
			sm.set_shader_parameter("from_tone", Vector3(o.r, o.g, o.b))
			var t := (_tex_skin as Color).srgb_to_linear()
			sm.set_shader_parameter("to_tone", Vector3(t.r, t.g, t.b))
			mi.set_surface_override_material(si, sm)

## the body's own skin tone where it is surely skin — the hands and forearms: the brightest quarter of the skin-coloured
## texels under those vertices
func _limb_skin(mi: MeshInstance3D, si: int, std: StandardMaterial3D) -> Variant:
	var img := std.albedo_texture.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img = img.duplicate()
		if img.decompress() != OK:
			return null
	var arr := mi.mesh.surface_get_arrays(si)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	if uv.is_empty() or bones.is_empty() or mi.skin == null:
		return null
	var per := bones.size() / uv.size()
	var limb := {}
	for b in mi.skin.get_bind_count():
		var nm := String(mi.skin.get_bind_name(b))
		if nm == "" and mi.skin.get_bind_bone(b) >= 0:
			nm = skeleton.get_bone_name(mi.skin.get_bind_bone(b))
		if nm.ends_with("Hand") or nm.ends_with("ForeArm"):
			limb[b] = true
	var px: Array[Color] = []
	var W := img.get_width()
	var H := img.get_height()
	for k in range(0, uv.size(), 3):
		var w := 0.0
		for j in per:
			if limb.has(bones[k * per + j]):
				w += ws[k * per + j]
		if w < 0.6:
			continue
		var c := img.get_pixel(clampi(int(uv[k].x * W), 0, W - 1), clampi(int(uv[k].y * H), 0, H - 1))
		var mx := maxf(c.r, maxf(c.g, c.b))
		var sat := (mx - minf(c.r, minf(c.g, c.b))) / (mx + 1e-4)
		if c.r - c.b > 0.02 and sat > 0.12 and sat < 0.85 and c.b <= c.g + 0.04:
			px.append(c)
	if px.size() < 20:
		return null
	px.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() > b.get_luminance())
	var n := maxi(1, px.size() / 4)
	var sum := Color(0, 0, 0)
	for i in n:
		sum += px[i]
	return Color(sum.r / n, sum.g / n, sum.b / n)

## the turn from a bone's rest frame in the head scan's skeleton to the same bone's in the body's, when they differ by
## more than ALIGN_DEG: Meshy's short 28-bone rig (Frostwrought Aegis man, Nov 29) rests its Neck and Head at other
## angles than the Mixamo rig the heads are skinned to, and the head came out tipped back. Identity otherwise, so the
## bodies the heads were fitted on are left exactly as they were
const ALIGN_DEG := 10.0
static func _turn_from(head_basis: Basis, body_basis: Basis) -> Transform3D:
	var t := body_basis.orthonormalized().inverse() * head_basis.orthonormalized()
	return Transform3D(t, Vector3.ZERO) if rad_to_deg(t.get_rotation_quaternion().get_angle()) > ALIGN_DEG else Transform3D.IDENTITY

## the head's binds turned into the body's bone frames (see _turn_from)
static func _align_binds(skin: Skin, hsk: Skeleton3D, sk: Skeleton3D) -> Skin:
	if skin == null or hsk == null or sk == null:
		return skin
	var out: Skin = null
	for i in skin.get_bind_count():
		var nm := String(skin.get_bind_name(i))
		var hb := hsk.find_bone(nm)
		var bb := sk.find_bone(nm)
		if hb < 0 or bb < 0:
			continue
		var turn := _turn_from(hsk.get_bone_global_rest(hb).basis, sk.get_bone_global_rest(bb).basis)
		if turn == Transform3D.IDENTITY:
			continue
		if out == null:
			out = skin.duplicate()
		out.set_bind_pose(i, turn * skin.get_bind_pose(i))
	return out if out != null else skin

## How fast a walk or run clip carries the planted foot back at speed_scale 1, in m/s for this body as it stands now
## (0 when unknown). operator_player.gd plays the clip at the body's speed over this, so the feet stay planted: the clips
## cover 1.1–1.4 m/s walking and 2–3 m/s running, and were played as if they covered 2.3 and 5.4 — the feet skated
## (operators and NPCs pass, Nov 28).
static var _strides := {}
var _body_key := ""
func clip_speed(clip: String) -> float:
	if not anim or not skeleton or not skeleton.is_inside_tree():
		return 0.0
	if not _strides.has(_body_key):
		# measured once per body, the first time one moves (the seek needs the skeleton in the tree), then the clip that
		# was playing is put back where it was
		var cur := String(anim.current_animation)
		var at := anim.current_animation_position if cur != "" else 0.0
		_strides[_body_key] = _measure_strides()
		if cur != "":
			anim.play(cur)
			anim.seek(at, true)
	var v := float((_strides[_body_key] as Dictionary).get(clip, 0.0))
	if v <= 0.0:
		return 0.0
	return v * skeleton.global_transform.basis.get_scale().z

## the walk and run strides in the skeleton's own units: the median speed of a foot along the ground while it is down
## (within 2 cm of its lowest), over one loop — a run's flight phase moves the lower foot forward, so "the lower foot"
## alone measured nonsense there
func _measure_strides() -> Dictionary:
	var out := {}
	var feet: Array[int] = []
	for i in skeleton.get_bone_count():
		var n := String(skeleton.get_bone_name(i))
		if n.ends_with("LeftFoot") or n.ends_with("RightFoot"):
			feet.append(i)
	if feet.size() != 2:
		return out
	for clip in ["walk", "run"]:
		if not anim.has_animation(clip):
			continue
		var len := anim.get_animation(clip).length
		var n := 60
		var track := {}
		anim.play(clip)
		for k in n + 1:
			anim.seek(len * k / n, true)
			skeleton.force_update_all_bone_transforms()
			for f in feet:
				if not track.has(f):
					track[f] = []
				track[f].append(skeleton.get_bone_global_pose(f).origin)
		anim.stop()
		var speeds: Array[float] = []
		for f in feet:
			var ps: Array = track[f]
			var lo := INF
			for p: Vector3 in ps:
				lo = minf(lo, p.y)
			for k in range(1, ps.size()):
				if ps[k].y < lo + 0.02 and ps[k - 1].y < lo + 0.02:
					speeds.append(Vector2(ps[k].x - ps[k - 1].x, ps[k].z - ps[k - 1].z).length() / (len / n))
		if speeds.size() > 4:
			speeds.sort()
			out[clip] = speeds[speeds.size() / 2]
	return out

## the operator's class for the combat clips: goliath / nyx / cipher (robots and civilians fight as their frame)
func combat_class() -> String:
	var f := String(look.get("frame", "goliath"))
	return f if CombatClips.CLASS.has(f) else "goliath"

## plays a combat clip by name: the class's own, else the shared one; `seconds` stretches it (a reload to the gun's time)
func act(name: String, seconds := -1.0) -> bool:
	if not action:
		return false
	var cls := combat_class()
	var clip: Dictionary = CombatClips.variant(cls, name)
	if clip.is_empty():
		return false
	action.play(name, clip, CombatClips.speed_of(cls), seconds)
	return true

## a clip held at a moment the caller sets each frame (u 0..1): the ladder cycle, scrubbed by the climb
func scrub(name: String, u: float) -> void:
	if not action:
		return
	var clip: Dictionary = CombatClips.variant(combat_class(), name)
	if clip.is_empty():
		return
	action.scrub(name, clip, u)

## the reload for a gun frame, stretched to its reload time
func act_reload(frame: String, seconds: float) -> void:
	if action:
		action.play("reload", CombatClips.reload_for(frame), 1.0, seconds)

## a held pose under the actions: "block", "aim", "aim_sights", "sprint_lean" or "" to let go
func hold(name: String) -> void:
	if not action:
		return
	if name == "":
		action.stance("")
		return
	action.stance(name, CombatClips.variant(combat_class(), name))

## puts the civ body in an outfit (scripts/character/outfits.gd); the bare hands take the skin tone
func dress(outfit_id: String) -> void:
	if outfit_id == "":
		outfit_id = Outfits.default_for(String(look.get("body", "male")))
	var mat: ShaderMaterial = Outfits.material(outfit_id, _scalp_tone().srgb_to_linear())
	var lm: Dictionary = Outfits.landmarks("civ-%s-%s" % [look.frame, look.body])
	for k: String in lm:
		mat.set_shader_parameter("floor_h" if k == "floor" else k, float(lm[k]))
	var wears: Array = Outfits.pieces_of(outfit_id)
	for mi in _body_meshes:
		if not is_instance_valid(mi):
			continue
		var n := String((mi as Node).name)
		if n.begins_with("Piece_"):
			var kind := n.substr(6)
			(mi as MeshInstance3D).visible = kind in wears
			if kind in wears:
				(mi as MeshInstance3D).material_override = Outfits.piece_material(mat, kind)
		else:
			(mi as MeshInstance3D).material_override = mat
	_outfit_mat = mat
	if neck_mesh and neck_collar:
		neck_mesh.set_surface_override_material(0, mat)

## a head cut from one frame can carry binds to bones another frame's skeleton lacks (the Warlock frame's coat bones,
## Bone_0xx): those verts would stay frozen at rest while the body moves, and the engine logs an error per bind. Each
## missing bind is re-pointed at the head bone, with the head bone's bind pose, so the verts ride the head.
static func _fit_skin(skin: Skin, sk: Skeleton3D) -> Skin:
	if skin == null or sk == null:
		return skin
	var head_i := -1
	var missing: Array[int] = []
	for i in skin.get_bind_count():
		var nm := String(skin.get_bind_name(i))
		if nm == "":
			continue
		if sk.find_bone(nm) < 0:
			missing.append(i)
		elif nm.ends_with("Head") and not nm.contains("Top"):
			head_i = i
	if missing.is_empty() or head_i < 0:
		return skin
	var out: Skin = skin.duplicate()
	for i in missing:
		out.set_bind_name(i, skin.get_bind_name(head_i))
		out.set_bind_pose(i, skin.get_bind_pose(head_i))
	return out

## the head scans' leftover scraps (the cut collar and headset): small loose pieces low on the head, out past the jaw
## and ears and behind them, which no colour rule caught — specks beside the ears and shreds at the back of the neck
## (owner, Nov 18). Pieces are found by shared positions in head space; the eyes, teeth and lashes (small pieces too)
## sit high and at the front, and are kept
static func _drop_flecks(idx: PackedInt32Array, hp: PackedFloat32Array) -> PackedInt32Array:
	var n := hp.size() / 4
	var key := {}
	var parent := PackedInt32Array()
	parent.resize(n)
	for i in n:
		var k := Vector3i(roundi(hp[i * 4] * 4000.0), roundi(hp[i * 4 + 1] * 4000.0), roundi(hp[i * 4 + 2] * 4000.0))
		parent[i] = key.get(k, i)
		if not key.has(k):
			key[k] = i
	var find := func(a: int) -> int:
		while parent[a] != a:
			parent[a] = parent[parent[a]]
			a = parent[a]
		return a
	for t in range(0, idx.size(), 3):
		var a: int = find.call(idx[t])
		for j in [1, 2]:
			var b: int = find.call(idx[t + j])
			if a != b:
				parent[b] = a
	var count := {}
	var sum := {}
	for t in range(0, idx.size(), 3):
		var r: int = find.call(idx[t])
		count[r] = count.get(r, 0) + 1
		var c := Vector3(hp[idx[t] * 4], hp[idx[t] * 4 + 1], hp[idx[t] * 4 + 2])
		sum[r] = sum.get(r, Vector3.ZERO) + c
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var r: int = find.call(idx[t])
		var m: Vector3 = sum[r] / float(count[r])
		var face_part := m.z > 0.04 and absf(m.x) < 0.055 and m.y > 0.0
		if count[r] < 120 and m.y < 0.11 and not face_part:
			continue
		# behind the ears (not the ears), and low beside the jaw: the scraps of the cut collar and headset are stuck to
		# the head's surface (it is all one piece), seen as dark specks beside the jaw and ears; the throat there is the
		# neck tube
		var pa := Vector3(hp[idx[t] * 4], hp[idx[t] * 4 + 1], hp[idx[t] * 4 + 2])
		var pb := Vector3(hp[idx[t + 1] * 4], hp[idx[t + 1] * 4 + 1], hp[idx[t + 1] * 4 + 2])
		var pc := Vector3(hp[idx[t + 2] * 4], hp[idx[t + 2] * 4 + 1], hp[idx[t + 2] * 4 + 2])
		var cen := (pa + pb + pc) / 3.0
		var crr := Vector2(cen.x, cen.z + 0.01).length()
		if (cen.y < 0.1 and crr > 0.06 and cen.z < -0.01 and absf(cen.x) < 0.085) or (cen.y < 0.045 and crr > 0.06 and not (cen.z > 0.03 and absf(cen.x) < 0.07)):
			continue
		out.append(idx[t])
		out.append(idx[t + 1])
		out.append(idx[t + 2])
	return out

func _attach_head(body_head: int) -> void:
	var hs: PackedScene = load(Catalog.head_path(look.head))
	if not hs:
		return
	var hroot: Node3D = hs.instantiate()
	var hsk: Skeleton3D = _find(hroot, "Skeleton3D")
	var src: MeshInstance3D = _find(hroot, "MeshInstance3D")
	if not hsk or not src:
		hroot.free()
		return
	var hi := _bone(hsk, "Head")
	var ti := _bone(hsk, "HeadTop_End")
	var head_rest := hsk.get_bone_global_rest(hi)
	var unit := 1.0
	if ti >= 0:
		var d := hsk.get_bone_global_rest(ti).origin.distance_to(head_rest.origin)
		unit = d / 0.18 if d > 1e-4 else 1.0
	var robot: bool = look.body == "robot"
	_tex_skin = null if robot else _sample_skin(src.mesh.surface_get_material(0))
	# a head cut off-centre (its face higher and further back than the landmarks expect) is moved into line, so the sculpt,
	# the markings, the hair and the gear all land on its face: measured at the nose tip
	var cal := Vector3.ZERO
	if not robot:
		var tip := Vector3(0, 0, -1)
		for s0 in src.mesh.get_surface_count():
			for v: Vector3 in src.mesh.surface_get_arrays(s0)[Mesh.ARRAY_VERTEX]:
				var q := (v - head_rest.origin) / unit
				if absf(q.x) < 0.008 and q.y > 0.0 and q.y < 0.09 and q.z > tip.z:
					tip = q
		if tip.z > 0.0 and absf(0.05 - tip.y) > 0.015:
			cal = Vector3(0, 0.05 - tip.y, 0.105 - tip.z)
	# rebuild the head: sculpted positions, head space in CUSTOM0 for the skin shader
	var mesh := ArrayMesh.new()
	var head_pts := PackedVector3Array()
	var src_mesh: Mesh = src.mesh
	var built: Array = []          # [arrays, custom, surface] per surface, added to the mesh once the skull is fitted
	for s0 in src_mesh.get_surface_count():
		if _mh_part(src_mesh.surface_get_material(s0)) != "":
			mh_head = true
	for s in src_mesh.get_surface_count():
		var arr := src_mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var custom := PackedFloat32Array()
		custom.resize(vs.size() * 4)
		# a MakeHuman head's face is shaped by its own blend shapes (_mh_blend), not the displacement field
		var sculpt := not robot and not mh_head and not FaceMorphs.is_neutral(look.morphs)
		for k in vs.size():
			var p := (vs[k] - head_rest.origin) / unit + cal
			if sculpt:
				var dp := FaceMorphs.displacement(look.morphs, p)
				p += dp
				vs[k] = vs[k] + dp * unit
			custom[k * 4] = p.x
			custom[k * 4 + 1] = p.y
			custom[k * 4 + 2] = p.z
			head_pts.append(p)
		arr[Mesh.ARRAY_VERTEX] = vs
		# a MakeHuman head's eyes, cornea, brows and lashes (MH_ surfaces, scripts/mh_head.py) are kept whole
		var part := _mh_part(src_mesh.surface_get_material(s))
		# a MakeHuman head carries its own whole neck down into the collar (scripts/mh_head.py): nothing is trimmed
		if not robot and part == "" and not mh_head:
			_trim_collar(arr, custom, src_mesh.surface_get_material(s), String(look.get("body", "")) == "female")
		if real_body and not robot and part == "" and arr[Mesh.ARRAY_INDEX] != null:
			# on an armour body the scan's loose scraps (the cut collar and headset) showed under the jaw
			arr[Mesh.ARRAY_INDEX] = _drop_flecks(arr[Mesh.ARRAY_INDEX], custom)
		# smooth normals across the scan's split vertices, sculpted or not (Dec 5, "rendering still needs work"): the Meshy
		# heads come in cut along every UV island, a quarter to two thirds of their points split with each piece's own
		# normal, and the face lit in hard facets; welded by position they shade as one surface
		if not robot:
			arr[Mesh.ARRAY_NORMAL] = _normals(vs, arr[Mesh.ARRAY_INDEX], arr[Mesh.ARRAY_NORMAL])
		built.append([arr, custom, s, src_mesh.surface_get_blend_shape_arrays(s) if mh_head and src_mesh is ArrayMesh else []])
	# a built hairstyle or a bald head: the scan's own hair is pressed down onto the fitted skull and flagged (CUSTOM0.w)
	# for the skin shader to colour as scalp — one smooth surface, where cutting it out texel by texel by colour left
	# specks, a ragged edge and an egg-shaped cap showing through (GTA pass, Nov 22)
	var kind := String(Catalog.find("hair", look.hair).get("kind", "authored"))
	if not robot and kind != "authored" and not mh_head:
		var skull := HairBuilder.new()
		skull.fit_skull(head_pts)
		for b in built:
			_press_hair(b[0], b[1], src_mesh.surface_get_material(b[2]), skull, head_rest.origin, unit, cal)
	# a MakeHuman head under MakeHuman hair: the scalp the strands cover is flagged for the skin shader to colour as hair,
	# so the skin doesn't show between the cards or along a ragged hairline
	if mh_head and not robot and (_mh_style() != "" or kind == "none"):
		# bald: the whole scalp is flagged, and the skin shader's bald mode turns the texture's own close crop to skin
		var hv := _mh_hair_points(_mh_style()) if kind != "none" else {}
		for b in built:
			if _mh_part(src_mesh.surface_get_material(b[2])) == "":
				_flag_scalp(b[1], hv, kind == "none")
	if mh_head and src_mesh is ArrayMesh:
		var am := src_mesh as ArrayMesh
		mesh.blend_shape_mode = am.blend_shape_mode
		for i in am.get_blend_shape_count():
			mesh.add_blend_shape(am.get_blend_shape_name(i))
	for b in built:
		var arr: Array = b[0]
		arr[Mesh.ARRAY_CUSTOM0] = b[1]
		var fmt: int = (src_mesh as ArrayMesh).surface_get_format(b[2]) if src_mesh is ArrayMesh else 0
		var flags: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, b[3], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _head_material(src_mesh.surface_get_material(b[2]), robot))
	head_mesh = MeshInstance3D.new()
	head_mesh.name = "Head"
	head_mesh.mesh = mesh
	head_mesh.skin = _align_binds(_fit_skin(src.skin, skeleton), hsk, skeleton)
	if mh_head:
		_mh_blend()
	var head_turn := _turn_from(head_rest.basis, skeleton.get_bone_global_rest(body_head).basis) if body_head >= 0 else Transform3D.IDENTITY
	skeleton.add_child(head_mesh)
	head_mesh.skeleton = head_mesh.get_path_to(skeleton)
	hroot.free()
	if body_head < 0:
		return
	# a MakeHuman head's own neck runs from the jaw into the collar on the body's Neck bone: no tube, no fabric collar ring
	# (owner, Dec 6: the collar tube clipping the jaw and the jagged neck seam)
	if mh_head:
		pass
	elif real_body:
		_real_neck(body_head)
	elif not robot:
		_neck(body_head)
	# hair and gear on the body's Head bone, built in head space and placed where the head's own Head bone rests
	var att := BoneAttachment3D.new()
	att.bone_idx = body_head
	skeleton.add_child(att)
	var holder := Node3D.new()
	holder.transform = head_turn * head_rest.affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * unit), head_rest.origin - cal * unit)
	att.add_child(holder)
	var hb := HairBuilder.new()
	hb.fit_skull(head_pts)
	hb.back = _back_profile(skeleton.get_bone_global_rest(body_head) * holder.transform, hb.centre.y, String(look.get("head", "")))

	var style := Catalog.find("hair", look.hair)
	var hair_hex: Variant = Catalog.swatch("hairColors", look.hairColor)
	var hair_col: Color = hair_hex if hair_hex != null else Color("#120f0e")
	# the scalp cap under a built style is only needed where the scan's hair was not pressed onto the skull (none now: see
	# _press_hair); it showed through at the nape, so it is off
	if false and not robot and style.get("kind", "authored") != "authored":
		var sc := MeshInstance3D.new()
		sc.mesh = hb.scalp()
		var sm := StandardMaterial3D.new()
		sm.albedo_color = _scalp_tone()
		sm.roughness = 0.5
		sm.specular = 0.45
		sm.backlight_enabled = true                   # lit like the face's skin beside it
		sm.backlight = _scalp_tone() * 0.3
		sc.material_override = sm
		holder.add_child(sc)
	# on a MakeHuman head, a MakeHuman hairstyle where the style has one ("mh" in data/character.json; "As modelled" is the
	# head's own "mhHair"): strand cards fitted to that head, in place of the built shell
	var mh_style := _mh_style() if not robot else ""
	if mh_style != "":
		hair_mesh = _mh_hair(mh_style, hair_col)
		if hair_mesh:
			holder.add_child(hair_mesh)
	var hm := hb.build(style) if not robot and mh_style == "" else null
	if hm:
		hair_mesh = MeshInstance3D.new()
		hair_mesh.mesh = hm
		var curly := false
		for part: Dictionary in style.get("parts", []):
			if part.kind == "afro" or part.get("curl", false):
				curly = true
		hair_mesh.material_override = hair_material(hair_col, curly)
		holder.add_child(hair_mesh)
		# up close (the creator, the title, the portraits): shells of loose strands over the built style, so its outline
		# breaks up into hair and it has volume instead of reading as a helmet (Dec 5, "rendering still needs work")
		if hair_shells > 0 and not look.headgear in ["beanie", "beanie-red", "cap", "bandana"]:
			for i in hair_shells:
				var sh := MeshInstance3D.new()
				sh.name = "HairShell%d" % i
				sh.mesh = hm
				sh.material_override = hair_shell_material(hair_col, curly, float(i + 1) / float(hair_shells))
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(sh)
	var gear := _gear(hb, hair_col)
	if gear:
		holder.add_child(gear)
	_wear()
	# headgear over built hair: tuck the hair under it (a beanie's shell sits 24 mm out, a cap's 16, a bandana's 14)
	if hair_mesh and look.headgear in ["beanie", "beanie-red", "cap", "bandana"]:
		var lift: float = { "beanie": 0.024, "beanie-red": 0.024, "cap": 0.016, "bandana": 0.014 }[look.headgear]
		var mean_r := (hb.radii.x + hb.radii.y + (hb.az_front + hb.az_back) * 0.5) / 3.0
		var hm2 := hair_mesh.material_override as ShaderMaterial
		if hm2 == null:
			# MakeHuman strands under a hat: the cards are hidden, the hat covers the scalp
			hair_mesh.visible = false
			return
		hm2.set_shader_parameter("tuck", 1.0)
		hm2.set_shader_parameter("skull_c", hb.centre)
		hm2.set_shader_parameter("skull_r", Vector3(hb.radii.x, hb.radii.y, (hb.az_front + hb.az_back) * 0.5))
		hm2.set_shader_parameter("tuck_k", 1.0 + (lift - 0.004) / mean_r)

## The face sliders on a MakeHuman head, as blend shapes (owner, Dec 6: "use what im posting" — his guides' heritage
## builder: each slider's + side and - side are a pair of shape keys on the base head, set with set_blend_shape_value;
## scripts/mh_head.py bakes them from MakeHuman's own face targets). Heritage's resemblance mixes the two parents'
## slider values (heritage.gd blend_morphs), so it blends these shapes too.
const MH_SHAPES := {
	"width": ["head_wide", "head_narrow"], "jaw": ["jaw_wide", "jaw_narrow"], "chin": ["chin_prominent", "chin_receding"],
	"cheeks": ["cheeks_full", "cheeks_hollow"], "nose": ["nose_prominent", "nose_refined"],
	"noseWidth": ["nose_wide", "nose_narrow"], "brow": ["brow_heavy", "brow_soft"], "eyes": ["eyes_large", "eyes_small"],
	"forehead": ["forehead_tall", "forehead_short"], "lips": ["lips_full", "lips_thin"],
}
func _mh_blend() -> void:
	var morphs: Dictionary = look.get("morphs", {})
	for slider: String in MH_SHAPES:
		var v := clampf(float(morphs.get(slider, 0.0)), -1.0, 1.0)
		_set_blend_safe(MH_SHAPES[slider][0], maxf(v, 0.0))
		_set_blend_safe(MH_SHAPES[slider][1], maxf(-v, 0.0))

func _set_blend_safe(blend_name: String, weight: float) -> void:
	if head_mesh == null:
		return
	var idx := head_mesh.find_blend_shape_by_name(blend_name)
	if idx >= 0:
		head_mesh.set_blend_shape_value(idx, weight)

## the MakeHuman hairstyle for this look on a MakeHuman head ("" for none): the style's "mh", or for "As modelled" the
## head's own "mhHair"
func _mh_style() -> String:
	if not mh_head:
		return ""
	var style := Catalog.find("hair", look.hair)
	if String(style.get("kind", "authored")) == "authored":
		return String(Catalog.head(look.body, look.head).get("mhHair", ""))
	return String(style.get("mh", ""))

## the hairstyle's points on this head, in head space, bucketed by 1.5 cm cell
func _mh_hair_points(style_id: String) -> Dictionary:
	var path := "res://models/operators/hair/%s.glb" % style_id
	var out := {}
	if not ResourceLoader.exists(path):
		return out
	var root: Node = (load(path) as PackedScene).instantiate()
	var src := root.find_child(String(look.head), true, false) as MeshInstance3D
	if src and src.mesh:
		# the cards' corners, and their middles and edge midpoints (a card is up to a few centimetres across)
		var arr := src.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var pts := vs.duplicate()
		for t in range(0, idx.size(), 3):
			var a := vs[idx[t]]; var b := vs[idx[t + 1]]; var c := vs[idx[t + 2]]
			pts.append_array([(a + b + c) / 3.0, (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5])
		for v: Vector3 in pts:
			var p := v + (FaceMorphs.displacement(look.morphs, v) if not FaceMorphs.is_neutral(look.morphs) else Vector3.ZERO)
			var key := Vector3i((p / 0.015).floor())
			var cell: PackedVector3Array = out.get(key, PackedVector3Array())
			cell.append(p)
			out[key] = cell          # a packed array taken out of a Dictionary is a copy: put back
	root.free()
	return out

## CUSTOM0.w (the skin shader's scalp flag) from how near the hair lies over each point: within 1 cm full, gone by 1.8 cm;
## never on the face, the forehead or the ears
static func _flag_scalp(hs: PackedFloat32Array, cells: Dictionary, all := false) -> void:
	for k in hs.size() / 4:
		var p := Vector3(hs[k * 4], hs[k * 4 + 1], hs[k * 4 + 2])
		# not the face, the forehead below a hairline (13 cm up in front), or the ears
		if (p.y < 0.095 and p.z > 0.01) or (p.y < 0.13 and p.z > 0.02) or (absf(p.x) > 0.06 and p.y < 0.1):
			continue
		if all:
			hs[k * 4 + 3] = smoothstep(0.14, 0.17, p.y) if p.z > 0.02 else 1.0
			continue
		var c := Vector3i((p / 0.015).floor())
		var best := 1.0
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					var cell: Variant = cells.get(c + Vector3i(dx, dy, dz))
					if cell == null:
						continue
					for q: Vector3 in cell:
						best = minf(best, p.distance_squared_to(q))
		# in front the paint fades in over 2 cm up from the hairline, the way fine hair thins out (a hard edge read as a band)
		var front := smoothstep(0.13, 0.15, p.y) if p.z > 0.02 else 1.0
		hs[k * 4 + 3] = (1.0 - smoothstep(0.01, 0.018, sqrt(best))) * front

## a MakeHuman hairstyle (models/operators/hair/<style>.glb, scripts/mh_head.py): the mesh fitted to this head, in its head
## space, moved by the face's sculpt like the head under it, its grey strand mask tinted the hair colour
func _mh_hair(style_id: String, col: Color) -> MeshInstance3D:
	var path := "res://models/operators/hair/%s.glb" % style_id
	if not ResourceLoader.exists(path):
		return null
	var root: Node = (load(path) as PackedScene).instantiate()
	var src := root.find_child(String(look.head), true, false) as MeshInstance3D
	if not src or not src.mesh:
		root.free()
		return null
	var arr := src.mesh.surface_get_arrays(0)
	if not FaceMorphs.is_neutral(look.morphs):
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in vs.size():
			vs[k] += FaceMorphs.displacement(look.morphs, vs[k])
		arr[Mesh.ARRAY_VERTEX] = vs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := (src.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	# near-black swatches lifted a little, or the strands' own light and shade in the mask is lost in black
	var lum := col.get_luminance()
	m.albedo_color = col.lerp(Color(0.16, 0.12, 0.09), clampf((0.09 - lum) / 0.09, 0.0, 1.0) * 0.6)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45      # the owner's guide (Dec 6): ALPHA_SCISSOR at 0.45
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.roughness = 0.72
	m.specular = 0.06          # the creator's cyan rim light turned the strands teal (Dec 6)
	m.normal_enabled = false   # the cards' normal maps lit them in bands across the strands
	m.backlight_enabled = true
	m.backlight = col * 0.25
	mesh.surface_set_material(0, m)
	root.free()
	var mi := MeshInstance3D.new()
	mi.name = "Hair"
	mi.mesh = mesh
	return mi

## vertex normals rebuilt after the sculpt, welded by position so the head's UV seams don't show
static func _normals(vs: PackedVector3Array, idx: PackedInt32Array, old: PackedVector3Array) -> PackedVector3Array:
	var key := {}
	var acc: Array[Vector3] = []
	var slot := PackedInt32Array()
	slot.resize(vs.size())
	for k in vs.size():
		var q := Vector3i(roundi(vs[k].x * 20000.0), roundi(vs[k].y * 20000.0), roundi(vs[k].z * 20000.0))
		if not key.has(q):
			key[q] = acc.size()
			acc.append(Vector3.ZERO)
		slot[k] = key[q]
	for t in range(0, idx.size(), 3):
		var a := idx[t]; var b := idx[t + 1]; var c := idx[t + 2]
		var n := (vs[c] - vs[a]).cross(vs[b] - vs[a])
		acc[slot[a]] += n; acc[slot[b]] += n; acc[slot[c]] += n
	var out := PackedVector3Array()
	out.resize(vs.size())
	for k in vs.size():
		var n := acc[slot[k]]
		out[k] = n.normalized() if n.length_squared() > 0.0 else old[k]
		if out[k].dot(old[k]) < 0.0:
			out[k] = -out[k]
	return out

## the generated (Meshy) bodies and heads carry triangles wound the wrong way round: with back faces culled they showed as
## holes and shards ("torn" models, owner Nov 9 and 11). Drawn from both sides they are whole; Godot turns the normal of a
## back face toward the viewer, so they light right.
## the owner's Operator armour shader (shaders/operator_armor_compat.gdshader, Dec 25) over a Meshy body's own textures,
## with the mask map baked beside them (tools/bake_armor_masks.py: <body>_masks.png); null when the body has none. One
## material per rig: the skin match differs person to person
static var _armor_shader: Shader
static func _armor_material(m: Material) -> ShaderMaterial:
	var std := m as StandardMaterial3D
	if std == null or std.albedo_texture == null:
		return null
	var mp := std.albedo_texture.resource_path.replace("_texture_0.jpg", "_masks.png")
	if mp == std.albedo_texture.resource_path or not ResourceLoader.exists(mp):
		return null
	if _armor_shader == null:
		_armor_shader = load("res://shaders/operator_armor_compat.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = _armor_shader
	sm.set_shader_parameter("albedo_map", std.albedo_texture)
	sm.set_shader_parameter("mask_map", load(mp))
	sm.set_shader_parameter("cloth_normal_map", preload("res://textures/cloth_weave_normal.png"))
	# the Meshy plates are painted (his PBR table: painted armour metallic 0.0, roughness 0.32–0.52); the bare metal is
	# the worn edges (`wear` lifts them to 0.85)
	sm.set_shader_parameter("armor_metallic", 0.18)
	sm.set_shader_parameter("armor_roughness", 0.42)
	if std.normal_enabled and std.normal_texture:
		sm.set_shader_parameter("armor_normal_map", std.normal_texture)
		sm.set_shader_parameter("has_armor_normal", true)
	return sm

static func _two_sided(m: Material) -> Material:
	if m is BaseMaterial3D:
		var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		d.cull_mode = BaseMaterial3D.CULL_DISABLED
		return d
	return m

## "Eyes", "Cornea", "Brows" or "Lashes" for a MakeHuman head's own parts (materials named MH_<part>), else ""
static func _mh_part(m: Material) -> String:
	return m.resource_name.substr(3) if m and m.resource_name.begins_with("MH_") else ""

var _skin_lum := 0.2
func _head_material(m: Material, robot: bool) -> Material:
	var part := _mh_part(m)
	if part != "" and not robot:
		var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		if part == "Brows":
			# the brows take the hair's colour, a shade darker (the texture is a grey strand mask)
			var hc: Variant = Catalog.swatch("hairColors", look.hairColor)
			var c: Color = hc if hc != null else Color("#2a2019")
			d.albedo_color = c.darkened(0.15)
		elif part == "Eyes":
			d.roughness = 0.25
		elif part == "Cornea":
			d.metallic_specular = 0.9
			d.roughness = 0.03
		return d
	if robot:
		var d: Material = m.duplicate() if m else StandardMaterial3D.new()
		if d is StandardMaterial3D:
			var sm := d as StandardMaterial3D
			if m.resource_name.contains("RobotPlate"):
				var c: Variant = Catalog.swatch("plating", look.skin)
				if c != null:
					sm.albedo_color = c
			elif m.resource_name.contains("RobotOptic"):
				var c2: Variant = Catalog.swatch("optics", look.eyes)
				if c2 != null:
					sm.albedo_color = c2
					sm.emission_enabled = true
					sm.emission = c2
					sm.emission_energy_multiplier = 2.4
		return _two_sided(d)
	var std := m as StandardMaterial3D
	var head_def := Catalog.head(look.body, look.head)
	# the retint scales the swatch by each texel's brightness over the head's own skin brightness, so that brightness has to
	# be the texture's: the catalog's skinLum (the web's numbers) was off by up to 3× for some heads, and NPCs came out
	# chalk white, neon orange or black (operators and NPCs pass, Nov 28). Measured from the texture; the catalog's is
	# the fallback.
	var measured := _measured_lum(m)
	_skin_lum = measured if measured > 0.0 else float(head_def.get("skinLum", 0.2))
	if _skin_lum <= 0.0:
		_skin_lum = 0.2
	var style := Catalog.find("hair", look.hair)
	var kind: String = style.get("kind", "authored")
	var hair_mode := 0 if kind == "authored" else (1 if kind == "none" else 2)
	if mh_head and _mh_style() != "":
		hair_mode = 3          # the MakeHuman scalp under its strands (_flag_scalp)
	var tone: Variant = Catalog.swatch("skin", look.skin)
	var civ := bool(look.get("civ", false))
	if not std or (not civ and tone == null and hair_mode == 0 and look.marks.is_empty() and look.beard == "clean"):
		return _two_sided(m)
	var sh := Shader.new()
	sh.code = SkinShader.code(hair_mode, look.beard, look.marks, std.normal_enabled and std.normal_texture != null)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("albedo_tex", std.albedo_texture)
	if std.normal_texture:
		mat.set_shader_parameter("normal_tex", std.normal_texture)
	mat.set_shader_parameter("roughness_v", std.roughness)
	mat.set_shader_parameter("skin_lum", _skin_lum)
	if tone != null:
		var t: Color = _true_skin(tone).srgb_to_linear()
		mat.set_shader_parameter("skin", Vector3(t.r, t.g, t.b))
	var hc: Variant = Catalog.swatch("hairColors", look.hairColor)
	var h: Color = (hc if hc != null else Color("#120f0e")).srgb_to_linear()
	mat.set_shader_parameter("hair", Vector3(h.r, h.g, h.b))
	var bt: Color = (hc if hc != null else Color("#1a1411")).srgb_to_linear()
	mat.set_shader_parameter("beard_tone", Vector3(bt.r, bt.g, bt.b))
	var b := _scalp_tone().srgb_to_linear()
	mat.set_shader_parameter("bald", Vector3(b.r, b.g, b.b))
	return mat

var _tex_skin: Variant = null
## the head texture's own skin colour (its mean over skin-like texels), or null when the image can't be read
## The scanned heads are busts that end in a scrap of the armour collar they were made with: a grey flared ring under the
## jaw. The old body's thick neck hid it; on the MakeHuman bodies it stood out round every neck (GTA pass, Nov 22). Its
## triangles go: below the jaw and behind the chin, where the head's own texture is mid grey — not skin (warm), not hair (black).
static func _trim_collar(arr: Array, head_space: PackedFloat32Array, m: Material, beardless := false) -> void:
	var std := m as StandardMaterial3D
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	if not std or not std.albedo_texture or idx.is_empty() or uvs.is_empty():
		return
	var img := std.albedo_texture.get_image()
	if not img or (img.is_compressed() and img.decompress() != OK):
		return
	var w := img.get_width()
	var h := img.get_height()
	var n := uvs.size()
	var gone := PackedByteArray()
	gone.resize(n)
	for k in n:
		var y := head_space[k * 4 + 1]
		# the head's own neck stub behind the chin: the body has its neck, and the stub poked through the collars
		if y < -0.004 and head_space[k * 4 + 2] < 0.04:
			gone[k] = 1
			continue
		if (y < 0.03 and absf(head_space[k * 4]) > 0.075) or (y < 0.012 and absf(head_space[k * 4]) > 0.058):   # under the jaw and wider than it: the collar's side flaps
			gone[k] = 1
			continue
		if y > 0.05:
			continue
		var uv := uvs[k]
		var c := img.get_pixel(clampi(int(uv.x * w), 0, w - 1), clampi(int(uv.y * h), 0, h - 1))
		var mx := maxf(c.r, maxf(c.g, c.b))
		var mn := minf(c.r, minf(c.g, c.b))
		var sat := (mx - mn) / (mx + 1e-4)
		var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
		# the women's heads (no beard under the chin) end in a dark leather collar trimmed in red that sits right under the
		# jaw, where the rules below keep it as hair: anything near black or deep red under the jaw, in front (hair hangs at
		# the sides and back), goes
		# behind the neck, under the skull: near-black scraps of the collar and the scan's nape hanging past the neck tube
		if y < 0.04 and head_space[k * 4 + 2] < -0.02 and lum < 0.06:
			gone[k] = 1
			continue
		if beardless and y < 0.012 and head_space[k * 4 + 2] > 0.0 and absf(head_space[k * 4]) < 0.065 and ((lum < 0.075) or (c.r > c.g * 1.8 and sat > 0.45 and lum < 0.35)):
			gone[k] = 1
			continue
		if head_space[k * 4 + 2] > 0.03:                  # below the jaw line, and behind the chin (beards stay)
			continue
		# grey cloth / plate: darker than skin, lighter than black hair, without skin's warmth; or a deep dyed red (the
		# women's heads end in a red collar); or anything flaring out past the neck well below the jaw
		var r := Vector2(head_space[k * 4], head_space[k * 4 + 2]).length()
		if (sat < 0.22 and lum > 0.055 and lum < 0.42) or (sat > 0.6 and lum < 0.3) or (y < -0.006 and r > 0.075) or (y < 0.02 and r > 0.082) or (y < 0.07 and r > 0.105):
			gone[k] = 1
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if gone[idx[t]] == 0 and gone[idx[t + 1]] == 0 and gone[idx[t + 2]] == 0:
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
	# what the cut leaves floating: slivers of the collar round the neck, stray scraps beside the ears (operators and
	# NPCs pass, Nov 28) — any island under 2 % of the head's own skin goes
	# and any smaller shell that lies wholly below the cheekbones (a separate collar ring round the neck, up to a tenth of
	# the head: m-goliath's is 181 triangles)
	var isl := _islands(keep, arr[Mesh.ARRAY_VERTEX])
	var big := 0
	for i: Array in isl:
		big = maxi(big, i.size())
	if isl.size() > 1:
		var clean := PackedInt32Array()
		for i: Array in isl:
			if i.size() * 50 < big:
				continue
			if i.size() < big and i.size() * 10 < big:
				var top := -INF
				for t: int in i:
					for j in 3:
						top = maxf(top, head_space[keep[t * 3 + j] * 4 + 1])
				if top < 0.06:
					continue
			for t: int in i:
				clean.append(keep[t * 3])
				clean.append(keep[t * 3 + 1])
				clean.append(keep[t * 3 + 2])
		keep = clean
	arr[Mesh.ARRAY_INDEX] = keep

## the triangles of a mesh in connected islands (vertices split at UV seams are welded by position): an Array of
## Arrays of triangle numbers
static func _islands(idx: PackedInt32Array, vs: PackedVector3Array) -> Array:
	var weld := {}
	var root := PackedInt32Array()
	root.resize(vs.size())
	for k in vs.size():
		var key := Vector3i((vs[k] * 20000.0).round())
		if not weld.has(key):
			weld[key] = k
		root[k] = weld[key]
	var parent := {}
	var find := func(f: Callable, a: int) -> int:
		var r := a
		while parent.get(r, r) != r:
			r = parent[r]
		return r
	for t in range(0, idx.size(), 3):
		var a: int = find.call(find, root[idx[t]])
		for j in [1, 2]:
			var b: int = find.call(find, root[idx[t + j]])
			if a != b:
				parent[b] = a
	var groups := {}
	for t in range(0, idx.size(), 3):
		var g: int = find.call(find, root[idx[t]])
		if not groups.has(g):
			groups[g] = []
		groups[g].append(t / 3)
	return groups.values()

## The scan's hair, found by its texture (not skin-coloured) in the hair's region of the head (above the brow, over the
## temples, behind the ears), the flag smoothed over neighbouring vertices so its edge is a soft line, then pressed onto
## the skull by that flag. Writes the flag to CUSTOM0.w and the moved positions (head space and mesh space) back.
static func _press_hair(arr: Array, hs: PackedFloat32Array, m: Material, skull: HairBuilder, origin: Vector3, unit: float, cal: Vector3) -> void:
	var std := m as StandardMaterial3D
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	if not std or not std.albedo_texture or idx.is_empty() or uvs.is_empty():
		return
	var img := std.albedo_texture.get_image()
	if not img or (img.is_compressed() and img.decompress() != OK):
		return
	var w := img.get_width()
	var h := img.get_height()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := vs.size()
	var flag := PackedFloat32Array()
	flag.resize(n)
	for k in n:
		var p := Vector3(hs[k * 4], hs[k * 4 + 1], hs[k * 4 + 2])
		var region := p.y > 0.106 or (p.z < -0.012 and p.y > -0.004) or (absf(p.x) > 0.058 and p.y > 0.072 and p.z < 0.025)
		if not region:
			continue
		var c := img.get_pixel(clampi(int(uvs[k].x * w), 0, w - 1), clampi(int(uvs[k].y * h), 0, h - 1))
		var mx := maxf(c.r, maxf(c.g, c.b))
		var mn := minf(c.r, minf(c.g, c.b))
		var sat := (mx - mn) / (mx + 1e-4)
		var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
		var skin := c.r - c.b > 0.06 and sat > 0.15 and sat < 0.8 and lum > 0.12
		# a lock standing well off the skull is hair whatever its texel says (strands kept sticking up)
		var d0 := (p - skull.centre)
		var off := d0.length() > skull.radius_at(d0.normalized()) * 1.07
		flag[k] = 0.0 if skin and not off else 1.0
	# smooth the flag over the mesh: neighbours by triangle, a few passes (vertices split at UV seams share by position)
	var nb: Array = []
	nb.resize(n)
	for k in n:
		nb[k] = PackedInt32Array()
	for t in range(0, idx.size(), 3):
		for a in 3:
			(nb[idx[t + a]] as PackedInt32Array).append(idx[t + (a + 1) % 3])
			(nb[idx[t + a]] as PackedInt32Array).append(idx[t + (a + 2) % 3])
	for _pass in 4:
		var next := flag.duplicate()
		for k in n:
			var ns: PackedInt32Array = nb[k]
			if ns.is_empty():
				continue
			var sum := 0.0
			for j in ns:
				sum += flag[j]
			next[k] = flag[k] * 0.4 + sum / ns.size() * 0.6
		flag = next
	for k in n:
		var f := smoothstep(0.25, 0.75, flag[k])
		hs[k * 4 + 3] = f
		if f <= 0.0:
			continue
		var p := Vector3(hs[k * 4], hs[k * 4 + 1], hs[k * 4 + 2])
		var d := (p - skull.centre).normalized()
		var on := skull.centre + d * skull.radius_at(d) * 0.995
		var q := p.lerp(on, f)
		hs[k * 4] = q.x
		hs[k * 4 + 1] = q.y
		hs[k * 4 + 2] = q.z
		vs[k] = (q - cal) * unit + origin
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = _normals(vs, idx, arr[Mesh.ARRAY_NORMAL])

## the head texture's skin brightness as the skin shader sees it (linear, the median over skin-like texels), cached per
## texture; 0 when the image can't be read
static var _lum_cache := {}
static func _measured_lum(m: Material) -> float:
	var std := m as StandardMaterial3D
	if not std or not std.albedo_texture:
		return 0.0
	var key := std.albedo_texture.resource_path if std.albedo_texture.resource_path != "" else str(std.albedo_texture.get_rid())
	if _lum_cache.has(key):
		return _lum_cache[key]
	var img := std.albedo_texture.get_image()
	if not img or (img.is_compressed() and img.decompress() != OK):
		return 0.0
	img = img.duplicate()
	img.resize(96, 96, Image.INTERPOLATE_BILINEAR)
	var ls: Array[float] = []
	for y in 96:
		for x in 96:
			var c := img.get_pixel(x, y).srgb_to_linear()
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			var sat := (mx - mn) / (mx + 1e-4)
			var l := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
			# the shader's own skin test (skin_shader.gd `k`)
			if c.r - c.b > 0.05 and sat > 0.25 and sat < 0.78 and l > 0.035 and c.b <= c.g + 0.04:
				ls.append(l)
	var out := 0.0
	if ls.size() > 50:
		ls.sort()
		out = ls[int(ls.size() * 0.6)]
	_lum_cache[key] = out
	return out

static func _sample_skin(m: Material) -> Variant:
	var std := m as StandardMaterial3D
	if not std or not std.albedo_texture:
		return null
	var img := std.albedo_texture.get_image()
	if not img:
		return null
	if img.is_compressed() and img.decompress() != OK:
		return null
	img = img.duplicate()
	img.resize(96, 96, Image.INTERPOLATE_BILINEAR)
	# the lit skin only: a plain average took in the beard, brows and shadowed creases, and the hands came out far darker
	# than the face (polish, Nov 22) — so the skin-like pixels between the 70th and 97th percentile of brightness
	var found: Array = []
	for y in 96:
		for x in 96:
			var c := img.get_pixel(x, y)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			var sat := (mx - mn) / (mx + 1e-4)
			var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
			if c.r - c.b > 0.06 and sat > 0.15 and sat < 0.8 and lum > 0.12 and c.b <= c.g + 0.04:
				found.append([lum, c])
	if found.size() <= 50:
		return null
	found.sort_custom(func(a, b): return a[0] < b[0])
	var sum := Color(0, 0, 0)
	var lo := int(found.size() * 0.7)
	var hi := int(found.size() * 0.97)
	for i in range(lo, hi):
		sum += found[i][1]
	var n := float(hi - lo)
	var c := Color(sum.r / n, sum.g / n, sum.b / n)
	# the face's texture carries baked highlights the bare arms don't get: a little less red so they sit with it
	var l := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
	c = c.lerp(Color(l, l, l), 0.35) * 1.1
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))

## one stretch of the neck tube between rings (see _neck); `fabric` gives the vertices the outfit shader's coordinates for
## the top just under the collar (zone 5, front / side by the ring angle)
func _neck_tube(rings: Array, a: Vector3, up: Vector3, side: Vector3, fwd: Vector3, span: float, r: float, fabric: bool) -> Array:
	var seg := 16
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var neck_h := float(Outfits.landmarks("civ-%s-%s" % [look.get("frame", ""), look.get("body", "")]).get("neck", 0.29))
	for ring: Array in rings:
		# low on the neck the throat sits back and the tube is flatter front to back, so it stays inside a hood's ring
		var low := clampf(1.0 - float(ring[0]) / 0.6, 0.0, 1.0) if not fabric else 0.0
		var c := a + up * span * float(ring[0]) - fwd * r * 0.14 * low
		for k in seg:
			var ang := k * TAU / seg
			var dir := side * cos(ang) + fwd * sin(ang) * (0.92 - 0.14 * low)
			vs.append(c + dir * r * float(ring[1]))
			ns.append(dir.normalized())
			var wh := float(ring[2])
			bones.append_array([0, 1, 0, 0])
			wts.append_array([1.0 - wh, wh, 0.0, 0.0])
			if fabric:
				# zone 5 in red (zone × 20 / 255), mid jitter, no forward offset; UV = (across, 1 − height), UV2 = (front, 1 − out)
				cols.append(Color(100.0 / 255.0, 0.5, 0.5))
				uv.append(Vector2(cos(ang) * 0.06, 1.0 - (neck_h - 0.015)))
				uv2.append(Vector2(sin(ang), 1.0))
	var idx := PackedInt32Array()
	for i in rings.size() - 1:
		for k in seg:
			var p0 := i * seg + k
			var p1 := i * seg + (k + 1) % seg
			var q0 := p0 + seg
			var q1 := p1 + seg
			idx.append_array([p0, q0, p1, p1, q0, q1])
	# which way the triangles face: outward from the axis. Godot's front faces wind clockwise, so a triangle whose
	# counter-clockwise normal points OUT is the one to flip (Dec 5: the other way round, the tube's front was culled and
	# what showed was the inside of its back wall, normals facing away — the creator's and the title's rim lights from
	# behind lit it pale grey on every face)
	var tri_n := (vs[idx[1]] - vs[idx[0]]).cross(vs[idx[2]] - vs[idx[0]])
	if tri_n.dot(ns[idx[0]]) > 0.0:
		for t in range(0, idx.size(), 3):
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = wts
	arr[Mesh.ARRAY_INDEX] = idx
	if fabric:
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
	return arr

## The body's back in the hair's space: for each 4 cm band below the head, the back surface's depth (the furthest-back
## body vertex near the spine) — long hair lies on it (hair_builder.gd `curtain`). Cached per body and head.
static var _back_cache := {}
func _back_profile(hair_to_skel: Transform3D, top: float, head_id: String) -> Dictionary:
	var key := "%s|%s|%s" % [look.get("frame", ""), look.get("body", ""), head_id]
	if _back_cache.has(key):
		return _back_cache[key]
	var inv := hair_to_skel.affine_inverse()
	var out := {}
	for mi in _body_meshes:
		if not is_instance_valid(mi) or String((mi as Node).name).begins_with("Piece_"):
			continue
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var step := maxi(1, vs.size() / 12000)
		for k in range(0, vs.size(), step):
			var h := inv * vs[k]
			if absf(h.x) > 0.05 or h.y > top - 0.08 or h.y < top - 0.6:
				continue
			var band := int(floor(h.y / 0.04))
			out[band] = minf(float(out.get(band, INF)), h.z)
	_back_cache[key] = out
	return out

## The neck (owner, Nov 28: "Male and female operator necks dont show up, robot is fine"): the bodies' necks stop at the
## Head bone and the scanned heads lose their own neck stub under the jaw (_trim_collar), so between collar and chin there
## was a band of nothing. A skinned tube in the skin tone fills it: its foot rides the Neck bone, its top rides the Head
## bone and tucks up inside the skull, so it bends with a turn of the head instead of poking through the jaw.
var neck_mesh: MeshInstance3D
var neck_collar := false
var _outfit_mat: ShaderMaterial
## an armour body's throat (real_body): the body keeps its own neck up to just over the collar, and a slim skin-toned
## tube from the Neck bone up into the skull closes the gap to the face. The built neck's flared foot and its width
## stood out over the armour as a skin-toned bib (Dec 2)
const REAL_NECK_SHADER := """
shader_type spatial;
uniform vec3 top : source_color;
uniform vec3 bot : source_color;
varying float h;
void vertex() { h = UV.y; }
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(top, bot, smoothstep(0.15, 1.0, h)) * (1.0 - 0.35 * rim * rim);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
"""
static var _real_neck_shader: Shader
func _real_neck(head_bone: int) -> void:
	var ni := _bone(skeleton, "Neck")
	if ni < 0 or head_bone < 0:
		return
	var nr := skeleton.get_bone_global_rest(ni)
	var hp := skeleton.get_bone_global_rest(head_bone).origin
	var lo := nr.origin.lerp(hp, 0.1)
	var hi := hp + (hp - nr.origin).normalized() * 0.05
	var up := hi - lo
	var cm := CylinderMesh.new()
	var r := (0.05 if String(look.get("body", "male")) == "male" else 0.04) * 1.22
	cm.top_radius = r * 0.94
	cm.bottom_radius = r
	cm.height = up.length()
	cm.radial_segments = 20
	cm.rings = 2
	cm.cap_top = false
	cm.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.name = "NeckTube"
	mi.mesh = cm
	var tone: Color = _tex_skin if _tex_skin != null else _scalp_tone()
	# _sample_skin greys the face's colour; against the face itself the neck takes some warmth back (as _neck does)
	tone = Color.from_hsv(tone.h, minf(tone.s * 1.3, 1.0), tone.v * 0.94)
	if _real_neck_shader == null:
		_real_neck_shader = Shader.new()
		_real_neck_shader.code = REAL_NECK_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = _real_neck_shader
	var top := tone.darkened(0.16)
	var bot := tone.darkened(0.42)
	sm.set_shader_parameter("top", Color(top.r, top.g, top.b))
	sm.set_shader_parameter("bot", Color(bot.r, bot.g, bot.b))
	mi.material_override = sm
	var att := BoneAttachment3D.new()
	att.bone_idx = ni
	skeleton.add_child(att)
	att.add_child(mi)
	var y := up.normalized()
	var x := y.cross(Vector3.FORWARD).normalized() if absf(y.dot(Vector3.FORWARD)) < 0.95 else y.cross(Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.transform = nr.affine_inverse() * Transform3D(Basis(x, y, z), (lo + hi) * 0.5)

func _neck(head_b: int) -> void:
	var neck_b := _bone(skeleton, "Neck")
	if neck_b < 0:
		return
	var rn := skeleton.get_bone_global_rest(neck_b)
	var rh := skeleton.get_bone_global_rest(head_b)
	var a := rn.origin
	var b := rh.origin
	var span := a.distance_to(b)
	if span < 1e-4:
		return
	var up := (b - a) / span
	var side := up.cross(Vector3.FORWARD).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	var fwd := side.cross(up).normalized()
	var female := String(look.get("body", "male")) == "female"
	var r := span * (0.66 if female else 0.78)
	# rings: [height along the neck in spans, radius × r, weight on the Head bone]
	# The foot flares out under the collar and fills the body's open neckline; it is a surface of its own that wears the
	# outfit's fabric (dress() gives it the body's outfit material, its vertices say "the top, just under the collar"), so
	# it reads as the neckline's rim. In skin it came out through every collar as a pale bib (operators and NPCs pass,
	# Nov 28). The neck above it is skin and tapers up inside the skull.
	var collar := [[-1.1, 1.62, 0.0], [-0.55, 1.3, 0.0], [-0.3, 1.16, 0.0]]
	var bare := [[-0.3, 1.16, 0.0], [0.0, 1.1, 0.0], [0.5, 1.0, 0.0], [1.0, 0.96, 0.55], [1.55, 0.88, 1.0], [2.0, 0.66, 1.0]]
	var m := ArrayMesh.new()
	for part in 2:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _neck_tube(collar if part == 0 else bare, a, up, side, fwd, span, r, part == 0))
	neck_collar = true
	var sk := Skin.new()
	sk.add_bind(neck_b, rn.affine_inverse())
	sk.add_bind(head_b, rh.affine_inverse())
	neck_mesh = MeshInstance3D.new()
	neck_mesh.name = "Neck"
	neck_mesh.mesh = m
	neck_mesh.skin = sk
	var mat := StandardMaterial3D.new()
	# between the body's skin tone and the face's own (the scan's skin), so the neck joins both
	# a chosen skin tone is what the face is retinted to, so the neck takes it; a head left as modelled, its own skin
	var tone := _scalp_tone()
	if _tex_skin != null and Catalog.swatch("skin", look.skin) == null:
		tone = tone.lerp(_tex_skin, 0.75)
	# _sample_skin greys the face's colour for the arms' sake; the neck sits against the face itself, so it takes some
	# of that warmth back (it read mauve beside the women's faces), a little darker in the jaw's shadow
	tone = Color.from_hsv(tone.h, minf(tone.s * 1.3, 1.0), tone.v * 0.94)
	mat.albedo_color = tone
	mat.roughness = 0.55
	mat.metallic_specular = 0.4
	mat.backlight_enabled = true
	mat.backlight = tone * 0.3
	neck_mesh.set_surface_override_material(0, _outfit_mat if _outfit_mat else mat)
	neck_mesh.set_surface_override_material(1, mat)
	skeleton.add_child(neck_mesh)
	neck_mesh.skeleton = neck_mesh.get_path_to(skeleton)

## A skin swatch as a surface colour. The swatches are how skin should look on screen, and used straight as albedo they
## were far too bright and too saturated once lit: porcelain is 0.71 linear, brighter than paper; the scanned heads'
## own skin is 0.22–0.36. NPCs came out chalk white, neon orange or flat black (operators and NPCs pass, Nov 28). So the
## brightness is mapped onto real skin albedo (≈0.08 very dark … 0.4 very light: darker read as flat black) and the colour toned down by a fifth.
static func _true_skin(c: Color) -> Color:
	var lin := c.srgb_to_linear()
	var l := 0.3 * lin.r + 0.59 * lin.g + 0.11 * lin.b
	if l <= 1e-4:
		return c
	var target := 0.06 + 0.45 * pow(l, 0.9)     # deep 0.08 · tan 0.18 · fair 0.32 · porcelain 0.39
	var out := lin * (target / l)
	out = out.lerp(Color(target, target, target), 0.2)
	return Color(clampf(out.r, 0.0, 1.0), clampf(out.g, 0.0, 1.0), clampf(out.b, 0.0, 1.0)).linear_to_srgb()

## a bare scalp's colour: the chosen skin tone, the head's own skin, or a warm tone at its skin brightness
func _scalp_tone() -> Color:
	var tone: Variant = Catalog.swatch("skin", look.skin)
	if tone != null:
		return _true_skin(tone)
	if _tex_skin != null:
		return _tex_skin
	return Color(_skin_lum * 1.9, _skin_lum * 1.35, _skin_lum * 1.05).linear_to_srgb()

const HAIR_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// built hair: fine streaks along the strands (or tight curls), a shifted highlight, and a bumped surface so caps read as hair
uniform vec3 tint : source_color = vec3(0.07);
uniform float curly = 0.0;
uniform float knit = 0.0;
// under a beanie, cap or bandana: the hair above the band is pressed inside the headgear's shell instead of poking
// through it (skull_c / skull_r are the fitted skull in head space; tuck_k how far out the shell sits, in skull radii)
uniform float tuck = 0.0;
uniform vec3 skull_c = vec3(0.0, 0.09, -0.005);
uniform vec3 skull_r = vec3(0.085, 0.11, 0.1);
uniform float tuck_k = 1.12;
// the wind in loose hair (owner, Dec 26: "moves … hair"; the `wind` global, scripts/world/weather.gd): what hangs below
// the skull's middle (long hair, a ponytail's tail) streams downwind and flutters, the ends most; hair cut close to
// the scalp barely stirs; nothing moves indoors (interior_view calms the wind)
global uniform vec4 wind;
vec3 hair_wind(vec3 v, vec3 sc, mat4 model, float t) {
	float hang = clamp((sc.y - 0.02 - v.y) / 0.25, 0.0, 1.0);
	float m = length(model[0].xyz);
	vec3 wl = inverse(mat3(model)) * vec3(wind.x, 0.0, wind.y);
	wl = length(wl) > 1e-5 ? normalize(wl) : vec3(1.0, 0.0, 0.0);
	float st = wind.z * (0.55 + 0.65 * wind.w);
	float fl = sin(t * (5.0 + 6.0 * st) + v.y * 31.0 + v.x * 23.0) + 0.5 * sin(t * (8.5 + 7.0 * st) + v.z * 41.0);
	return (wl * (st * 0.075 + fl * 0.007 * (0.3 + st)) + vec3(0.0, fl * 0.003 * st, 0.0)) * hang * hang / max(m, 1e-4);
}
void vertex() {
	if (tuck < 0.5) {
		VERTEX += hair_wind(VERTEX, skull_c, MODEL_MATRIX, TIME);
	}
	if (tuck > 0.5) {
		vec3 v = VERTEX - skull_c;
		float k = length(v / skull_r);
		if (k > tuck_k) {
			float up = smoothstep(-0.015, 0.02, v.y);
			VERTEX = mix(VERTEX, skull_c + v / k * tuck_k, up);
		}
	}
}
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float streak(vec2 uv) {
	float a = n1(vec2(uv.x * 160.0, uv.y * 3.0)) * 0.6 + n1(vec2(uv.x * 420.0, uv.y * 6.0)) * 0.4;
	float c = n1(uv * vec2(90.0, 90.0)) * 0.5 + n1(uv * vec2(230.0, 230.0)) * 0.5;
	float k = abs(sin(uv.x * 260.0)) * 0.7 + 0.3 * n1(uv * vec2(40.0, 400.0));
	return knit > 0.5 ? k : mix(a, c, curly);
}
void fragment() {
	float s = streak(UV);
	float e = 0.002;
	float sx = streak(UV + vec2(e, 0.0)) - s;
	float sy = streak(UV + vec2(0.0, e)) - s;
	NORMAL = normalize(NORMAL + (TANGENT * sx + BINORMAL * sy) * (knit > 0.5 ? 2.5 : 4.0));
	ALBEDO = tint * COLOR.rgb * (0.38 + 0.62 * s);
	ROUGHNESS = knit > 0.5 ? 0.95 : mix(0.42, 0.62, s);
	SPECULAR = knit > 0.5 ? 0.15 : 0.5;
	// a soft sheen along the strand direction
	float sheen = pow(1.0 - abs(dot(normalize(BINORMAL), VIEW)), 6.0);
	EMISSION = tint * sheen * 0.12 * (1.0 - knit);
}
"""
static var _hair_shader: Shader

## one shell of loose strands: the hair mesh pushed out along its normals by `layer` (0..1 of 7 mm), only the strands
## kept (a scissor on a strand noise that thins toward the outer shells), shaded like the hair under it
const HAIR_SHELL := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.07);
uniform float layer = 0.5;
uniform float curly = 0.0;
uniform float push = 0.007;
uniform vec3 skull_c = vec3(0.0, 0.09, -0.005);
// the wind in loose hair (owner, Dec 26: "moves … hair"; the `wind` global, scripts/world/weather.gd): what hangs below
// the skull's middle (long hair, a ponytail's tail) streams downwind and flutters, the ends most; hair cut close to
// the scalp barely stirs; nothing moves indoors (interior_view calms the wind)
global uniform vec4 wind;
vec3 hair_wind(vec3 v, vec3 sc, mat4 model, float t) {
	float hang = clamp((sc.y - 0.02 - v.y) / 0.25, 0.0, 1.0);
	float m = length(model[0].xyz);
	vec3 wl = inverse(mat3(model)) * vec3(wind.x, 0.0, wind.y);
	wl = length(wl) > 1e-5 ? normalize(wl) : vec3(1.0, 0.0, 0.0);
	float st = wind.z * (0.55 + 0.65 * wind.w);
	float fl = sin(t * (5.0 + 6.0 * st) + v.y * 31.0 + v.x * 23.0) + 0.5 * sin(t * (8.5 + 7.0 * st) + v.z * 41.0);
	return (wl * (st * 0.075 + fl * 0.007 * (0.3 + st)) + vec3(0.0, fl * 0.003 * st, 0.0)) * hang * hang / max(m, 1e-4);
}

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	VERTEX += NORMAL * push * layer + hair_wind(VERTEX, skull_c, MODEL_MATRIX, TIME);
}
void fragment() {
	float straight = n1(vec2(UV.x * 520.0, UV.y * 7.0)) * 0.7 + n1(vec2(UV.x * 1300.0, UV.y * 15.0)) * 0.3;
	float curl = n1(UV * vec2(260.0, 260.0)) * 0.6 + n1(UV * vec2(640.0, 640.0)) * 0.4;
	float s = mix(straight, curl, curly);
	ALPHA = step(0.42 + 0.33 * layer, s);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = tint * (0.5 + 0.7 * s) * (0.75 + 0.35 * layer);
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
	BACKLIGHT = tint * 0.6;
}
"""
static var _shell_shader: Shader
static func hair_shell_material(col: Color, curly: bool, layer: float) -> ShaderMaterial:
	if not _shell_shader:
		_shell_shader = Shader.new()
		_shell_shader.code = HAIR_SHELL
	var m := ShaderMaterial.new()
	m.shader = _shell_shader
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("curly", 1.0 if curly else 0.0)
	m.set_shader_parameter("layer", layer)
	return m

static func hair_material(col: Color, curly := false, knit := false) -> ShaderMaterial:
	if not _hair_shader:
		_hair_shader = Shader.new()
		_hair_shader.code = HAIR_SHADER
	var m := ShaderMaterial.new()
	m.shader = _hair_shader
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("curly", 1.0 if curly else 0.0)
	m.set_shader_parameter("knit", 1.0 if knit else 0.0)
	return m

## what the operator wears on the body (asset catalog part 2 §4: jewelry, watches, backpacks): `look.wear` is a list of
## ids from WEAR, each a small mesh on a body bone — built upright in model space at the bone's rest and parented to a
## BoneAttachment3D, so it rides the bone through every clip. Robots wear none.
const WEAR := [
	{ "id": "chain", "label": "Chain", "blurb": "A gold chain with a ▽ pendant." },
	{ "id": "earrings", "label": "Earrings", "blurb": "Small hoops, both ears." },
	{ "id": "watch", "label": "Watch", "blurb": "A steel watch, left wrist." },
	{ "id": "backpack", "label": "Backpack", "blurb": "A slim tactical pack between the shoulders." },
	{ "id": "rings", "label": "Rings", "blurb": "Two rings on the right hand." },
]
## carried things (asset catalog "Everyday civilian life"): civilians.gd rolls these into a walker's `wear` so the
## crowd carries shopping bags, phones, coffee, parcels, umbrellas and pushes strollers; not in the creator's menu
const CARRY := ["bag", "phone", "coffee", "package", "umbrella", "stroller"]
var _wear_nodes: Array[Node] = []

static func wear_ids() -> Array[String]:
	var out: Array[String] = []
	for w in WEAR:
		out.append(String(w.id))
	return out

func _wear() -> void:
	for n in _wear_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_wear_nodes.clear()
	if look.body == "robot" or not skeleton:
		return
	var wear: Array = look.get("wear", [])
	var gold := _mat(Color(0.95, 0.75, 0.3), 0.25, 1.0)
	var steel := _mat(Color(0.75, 0.77, 0.8), 0.3, 0.9)
	var cloth := _mat(Color(0.12, 0.12, 0.14), 0.85, 0.0)
	for id in wear:
		match String(id):
			"helmet":
				# a full-face riding helmet over the head (street_slice puts it on for the bikes): the shell, a dark visor
				var hh := _on_bone("Head", Vector3(0, 0.085, 0.012))
				if hh:
					var shell := SphereMesh.new()
					shell.radius = 0.125
					shell.height = 0.25
					shell.radial_segments = 20
					shell.rings = 10
					var sm := MeshInstance3D.new()
					sm.mesh = shell
					sm.scale = Vector3(1.0, 1.1, 1.14)
					sm.material_override = _mat(Color(0.12, 0.1, 0.16), 0.25, 0.4)
					hh.add_child(sm)
					var visor := MeshInstance3D.new()
					var vm := BoxMesh.new()
					vm.size = Vector3(0.17, 0.065, 0.03)
					visor.mesh = vm
					visor.position = Vector3(0, -0.01, 0.13)
					visor.material_override = _mat(Color(0.05, 0.06, 0.08), 0.08, 0.6)
					hh.add_child(visor)
					var stripe := MeshInstance3D.new()
					var stm := BoxMesh.new()
					stm.size = Vector3(0.02, 0.2, 0.16)
					stripe.mesh = stm
					stripe.position = Vector3(0, 0.07, -0.02)
					stripe.material_override = _mat(Color(0.95, 0.4, 0.1), 0.4, 0.2)
					hh.add_child(stripe)
			"chain":
				var h := _on_bone("Neck", Vector3(0, -0.09, 0.07))
				if h:
					var band := TorusMesh.new()
					band.inner_radius = 0.085
					band.outer_radius = 0.093
					band.rings = 10
					band.ring_segments = 6
					var bm := MeshInstance3D.new()
					bm.mesh = band
					bm.rotation.x = 0.35
					bm.material_override = gold
					h.add_child(bm)
					var pend := MeshInstance3D.new()
					var pm := PrismMesh.new()
					pm.size = Vector3(0.036, 0.04, 0.008)
					pend.mesh = pm
					pend.rotation.x = PI
					pend.position = Vector3(0, -0.075, 0.1)
					pend.material_override = gold
					h.add_child(pend)
			"earrings":
				for sx in [-1.0, 1.0]:
					var h2 := _on_bone("Head", Vector3(sx * 0.08, -0.025, -0.01))
					if h2:
						var ring := TorusMesh.new()
						ring.inner_radius = 0.012
						ring.outer_radius = 0.0155
						ring.rings = 8
						ring.ring_segments = 6
						var rm := MeshInstance3D.new()
						rm.mesh = ring
						rm.rotation.z = PI * 0.5
						rm.material_override = gold
						h2.add_child(rm)
			"watch":
				var h3 := _on_bone("LeftHand", Vector3(-0.035, 0.0, 0.0))
				if h3:
					var strap := TorusMesh.new()
					strap.inner_radius = 0.03
					strap.outer_radius = 0.038
					strap.rings = 10
					strap.ring_segments = 6
					var sm := MeshInstance3D.new()
					sm.mesh = strap
					sm.rotation.z = PI * 0.5     # the band round the forearm (bone along X in the T-pose)
					sm.material_override = cloth
					h3.add_child(sm)
					var face := MeshInstance3D.new()
					var fm := CylinderMesh.new()
					fm.top_radius = 0.018
					fm.bottom_radius = 0.018
					fm.height = 0.008
					fm.radial_segments = 12
					face.mesh = fm
					face.position = Vector3(0, 0.0, -0.036)
					face.rotation.x = PI * 0.5
					face.material_override = steel
					h3.add_child(face)
					var glass := MeshInstance3D.new()
					var gm := CylinderMesh.new()
					gm.top_radius = 0.014
					gm.bottom_radius = 0.014
					gm.height = 0.002
					gm.radial_segments = 12
					glass.mesh = gm
					glass.position = Vector3(0, 0.0, -0.041)
					glass.rotation.x = PI * 0.5
					var lm := _mat(Color(0.3, 0.9, 1.0), 0.1, 0.0)
					lm.emission_enabled = true
					lm.emission = Color(0.3, 0.9, 1.0)
					lm.emission_energy_multiplier = 1.2
					glass.material_override = lm
					h3.add_child(glass)
			"backpack":
				var h4 := _on_bone("Spine2", Vector3(0, -0.04, -0.17))
				if h4:
					var pack := MeshInstance3D.new()
					var pk := BoxMesh.new()
					pk.size = Vector3(0.3, 0.4, 0.16)
					pack.mesh = pk
					pack.material_override = cloth
					h4.add_child(pack)
					var lid := MeshInstance3D.new()
					var lm2 := BoxMesh.new()
					lm2.size = Vector3(0.26, 0.12, 0.17)
					lid.mesh = lm2
					lid.position = Vector3(0, 0.15, -0.005)
					lid.material_override = _mat(Color(0.18, 0.18, 0.2), 0.8, 0.0)
					h4.add_child(lid)
					for sx in [-0.09, 0.09]:
						var strap2 := MeshInstance3D.new()
						var st := BoxMesh.new()
						st.size = Vector3(0.05, 0.3, 0.03)
						strap2.mesh = st
						strap2.position = Vector3(sx, 0.08, 0.13)
						strap2.rotation.x = -0.5
						strap2.material_override = cloth
						h4.add_child(strap2)
			"bag":
				# a paper shopping bag hanging from the left hand
				var hb := _on_bone("LeftHand", Vector3(0.0, -0.3, 0.02))
				if hb:
					var paper := _mat([Color(0.85, 0.78, 0.65), Color(0.2, 0.2, 0.22), Color(0.6, 0.2, 0.25)][randi() % 3], 0.9, 0.0)
					var bag := MeshInstance3D.new()
					var bb := BoxMesh.new()
					bb.size = Vector3(0.3, 0.34, 0.13)
					bag.mesh = bb
					bag.material_override = paper
					hb.add_child(bag)
					for sx in [-0.08, 0.08]:
						var handle := MeshInstance3D.new()
						var hm := BoxMesh.new()
						hm.size = Vector3(0.012, 0.14, 0.012)
						handle.mesh = hm
						handle.position = Vector3(sx, 0.23, 0.0)
						handle.material_override = cloth
						hb.add_child(handle)
			"phone":
				var hp := _on_bone("RightHand", Vector3(-0.02, -0.06, 0.03))
				if hp:
					var ph := MeshInstance3D.new()
					var pm2 := BoxMesh.new()
					pm2.size = Vector3(0.07, 0.15, 0.008)
					ph.mesh = pm2
					ph.rotation.x = 0.4
					ph.material_override = _mat(Color(0.05, 0.05, 0.06), 0.2, 0.3)
					hp.add_child(ph)
					var scr := MeshInstance3D.new()
					var sm := BoxMesh.new()
					sm.size = Vector3(0.062, 0.135, 0.002)
					scr.mesh = sm
					scr.position = Vector3(0, 0, 0.005)
					scr.rotation.x = 0.4
					var sl := _mat(Color(0.5, 0.75, 1.0), 0.1, 0.0)
					sl.emission_enabled = true
					sl.emission = Color(0.5, 0.75, 1.0)
					sl.emission_energy_multiplier = 1.5
					scr.material_override = sl
					hp.add_child(scr)
			"coffee":
				var hc := _on_bone("RightHand", Vector3(-0.02, -0.08, 0.02))
				if hc:
					var cup := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = 0.042
					cm.bottom_radius = 0.034
					cm.height = 0.13
					cm.radial_segments = 10
					cup.mesh = cm
					cup.material_override = _mat(Color(0.92, 0.9, 0.86), 0.7, 0.0)
					hc.add_child(cup)
					var lid := MeshInstance3D.new()
					var lm3 := CylinderMesh.new()
					lm3.top_radius = 0.044
					lm3.bottom_radius = 0.044
					lm3.height = 0.012
					lm3.radial_segments = 10
					lid.mesh = lm3
					lid.position = Vector3(0, 0.07, 0)
					lid.material_override = _mat(Color(0.15, 0.15, 0.16), 0.5, 0.0)
					hc.add_child(lid)
			"package":
				# a parcel carried against the chest
				var hk := _on_bone("Spine2", Vector3(0, -0.02, 0.26))
				if hk:
					var box := MeshInstance3D.new()
					var bx := BoxMesh.new()
					bx.size = Vector3(0.42, 0.28, 0.3)
					box.mesh = bx
					box.material_override = _mat(Color(0.7, 0.55, 0.38), 0.9, 0.0)
					hk.add_child(box)
					var tape := MeshInstance3D.new()
					var tp := BoxMesh.new()
					tp.size = Vector3(0.06, 0.285, 0.305)
					tape.mesh = tp
					tape.material_override = _mat(Color(0.5, 0.42, 0.3), 0.9, 0.0)
					hk.add_child(tape)
			"umbrella":
				# held over the head: a pole from the right hand up to a canopy above the crown
				var hu := _on_bone("Head", Vector3(0.12, 0.42, 0.0))
				if hu:
					var canopy := MeshInstance3D.new()
					var cone := CylinderMesh.new()
					cone.top_radius = 0.0
					cone.bottom_radius = 0.55
					cone.height = 0.2
					cone.radial_segments = 8
					cone.cap_bottom = false
					canopy.mesh = cone
					var um := _mat([Color(0.1, 0.1, 0.12), Color(0.7, 0.15, 0.2), Color(0.2, 0.3, 0.7)][randi() % 3], 0.7, 0.0)
					um.cull_mode = BaseMaterial3D.CULL_DISABLED
					canopy.material_override = um
					hu.add_child(canopy)
					var pole := MeshInstance3D.new()
					var pl := CylinderMesh.new()
					pl.top_radius = 0.008
					pl.bottom_radius = 0.008
					pl.height = 0.95
					pl.radial_segments = 6
					pole.mesh = pl
					pole.position = Vector3(0, -0.5, 0)
					pole.material_override = steel
					hu.add_child(pole)
			"stroller":
				# pushed ahead of the hips: a frame on four wheels with a hood
				var hs := _on_bone("Hips", Vector3(0, -0.45, 0.8))
				if hs:
					var frame := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6)
					var seat := _mat([Color(0.3, 0.35, 0.5), Color(0.5, 0.25, 0.3), Color(0.25, 0.25, 0.28)][randi() % 3], 0.8, 0.0)
					var body := MeshInstance3D.new()
					var bm2 := BoxMesh.new()
					bm2.size = Vector3(0.4, 0.24, 0.52)
					body.mesh = bm2
					body.position = Vector3(0, 0.3, 0)
					body.material_override = seat
					hs.add_child(body)
					var hood := MeshInstance3D.new()
					var hm2 := BoxMesh.new()
					hm2.size = Vector3(0.42, 0.2, 0.24)
					hood.mesh = hm2
					hood.position = Vector3(0, 0.52, 0.12)
					hood.material_override = seat
					hs.add_child(hood)
					for wx in [-0.2, 0.2]:
						for wz in [-0.25, 0.25]:
							var wheel := MeshInstance3D.new()
							var wm := CylinderMesh.new()
							wm.top_radius = 0.09
							wm.bottom_radius = 0.09
							wm.height = 0.03
							wm.radial_segments = 10
							wheel.mesh = wm
							wheel.rotation.z = PI * 0.5
							wheel.position = Vector3(wx, 0.09, wz)
							wheel.material_override = frame
							hs.add_child(wheel)
					for hx in [-0.2, 0.2]:
						var bar := MeshInstance3D.new()
						var brm := CylinderMesh.new()
						brm.top_radius = 0.012
						brm.bottom_radius = 0.012
						brm.height = 0.7
						brm.radial_segments = 6
						bar.mesh = brm
						bar.position = Vector3(hx, 0.55, -0.45)
						bar.rotation.x = -0.6
						bar.material_override = frame
						hs.add_child(bar)
					var grip := MeshInstance3D.new()
					var gm := CylinderMesh.new()
					gm.top_radius = 0.014
					gm.bottom_radius = 0.014
					gm.height = 0.44
					gm.radial_segments = 6
					grip.mesh = gm
					grip.rotation.z = PI * 0.5
					grip.position = Vector3(0, 0.86, -0.65)
					grip.material_override = frame
					hs.add_child(grip)
			"rings":
				for off in [Vector3(-0.09, -0.005, 0.0), Vector3(-0.09, -0.005, 0.02)]:
					var h5 := _on_bone("RightHand", off)
					if h5:
						var ring2 := TorusMesh.new()
						ring2.inner_radius = 0.0085
						ring2.outer_radius = 0.011
						ring2.rings = 8
						ring2.ring_segments = 6
						var r2 := MeshInstance3D.new()
						r2.mesh = ring2
						r2.rotation.z = PI * 0.5
						r2.material_override = gold
						h5.add_child(r2)

## the Ashen Mark (sky_sovereign.gd): three claw-streaks of warm ash across the top of the left shoulder, riding the upper
## arm through every clip. Off removes them.
var _ashen: Node3D
func ashen_mark(on: bool) -> void:
	if _ashen and is_instance_valid(_ashen):
		_ashen.get_parent().queue_free()
	_ashen = null
	if not on or skeleton == null:
		return
	_ashen = _on_bone("LeftArm", Vector3(-0.005, 0.07, 0.0))
	if _ashen == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.14, 0.12)
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission = Color(1.0, 0.35, 0.1)
	m.emission_energy_multiplier = 0.7
	for i in 3:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.009, 0.005, 0.1)
		mi.mesh = bm
		mi.material_override = m
		mi.position = Vector3(0.0, 0.0, -0.04 + 0.04 * i)
		mi.rotation = Vector3(0.0, 0.45, 0.0)
		_ashen.add_child(mi)

## the head turns toward what the operator looks at (realism pass, Nov 24: "characters & animation"): a LookAtModifier3D
## on the head bone after every clip and the action layer, limited like a neck (75° round, 35° up / down), eased; the
## face's axis is found from the rest pose, since the rigs differ. `at` null lets the head go back to the clip.
var _look: LookAtModifier3D
var _look_target: Marker3D
func head_look(at: Variant) -> void:
	if skeleton == null:
		return
	if _look == null or not is_instance_valid(_look):
		if at == null:
			return
		var hb := _bone(skeleton, "Head")
		if hb < 0:
			return
		_look_target = Marker3D.new()
		_look_target.top_level = true
		add_child(_look_target)
		_look = LookAtModifier3D.new()
		_look.bone_name = skeleton.get_bone_name(hb)
		# which of the head bone's own axes points out of the face (the rig's +Z) and which runs up the neck
		var rest := skeleton.get_bone_global_rest(hb)
		var to_sk := skeleton.global_transform.basis.inverse() * global_transform.basis
		var fwd := (rest.basis.inverse() * (to_sk * Vector3(0, 0, 1))).normalized()
		var up := (rest.basis.inverse() * (to_sk * Vector3(0, 1, 0))).normalized()
		_look.forward_axis = _axis_enum(fwd)
		_look.primary_rotation_axis = _main_axis(up)
		_look.use_secondary_rotation = true
		_look.use_angle_limitation = true
		_look.set("symmetry_limitation", true)
		_look.set("primary_limit_angle", deg_to_rad(150.0))
		_look.set("secondary_limit_angle", deg_to_rad(70.0))
		_look.duration = 0.3
		_look.transition_type = Tween.TRANS_SINE
		_look.influence = 0.75
		skeleton.add_child(_look)
		_look.target_node = _look.get_path_to(_look_target)
	_look.active = at != null
	if at != null:
		_look_target.global_position = at

static func _axis_enum(v: Vector3) -> int:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return SkeletonModifier3D.BONE_AXIS_PLUS_X if v.x > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_X
	if a.y >= a.z:
		return SkeletonModifier3D.BONE_AXIS_PLUS_Y if v.y > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_Y
	return SkeletonModifier3D.BONE_AXIS_PLUS_Z if v.z > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_Z

static func _main_axis(v: Vector3) -> int:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector3.AXIS_X
	return Vector3.AXIS_Y if a.y >= a.z else Vector3.AXIS_Z

## a holder upright in model space at the bone's rest plus `off`, riding the bone
func _on_bone(suffix: String, off: Vector3) -> Node3D:
	var idx := _bone(skeleton, suffix)
	if idx < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_idx = idx
	skeleton.add_child(att)
	_wear_nodes.append(att)
	var rest := skeleton.get_bone_global_rest(idx)
	var holder := Node3D.new()
	holder.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + off)
	att.add_child(holder)
	return holder

static func _mat(col: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## accessory and headgear as simple pieces in head space (landmarks as in skin_shader.gd)
func _gear(hb: HairBuilder, hair_col: Color) -> Node3D:
	var root := Node3D.new()
	var put := func(mesh: Mesh, mat: Material) -> void:
		if mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			root.add_child(mi)
	var tor := func(r: float, tube: float) -> TorusMesh:
		var t := TorusMesh.new()
		t.inner_radius = r - tube
		t.outer_radius = r + tube
		t.rings = 20
		t.ring_segments = 6
		return t
	var face_on := Basis(Vector3.RIGHT, PI / 2)  # torus axis Y -> Z (facing forward)
	match look.accessory:
		"glasses", "shades":
			hb.begin()
			for sx: float in [-1.0, 1.0]:
				hb.add_primitive(tor.call(0.0165, 0.0018), Transform3D(face_on, Vector3(sx * 0.031, 0.068, 0.098)))
				var path: Array[Vector3] = [Vector3(sx * 0.048, 0.07, 0.092), Vector3(sx * 0.068, 0.072, 0.06), Vector3(sx * 0.074, 0.07, 0.0)]
				hb.strand(path, 0.0016, 1)
			var br: Array[Vector3] = [Vector3(-0.015, 0.072, 0.104), Vector3(0, 0.075, 0.107), Vector3(0.015, 0.072, 0.104)]
			hb.strand(br, 0.0015, 2)
			put.call(hb.take(), _mat(Color("#15171b"), 0.3, 0.6))
			hb.begin()
			for sx2: float in [-1.0, 1.0]:
				var lens := CylinderMesh.new()
				lens.top_radius = 0.0158
				lens.bottom_radius = 0.0158
				lens.height = 0.0015
				lens.radial_segments = 20
				hb.add_primitive(lens, Transform3D(face_on, Vector3(sx2 * 0.031, 0.068, 0.098)))
			var lm := _mat(Color(0.05, 0.06, 0.07, 0.92) if look.accessory == "shades" else Color(0.8, 0.9, 1.0, 0.15), 0.05, 0.2)
			lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			put.call(hb.take(), lm)
		"eyepiece":
			hb.begin()
			hb.add_primitive(tor.call(0.019, 0.003), Transform3D(face_on, Vector3(-0.031, 0.068, 0.1)))
			var arm := BoxMesh.new()
			arm.size = Vector3(0.05, 0.008, 0.006)
			hb.add_primitive(arm, Transform3D(Basis(Vector3.UP, -0.9), Vector3(-0.06, 0.075, 0.075)))
			put.call(hb.take(), _mat(Color("#2b2f36"), 0.35, 0.8))
			hb.begin()
			var glass := CylinderMesh.new()
			glass.top_radius = 0.016
			glass.bottom_radius = 0.016
			glass.height = 0.002
			hb.add_primitive(glass, Transform3D(face_on, Vector3(-0.031, 0.068, 0.101)))
			var gm := _mat(Color("#ff3344"), 0.1)
			gm.emission_enabled = true
			gm.emission = Color("#ff3344")
			gm.emission_energy_multiplier = 2.5
			put.call(hb.take(), gm)
		"earpiece":
			hb.begin()
			var bead := SphereMesh.new()
			bead.radius = 0.006
			bead.height = 0.012
			hb.add_primitive(bead, Transform3D(Basis(), Vector3(0.074, 0.062, -0.004)))
			var em := _mat(Color("#41e6ff"), 0.2)
			em.emission_enabled = true
			em.emission = Color("#41e6ff")
			put.call(hb.take(), em)
	match look.headgear:
		"beanie", "beanie-red":
			hb.begin()
			hb.shell(0.024, func(th: float) -> float: return minf(0.5 * PI, HairBuilder.hairline(th) - 0.04), 1.0, 18, 40)
			var ring: Array[Vector3] = []
			for j in 41:
				ring.append(hb.on_skull(minf(0.5 * PI, HairBuilder.hairline(j / 40.0 * TAU) - 0.04), j / 40.0 * TAU, 0.026))
			hb.strand(ring, 0.011, 5, -1.0, 60, 8)
			put.call(hb.take(), hair_material(Color("#8e1f24") if look.headgear == "beanie-red" else Color("#2a2d33"), false, true))
		"cap":
			hb.begin()
			hb.shell(0.016, func(th: float) -> float: return minf(0.46 * PI, HairBuilder.hairline(th) - 0.06), 1.0, 18, 40)
			var brim := CylinderMesh.new()
			brim.top_radius = 0.06
			brim.bottom_radius = 0.06
			brim.height = 0.004
			var front := hb.on_skull(0.42 * PI, 0.0, 0.016)
			hb.add_primitive(brim, Transform3D(Basis(Vector3.RIGHT, 0.18).scaled(Vector3(1.25, 1, 1)), front + Vector3(0, -0.004, 0.035)))
			put.call(hb.take(), _mat(Color("#2c3328"), 0.85))
		"bandana":
			hb.begin()
			hb.shell(0.014, func(th: float) -> float: return HairBuilder.hairline(th) - 0.02, 1.0, 18, 40)
			var knot := SphereMesh.new()
			knot.radius = 0.016
			knot.height = 0.03
			hb.add_primitive(knot, Transform3D(Basis(), hb.on_skull(0.56 * PI, PI, 0.02)))
			put.call(hb.take(), _mat(Color("#6d1a1f"), 0.9))
		"headband":
			hb.begin()
			var band: Array[Vector3] = []
			for j in 41:
				var th := j / 40.0 * TAU
				band.append(hb.on_skull(HairBuilder.hairline(th) - 0.06, th, 0.012))
			hb.strand(band, 0.008, 6, -1.0, 60, 8)
			put.call(hb.take(), _mat(Color("#cfd4da"), 0.8))
	if root.get_child_count() == 0:
		root.free()
		return null
	return root
