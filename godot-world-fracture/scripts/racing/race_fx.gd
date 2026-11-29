extends Node
## Street-race look and feel after Need for Speed Underground 2 (owner, Nov 28: "Make the racing more detailed like NFS
## underground 2 … and cars"). race_view.gd makes one and calls `step` each frame.
##
##   night()      Neon City's sky as a real sky (dark violet over a pink / cyan glow at the horizon), so the cars' paint
##                and the wet road have something to reflect: under a flat colour background every metallic car came
##                out a black silhouette. Stronger bloom, a filmic grade, violet fog.
##   wet(mat)     the circuit's asphalt glossed to a rain-soaked mirror (low roughness, darker base, full specular)
##   dress(sc)    a race car rendered better without touching its model: a clear coat over its own paint, head and
##                tail lamp glows at the corners of its body, real headlights (spots) on yours, neon underglow under
##                every car on a street race, and red tail-light streaks behind each car at speed
##   step(dt)     the chase camera opens out with the speed and wider still on nitrous, shakes a little flat out, and a
##                screen pass draws speed lines and a radial blur toward the road ahead while you boost
##
## Nothing here touches a model's geometry: the glows are sprites, the lights are lights, the trails are ribbons.

const Phone := preload("res://scripts/phone.gd")
const NEON := [Color(1.0, 0.18, 0.62), Color(0.15, 0.85, 1.0), Color(0.62, 0.3, 1.0), Color(0.25, 1.0, 0.55), Color(1.0, 0.55, 0.1)]
const TRAIL_N := 7            # ribbon points per tail light (a short streak, not a laser line)
const TRAIL_STEP := 0.045     # seconds between points

var night_race := false
var cars: Array = []          # [{ sc, trail: MeshInstance3D, pts: Array, t: float, lamps: Vector3 x2, under: OmniLight3D }]
var overlay: ColorRect
var _shake := 0.0
var _rng := RandomNumberGenerator.new()

# --------------------------------------------------------------------------------------------- the night
func night(world: Node3D) -> WorldEnvironment:
	night_race = true
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.62, 1.0)
	moon.light_energy = 0.45
	moon.rotation_degrees = Vector3(-50, 30, 0)
	moon.shadow_enabled = false
	world.add_child(moon)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.01, 0.06)
	sky_mat.sky_horizon_color = Color(0.55, 0.12, 0.5)
	sky_mat.sky_curve = 0.12
	sky_mat.sky_energy_multiplier = 1.6
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.05)
	sky_mat.ground_horizon_color = Color(0.12, 0.45, 0.65)   # the city's cyan glow under the horizon line
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.ambient_light_color = Color(0.4, 0.34, 0.6)
	env.ambient_light_energy = 1.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.12, 0.42)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.35
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_strength = 1.1
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	return we

## the circuit's asphalt after rain: near-black, glossy, every lamp and sign a streak across it
static func wet(m: Material) -> Material:
	if not (m is BaseMaterial3D):
		return m
	var w := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	w.albedo_color = w.albedo_color.darkened(0.45)
	w.roughness = 0.1
	w.metallic = 0.15
	w.metallic_specular = 1.0
	w.roughness_texture = null
	return w

