extends Node3D
## An operator built from a look (character_store.gd): the frame's body for the chosen type, the cut head skinned onto the body's
## skeleton (sculpted, retinted, marked and bearded by its generated skin shader), the hairstyle and gear riding the Head bone,
## and the body's idle playing. Rebuild by calling build() again.

const Catalog := preload("res://scripts/character/catalog.gd")
const FaceMorphs := preload("res://scripts/character/face_morphs.gd")
const SkinShader := preload("res://scripts/character/skin_shader.gd")
const Outfits := preload("res://scripts/character/outfits.gd")
const HairBuilder := preload("res://scripts/character/hair_builder.gd")
const StandIdle := preload("res://scripts/character/stand_idle.gd")

var look: Dictionary = {}
var body_root: Node3D
var skeleton: Skeleton3D
var head_mesh: MeshInstance3D
var hair_mesh: MeshInstance3D
var _body_meshes: Array = []
## a real person's body (its own clothes in its own texture): no painted outfit, no reshape
var real_body := false
var anim: AnimationPlayer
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
	var hero := Catalog.hero_model(look)
	# the real body wears its own clothes: it is the everyday look in the operator's own clothes; a bought outfit (and a
	# fitting-room trial, and the city's people dressed by outfit) keeps the painted body that can wear any outfit
	var outfit := String(look.get("outfit", ""))
	var own_clothes := outfit == "" or outfit == Outfits.default_for(String(look.get("body", "male")))
	var ps: PackedScene = load(hero if hero != "" else Catalog.body_path(look.frame, look.body, bool(look.get("civ", false)), own_clothes and not bool(look.get("npc", false)), String(look.get("armour_set", ""))))
	body_root = ps.instantiate()
	add_child(body_root)
	skeleton = _find(body_root, "Skeleton3D")
	anim = _find(body_root, "AnimationPlayer")
	_body_meshes = body_root.find_children("*", "MeshInstance3D", true, false)   # the body itself, before the head and hair join
	if not bool(look.get("civ", false)):
		for mi: MeshInstance3D in _body_meshes:
			for si in mi.mesh.get_surface_count():
				mi.set_surface_override_material(si, _two_sided(mi.get_active_material(si)))
	if anim and skeleton and anim.has_animation("idle"):
		StandIdle.install(anim, skeleton)
	if anim and animate and anim.has_animation("idle"):
		anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		anim.play("idle")
	if not skeleton:
		return
	var hb := _bone(skeleton, "Head")
	_head_bone = hb
	if hb >= 0:
		head_point = skeleton.get_bone_global_rest(hb).origin
	if hero != "":
		return    # a whole Meshy character: its own face, hair and clothes
	real_body = Catalog.is_real_body(ps.resource_path)
	if bool(look.get("civ", false)) and String(look.get("body", "")) != "robot":
		_reshape()
	_attach_head(hb)
	if bool(look.get("civ", false)) and String(look.get("body", "")) != "robot":
		if not real_body:
			dress(String(look.get("outfit", "")))
		elif not Catalog.armour_covers_skin(String(look.get("armour_set", "")), ps.resource_path):
			_tint_real_skin()
		# the throat between the face's jaw and the collar (the real bodies' own necks are mostly the head they had)
		_neck_tube(hb)

