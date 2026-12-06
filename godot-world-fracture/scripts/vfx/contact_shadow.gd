extends RefCounted
## Contact shadows (owner, Dec 1: "work on phone with the best textures lighting and rendering"): the soft dark patch
## where a body or a car meets the ground. Every real photo has it — the sky is blocked right under things — and the
## phone's Mobile renderer has no ambient occlusion of its own, so without it people and cars hover: under cloud
## (region_weather.gd fades the sun's shadows out with the cover, the live weather is often grey) and past the phone's
## 70 m shadow range there is nothing under them at all.
##
## One flat quad under the thing, black with a soft alpha (it only darkens what is there, so it sits on any ground
## colour, wet or dry), a rounded-box falloff for a car and a round one for a person. Not a multiply blend: the Mobile
## renderer scales its colour buffer when glow is on, and a multiply there came out as a hard black square. Drawn after
## the wet street's reflection overlays (wet_night.gd, priority -10), which would otherwise add the light back on top. It costs one small transparent draw each.
##
##   ContactShadow.person(rig)            # under a CharacterRig (character_rig.gd build adds it)
##   ContactShadow.car(car_node)          # under a ground vehicle (the street's fleet, traffic, race grids…)
##   ContactShadow.strip(parent, …)       # along a wall's foot or a kerb: the corner where two surfaces meet
##   ContactShadow.pad(node, size)        # under street furniture and trees (street_slice.gd prop)

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float strength = 0.55;
uniform vec2 half_size = vec2(0.5, 0.5);   // the box's half extents in UV (a person: a circle)
uniform float soft = 0.5;                  // how far the edge fades, in UV
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	vec2 q = max(d - half_size, vec2(0.0));
	float r = length(q) / max(soft, 0.001);
	float core = 1.0 - smoothstep(0.0, 1.0, r);
	// darker toward the middle, as the sky is blocked more right under the body
	float inner = 1.0 - smoothstep(0.0, 1.0, length(d) * 0.9);
	float a = clamp(core * (0.55 + 0.45 * inner), 0.0, 1.0) * strength;
	ALBEDO = vec3(0.0);
	ALPHA = a;
}
"""

## a corner's occlusion: dark along one long edge (UV.x = 0 by default, `flip` for the other), fading across the strip
const STRIP := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float strength = 0.5;
uniform bool flip = false;
void fragment() {
	float x = flip ? 1.0 - UV.x : UV.x;
	float a = pow(1.0 - clamp(x, 0.0, 1.0), 2.2) * strength;
	ALBEDO = vec3(0.0);
	ALPHA = a;
}
"""

static var _strip_shader: Shader
static var _strip_mats := {}
static var _shader: Shader
static var _person_mat: ShaderMaterial
static var _car_mat: ShaderMaterial

static func _material(kind: String) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = SHADER
	if kind == "car":
		if not _car_mat:
			_car_mat = ShaderMaterial.new()
			_car_mat.shader = _shader
			_car_mat.set_shader_parameter("strength", 0.8)
			_car_mat.set_shader_parameter("half_size", Vector2(0.5, 0.66))
			_car_mat.set_shader_parameter("soft", 0.5)
			_car_mat.render_priority = 2
		return _car_mat
	if not _person_mat:
		_person_mat = ShaderMaterial.new()
		_person_mat.shader = _shader
		_person_mat.set_shader_parameter("strength", 0.72)
		_person_mat.set_shader_parameter("half_size", Vector2(0.0, 0.0))
		_person_mat.set_shader_parameter("soft", 1.0)
		_person_mat.render_priority = 2
	return _person_mat

static func _quad(size: Vector2, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "ContactShadow"
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# a few pixels at a distance: it fades out with the crowd's own range
	mi.visibility_range_end = 90.0
	mi.visibility_range_end_margin = 10.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# on computers the desktop renderer's real sun shadows and ambient occlusion do this, and the flat quad fought the
	# road for depth there: striped rectangles under every car and along every rail (owner's Mac shots, Dec 6)
	mi.visible = not desktop()
	return mi

static func desktop() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

## under a person standing at `rig`'s origin (its feet): a soft round patch a little wider than the shoulders
static func person(rig: Node3D, radius := 0.62) -> MeshInstance3D:
	var old := rig.get_node_or_null("ContactShadow")
	if old:
		return old as MeshInstance3D
	var mi := _quad(Vector2(radius * 2.0, radius * 2.0), _material("person"))
	mi.position = Vector3(0, 0.025, 0)
	rig.add_child(mi)
	return mi

## under a ground vehicle: a rounded box the size of the body's footprint (from its meshes), a hand's width wider
static func car(node: Node3D) -> MeshInstance3D:
	var old := node.get_node_or_null("ContactShadow")
	if old:
		return old as MeshInstance3D
	var box := _footprint(node)
	var size := Vector2(box.size.x + 0.5, box.size.z + 0.7)
	if size.x < 1.0 or size.y < 1.5:
		size = Vector2(2.2, 4.8)
	var mi := _quad(size, _material("car"))
	var c := box.get_center()
	mi.position = Vector3(c.x, 0.03, c.z)
	mi.visibility_range_end = 120.0
	node.add_child(mi)
	return mi

## under a prop standing at `node`'s origin: a rounded patch `size` (x, z) across, lighter than a car's (the sky gets in
## under a bench, a planter's edge is open)
static var _pad_mat: ShaderMaterial
static func pad(node: Node3D, size: Vector2, strength := 0.55) -> MeshInstance3D:
	if node.get_node_or_null("ContactShadow"):
		return node.get_node("ContactShadow") as MeshInstance3D
	if not _pad_mat:
		_material("car")
		_pad_mat = ShaderMaterial.new()
		_pad_mat.shader = _shader
		_pad_mat.set_shader_parameter("strength", strength)
		_pad_mat.set_shader_parameter("half_size", Vector2(0.45, 0.45))
		_pad_mat.set_shader_parameter("soft", 0.55)
		_pad_mat.render_priority = 2
	var mi := _quad(size, _pad_mat)
	mi.position = Vector3(0, 0.025, 0)
	# street furniture is many: only near the camera, where it shows (each one is a draw on the phone)
	mi.visibility_range_end = 45.0
	mi.visibility_range_end_margin = 8.0
	node.add_child(mi)
	return mi

## the meshes' box in the node's own space (the node unrotated), ground plane only
static func _footprint(node: Node3D) -> AABB:
	var inv := node.global_transform.affine_inverse() if node.is_inside_tree() else Transform3D.IDENTITY
	var out := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.mesh or mi.name == "ContactShadow":
			continue
		var t: Transform3D = (inv * mi.global_transform) if node.is_inside_tree() else _rel(node, mi)
		var b := t * mi.mesh.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out

## a mesh's transform relative to `root` when nothing is in the tree yet
static func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

## a long strip lying on the ground at `center` (world-y included), `size` = (across x, along z), darkest at its -x
## edge (or +x with `dark_plus_x`): the foot of a wall, the gutter along a kerb
static func strip(parent: Node3D, center: Vector3, size: Vector2, dark_plus_x: bool, strength := 0.45) -> MeshInstance3D:
	if not _strip_shader:
		_strip_shader = Shader.new()
		_strip_shader.code = STRIP
	var key := "%s:%.2f" % [dark_plus_x, strength]
	if not _strip_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _strip_shader
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("flip", dark_plus_x)
		m.render_priority = 1
		_strip_mats[key] = m
	var mi := MeshInstance3D.new()
	mi.name = "CornerShade"
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = _strip_mats[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.position = center
	mi.visible = not desktop()
	parent.add_child(mi)
	return mi