# --------------------------------------------------------------------------------------------- the cars
## dress one race car: `yours` gets real headlights; `neon` (a street race) lights an underglow
func dress(world: Node3D, sc: RefCounted, yours: bool, under_col := Color(0, 0, 0, 0), tag := "") -> void:
	var car: Node3D = sc.node
	_clearcoat(car)
	var box := _local_box(car)
	if box.size == Vector3.ZERO:
		return
	var front := box.position.z + 0.15                 # the nose is -z (StreetCar.face_forward)
	var rear := box.end.z - 0.15
	var lamp_y := box.position.y + box.size.y * 0.36
	var lamp_x := box.size.x * 0.34
	var head := _glow_sprite(Color(1.0, 0.95, 0.85), 0.55 if night_race else 0.32)
	var tail := _glow_sprite(Color(1.0, 0.06, 0.04), 0.45 if night_race else 0.25)
	for sx: float in [-1.0, 1.0]:
		var h := MeshInstance3D.new()
		h.mesh = head
		h.position = Vector3(sx * lamp_x, lamp_y, front)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(h)
		var t := MeshInstance3D.new()
		t.mesh = tail
		t.position = Vector3(sx * lamp_x, lamp_y + 0.05, rear)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(t)
	if yours and night_race:
		# the street's light on your car: a soft fill over and behind the roof, the way the street lamps and signs light
		# it in a night race (without it a dark paint is a black silhouette against the road)
		var fill := OmniLight3D.new()
		fill.light_color = Color(0.85, 0.75, 1.0)
		fill.light_energy = 1.8
		fill.omni_range = 9.0
		fill.omni_attenuation = 0.8
		fill.position = Vector3(0, box.end.y + 2.2, rear + 3.0)
		fill.shadow_enabled = false
		fill.light_specular = 1.0
		car.add_child(fill)
		# two headlight spots down the road (no shadows: two shadowed spots are a phone's whole light budget)
		for sx: float in [-1.0, 1.0]:
			var s := SpotLight3D.new()
			s.light_color = Color(1.0, 0.95, 0.85)
			s.light_energy = 3.0
			s.spot_range = 38.0
			s.spot_angle = 26.0
			s.spot_attenuation = 0.8
			s.position = Vector3(sx * lamp_x, lamp_y, front - 0.1)
			s.rotation.x = -0.07
			s.shadow_enabled = false
			car.add_child(s)
	var under: OmniLight3D = null
	if under_col.a > 0.0 and Phone.tier() != "low":
		under = OmniLight3D.new()
		under.light_color = under_col
		under.light_energy = 2.6
		under.omni_range = 4.2
		under.omni_attenuation = 1.4
		under.position = Vector3(0, 0.12, (front + rear) * 0.5)
		under.shadow_enabled = false
		car.add_child(under)
		# the strip itself, a thin glow under the sills
		var strip := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(box.size.x * 0.9, (rear - front) * 0.85)
		q.orientation = PlaneMesh.FACE_Y
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.albedo_color = Color(under_col.r, under_col.g, under_col.b, 0.55)
		sm.albedo_texture = _soft_tex()
		q.material = sm
		strip.mesh = q
		strip.position = Vector3(0, 0.04, (front + rear) * 0.5)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(strip)
	if tag != "":
		# the rival's name over its roof, as NFSU2 marks the cars you race (always on top, a fixed size on screen)
		var l := Label3D.new()
		l.text = tag.to_upper()
		l.font_size = 40
		l.pixel_size = 0.0007
		l.fixed_size = true
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.shaded = false
		l.modulate = under_col if under_col.a > 0.0 else Color(1.0, 0.8, 0.3)
		l.outline_size = 10
		l.outline_modulate = Color(0, 0, 0, 0.85)
		l.position = Vector3(0, box.end.y + 0.9, (front + rear) * 0.5)
		l.visibility_range_end = 140.0
		car.add_child(l)
	# the tail-light streaks live in the world (a ribbon from where the car was)
	var trail := MeshInstance3D.new()
	trail.mesh = ImmediateMesh.new()
	trail.material_override = _trail_mat()
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(trail)
	if yours:
		trail.visible = false   # your own streaks run back under the chase camera: rivals' only
	cars.append({ "sc": sc, "trail": trail, "pts": [], "t": 0.0, "lamps": [Vector3(-lamp_x, lamp_y + 0.05, rear), Vector3(lamp_x, lamp_y + 0.05, rear)], "under": under })

## a neon colour for a rival's underglow
func neon(i: int) -> Color:
	return NEON[i % NEON.size()]

## a clear coat over every opaque surface of the car (its own paint underneath): the sharp second highlight that makes
## a car read as polished. Tinted glass and lamps are left as they are.
static func _clearcoat(car: Node3D) -> void:
	for n in car.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if not (m is StandardMaterial3D):
				continue
			var sm := m as StandardMaterial3D
			if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled:
				continue
			if sm.has_meta("coated"):
				continue
			var c := sm.duplicate() as StandardMaterial3D
			# Meshy's cars come out fully metallic (metallic 1 over their map): with nothing bright to mirror at night
			# they render black. Paint is a coloured base under a clear lacquer, so the base is held mostly dielectric
			# and the lacquer carries the shine
			c.metallic = minf(c.metallic, 0.35)
			c.clearcoat_enabled = true
			c.clearcoat = 0.85
			c.clearcoat_roughness = 0.05
			c.metallic_specular = maxf(c.metallic_specular, 0.65)
			c.set_meta("coated", true)
			mi.set_surface_override_material(s, c)

## the car's body box in its own space (the meshes under it, whatever their nesting)
static func _local_box(car: Node3D) -> AABB:
	var inv := car.global_transform.affine_inverse()
	var out := AABB()
	var first := true
	for n in car.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

static var _soft: Texture2D
static func _soft_tex() -> Texture2D:
	if _soft:
		return _soft
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_soft = t
	return t