## a real body's own skin (neck, arms, hands, legs) turned to the face's tone: the person it came from has their own,
## and a pale face on dark hands, or the reverse, read as two people. Skin texels (the same test the face uses) are
## scaled from the body's own lit skin tone to the face's, keeping their shading; the clothes are left as they are
const REAL_SKIN_SHADER := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool has_normal = false;
uniform vec3 from_tone = vec3(0.5, 0.35, 0.28);
uniform vec3 to_tone = vec3(0.5, 0.35, 0.28);
void fragment() {
	// a sharper mip: Meshy's atlas is hundreds of small islands, and the blurred mips mixed hair and skin islands into
	// the dark fabric next to them (flecks down the joggers at creator distance, Nov 23)
	vec3 c = texture(albedo_tex, UV, -0.75).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / (mx + 1e-4);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float k = smoothstep(0.015, 0.05, c.r - c.b) * smoothstep(0.1, 0.2, sat) * (1.0 - smoothstep(0.8, 0.9, sat)) * smoothstep(0.012, 0.035, l) * step(c.b, c.g + 0.04);
	// and no darker than a deep shadow on the body's own skin: near-black fabric with a warm cast (dark joggers) took the
	// skin ratio and came out in orange flecks (Nov 23)
	float own_l = dot(from_tone, vec3(0.3, 0.59, 0.11));
	k *= smoothstep(0.25 * own_l, 0.45 * own_l, l);
	vec3 ratio = to_tone / max(from_tone, vec3(0.01));
	ALBEDO = mix(c, clamp(c * ratio, 0.0, 1.0), k);
	ROUGHNESS = mix(0.8, 0.55, k);
	SPECULAR = mix(0.3, 0.5, k);
	// cloth at half depth: Meshy's fabric normals glinted in white streaks down dark joggers on the phone (Nov 23)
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
			var sm := ShaderMaterial.new()
			sm.shader = _real_shader
			sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			if std.normal_enabled and std.normal_texture:
				sm.set_shader_parameter("normal_tex", std.normal_texture)
				sm.set_shader_parameter("has_normal", true)
			var o := (own as Color).srgb_to_linear()   # the shader works on linear colour
			sm.set_shader_parameter("from_tone", Vector3(o.r, o.g, o.b))
			var t := (_tex_skin as Color).srgb_to_linear()
			sm.set_shader_parameter("to_tone", Vector3(t.r, t.g, t.b))
			mi.set_surface_override_material(si, sm)

## the body's own skin tone where it is surely skin — the hands and forearms (the whole texture's skin-coloured texels
## took in the jeans' torn threads and the trainers): the brightest quarter of the skin-coloured texels under those
## vertices, the same measure the face's tone is taken with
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
	if uv.is_empty() or bones.is_empty():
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

## the everyday body's proportions, set at load: each bone's piece of the body scaled across the bone (in the bone's own
## space, x and z; y runs along it) and blended by the skin weights. The clothed bodies read as a broad, boxy hoodie on
## stick legs (owner, Nov 18: "too bulky / wide", "stiff / stick-like", "wrong proportions", "should look like GTA"):
## a narrower chest and waist, less padding over the shoulders and upper arms, fuller thighs and calves in looser
## joggers. WF_RESHAPE (JSON,
## suffix → [x, z]) overrides it for look-dev
const RESHAPE := {
	"Hips": Vector2(0.97, 1.0), "Spine": Vector2(0.92, 0.97), "Spine1": Vector2(0.9, 0.96), "Spine2": Vector2(0.9, 0.96),
	"Shoulder": Vector2(0.85, 0.9), "UpLeg": Vector2(1.14, 1.12), "Leg": Vector2(1.14, 1.12), "Arm": Vector2(0.93, 0.94),
	"ForeArm": Vector2(0.97, 0.97),
}
## how much of the build each part takes on a real body (1: all of it)
const REAL_BUILD := {
	"Hips": 1.0, "Spine": 1.2, "Spine1": 1.1, "Spine2": 0.9, "Shoulder": 0.5, "Arm": 1.0, "ForeArm": 0.8,
	"UpLeg": 1.0, "Leg": 0.8,
}
static var _reshaped := {}

func _reshape() -> void:
	# the heavy frame is already full in the leg and broadest in the chest: its legs stay, its chest comes in most
	var fr := String(look.get("frame", "cipher"))
	var leg: float = { "nyx": 1.0, "cipher": 0.75, "goliath": 0.0 }.get(fr, 0.75)
	var chest: float = { "nyx": 0.6, "cipher": 1.0, "goliath": 1.35 }.get(fr, 1.0)
	var table: Dictionary = {}
	if real_body:
		# a real person's build is right as it is; the build picked in the creator thins or fills it out (it showed
		# the same body whatever was picked; owner, Nov 18)
		var g: float = { "nyx": 0.84, "cipher": 1.0, "goliath": 1.26 }.get(fr, 1.0)
		for k: String in REAL_BUILD:
			table[k] = Vector2.ONE * (1.0 + (g - 1.0) * float(REAL_BUILD[k]))
	else:
		for k: String in RESHAPE:
			var v: Vector2 = RESHAPE[k]
			var amt := leg if k in ["UpLeg", "Leg"] else (chest if k.begins_with("Spine") or k in ["Hips", "Shoulder"] else 1.0)
			table[k] = Vector2.ONE.lerp(v, amt)
	var env := OS.get_environment("WF_RESHAPE")
	if env != "":
		table = {}
		var d: Dictionary = JSON.parse_string(env)
		for k in d:
			table[k] = Vector2(d[k][0], d[k][1])
	for mi: MeshInstance3D in _body_meshes:
		if mi.skin == null or mi.mesh == null:
			continue
		var key := "%s|%s|%s" % [mi.mesh.resource_path if mi.mesh.resource_path != "" else str(mi.mesh.get_instance_id()), fr, env]
		if _reshaped.has(key):
			mi.mesh = _reshaped[key]
			continue
		var binds: Array[Transform3D] = []
		var scales: Array[Vector2] = []
		for b in mi.skin.get_bind_count():
			binds.append(mi.skin.get_bind_pose(b))
			var nm := String(mi.skin.get_bind_name(b))
			if nm == "" and skeleton and mi.skin.get_bind_bone(b) >= 0:
				nm = skeleton.get_bone_name(mi.skin.get_bind_bone(b))
			var short := nm.get_slice(":", nm.get_slice_count(":") - 1).trim_prefix("mixamorig_")
			for side in ["Left", "Right"]:
				short = short.trim_prefix(side)
			scales.append(table.get(short, Vector2.ONE))
		var out := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(vs.size(), 1)
			for k in vs.size():
				var acc := Vector3.ZERO
				var tot := 0.0
				for j in per:
					var w := ws[k * per + j]
					if w <= 0.0:
						continue
					var bi := bones[k * per + j]
					var sc: Vector2 = scales[bi] if bi < scales.size() else Vector2.ONE
					var q := binds[bi] * vs[k] if bi < binds.size() else vs[k]
					q.x *= sc.x
					q.z *= sc.y
					acc += (binds[bi].affine_inverse() * q if bi < binds.size() else q) * w
					tot += w
				if tot > 0.0:
					vs[k] = acc / tot
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(si, mi.mesh.surface_get_material(si))
			out.surface_set_name(si, mi.mesh.surface_get_name(si))
		_reshaped[key] = out
		mi.mesh = out

## in everyday clothes the creator head's own neck is cut away with its armour collar (skin_shader civ_clip), and the
## body's neck stops short under the jaw: from behind and in the bed close-up there was a gap between head and
## collar, the room showing through (owner's video, Nov 17). A skin-toned neck from the Neck bone up into the skull
## closes it whatever the frame; it follows the Neck bone, and its ends are hidden in the collar and the head.
const NECK_SHADER := """
shader_type spatial;
uniform vec3 top : source_color;
uniform vec3 bot : source_color;
uniform vec3 hair : source_color;
uniform float half_h = 0.05;
uniform float rad = 0.05;
varying float h;
varying vec3 lp;
void vertex() { h = UV.y; lp = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(top, bot, smoothstep(0.15, 1.0, h));
	// the nape: at the back (local +z) the hairline comes down onto the neck in a soft, ragged fade of short hair,
	// so the scan's hair doesn't stop in a hard line over a bare tube (owner's target render, Nov 18)
	float back = smoothstep(-0.2, 0.75, lp.z / rad);
	float fromtop = (half_h - lp.y) / (2.0 * half_h);
	float line = 0.5 + 0.1 * sin(atan(lp.x, lp.z) * 5.0) + 0.08 * hash(floor(UV * vec2(180.0, 70.0)));
	float hairy = back * (1.0 - smoothstep(line - 0.35, line, fromtop));
	float stub = 0.65 + 0.35 * hash(floor(UV * vec2(260.0, 120.0)));
	c = mix(c, hair * stub, clamp(hairy, 0.0, 1.0) * 0.92);
	ALBEDO = c * (1.0 - 0.35 * rim * rim);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
"""
static var _neck_shader: Shader

func _neck_tube(head_bone: int) -> void:
	var ni := _bone(skeleton, "Neck")
	if ni < 0 or head_bone < 0:
		return
	var nr := skeleton.get_bone_global_rest(ni)
	var hp := skeleton.get_bone_global_rest(head_bone).origin
	var lo := nr.origin.lerp(hp, 0.1)
	# up into the skull past the jaw: from behind, the inside of the face's lower edge showed as a dark band above it
	var hi := hp + (hp - nr.origin).normalized() * (0.05 if real_body else 0.02)
	var up := (hi - lo)
	var cm := CylinderMesh.new()
	var r := 0.05 if String(look.get("body", "male")) == "male" else 0.04
	if String(look.get("frame", "")) == "goliath":
		r *= 1.12
	if real_body:
		r *= 1.22   # a real man's neck under a real jaw: a thin tube read as a stalk (Nov 18)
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
	# the face's own lit skin (the head texture's brightest quarter), a shade down under the jaw and darker still into
	# the collar, its sides turning away into shadow so it reads round: a flat colour read as a pasted-on block from
	# behind (owner, Nov 18: "the head-to-neck connection should be seamless")
	var tone: Color = _tex_skin if _tex_skin != null else _scalp_tone()
	var sm := ShaderMaterial.new()
	if _neck_shader == null:
		_neck_shader = Shader.new()
		_neck_shader.code = NECK_SHADER
	sm.shader = _neck_shader
	var top := tone.darkened(0.16 if real_body else 0.3)
	# Colors, not Vector3s: a source_color vec3 handed a Vector3 skips the sRGB-to-linear step on the Forward+ and
	# Mobile renderers, and the neck came out a pale bandage on the phone (seen on the Mobile renderer, Nov 22; the
	# look-dev ran on Compatibility, which hid it)
	sm.set_shader_parameter("top", Color(top.r, top.g, top.b))
	var bot := tone.darkened(0.42)
	sm.set_shader_parameter("bot", Color(bot.r, bot.g, bot.b))
	var hc: Variant = Catalog.swatch("hairColors", look.hairColor)
	var hcol: Color = hc if hc != null else Color("#120f0e")
	var bald := String(look.get("hair", "")) in ["", "none", "bald", "shaved"]
	sm.set_shader_parameter("hair", Color(hcol.r, hcol.g, hcol.b) if not bald else Color(top.r, top.g, top.b))
	sm.set_shader_parameter("half_h", up.length() * 0.5)
	sm.set_shader_parameter("rad", r)
	mi.material_override = sm
	var att := BoneAttachment3D.new()
	att.bone_idx = ni
	skeleton.add_child(att)
	att.add_child(mi)
	# rest pose: the tube along Neck → Head, set in the Neck bone's frame
	var y := up.normalized()
	var x := y.cross(Vector3.FORWARD).normalized() if absf(y.dot(Vector3.FORWARD)) < 0.95 else y.cross(Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.transform = nr.affine_inverse() * Transform3D(Basis(x, y, z), (lo + hi) * 0.5)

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
	# in everyday clothes the head sits a little lower and fuller on the shoulders: on the long civ neck it read small
	# and perched (owner, Nov 18: "wrong proportions"). Hair, the head's gear and its worn pieces move with it
	var civ := bool(look.get("civ", false)) and String(look.get("body", "")) != "robot"
	_head_scale = HEAD_SCALE if civ else 1.0
	_head_drop = Vector3(0, -HEAD_DROP, 0) if civ else Vector3.ZERO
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
	for s in src_mesh.get_surface_count():
		var arr := src_mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var custom := PackedFloat32Array()
		custom.resize(vs.size() * 4)
		var sculpt := not robot and not FaceMorphs.is_neutral(look.morphs)
		for k in vs.size():
			var p := (vs[k] - head_rest.origin) / unit + cal
			if sculpt:
				var dp := FaceMorphs.displacement(look.morphs, p)
				p += dp
				vs[k] = vs[k] + dp * unit
			if _head_scale != 1.0 or _head_drop != Vector3.ZERO:
				vs[k] = head_rest.origin + (vs[k] - head_rest.origin) * _head_scale + _head_drop
			custom[k * 4] = p.x
			custom[k * 4 + 1] = p.y
			custom[k * 4 + 2] = p.z
			head_pts.append(p)
		arr[Mesh.ARRAY_VERTEX] = vs
		if bool(look.get("civ", false)) and not robot and arr[Mesh.ARRAY_INDEX] != null:
			arr[Mesh.ARRAY_INDEX] = _drop_flecks(arr[Mesh.ARRAY_INDEX], custom)
		if sculpt:
			arr[Mesh.ARRAY_NORMAL] = _normals(vs, arr[Mesh.ARRAY_INDEX], arr[Mesh.ARRAY_NORMAL])
		arr[Mesh.ARRAY_CUSTOM0] = custom
		var fmt: int = (src_mesh as ArrayMesh).surface_get_format(s) if src_mesh is ArrayMesh else 0
		var flags: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _head_material(src_mesh.surface_get_material(s), robot))
	head_mesh = MeshInstance3D.new()
	head_mesh.name = "Head"
	head_mesh.mesh = mesh
	head_mesh.skin = _align_binds(_fit_skin(src.skin, skeleton), hsk, skeleton)
	var head_turn := _turn_from(head_rest.basis, skeleton.get_bone_global_rest(body_head).basis) if body_head >= 0 else Transform3D.IDENTITY
	skeleton.add_child(head_mesh)
	head_mesh.skeleton = head_mesh.get_path_to(skeleton)
	hroot.free()
	if body_head < 0:
		return
	# hair and gear on the body's Head bone, built in head space and placed where the head's own Head bone rests
	var att := BoneAttachment3D.new()
	att.bone_idx = body_head
	skeleton.add_child(att)
	var holder := Node3D.new()
	holder.transform = head_turn * head_rest.affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * unit * _head_scale), head_rest.origin + _head_drop - cal * unit * _head_scale)
	att.add_child(holder)
	var hb := HairBuilder.new()
	hb.fit_skull(head_pts)

	var style := Catalog.find("hair", look.hair)
	var hair_hex: Variant = Catalog.swatch("hairColors", look.hairColor)
	var hair_col: Color = hair_hex if hair_hex != null else Color("#120f0e")
	if not robot and style.get("kind", "authored") != "authored":
		var sc := MeshInstance3D.new()
		sc.mesh = hb.scalp()
		var sm := StandardMaterial3D.new()
		sm.albedo_color = _scalp_tone()
		sm.roughness = 0.6
		sc.material_override = sm
		holder.add_child(sc)
	var hm := hb.build(style) if not robot else null
	if hm:
		hair_mesh = MeshInstance3D.new()
		hair_mesh.mesh = hm
		var curly := false
		for part: Dictionary in style.get("parts", []):
			if part.kind == "afro" or part.get("curl", false):
				curly = true
		hair_mesh.material_override = hair_material(hair_col, curly)
		holder.add_child(hair_mesh)
	var gear := _gear(hb, hair_col)
	if gear:
		holder.add_child(gear)
	_wear()
	# headgear over built hair: tuck the hair under it (a beanie's shell sits 24 mm out, a cap's 16, a bandana's 14)
	if hair_mesh and look.headgear in ["beanie", "beanie-red", "cap", "bandana"]:
		var lift: float = { "beanie": 0.024, "beanie-red": 0.024, "cap": 0.016, "bandana": 0.014 }[look.headgear]
		var mean_r := (hb.radii.x + hb.radii.y + (hb.az_front + hb.az_back) * 0.5) / 3.0
		var hm2 := hair_mesh.material_override as ShaderMaterial
		hm2.set_shader_parameter("tuck", 1.0)
		hm2.set_shader_parameter("skull_c", hb.centre)
		hm2.set_shader_parameter("skull_r", Vector3(hb.radii.x, hb.radii.y, (hb.az_front + hb.az_back) * 0.5))
		hm2.set_shader_parameter("tuck_k", 1.0 + (lift - 0.004) / mean_r)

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
static func _two_sided(m: Material) -> Material:
	if m is BaseMaterial3D:
		var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		d.cull_mode = BaseMaterial3D.CULL_DISABLED
		return d
	return m

