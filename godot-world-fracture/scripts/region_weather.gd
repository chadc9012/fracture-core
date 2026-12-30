extends Node3D
## Weather over a 3D view (owner, Nov 28: "Add wind a breeze and all weather types"; before that the asset catalog's
## snow and storm lightning). The rules — which weather a region has now, the wind — are scripts/world/weather.gd; this
## node draws them round the camera:
##  * rain (streaks), snow, hail, dust (a sandstorm's driven sand) and ash, each a GPUParticles3D in a box that follows
##    the camera, its share of `amount` set by the weather, all blown by the wind;
##  * the sky: cloud dims the sun, the ambient light and the sky, fog thickens (a sandstorm's is ochre, a blizzard's
##    white), and in heavy weather the fog swallows the sky;
##  * lightning in a thunderstorm (any region, not just the Storm Islands): a jagged bolt strikes in front of the
##    camera, the sky and the ground flash, the thunder follows by the distance;
##  * the `wind` shader global every frame (grass, trees, palms, bamboo and water sway and roll with it) and the wind
##    and rain sound.
## region_3d.gd adds it after the scene and calls `setup`, `follow` and `set_winter`; any view with a camera and an
## Environment can host it the same way (the street slice does). `current` is the weather in force, `changed` fires
## when a new one sets in (the views show its name).

signal changed(name: String)

