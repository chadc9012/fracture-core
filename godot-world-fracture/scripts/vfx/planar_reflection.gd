extends Node3D
## True reflections in water and mirrors (owner, Dec 25: "Reflection in water in mirrors"; the look list's "Planar
## reflection"). A second camera, mirrored through the reflecting plane, draws the same world into a texture every frame;
## the water and mirror shaders read it at their own screen position, so the sea and the lakes reflect the shore, the
## boats, the palms and the sky, and a mirror shows the room and the player standing in front of it.
##   var r := PlanarReflection.new(); add_child(r); r.setup(point_on_plane, plane_normal); r.add_material(mat)
## The materials get `reflection_tex` and `reflection_on` (1 while it draws). Only on a computer's graphics card (the
## desktop renderer on a non-Intel GPU): phones and the Intel Mac keep their sky / probe reflections, at no cost.
## Range: a mirror only draws while the camera is within `reach` metres in front of it; the water always.

const DesktopLook := preload("res://scripts/vfx/desktop_look.gd")
const LAYER := 1 << 19   # the reflecting surfaces sit on layer 20: the mirrored camera leaves them out (they'd block it)

var plane_point := Vector3.ZERO
var plane_normal := Vector3.UP
var reach := 0.0          # 0 = always (water); a mirror: only within this many metres in front of it
var scale_3d := 0.5       # the reflection's resolution against the screen's
var materials: Array[ShaderMaterial] = []
var surfaces: Array[GeometryInstance3D] = []
var _vp: SubViewport
var _cam: Camera3D
var drawing := false

static func supported() -> bool:
	return DesktopLook.active() and not DesktopLook.integrated() and not OS.has_feature("mobile") and OS.get_environment("NO_REFL") == ""   # NO_REFL=1: look-dev without

func setup(point: Vector3, normal: Vector3, mirror_reach := 0.0) -> void:
	plane_point = point
	plane_normal = normal.normalized()
	reach = mirror_reach

func add_material(m: ShaderMaterial) -> void:
	materials.append(m)
	m.set_shader_parameter("reflection_on", 0.0)
	if _vp:
		m.set_shader_parameter("reflection_tex", _vp.get_texture())

## the reflecting mesh itself: kept out of its own reflection
func add_surface(g: GeometryInstance3D) -> void:
	surfaces.append(g)
	g.layers = LAYER

func _ready() -> void:
	if not supported():
		set_process(false)
		return
	_vp = SubViewport.new()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.world_3d = get_viewport().find_world_3d()
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.positional_shadow_atlas_size = 0
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.cull_mask = 0xFFFFF & ~LAYER
	_vp.add_child(_cam)
	var tex := _vp.get_texture()
	for m in materials:
		m.set_shader_parameter("reflection_tex", tex)

func _process(_dt: float) -> void:
	var main_vp := get_viewport()
	var cam := main_vp.get_camera_3d()
	if cam == null or _vp == null:
		return
	var p := cam.global_position
	var side := (p - plane_point).dot(plane_normal)
	var want := side > 0.02
	if want and reach > 0.0:
		want = side < reach and p.distance_to(plane_point) < reach * 1.6
	if want != drawing:
		drawing = want
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want else SubViewport.UPDATE_DISABLED
		for m in materials:
			m.set_shader_parameter("reflection_on", 1.0 if want else 0.0)
	if not want:
		return
	var size := Vector2(main_vp.get_visible_rect().size) * scale_3d
	_vp.size = Vector2i(maxi(64, int(size.x)), maxi(64, int(size.y)))
	_cam.fov = cam.fov
	_cam.far = cam.far
	_cam.keep_aspect = cam.keep_aspect
	_cam.environment = cam.environment
	# mirror the camera through the plane: R = I - 2nn^T on its position and axes, then its x axis flipped back so the
	# basis is a proper rotation (the shader reads the image mirrored left-right to match)
	_cam.global_transform = mirrored(cam.global_transform, plane_point, plane_normal)
	# the near plane at the mirror (roughly): nothing behind the plane draws in front of the reflection
	var facing := absf((-_cam.global_transform.basis.z).dot(plane_normal))
	_cam.near = clampf(side * maxf(facing, 0.05) * 0.98, 0.05, 50.0) if reach > 0.0 else 0.05