var _skin_lum := 0.2
func _head_material(m: Material, robot: bool) -> Material:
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
	_skin_lum = float(head_def.get("skinLum", 0.2))
	if _skin_lum <= 0.0:
		_skin_lum = 0.2
	var style := Catalog.find("hair", look.hair)
	var kind: String = style.get("kind", "authored")
	var hair_mode := 0 if kind == "authored" else (1 if kind == "none" else 2)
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
	mat.set_shader_parameter("civ_clip", 1.0 if bool(look.get("civ", false)) else 0.0)
	if tone != null:
		var t: Color = tone
		mat.set_shader_parameter("skin", Vector3(t.srgb_to_linear().r, t.srgb_to_linear().g, t.srgb_to_linear().b))
	var hc: Variant = Catalog.swatch("hairColors", look.hairColor)
	var h: Color = (hc if hc != null else Color("#120f0e")).srgb_to_linear()
	mat.set_shader_parameter("hair", Vector3(h.r, h.g, h.b))
	var bt: Color = (hc if hc != null else Color("#1a1411")).srgb_to_linear()
	mat.set_shader_parameter("beard_tone", Vector3(bt.r, bt.g, bt.b))
	var b := _scalp_tone().srgb_to_linear()
	mat.set_shader_parameter("bald", Vector3(b.r, b.g, b.b))
	return mat

