extends RefCounted
## Gunfire's effects, rebuilt (owner, Dec 1: "I need better graphics for this game" — effects). The shots were a one-frame
## star at the muzzle and a flat sphere where the bullet landed. Now:
##   muzzle(...)   the star plus a flame tongue out along the barrel, a flash of light on the shooter's surroundings for
##                 two frames (not on the low tier) and a puff of gun smoke drifting off
##   impact(...)   on a hard surface: a fan of sparks thrown off the face, a dust puff, chips; on flesh: a mist
##   blast(...)    an explosion: a fireball that swells and rolls up into dark smoke, a shock ring along the ground,
##                 embers, debris and a strong flash of light
## Everything is CPUParticles3D (the web renderer has no GPU particles to spare) with shared materials and soft textures
## made once; every node frees itself when its particles are done. Counts scale with the graphics tier. Every burst
## emits all at once (explosiveness 0.95): the web renderer draws a burst's not-yet-born particles as a black hole
## wherever they overlap other transparent effects.

const Phone := preload("res://scripts/phone.gd")

static var _puff: Texture2D
static var _streak: Texture2D
static var _flame: Texture2D
static var _mats := {}

# ------------------------------------------------------------------------------------------------ textures / materials
static func _radial(n: int, falloff: float) -> ImageTexture:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			# a soft lump with a little lumpiness so a cloud of them doesn't read as discs
			var wob := 0.12 * sin(atan2(v, u) * 5.0 + r * 7.0)
			var a := clampf(pow(clampf(1.0 - r + wob * r, 0.0, 1.0), falloff), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

static func puff_tex() -> Texture2D:
	if not _puff:
		_puff = _radial(64, 1.6)
	return _puff

## a short bright line, for sparks stretched along their flight
static func streak_tex() -> Texture2D:
	if not _streak:
		var w := 16
		var h := 64
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var u := absf((x + 0.5) / w * 2.0 - 1.0)
				var v := (y + 0.5) / h
				var a := clampf((1.0 - u * u) * sin(v * PI) * 1.4, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_streak = ImageTexture.create_from_image(img)
	return _streak

## a flame tongue: wide and white-hot at the base (bottom), tapering and orange to its tip
static func flame_tex() -> Texture2D:
	if not _flame:
		var w := 32
		var h := 64
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var t := 1.0 - (y + 0.5) / h            # 0 tip .. 1 base
				var u := absf((x + 0.5) / w * 2.0 - 1.0)
				var width := 0.15 + 0.85 * pow(t, 0.7)
				var a := clampf((1.0 - u / width) * 1.6, 0.0, 1.0) * clampf(t * 1.5, 0.0, 1.0)
				var c := Color(1.0, lerpf(0.45, 0.95, t), lerpf(0.1, 0.7, t * t), a)
				img.set_pixel(x, y, c)
		_flame = ImageTexture.create_from_image(img)
	return _flame

## `kind`: "add" / "streak" glowing additive (sparks), "fire" alpha-blended but over-bright (fireballs), "smoke"
## alpha-blended, "flame" a textured additive quad (not a billboard)
static func mat(kind: String, tex: Texture2D) -> StandardMaterial3D:
	var key := kind + str(tex.get_instance_id())
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if kind == "fire":
		# alpha-blended, not additive and not over-bright: a dozen stacked puffs past 1.0 blow out what the web
		# renderer's tone mapper can hold and their middle draws black. The hot core is a few additive puffs on top.
		pass
	elif kind != "smoke":
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if kind == "streak":
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
	elif kind != "flame":
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mats[key] = m
	return m

static func _count(n: int) -> int:
	match Phone.tier():
		"low":
			return maxi(1, int(n * 0.4))
		"medium":
			return maxi(1, int(n * 0.7))
	return n

## a one-shot particle burst that frees itself when it is done
static func _burst(parent: Node, at: Vector3, n: int, life: float, tex: Texture2D, kind: String, size: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false      # a new emitter starts on; it would fire once where it was added, at the parent's origin
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = _count(n)
	p.lifetime = life
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = size
	q.material = mat(kind, tex)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	# the caller sets direction, speeds and colours after this returns: emit on the next frame, with them in place
	p.restart.call_deferred()
	return p

static func _ramp(stops: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s): return float(s[0])))
	g.colors = PackedColorArray(stops.map(func(s): return s[1]))
	return g

static func _curve(points: Array) -> Curve:
	var c := Curve.new()
	for pt in points:
		c.add_point(Vector2(pt[0], pt[1]))
	return c

## a light that flashes and dies away: the high tier only (a phone pays per light, and automatic fire made one every
## tenth of a second — Dec 2, "game got slower")
static func flash(parent: Node, at: Vector3, col: Color, energy: float, rng: float, secs: float) -> void:
	if Phone.tier() != "high":
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, secs).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)

