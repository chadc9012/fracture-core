extends Node3D
## Dust in the air (owner, Dec 25: "Dust particles", "Wind system to push environment around"): the motes that hang in
## every sunlit outdoor air, drifting with the wind and catching the sun, and — in the desert lands — sand streaming low
## over the ground in the wind's direction, thicker in the gusts. It follows a node (the operator), so the air around
## the player is always full and nothing is simulated anywhere else: two particle systems, a few hundred quads.
## Graphics tier: high all, medium motes only (fewer), low none.

const WeatherRules := preload("res://scripts/world/weather.gd")
const Phone := preload("res://scripts/phone.gd")

var follow: Node3D
var desert := false
var motes: GPUParticles3D
var sand: GPUParticles3D
var _mote_mat: ParticleProcessMaterial
var _sand_mat: ParticleProcessMaterial

static func wanted() -> bool:
	return Phone.tier() != "low"

## `tint`: the light's colour the motes take (warm in the desert, neutral elsewhere)
func setup(target: Node3D, is_desert: bool, tint := Color(1.0, 0.93, 0.8)) -> void:
	follow = target
	desert = is_desert
	var hi := Phone.tier() == "high"
	motes = _system(int(260 if hi else 110), 9.0, Vector3(9, 3.5, 9), _quad(0.035, Color(tint.r, tint.g, tint.b, 0.55)))
	_mote_mat = motes.process_material
	_mote_mat.gravity = Vector3(0, -0.01, 0)
	_mote_mat.turbulence_enabled = true
	_mote_mat.turbulence_noise_strength = 0.6
	_mote_mat.turbulence_noise_scale = 2.5
	_mote_mat.turbulence_noise_speed_random = 0.4
	_mote_mat.turbulence_influence_min = 0.02
	_mote_mat.turbulence_influence_max = 0.08
	_mote_mat.scale_min = 0.4
	_mote_mat.scale_max = 1.2
	if desert and hi:
		sand = _system(700, 2.2, Vector3(12, 0.3, 12), _quad(0.16, Color(0.93, 0.78, 0.56, 0.4), false))
		_sand_mat = sand.process_material
		_sand_mat.gravity = Vector3(0, -0.4, 0)
		_sand_mat.scale_min = 0.5
		_sand_mat.scale_max = 1.6

func _system(n: int, life: float, box: Vector3, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false   # left behind in the world as the player walks, not dragged along
	p.visibility_aabb = AABB(-box * 2.0, box * 4.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = Vector3(1, 0, 0)
	m.spread = 25.0
	# fade in and out over the life, so none pops
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 1))
	g.add_point(0.8, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	p.draw_pass_1 = mesh
	add_child(p)
	return p

func _quad(size: float, col: Color, additive := true) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:   # motes glint (light added); sand is matter, it covers what is behind it
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = col
	# a soft round speck, not a square
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	mat.albedo_texture = tex
	q.material = mat
	return q

func _process(_dt: float) -> void:
	if follow == null or not is_instance_valid(follow):
		return
	var w := WeatherRules.last_wind
	var dir := Vector3(w.x, 0.0, w.y)
	var s := clampf(w.z, 0.0, 1.0)
	var g := clampf(w.w, 0.0, 1.0)
	var at := follow.global_position
	# the emitters sit upwind of the player so the air reaching them is already full
	motes.global_position = at + Vector3(0, 1.6, 0) - dir * 2.0
	_mote_mat.direction = dir
	_mote_mat.initial_velocity_min = 0.05 + 0.5 * s
	_mote_mat.initial_velocity_max = 0.15 + 1.1 * s
	if sand:
		sand.global_position = at + Vector3(0, 0.15, 0) - dir * 6.0
		# sand only lifts in a real wind, and streams in the gusts
		var drive := clampf((s - 0.15) * 2.2, 0.0, 1.0) * (0.45 + 0.55 * g)
		sand.amount_ratio = drive
		_sand_mat.direction = dir + Vector3(0, 0.08, 0)
		_sand_mat.initial_velocity_min = 2.0 + 5.0 * s
		_sand_mat.initial_velocity_max = 3.5 + 8.0 * s