## a camera's transform mirrored through the plane (point, normal): R = I - 2nn^T on its position and axes, then its x
## axis flipped back so the basis is a proper rotation (the shaders read the image mirrored left-right to match)
static func mirrored(xf: Transform3D, point: Vector3, normal: Vector3) -> Transform3D:
	var n := normal.normalized()
	var b := xf.basis
	var bx := b.x - 2.0 * b.x.dot(n) * n
	var by := b.y - 2.0 * b.y.dot(n) * n
	var bz := b.z - 2.0 * b.z.dot(n) * n
	var side := (xf.origin - point).dot(n)
	return Transform3D(Basis(-bx, by, bz), xf.origin - 2.0 * side * n)

## the mirror shader: a silvered glass that shows the reflection (where it draws) over a cool, near-black glass
static func mirror_material(tint := Color(0.92, 0.94, 0.96)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded;
uniform sampler2D reflection_tex : source_color, filter_linear;
uniform float reflection_on = 0.0;
uniform vec3 tint : source_color = vec3(0.92, 0.94, 0.96);
void fragment() {
	vec3 fallback = vec3(0.32, 0.36, 0.4) * (0.75 + 0.25 * SCREEN_UV.y);
	vec3 r = texture(reflection_tex, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y)).rgb;
	ALBEDO = mix(fallback, r, reflection_on) * tint;
}
"""
	m.shader = sh
	m.set_shader_parameter("tint", tint)
	return m

## a mirror on a wall: the glass (box `size`, thin along `normal`) at `at`, with its reflector, under `parent`
static func mirror(parent: Node3D, at: Vector3, size: Vector3, normal: Vector3, reach := 9.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	var mat := mirror_material()
	mi.material_override = mat
	parent.add_child(mi)
	if supported():
		var thick: float = absf(size.dot(normal.abs()))
		var face := at + normal.normalized() * thick * 0.5
		var gp: Vector3 = parent.to_global(face) if parent.is_inside_tree() else face
		var gn: Vector3 = (parent.global_transform.basis * normal).normalized() if parent.is_inside_tree() else normal.normalized()
		# mirrors side by side on one wall share one reflection
		if parent.is_inside_tree():
			for other in parent.get_tree().get_nodes_in_group("planar_mirror"):
				if is_instance_valid(other) and other.get_viewport() == parent.get_viewport() and other.plane_normal.dot(gn) > 0.999 \
						and absf((gp - other.plane_point).dot(gn)) < 0.03 and gp.distance_to(other.plane_point) < 12.0:
					other.add_material(mat)
					other.add_surface(mi)
					return mi
		var r: Node3D = (load("res://scripts/vfx/planar_reflection.gd") as GDScript).new()
		r.add_to_group("planar_mirror")
		parent.add_child(r)
		r.setup(gp, gn, reach)
		r.add_material(mat)
		r.add_surface(mi)
	return mi

## a water surface already in the tree reflects (a no-op where it isn't supported)
static func water(sea: MeshInstance3D) -> void:
	if not supported() or not sea.is_inside_tree() or not (sea.material_override is ShaderMaterial):
		return
	# one reflector per water level per view (a street's tiles each have their own stretch of the same sea)
	var vp := sea.get_viewport()
	for other in vp.get_tree().get_nodes_in_group("planar_water"):
		if other.get_viewport() == vp and absf(other.plane_point.y - sea.global_position.y) < 0.05 and is_instance_valid(other):
			other.add_material(sea.material_override)
			other.add_surface(sea)
			return
	var r: Node3D = (load("res://scripts/vfx/planar_reflection.gd") as GDScript).new()
	r.add_to_group("planar_water")
	# under the view's top 3D node, not the tile: a street block unloads, the sea's reflector stays
	var top: Node = sea
	while top.get_parent() is Node3D:
		top = top.get_parent()
	top.add_child(r)
	r.setup(sea.global_position, Vector3.UP)
	r.add_material(sea.material_override)
	r.add_surface(sea)