# ------------------------------------------------------------------------------------------------ the effects
## the muzzle: a flame tongue along `dir` (two crossed quads), a light, and gun smoke. `big` for shotguns and heavies.
static func muzzle(parent: Node, at: Vector3, dir: Vector3, big := 1.0) -> void:
	dir = dir.normalized()
	var tongue := Node3D.new()
	parent.add_child(tongue)
	tongue.global_position = at
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	tongue.global_transform.basis = Basis.looking_at(dir, up)
	var len := randf_range(0.32, 0.5) * big
	for k in 2:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.16 * big, len)
		q.material = mat("flame", flame_tex())
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the quad's tip (+y) out along the barrel (-z), crossed about it
		mi.rotation = Vector3(-PI * 0.5, 0.0, k * PI * 0.5)
		mi.position = Vector3(0, 0, -len * 0.5)
		tongue.add_child(mi)
	var tw := tongue.create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(tongue.queue_free)
	flash(parent, at + dir * 0.2, Color(1.0, 0.72, 0.4), 2.5 * big, 5.0 * big, 0.07)
	# gun smoke: a few grey puffs leaving the muzzle, slowing, rising and spreading
	var s := _burst(parent, at + dir * 0.1, int(4 * big), 0.9, puff_tex(), "smoke", Vector2(0.3, 0.3) * big)
	s.direction = dir
	s.spread = 18.0
	s.initial_velocity_min = 0.3
	s.initial_velocity_max = 0.7
	s.gravity = Vector3(0, 0.35, 0)
	s.scale_amount_curve = _curve([[0.0, 0.5], [1.0, 2.2]])
	s.color_ramp = _ramp([[0.0, Color(0.8, 0.78, 0.75, 0.45)], [1.0, Color(0.65, 0.65, 0.65, 0.0)]])

## a bullet landing. `normal` the face it struck (the sparks fly off it); `flesh` a body (a mist, no sparks).
static func impact(parent: Node, at: Vector3, normal: Vector3, flesh := false, blood := Color(0.6, 0.05, 0.05)) -> void:
	normal = normal.normalized() if normal.length() > 0.01 else Vector3.UP
	if flesh:
		var m := _burst(parent, at, 8, 0.35, puff_tex(), "smoke", Vector2(0.12, 0.12))
		m.direction = normal
		m.spread = 50.0
		m.initial_velocity_min = 0.8
		m.initial_velocity_max = 2.0
		m.gravity = Vector3(0, -3.0, 0)
		m.scale_amount_curve = _curve([[0.0, 0.6], [1.0, 1.6]])
		m.color_ramp = _ramp([[0.0, Color(blood.r, blood.g, blood.b, 0.7)], [1.0, Color(blood.r * 0.6, blood.g * 0.6, blood.b * 0.6, 0.0)]])
		return
	# sparks: fast short-lived streaks fanned off the face, falling
	var sp := _burst(parent, at + normal * 0.02, 12, 0.32, streak_tex(), "streak", Vector2(0.025, 0.16))
	sp.direction = normal
	sp.spread = 55.0
	sp.initial_velocity_min = 4.0
	sp.initial_velocity_max = 9.0
	sp.gravity = Vector3(0, -14.0, 0)
	sp.particle_flag_align_y = true
	sp.scale_amount_curve = _curve([[0.0, 1.0], [1.0, 0.2]])
	sp.color_ramp = _ramp([[0.0, Color(1.0, 0.95, 0.75)], [0.4, Color(1.0, 0.6, 0.2)], [1.0, Color(0.8, 0.25, 0.05, 0.0)]])
	# a puff of the surface's dust
	var d := _burst(parent, at + normal * 0.05, 5, 0.8, puff_tex(), "smoke", Vector2(0.18, 0.18))
	d.direction = normal
	d.spread = 35.0
	d.initial_velocity_min = 0.3
	d.initial_velocity_max = 0.8
	d.gravity = Vector3(0, -0.4, 0)
	d.scale_amount_curve = _curve([[0.0, 0.5], [1.0, 2.0]])
	d.color_ramp = _ramp([[0.0, Color(0.62, 0.58, 0.52, 0.55)], [1.0, Color(0.55, 0.52, 0.48, 0.0)]])

