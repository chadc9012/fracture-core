extends MeshInstance3D
## The cinematic pass (shaders/cinema_post.gdshader; owner, Dec 25: "Volumetric light, Lens flare, Heat haze, Motion
## blur, Depth of field"): a quad under the camera, set every frame — where the sun is on the screen and whether it can be
## seen, how fast the camera turns or travels (the blur), and the land's heat. Presets by place; the strengths scale
## by graphics tier (high all, medium flare and haze, low none) and the Settings switch "Cinematic effects" (on).
##
##   var cine := CinemaPost.new(); cine.preset = "desert"; camera.add_child(cine)

const Phone := preload("res://scripts/phone.gd")

## per place: sun shafts, lens flare, heat haze (and from how far), motion blur, depth of field (and from how far)
const PRESETS := {
	"day": { "shafts": 0.6, "flare": 0.35, "haze": 0.0, "haze_from": 60.0, "mblur": 0.35, "dof": 0.35, "dof_from": 160.0 },
	"desert": { "shafts": 0.5, "flare": 0.4, "haze": 1.0, "haze_from": 35.0, "mblur": 0.35, "dof": 0.35, "dof_from": 140.0 },
	"city_day": { "shafts": 0.7, "flare": 0.3, "haze": 0.35, "haze_from": 50.0, "mblur": 0.35, "dof": 0.25, "dof_from": 180.0 },
	"night": { "shafts": 0.0, "flare": 0.0, "haze": 0.0, "haze_from": 60.0, "mblur": 0.35, "dof": 0.25, "dof_from": 160.0 },
	"interior": { "shafts": 0.0, "flare": 0.0, "haze": 0.0, "haze_from": 60.0, "mblur": 0.4, "dof": 0.0, "dof_from": 60.0 },
}

var preset := "day"
var heat := 1.0                   # a multiplier on the haze (the host: the hour, the weather)
var _mat: ShaderMaterial
var _prev_cam := Transform3D()
var _has_prev := false
var _sun: DirectionalLight3D
var _sun_t := 0.0

static func wanted() -> bool:
	if OS.get_environment("NO_CINE") != "":
		return false     # look-dev: before / after shots
	return Phone.tier() != "low" and bool(load("res://scripts/front/settings_store.gd").get_value("cinematic"))

func _ready() -> void:
	if not wanted():
		visible = false
		set_process(false)
		return
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/cinema_post.gdshader")
	_mat.render_priority = -120          # after the opaque frame and the look pass, before glass and particles
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	position = Vector3(0, 0, -0.5)
	apply(preset)

func apply(name: String) -> void:
	preset = name
	if not _mat:
		return
	var p: Dictionary = PRESETS.get(name, PRESETS.day)
	var tier := Phone.tier()
	var hi := tier == "high"
	# on a computer's graphics card the volumetric fog draws real light shafts (desktop_look.gd): the screen's are lighter
	var DL := preload("res://scripts/vfx/desktop_look.gd")
	var real_shafts: bool = DL.active() and not DL.integrated()
	_mat.set_shader_parameter("shafts", (float(p.shafts) * (0.35 if real_shafts else 1.0)) if hi else 0.0)
	_mat.set_shader_parameter("flare", float(p.flare))
	_mat.set_shader_parameter("haze", float(p.haze) * heat)
	_mat.set_shader_parameter("haze_from", float(p.haze_from))
	_mat.set_shader_parameter("mblur", float(p.mblur) if hi else 0.0)
	_mat.set_shader_parameter("dof", float(p.dof) if hi else 0.0)
	_mat.set_shader_parameter("dof_from", float(p.dof_from))

func _find_sun() -> DirectionalLight3D:
	var best: DirectionalLight3D = null
	for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		var l := n as DirectionalLight3D
		if l.is_visible_in_tree() and l.light_energy > 0.2 and (best == null or l.light_energy > best.light_energy):
			best = l
	return best

func _process(dt: float) -> void:
	var cam := get_parent() as Camera3D
	if cam == null or _mat == null:
		return
	# the sun: looked up now and then (a land swaps its light), projected onto the screen
	_sun_t -= dt
	if _sun_t <= 0.0 or (_sun and not is_instance_valid(_sun)):
		_sun = _find_sun()
		_sun_t = 2.0
	var vis := 0.0
	if _sun and is_instance_valid(_sun):
		var to_sun := _sun.global_transform.basis.z.normalized()       # the light shines down its -z: the sun is up +z
		var p := cam.global_position + to_sun * 5000.0
		if not cam.is_position_behind(p) and to_sun.y > -0.05:
			var vp := get_viewport().get_visible_rect().size
			var sp := cam.unproject_position(p)
			var uv := sp / vp
			_mat.set_shader_parameter("sun_uv", uv)
			# full in the frame, fading out past its edge (the rays and the flare still reach in from just outside)
			var edge := minf(minf(uv.x, 1.0 - uv.x), minf(uv.y, 1.0 - uv.y))
			vis = clampf((edge + 0.15) / 0.2, 0.0, 1.0) * clampf(to_sun.y * 6.0 + 0.3, 0.0, 1.0)
			_mat.set_shader_parameter("sun_col", _sun.light_color)
	_mat.set_shader_parameter("sun_vis", vis)
	# the camera's own motion on the screen: where a point 25 m ahead now was in the last frame's view
	var now := cam.global_transform
	var mo := Vector2.ZERO
	if _has_prev:
		var ahead := now.origin - now.basis.z * 25.0
		var prev_local := _prev_cam.affine_inverse() * ahead
		var now_local := now.affine_inverse() * ahead
		if prev_local.z < -0.5:
			var f := 1.0 / tan(deg_to_rad(cam.fov) * 0.5)
			var a := Vector2(prev_local.x, prev_local.y) / -prev_local.z
			var b := Vector2(now_local.x, now_local.y) / -now_local.z
			mo = (b - a) * f * 0.5 * Vector2(1.0, -1.0)
	_prev_cam = now
	_has_prev = true
	_mat.set_shader_parameter("motion", mo.limit_length(0.05))