const WeatherRules := preload("res://scripts/world/weather.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Phone := preload("res://scripts/phone.gd")

## look-dev: strike at once and keep the bolt lit (the `bolt` shot option)
static var hold := false

var region_id := ""
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var winter := false
## (x, z) -> the height a bolt strikes: the ground or the water over it
var ground_at: Callable
## () -> the point the camera is looking at (the orbit target, or ahead of the walker); bolts strike round it
var focus_at: Callable
## the weather in force (WeatherRules.state) and what is drawn now (eased toward it)
var current: Dictionary = {}
var shown := {}

var rain: GPUParticles3D
var snow: GPUParticles3D
var hail: GPUParticles3D
var dust: GPUParticles3D
var ash: GPUParticles3D
var _bolt: MeshInstance3D
var _flash: OmniLight3D
var _next := 3.0
var _t := 0.0
var _flicker := 0.0
var _thunder_in := -1.0
var _poll := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
## what the view looked like before any weather: the weather scales from these
var _base := {}
var _sound := false
var _sky_mat: Material

func setup(id: String, environment: Environment, is_winter: bool) -> void:
	region_id = id
	env = environment
	winter = is_winter
	_rng.seed = hash(id) + 3
	if env:
		_base = { "amb": env.ambient_light_energy, "fog_on": env.fog_enabled, "fog_d": env.fog_density,
			"fog_col": env.fog_light_color, "sky_aff": env.fog_sky_affect, "bg": env.background_energy_multiplier }
	# the sky's own colours (and a cloud deck's cover), so cloud can grey them and clear weather give them back
	if env and env.sky and env.sky.sky_material:
		var sm := env.sky.sky_material
		if sm is ProceduralSkyMaterial:
			_sky_mat = sm
			_base.top = (sm as ProceduralSkyMaterial).sky_top_color
			_base.hor = (sm as ProceduralSkyMaterial).sky_horizon_color
		elif sm is ShaderMaterial and (sm as ShaderMaterial).get_shader_parameter("zenith") != null:
			_sky_mat = sm
			_base.top = Color((sm as ShaderMaterial).get_shader_parameter("zenith"))
			_base.hor = Color((sm as ShaderMaterial).get_shader_parameter("horizon"))
			var cv: Variant = (sm as ShaderMaterial).get_shader_parameter("cover")
			if cv != null:
				_base.cover = float(cv)
			var pa: Variant = (sm as ShaderMaterial).get_shader_parameter("pano_amt")
			if pa != null:
				_base.pano = float(pa)
			var sa: Variant = (sm as ShaderMaterial).get_shader_parameter("star_amt")
			if sa != null:
				_base.stars = float(sa)
	if sun == null and get_parent():
		for c in get_parent().get_children():
			if c is DirectionalLight3D:
				sun = c
				break
	if sun:
		_base.sun = sun.light_energy
		_base.shadow = sun.shadow_opacity
	var k := budget()
	rain = _particles(int(3400 * k), 1.6, Vector3(38, 2, 38), _streak(Vector2(0.022, 0.75), Color(0.75, 0.8, 0.9, 0.38)))
	snow = _particles(int(2600 * k), 6.0, Vector3(40, 2, 40), _flake(0.16, Color(1, 1, 1, 0.95)))
	hail = _particles(int(1600 * k), 1.4, Vector3(32, 2, 32), _flake(0.06, Color(0.92, 0.95, 1.0, 0.95)))
	dust = _particles(int(900 * k), 4.0, Vector3(40, 8, 40), _flake(2.6, Color(0.78, 0.56, 0.32, 0.3)))
	ash = _particles(int(1500 * k), 7.0, Vector3(55, 2, 55), _flake(0.1, Color(0.32, 0.3, 0.3, 0.85)))
	for p in [rain, snow, hail, dust, ash]:
		add_child(p)
	_bolt = MeshInstance3D.new()
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(0.85, 0.85, 1.0)
	bm.emission_enabled = true
	bm.emission = Color(0.75, 0.7, 1.0)
	bm.emission_energy_multiplier = 6.0
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bolt.material_override = bm
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(0.75, 0.75, 1.0)
	_flash.omni_range = 600.0
	_flash.light_energy = 0.0
	_flash.shadow_enabled = false
	add_child(_flash)
	_refresh(true)

## particles on this tier: the phone tiers get fewer drops
static func budget() -> float:
	match Phone.tier():
		"low":
			return 0.35
		"medium":
			return 0.65
	return 1.0

## winter where winter comes: what falls is snow
func set_winter(on: bool) -> void:
	winter = on
	_refresh(true)

func follow(c: Camera3D) -> void:
	cam = c

## the weather name for a HUD line ("RAIN · 6 m/s")
func line() -> String:
	if current.is_empty():
		return ""
	return "%s · %d m/s" % [current.name, roundi(float(current.wind))]

func _refresh(now := false) -> void:
	var st := WeatherRules.state(region_id, Time.get_unix_time_from_system(), winter)
	var was := String(current.get("type", ""))
	current = st
	if now or shown.is_empty():
		shown = st.duplicate()
	if String(st.type) != was and was != "":
		changed.emit(String(st.name))

func _particles(amount: int, life: float, box: Vector3, mesh: Mesh) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = maxi(amount, 16)
	gp.lifetime = life
	gp.preprocess = life
	gp.local_coords = false
	gp.emitting = false
	gp.visible = false
	gp.visibility_aabb = AABB(Vector3(-box.x - 30, -60, -box.z - 30), Vector3(box.x * 2 + 60, 90, box.z * 2 + 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	gp.process_material = pm
	gp.draw_pass_1 = mesh
	return gp

## a rain streak: a thin quad standing upright, turned to the camera
func _streak(size: Vector2, col: Color) -> Mesh:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.albedo_color = col
	m.disable_receive_shadows = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 4
	gt.height = 32
	m.albedo_texture = gt
	q.material = m
	return q

## a soft round flake / grain / puff, facing the camera
func _flake(size: float, col: Color) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_color = col
	m.disable_receive_shadows = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	m.albedo_texture = gt
	q.material = m
	return q

## a jagged bolt from the clouds to the ground: a ribbon through a random walk, with one fork
func _bolt_mesh(from: Vector3, to: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [from]
	var n := 14
	for i in range(1, n):
		var t := float(i) / n
		var p := from.lerp(to, t)
		var jit := from.distance_to(to) * 0.05
		pts.append(p + Vector3(_rng.randf_range(-jit, jit), 0, _rng.randf_range(-jit, jit)))
	pts.append(to)
	var w := 1.6
	if cam:
		w = clampf(cam.global_position.distance_to(to) * 0.004, 1.6, 6.0)
	_ribbon(st, pts, w)
	var k := 4 + _rng.randi() % 5
	var fork := [pts[k]]
	var dir := Vector3(_rng.randf_range(-1, 1), -1.4, _rng.randf_range(-1, 1)).normalized()
	for i in 6:
		fork.append(fork[-1] + dir * from.distance_to(to) * 0.05 + Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6)))
	_ribbon(st, fork, w * 0.5)
	return st.commit()

func _ribbon(st: SurfaceTool, pts: Array, w: float) -> void:
	var side := Vector3.RIGHT
	if cam:
		side = cam.global_basis.x
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var wa := w * (1.0 - float(i) / pts.size() * 0.6)
		var wb := w * (1.0 - float(i + 1) / pts.size() * 0.6)
		st.add_vertex(a - side * wa)
		st.add_vertex(a + side * wa)
		st.add_vertex(b + side * wb)
		st.add_vertex(a - side * wa)
		st.add_vertex(b + side * wb)
		st.add_vertex(b - side * wb)

func _process(dt: float) -> void:
	_clock += dt
	_poll -= dt
	if _poll <= 0.0:
		_poll = 1.0
		_refresh()
	# ease what is drawn toward the weather in force (a forced change, a season turn) so nothing pops
	var k_ease := 1.0 - exp(-dt * 0.8)
	for k in WeatherRules.KEYS + ["strength"]:
		shown[k] = lerpf(float(shown.get(k, 0.0)), float(current.get(k, 0.0)), k_ease)
	var wd: Vector2 = shown.get("wind_dir", Vector2(1, 0))
	shown.wind_dir = wd.lerp(current.get("wind_dir", wd), k_ease).normalized()
	var wind := WeatherRules.shader_wind(shown, _clock)
	WeatherRules.apply_wind(wind)
	_sky(wind)
	_sound_step()
	if cam == null or not is_instance_valid(cam):
		return
	_fall(wind)
	_lightning(dt)

## cloud and fog over the view's own look
func _sky(wind: Vector4) -> void:
	var cloud := float(shown.cloud)
	var fog := float(shown.fog)
	var day := clampf(float(_base.get("sun", 1.0)) / 1.2, 0.15, 1.0)
	if sun and _base.has("sun"):
		sun.light_energy = float(_base.sun) * (1.0 - cloud * 0.72)
		sun.shadow_opacity = clampf(float(_base.get("shadow", 1.0)) * (1.0 - cloud * 0.85), 0.0, 1.0)   # no hard shadows under cloud
	if env == null or _base.is_empty():
		return
	env.ambient_light_energy = float(_base.amb) * (1.0 - cloud * 0.28) * (1.0 + (2.6 - 1.0) * _flash_on())
	env.background_energy_multiplier = float(_base.bg) * (1.0 - cloud * 0.4)
	# the fog's colour: grey under cloud, ochre in a sandstorm, white in snow, smoky in ash — kept as dark as the
	# view's own fog at night
	var base_col: Color = _base.fog_col
	var tint := base_col.lerp(Color(0.55, 0.58, 0.62) * day + base_col * (1.0 - day), cloud * 0.6)
	tint = tint.lerp(Color(0.74, 0.55, 0.33) * maxf(day, 0.35), clampf(float(shown.dust) * 1.2, 0.0, 1.0))
	tint = tint.lerp(Color(0.86, 0.9, 0.95) * maxf(day, 0.55), clampf(float(shown.snow) * (0.4 + fog), 0.0, 1.0))
	tint = tint.lerp(Color(0.3, 0.28, 0.27) * maxf(day, 0.4), clampf(float(shown.ash), 0.0, 1.0) * 0.8)
	# the sky itself goes grey (darker in rain), the cloud deck closes over
	if _sky_mat and _base.has("top"):
		var wet := clampf(float(shown.rain) + float(shown.hail) * 0.5, 0.0, 1.0)
		RenderingServer.global_shader_parameter_set("wetness", wet)     # the layered ground / facade shaders darken and gloss with it
		var grey := Color(0.5, 0.53, 0.57) * (1.0 - wet * 0.35)
		var top: Color = Color(_base.top).lerp(grey * day + Color(_base.top) * (1.0 - day) * 0.6, cloud * 0.8)
		var hor: Color = Color(_base.hor).lerp(grey.lightened(0.15) * day + Color(_base.hor) * (1.0 - day) * 0.7, cloud * 0.75)
		hor = hor.lerp(tint, clampf(float(shown.dust) + float(shown.ash), 0.0, 1.0) * 0.8)
		if _sky_mat is ProceduralSkyMaterial:
			(_sky_mat as ProceduralSkyMaterial).sky_top_color = top
			(_sky_mat as ProceduralSkyMaterial).sky_horizon_color = hor
		else:
			(_sky_mat as ShaderMaterial).set_shader_parameter("zenith", top)
			(_sky_mat as ShaderMaterial).set_shader_parameter("horizon", hor)
			if _base.has("cover"):
				# `cover` is the deck's threshold (lower = more cloud): it was pushed toward 1.0 by cloud, so the more
				# overcast the weather the fewer clouds drawn (Dec 26 fix; his guide: "raise cloud_coverage to thicken")
				(_sky_mat as ShaderMaterial).set_shader_parameter("cover", lerpf(float(_base.cover), 0.12, cloud))
			# the owner's sky dome (street_slice.gd day_sky): the deck darker as the weather turns (his preset "dark":
			# clear 0.1, rain 0.62, storm 0.84), pushed by the wind, lit by the lightning; the stars go behind the cloud
			var sm := _sky_mat as ShaderMaterial
			if sm.get_shader_parameter("cloud_darkness") != null:
				sm.set_shader_parameter("cloud_darkness", clampf(0.1 + cloud * 0.35 + wet * 0.45 + float(shown.bolt) * 0.15, 0.0, 0.9))
				sm.set_shader_parameter("wind_vel", Vector2(wind.x, wind.y) * float(current.get("wind", 2.0)) * (0.6 + wind.w * 0.6) * 0.0015)
				sm.set_shader_parameter("lightning_flash", _flash_on())
				# the photographed fair-weather sky gives way to the weather's own deck as the cloud builds
				if _base.has("pano"):
					sm.set_shader_parameter("pano_amt", float(_base.pano) * clampf(1.0 - (cloud - 0.2) * 1.4, 0.0, 1.0))
				if _base.has("stars"):
					sm.set_shader_parameter("star_amt", float(_base.stars) * clampf(1.0 - cloud * 1.1, 0.0, 1.0))
	env.fog_enabled = bool(_base.fog_on) or fog > 0.02
	env.fog_light_color = tint
	env.fog_density = float(_base.fog_d) + fog * fog * 0.022 + float(shown.rain) * 0.002 + cloud * 0.0008
	env.fog_sky_affect = clampf(float(_base.sky_aff) + fog * 0.8 + cloud * 0.25, 0.0, 1.0)

func _flash_on() -> float:
	return 1.0 if _bolt and _bolt.visible else 0.0

## the particles: on in proportion, round the camera, carried by the wind
func _fall(wind: Vector4) -> void:
	var speed := float(current.get("wind", 2.0)) * (0.6 + wind.w * 0.6)
	var drift := Vector3(wind.x, 0, wind.y) * speed
	var ahead := cam.global_position - cam.global_basis.z * 14.0
	_drive(rain, float(shown.rain), ahead + Vector3(0, 16, 0) - drift * 0.9, drift * 0.7 + Vector3(0, -13, 0), 0.0)
	_drive(snow, float(shown.snow), ahead + Vector3(0, 20, 0) - drift * 3.0, drift * 0.9 + Vector3(0, -2.2, 0), 1.4)
	_drive(hail, float(shown.hail), ahead + Vector3(0, 16, 0) - drift * 0.8, drift * 0.5 + Vector3(0, -17, 0), 0.0)
	_drive(dust, float(shown.dust), ahead + Vector3(0, 4, 0) - drift * 2.0, drift * 1.1 + Vector3(0, 0.3, 0), 2.5)
	_drive(ash, float(shown.ash), ahead + Vector3(0, 18, 0) - drift * 3.0, drift * 0.7 + Vector3(0, -1.4, 0), 1.0)

func _drive(p: GPUParticles3D, amount: float, at: Vector3, vel: Vector3, turb: float) -> void:
	var on := amount > 0.02
	if p.emitting != on:
		p.emitting = on
	if on:
		p.visible = true
	if not on:
		return
	p.amount_ratio = clampf(amount, 0.0, 1.0)
	p.global_position = at
	var pm := p.process_material as ParticleProcessMaterial
	var s := vel.length()
	pm.direction = vel / maxf(s, 0.001)
	pm.initial_velocity_min = s * 0.85
	pm.initial_velocity_max = s * 1.15
	pm.gravity = Vector3.ZERO
	# a spread of directions for the flutter (turbulence drew nothing on the compatibility renderer)
	pm.spread = 4.0 + turb * 9.0

## a thunderstorm's lightning (any region), struck round what the camera looks at; the thunder follows
func _lightning(dt: float) -> void:
	_t += dt
	if _thunder_in >= 0.0:
		_thunder_in -= dt
		if _thunder_in < 0.0 and _sound:
			Sound.sfx("thunder", -3.0, 0.15)
	var storm := float(shown.bolt) > 0.3 or hold
	if hold:
		if _bolt.mesh == null:
			_t = _next
		elif _flicker <= 0.0:
			_bolt.visible = true
			_flash.light_energy = 14.0
			return
	if _flicker > 0.0:
		_flicker -= dt
		# a strike is two or three pulses over ~0.4 s
		var on := fmod(_flicker, 0.14) > 0.05
		_bolt.visible = on
		_flash.light_energy = 14.0 if on else 0.0
		if _flicker <= 0.0:
			_bolt.visible = false
			_flash.light_energy = 0.0
	elif storm and _t >= _next:
		_t = 0.0
		_next = _rng.randf_range(3.5, 9.0) / maxf(float(shown.bolt), 0.4)
		_flicker = _rng.randf_range(0.3, 0.45)
		var focus: Vector3 = focus_at.call() if focus_at.is_valid() else cam.global_position - cam.global_basis.z * 300.0
		var spread := clampf(cam.global_position.distance_to(focus) * 0.45, 60.0, 420.0)
		var at := focus + cam.global_basis.x * _rng.randf_range(-spread, spread) - Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized() * _rng.randf_range(0.0, spread * 0.6)
		var gy: float = ground_at.call(at.x, at.z) if ground_at.is_valid() else 0.0
		var to := Vector3(at.x, gy, at.z)
		var from := to + Vector3(_rng.randf_range(-40, 40), 420.0, _rng.randf_range(-40, 40))
		_bolt.mesh = _bolt_mesh(from, to)
		_flash.global_position = to + Vector3(0, 80, 0)
		# sound is slower than light: a second for every ~340 m, at most a few
		_thunder_in = clampf(cam.global_position.distance_to(to) / 340.0, 0.2, 4.0)
	elif not storm:
		_bolt.visible = false
		_flash.light_energy = 0.0

## the rain and wind loops follow the weather (this node owns them: stopped on exit)
func _sound_step() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var r := float(shown.rain) + float(shown.hail) * 0.6
	var w := float(shown.strength)
	if r > 0.05:
		Sound.loop("weather_rain", "rain", linear_to_db(clampf(r, 0.05, 1.0)) - 5.0)
		_sound = true
	else:
		Sound.loop_stop("weather_rain")
	if w > 0.3:
		Sound.loop("weather_wind", "wind", linear_to_db(clampf((w - 0.25) * 1.4, 0.05, 1.0)) - 7.0, 0.85 + w * 0.3)
		_sound = true
	else:
		Sound.loop_stop("weather_wind")
	if float(shown.bolt) > 0.3:
		_sound = true

func _exit_tree() -> void:
	Sound.loop_stop("weather_rain")
	Sound.loop_stop("weather_wind")
	WeatherRules.apply_wind(Vector4(0.8, 0.6, 0.15, 0.5))