static func _glow_sprite(c: Color, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(c.r * 2.2, c.g * 2.2, c.b * 2.2, 1.0)
	m.albedo_texture = _soft_tex()
	m.no_depth_test = false
	q.material = m
	return q

static var _tm: StandardMaterial3D
static func _trail_mat() -> StandardMaterial3D:
	if _tm:
		return _tm
	_tm = StandardMaterial3D.new()
	_tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tm.vertex_color_use_as_albedo = true
	return _tm

# --------------------------------------------------------------------------------------------- the screen pass
const OVERLAY_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float speed : hint_range(0.0, 1.0) = 0.0;   // 0 parked, 1 flat out
uniform float boost : hint_range(0.0, 1.0) = 0.0;   // nitrous
uniform float t = 0.0;
uniform int taps = 6;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 c = vec2(0.5, 0.56);
	vec2 d = SCREEN_UV - c;
	float r = length(d);
	// radial blur toward the road ahead: nothing in the middle, more toward the edges, much more on nitrous
	float amt = (0.012 * speed + 0.035 * boost) * smoothstep(0.12, 0.7, r);
	vec3 col = vec3(0.0);
	for (int i = 0; i < taps; i++) {
		float k = float(i) / float(max(taps - 1, 1));
		col += textureLod(screen_tex, SCREEN_UV - d * amt * k * 4.0, 0.0).rgb;
	}
	col /= float(taps);
	// speed lines: thin streaks out from the centre, flickering, at the edges of the frame
	float a = atan(d.y, d.x);
	float slot = floor(a * 38.0);
	float on = step(0.82 - 0.25 * boost, h(slot + floor(t * 14.0)));
	float streak = on * smoothstep(0.32, 0.75, r) * (1.0 - smoothstep(0.0, 0.5, abs(fract(a * 38.0) - 0.5) * 2.0 - 0.2));
	float lines = streak * (0.10 * speed + 0.30 * boost);
	col += vec3(0.75, 0.85, 1.0) * lines;
	// a cool vignette that closes in on nitrous
	col *= 1.0 - smoothstep(0.45, 0.95, r) * (0.25 + 0.25 * boost);
	COLOR = vec4(col, 1.0);
}
"""

## the speed pass over the race view (a Control; above the 3D, under the HUD). Off on the lowest tier.
func make_overlay(parent: Control) -> void:
	if Phone.tier() == "low":
		return
	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = OVERLAY_SHADER
	sm.shader = sh
	sm.set_shader_parameter("taps", 8 if Phone.tier() == "high" else 5)
	overlay.material = sm
	overlay.visible = false
	parent.add_child(overlay)

# --------------------------------------------------------------------------------------------- each frame
var _clock := 0.0
var _fov_extra := 0.0

## after the chase camera has been placed: widen it, shake it, run the screen pass, lay the trails
func step(dt: float, cam: Camera3D, player: RefCounted) -> void:
	_clock += dt
	var top := maxf(float(player.profile.get("max_speed", 30.0)), 1.0)
	var sp := clampf(absf(float(player.speed)) / top, 0.0, 1.3)
	var boost := 1.0 if bool(player.boosting) else 0.0
	# the camera opens out: +10 degrees flat out, +14 more on the bottle
	_fov_extra = lerpf(_fov_extra, sp * 10.0 + boost * 14.0, minf(1.0, dt * 4.0))
	cam.fov += _fov_extra
	# a light buzz flat out, a harder one on nitrous
	var want := maxf(0.0, sp - 0.75) * 0.06 + boost * 0.05
	_shake = lerpf(_shake, want, minf(1.0, dt * 6.0))
	if _shake > 0.002:
		cam.position += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0) * _shake
	if overlay:
		var mat := overlay.material as ShaderMaterial
		var on := sp > 0.55 or boost > 0.0
		overlay.visible = on
		if on:
			mat.set_shader_parameter("speed", clampf((sp - 0.55) / 0.45, 0.0, 1.0))
			mat.set_shader_parameter("boost", boost)
			mat.set_shader_parameter("t", _clock)
	for c in cars:
		_trail(c, dt)

## the red streaks: a ribbon from each tail light back along where the car has been, fading out
func _trail(c: Dictionary, dt: float) -> void:
	var sc: RefCounted = c.sc
	var car: Node3D = sc.node
	var pts: Array = c.pts
	c.t = float(c.t) + dt
	var fast := absf(float(sc.speed)) > 14.0
	if float(c.t) >= TRAIL_STEP:
		c.t = 0.0
		if fast:
			pts.push_front([car.global_transform * (c.lamps[0] as Vector3), car.global_transform * (c.lamps[1] as Vector3)])
		elif not pts.is_empty():
			pts.pop_back()
		while pts.size() > TRAIL_N:
			pts.pop_back()
	var im := (c.trail as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	if pts.size() < 2:
		return
	if not (c.trail as MeshInstance3D).visible:
		return
	var up := Vector3(0, 0.09, 0)
	var strength := 0.7 if night_race else 0.35
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		for i in pts.size() - 1:
			var a: Vector3 = pts[i][side]
			var b: Vector3 = pts[i + 1][side]
			var fa := (1.0 - float(i) / pts.size()) * strength
			var fb := (1.0 - float(i + 1) / pts.size()) * strength
			var ca := Color(1.0 * fa, 0.05 * fa, 0.03 * fa, fa)
			var cb := Color(1.0 * fb, 0.05 * fb, 0.03 * fb, fb)
			im.surface_set_color(ca); im.surface_add_vertex(a - up)
			im.surface_set_color(ca); im.surface_add_vertex(a + up)
			im.surface_set_color(cb); im.surface_add_vertex(b + up)
			im.surface_set_color(ca); im.surface_add_vertex(a - up)
			im.surface_set_color(cb); im.surface_add_vertex(b + up)
			im.surface_set_color(cb); im.surface_add_vertex(b - up)
	im.surface_end()

func _exit_tree() -> void:
	for c in cars:
		if is_instance_valid(c.trail):
			(c.trail as Node).queue_free()