## an explosion of `radius` metres at `at` (resting on the ground below it): the fireball, its smoke, a shock ring,
## embers and a big flash of light
static func blast(parent: Node, at: Vector3, radius := 4.0) -> void:
	var r := maxf(radius, 1.0)
	# the fireball: a quick swell of bright puffs that cool from white through orange to soot
	var f := _burst(parent, at + Vector3(0, r * 0.25, 0), 20, 1.0, puff_tex(), "fire", Vector2(1.0, 1.0) * r * 0.9)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = r * 0.3
	f.direction = Vector3.UP
	f.spread = 180.0
	f.initial_velocity_min = r * 0.1
	f.initial_velocity_max = r * 0.35
	f.gravity = Vector3(0, r * 0.5, 0)
	f.scale_amount_curve = _curve([[0.0, 0.35], [0.2, 1.0], [1.0, 1.25]])
	f.color_ramp = _ramp([[0.0, Color(1.0, 0.9, 0.55, 0.95)], [0.2, Color(1.0, 0.55, 0.12, 0.95)], [0.55, Color(0.7, 0.2, 0.04, 0.7)], [1.0, Color(0.15, 0.07, 0.04, 0.0)]])
	# the white-hot core: a handful of additive puffs, gone in a quarter second
	var core := _burst(parent, at + Vector3(0, r * 0.25, 0), 5, 0.25, puff_tex(), "add", Vector2(1.0, 1.0) * r * 0.6)
	core.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	core.emission_sphere_radius = r * 0.15
	core.spread = 180.0
	core.initial_velocity_max = r * 0.4
	core.gravity = Vector3.ZERO
	core.scale_amount_curve = _curve([[0.0, 0.5], [1.0, 1.4]])
	core.color_ramp = _ramp([[0.0, Color(1.0, 0.95, 0.8, 0.8)], [1.0, Color(1.0, 0.6, 0.2, 0.0)]])
	# the smoke the fireball leaves: dark, rolling up and spreading, slower and longer
	var s := _burst(parent, at + Vector3(0, r * 0.3, 0), 14, 3.2, puff_tex(), "smoke", Vector2(1.0, 1.0) * r * 0.8)
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = r * 0.35
	s.direction = Vector3.UP
	s.spread = 50.0
	s.initial_velocity_min = r * 0.15
	s.initial_velocity_max = r * 0.4
	s.gravity = Vector3(0, r * 0.25, 0)
	s.scale_amount_curve = _curve([[0.0, 0.5], [1.0, 2.4]])
	s.color_ramp = _ramp([[0.0, Color(0.42, 0.38, 0.35, 0.0)], [0.15, Color(0.4, 0.37, 0.35, 0.55)], [0.6, Color(0.5, 0.48, 0.47, 0.32)], [1.0, Color(0.58, 0.57, 0.56, 0.0)]])
	# embers: sparks thrown high, arcing down
	var e := _burst(parent, at, 26, 1.6, streak_tex(), "streak", Vector2(0.04, 0.22))
	e.direction = Vector3.UP
	e.spread = 75.0
	e.initial_velocity_min = r * 2.0
	e.initial_velocity_max = r * 4.5
	e.gravity = Vector3(0, -9.8, 0)
	e.particle_flag_align_y = true
	e.color_ramp = _ramp([[0.0, Color(1.0, 0.9, 0.6)], [0.6, Color(1.0, 0.45, 0.1)], [1.0, Color(0.6, 0.15, 0.02, 0.0)]])
	# the shock ring: a flat additive disc racing out along the ground
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rm.albedo_color = Color(1.0, 0.8, 0.55, 0.3)
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = at + Vector3(0, 0.15, 0)
	ring.scale = Vector3(0.3, 0.05, 0.3)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(r * 2.2, 0.05, r * 2.2), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)
	flash(parent, at + Vector3(0, r * 0.4, 0), Color(1.0, 0.62, 0.3), 9.0, r * 6.0, 0.6)
