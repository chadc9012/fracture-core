extends RefCounted
## Waterfalls that read as falling water (owner's environment guide, Dec 5): the sheet itself — two layers of streaks
## racing down at different speeds, white water breaking up toward the foot, the edges fraying into spray, lit by the
## sun with a glint — and where it lands, the plunge: spray thrown up and falling back, a drifting cloud of mist, a ring of
## churning foam on the water and the rock and ground round it dark with the wet. One module for every fall in the lands
## (region_board's cliffs and oasis, frontier_land's terraces and islet falls, the Skyhaven rim falls).
##
##   fall.material_override = WaterfallFX.sheet()          # a fall that lands (QuadMesh or a strip, UV.y runs down)
##   fall.material_override = WaterfallFX.sheet(true)      # a fall that thins to spray and never lands
##   WaterfallFX.foot(parent, Vector3 landing, width)      # the plunge at its foot
##   WaterfallFX.lip(parent, Vector3 top, width)           # a little spray where it leaves the edge

const Phone := preload("res://scripts/phone.gd")

const SHEET := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool spray = false;      // it thins to spray as it falls and never lands
uniform vec3 body : source_color = vec3(0.55, 0.7, 0.76);
uniform vec3 white : source_color = vec3(0.93, 0.96, 0.98);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// two layers of streaks: long fast ones and finer slower ones, stretched down the fall
	float fast = n(vec2(UV.x * 10.0, UV.y * 3.0 - TIME * 2.2));
	float slow = n(vec2(UV.x * 26.0 + 3.1, UV.y * 7.0 - TIME * 1.3));
	float grain = n(vec2(UV.x * 60.0, UV.y * 18.0 - TIME * 3.4));
	float streak = mix(fast, slow, 0.45) * 0.85 + grain * 0.15;
	// the water breaks up white as it falls: more foam toward the foot, and in the fastest streaks all the way down
	float foam = smoothstep(0.45, 0.8, streak + UV.y * 0.35);
	// the sides fray into separate threads of water
	float side = pow(clamp(sin(UV.x * 3.14159), 0.0, 1.0), 0.7);
	float fray = smoothstep(0.15, 0.55, side + (streak - 0.5) * 0.6);
	float top = smoothstep(0.0, 0.04, UV.y);
	float bottom = spray ? (1.0 - smoothstep(0.3, 1.0, UV.y)) : (1.0 - smoothstep(0.94, 1.0, UV.y));
	ALBEDO = mix(body, white, foam);
	// a touch of its own light so it never goes grey in a shaded gorge; the sun adds the rest
	EMISSION = mix(body, white, foam) * 0.18;
	ROUGHNESS = mix(0.08, 0.5, foam);
	SPECULAR = 0.7;
	ALPHA = clamp((0.55 + foam * 0.45) * fray * top * bottom * (spray ? (0.45 + 0.55 * streak) : 1.0), 0.0, 1.0);
}
"""

## the churning ring of foam where the fall hits: rings racing out from the middle, broken up, fading at the rim
const RING := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d) * 2.0;
	float a = atan(d.y, d.x);
	float rings = 0.5 + 0.5 * sin(r * 22.0 - TIME * 4.0 + n(vec2(a * 3.0, r * 4.0)) * 3.0);
	float broken = n(vec2(a * 5.0 + TIME * 0.3, r * 7.0 - TIME * 1.2));
	float core = 1.0 - smoothstep(0.0, 0.45, r);
	float f = clamp(core * 0.8 + rings * broken * 0.9, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, r));
	ALBEDO = vec3(0.94, 0.97, 0.99);
	ALPHA = f * 0.85;
}
"""