var _tex_skin: Variant = null
const HEAD_SCALE := 1.06
const HEAD_DROP := 0.018
var _head_scale := 1.0
var _head_drop := Vector3.ZERO
## the head texture's own skin colour (its mean over skin-like texels), or null when the image can't be read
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
	var px: Array[Color] = []
	for y in 96:
		for x in 96:
			var c := img.get_pixel(x, y)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			var sat := (mx - mn) / (mx + 1e-4)
			var lum := 0.3 * c.r + 0.59 * c.g + 0.11 * c.b
			if c.r - c.b > 0.06 and sat > 0.15 and sat < 0.8 and lum > 0.12 and c.b <= c.g + 0.04:
				px.append(c)
	if px.size() <= 50:
		return null
	# the lit skin (forehead, cheeks, nose): the brightest quarter of the skin texels. The mean of all of them took in
	# the beard shadow, the lips, the ears and the creases, and the hands painted from it came out darker and redder
	# than the face (Nov 16)
	px.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() > b.get_luminance())
	var n := maxi(1, px.size() / 4)
	var sum := Color(0, 0, 0)
	for i in n:
		sum += px[i]
	return Color(sum.r / n, sum.g / n, sum.b / n)

## a bare scalp's colour: the chosen skin tone, the head's own skin, or a warm tone at its skin brightness
func _scalp_tone() -> Color:
	var tone: Variant = Catalog.swatch("skin", look.skin)
	if tone != null:
		# the face is the swatch scaled by the head texture's brightness over its skin_lum (skin_shader.gd); the hands
		# and a bare scalp took the plain swatch and came out far darker than the face (owner's video, Nov 16)
		if _tex_skin != null and _skin_lum > 0.0:
			var t: Color = (_tex_skin as Color).srgb_to_linear()
			var l := 0.3 * t.r + 0.59 * t.g + 0.11 * t.b
			var lin := (tone as Color).srgb_to_linear() * clampf(l / _skin_lum, 0.0, 2.2)
			return Color(minf(lin.r, 1.0), minf(lin.g, 1.0), minf(lin.b, 1.0)).linear_to_srgb()
		return tone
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
void vertex() {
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

## a holder upright in model space at the bone's rest plus `off`, riding the bone
func _on_bone(suffix: String, off: Vector3) -> Node3D:
	var idx := _bone(skeleton, suffix)
	if idx < 0:
		return null
	if suffix == "Head":
		off = off * _head_scale + _head_drop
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