## the wet ground and rock round the plunge: darker, the way spray soaks everything near it
const WET := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0, 0.01, 0.02);
	ALPHA = (1.0 - smoothstep(0.35, 1.0, r)) * 0.42;
}
"""

static var _sheets := {}
static var _ring_mat: ShaderMaterial
static var _wet_mat: ShaderMaterial
static var _dot: Texture2D

static func sheet(thins := false) -> ShaderMaterial:
	if _sheets.has(thins):
		return _sheets[thins]
	var sh := Shader.new()
	sh.code = SHEET
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("spray", thins)
	_sheets[thins] = m
	return m

## how many particles a burst gets on this device
static func _amount(n: int) -> int:
	match Phone.tier():
		"low":
			return maxi(4, n / 3)
		"medium":
			return maxi(6, int(n * 0.6))
	return n

## a soft round spot for the spray and mist sprites (made once)
static func _soft() -> Texture2D:
	if not _dot:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_dot = t
	return _dot

static func _sprite_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.albedo_texture = _soft()
	m.disable_receive_shadows = true
	return m

static func _particles(name: String, amount: int, life: float, pm: ParticleProcessMaterial, size: float, c: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = name
	p.amount = _amount(amount)
	p.lifetime = life
	p.preprocess = life
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _sprite_mat(c)
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 30, 40))
	return p

## the plunge at a fall's foot, `at` on the water or ground where it lands, `width` the fall's width
static func foot(parent: Node3D, at: Vector3, width: float) -> Node3D:
	var root := Node3D.new()
	root.name = "FallFoot"
	root.position = at
	parent.add_child(root)
	var w := clampf(width, 2.0, 12.0)
	# spray thrown up off the impact, falling back
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	sp.emission_ring_axis = Vector3.UP
	sp.emission_ring_radius = w * 0.45
	sp.emission_ring_inner_radius = w * 0.1
	sp.emission_ring_height = 0.3
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 40.0
	sp.initial_velocity_min = 2.5
	sp.initial_velocity_max = 6.0
	sp.gravity = Vector3(0, -9.8, 0)
	sp.scale_min = 0.6
	sp.scale_max = 1.4
	sp.color = Color(0.96, 0.99, 1.0, 0.7)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	sp.color_ramp = ft
	root.add_child(_particles("Splash", int(60 + w * 10.0), 1.0, sp, 0.55, Color(1, 1, 1, 0.85)))
	# mist rising and drifting off the plunge, big and faint
	var mp := ParticleProcessMaterial.new()
	mp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mp.emission_sphere_radius = w * 0.6
	mp.direction = Vector3(0, 1, 0)
	mp.spread = 40.0
	mp.initial_velocity_min = 0.4
	mp.initial_velocity_max = 1.4
	mp.gravity = Vector3(0.2, 0.15, 0.0)
	mp.scale_min = 0.7
	mp.scale_max = 1.6
	mp.color_ramp = ft
	mp.color = Color(0.93, 0.96, 1.0, 0.32)
	root.add_child(_particles("Mist", int(18 + w * 3.0), 3.4, mp, w * 0.9 + 2.0, Color(1, 1, 1, 0.3)))
	# the foam ring on the surface
	if not _ring_mat:
		var rs := Shader.new()
		rs.code = RING
		_ring_mat = ShaderMaterial.new()
		_ring_mat.shader = rs
		_ring_mat.render_priority = 3
	var ring := MeshInstance3D.new()
	ring.name = "FoamRing"
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * (w * 2.2 + 2.0)
	ring.mesh = pm
	ring.material_override = _ring_mat
	ring.position.y = 0.06
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	# the soaked ground and rock round it
	if not _wet_mat:
		var ws := Shader.new()
		ws.code = WET
		_wet_mat = ShaderMaterial.new()
		_wet_mat.shader = ws
		_wet_mat.render_priority = 1
	var wet := MeshInstance3D.new()
	wet.name = "Soaked"
	var wm := PlaneMesh.new()
	wm.size = Vector2.ONE * (w * 4.0 + 8.0)
	wet.mesh = wm
	wet.material_override = _wet_mat
	wet.position.y = 0.04
	wet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(wet)
	return root

## a little spray where the water leaves the edge
static func lip(parent: Node3D, at: Vector3, width: float) -> Node3D:
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(clampf(width, 1.0, 10.0) * 0.45, 0.2, 0.3)
	sp.direction = Vector3(0, -1, 0)
	sp.spread = 25.0
	sp.initial_velocity_min = 0.5
	sp.initial_velocity_max = 1.6
	sp.gravity = Vector3(0, -3.0, 0)
	sp.scale_min = 0.6
	sp.scale_max = 1.3
	sp.color = Color(0.95, 0.98, 1.0, 0.45)
	var p := _particles("LipSpray", 24, 1.4, sp, 0.9, Color(1, 1, 1, 0.5))
	p.position = at
	parent.add_child(p)
	return p
