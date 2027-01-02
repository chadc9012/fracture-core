extends Node3D
## A story mission's own place (owner, Jan 2 06:01: "we have a big ol planet why reuse existing places if main
## storyline is asking for then give it"). Every mission that has one (sites/registry.gd) plays its chapters in it
## instead of on a shared spot: the place is built where the mission lands in its region — on the clearest, flattest
## ground for its footprint — the region's own things under it set aside while it stands, the operator's floor handed
## to it, and the chapter's waypoints, relays, terminals and boss put on its own points (site_runner.gd).
##
## A place is a subclass: it sets RADIUS (its footprint, a disc round its origin), LIFT (how high its floor stands over the
## highest ground under it: 0 on the land, more for a deck in the sky), its `mood` (the light while you are in it) and
## builds itself in `_build()`, filling `points` with one world position per chapter letter ("A", "B" …) and, for the
## chapters that need more than one spot, `multi` (trace chapters: three relays). Its look follows the owner's
## reference pictures (docs/reference/world-dec6) and carries our own names only.
##
## The building blocks (boxes, cylinders, rings, rails, lights, glow) and the footprint and light handling come from
## the Memory Vault (m146/memory_vault.gd), which proved them in the game.

const Materials := preload("res://scripts/city/materials.gd")

var RADIUS := 100.0
var LIFT := 0.0

var floor_y := 0.0
var obstacles: Array[AABB] = []         # the operator's list (shared)
var _mine: Array[AABB] = []
var keep: Array = []                    # never hidden (the operator, the enemies, the waypoint, the boss)
var points := {}                        # chapter letter -> world position on the floor
var multi := {}                         # chapter letter -> Array[Vector3] (a trace chapter's three relays)
var spawn_point := Vector3.ZERO
var spawn_heading := PI
var arena_center := Vector3.ZERO
var arena_entry := Vector3.ZERO
var _t := 0.0
var _spinners: Array = []               # [node, axis, speed]

## the light while you are in it: ambient colour and energy, fog colour and density, the sun's energy (0: none, -1:
## the land's own), a background colour (alpha 0: the land's sky stays)
var mood := { "ambient": Color(0.5, 0.55, 0.65), "ambient_energy": 0.8, "fog": Color(0.3, 0.32, 0.4), "fog_density": 0.006,
	"sun": 0.0, "exposure": 1.0, "background": Color(0, 0, 0, 0) }

func P(x: float, y: float, z: float) -> Vector3:
	return position + Vector3(x, floor_y - position.y + y, z)

func build(at: Vector3, obs: Array[AABB], ground_at: Callable) -> void:
	obstacles = obs
	position = Vector3(at.x, 0.0, at.z)
	var top := -INF
	var r := RADIUS
	var step := maxf(8.0, r / 10.0)
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			if Vector2(x, z).length() <= r:
				top = maxf(top, float(ground_at.call(at.x + x, at.z + z)))
			z += step
		x += step
	floor_y = top + 0.05 + LIFT
	_clear_footprint()
	_build()

func _build() -> void:
	pass

## is (x, z) on the place's floor? (the runner hands the operator and everything spawned in it this floor)
func inside(x: float, z: float) -> bool:
	return Vector2(x - position.x, z - position.z).length() <= RADIUS

## the chapter's spot (its letter: "A198C" -> "C"), or the spawn when the place has none for it
func point_for(chapter_id: String) -> Vector3:
	var k := chapter_id.right(1)
	return points.get(k, spawn_point)

func relays_for(chapter_id: String) -> Array:
	var k := chapter_id.right(1)
	if multi.has(k):
		return multi[k]
	var p := point_for(chapter_id)
	return [p, p, p]

func step(dt: float) -> void:
	_t += dt
	for s in _spinners:
		var n: Node3D = s[0]
		if is_instance_valid(n):
			n.rotate(s[1], float(s[2]) * dt)
	if _mood_on and Engine.get_process_frames() % 30 == 0:
		_apply_mood()      # the land's weather writes the environment every frame: keep the place's light

# --------------------------------------------------------------------------------------------- the footprint
var _set_aside_boxes: Array[AABB] = []
var _hidden: Array[Node3D] = []

func _footprint_hit(b: AABB, pad := 2.0) -> bool:
	var c := Vector2(clampf(position.x, b.position.x, b.end.x), clampf(position.z, b.position.z, b.end.z))
	return c.distance_to(Vector2(position.x, position.z)) <= RADIUS + pad

func _clear_footprint() -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		if _footprint_hit(obstacles[i]):
			_set_aside_boxes.append(obstacles[i])
			obstacles.remove_at(i)
	var world := get_parent()
	if world == null:
		return
	for n in world.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v == null or not v.visible or is_ancestor_of(v) or v is Light3D:
			continue
		var kept := false
		for k in keep:
			if is_instance_valid(k) and (k == v or k.is_ancestor_of(v)):
				kept = true
				break
		if kept:
			continue
		var b := v.get_aabb()
		if b.size == Vector3.ZERO:
			continue
		var gb := v.global_transform * b
		if gb.size.x > RADIUS * 1.8 or gb.size.z > RADIUS * 1.8:
			continue       # the terrain and the wide scatter
		if _footprint_hit(gb, 0.5) and (LIFT <= 0.0 or gb.end.y > floor_y - 2.0):
			v.visible = false
			_hidden.append(v)

func _restore_footprint() -> void:
	for b in _set_aside_boxes:
		obstacles.append(b)
	_set_aside_boxes.clear()
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	_hidden.clear()

# --------------------------------------------------------------------------------------------- materials
func _mat(c: Color, rough := 0.85, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

func _pbr(name: String, tint: Color, scale: float, fallback: Color, rough := 0.8) -> Material:
	if Materials.has(name):
		return Materials.pbr(name, tint, scale, rough)
	return _mat(fallback, rough)

func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m

# --------------------------------------------------------------------------------------------- building blocks
func _box(size: Vector3, lx: float, ly: float, lz: float, m: Material, solid := true, deg := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	mi.global_position = P(lx, ly + size.y * 0.5, lz)
	mi.rotation.y = deg_to_rad(deg)
	if solid and size.y > 0.4 and ly < 2.5:
		var c := cos(mi.rotation.y)
		var s := sin(mi.rotation.y)
		var ex := absf(size.x * 0.5 * c) + absf(size.z * 0.5 * s)
		var ez := absf(size.x * 0.5 * s) + absf(size.z * 0.5 * c)
		var at := P(lx, ly, lz)
		_solid(AABB(Vector3(at.x - ex, at.y, at.z - ez), Vector3(ex * 2.0, size.y, ez * 2.0)))
	return mi

func _cyl(r: float, h: float, lx: float, ly: float, lz: float, m: Material, solid := true, r_top := -1.0, parent: Node3D = null, sides := 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	mi.global_position = P(lx, ly + h * 0.5, lz)
	if solid and h > 0.4 and ly < 2.5:
		var at := P(lx, ly, lz)
		_solid(AABB(Vector3(at.x - r * 0.75, at.y, at.z - r * 0.75), Vector3(r * 1.5, h, r * 1.5)))
	return mi

## a flat ring (a torus), centred at (lx, ly, lz), in its own node so it can be tilted and spun
func _ring(r: float, thick: float, lx: float, ly: float, lz: float, m: Material) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = P(lx, ly, lz)
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - thick
	tm.outer_radius = r + thick
	tm.rings = 96
	tm.ring_segments = 12
	mi.mesh = tm
	mi.material_override = m
	n.add_child(mi)
	return n

func _spin(n: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append([n, axis.normalized(), speed])

## a solid wall (the operator cannot pass) along any line: posts every 0.9 m, each its own box, under a rail mesh
func _rail(a: Vector2, b: Vector2, h: float, m: Material, visible_rail := true) -> void:
	var d := b - a
	var n := maxi(1, int(ceil(d.length() / 0.9)))
	for i in n + 1:
		var p := a + d * (float(i) / float(n))
		var at := P(p.x, 0.0, p.y)
		_solid(AABB(Vector3(at.x - 0.45, at.y, at.z - 0.45), Vector3(0.9, h, 0.9)))
	if visible_rail:
		var mid := (a + b) * 0.5
		var mi := _box(Vector3(d.length(), 0.16, 0.16), mid.x, h - 0.16, mid.y, m, false)
		mi.rotation.y = -atan2(d.y, d.x)
		var low := _box(Vector3(d.length(), 0.5, 0.12), mid.x, 0.0, mid.y, m, false)
		low.rotation.y = -atan2(d.y, d.x)

## a wall of rails round a circle (leaving `gaps` open: angles in radians, each `gap` wide)
func _rail_circle(r: float, h: float, m: Material, gaps: Array = [], gap := 0.0, segs := 64) -> void:
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var mid := (a0 + a1) * 0.5
		var skip := false
		for g in gaps:
			if absf(wrapf(mid - float(g), -PI, PI)) < gap * 0.5:
				skip = true
		if not skip:
			_rail(Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r, h, m)

func _light(lx: float, ly: float, lz: float, c: Color, energy := 2.0, rng := 18.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)
	l.global_position = P(lx, ly, lz)
	return l

func _label(text: String, lx: float, ly: float, lz: float, c: Color, size := 0.05, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = size
	l.modulate = c
	l.outline_size = 0
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(l)
	l.global_position = P(lx, ly, lz)
	l.rotation.y = yaw
	return l

func _solid(b: AABB) -> void:
	obstacles.append(b)
	_mine.append(b)

func _unsolid(b: AABB) -> void:
	var i := obstacles.find(b)
	if i >= 0:
		obstacles.remove_at(i)
	_mine.erase(b)

# --------------------------------------------------------------------------------------------- the light
var _mood_on := false
var _envs_was := {}
var _suns_was := {}
var _weathers := {}

func set_mood(on: bool) -> void:
	if on == _mood_on:
		return
	_mood_on = on
	if on:
		_envs_was.clear()
		_suns_was.clear()
		for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			var e := (n as WorldEnvironment).environment
			if e and not _envs_was.has(e):
				_envs_was[e] = { "src": e.ambient_light_source, "col": e.ambient_light_color, "en": e.ambient_light_energy,
					"fog": e.fog_light_color, "fd": e.fog_density, "sky": e.fog_sky_affect, "sat": e.adjustment_saturation,
					"cc": e.adjustment_color_correction, "exp": e.tonemap_exposure, "fog_on": e.fog_enabled,
					"bg": e.background_mode, "bgc": e.background_color }
		for n in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			_suns_was[n] = (n as DirectionalLight3D).light_energy
		_weathers.clear()
		var wscript := load("res://scripts/region_weather.gd")
		for n in (get_parent().get_children() if get_parent() else []):
			if n.get_script() == wscript:
				_weathers[n] = [n.process_mode, (n as Node3D).visible]
				n.process_mode = Node.PROCESS_MODE_DISABLED
				(n as Node3D).visible = false
		_apply_mood()
	else:
		for e in _envs_was:
			if is_instance_valid(e):
				var w: Dictionary = _envs_was[e]
				e.ambient_light_source = w.src
				e.ambient_light_color = w.col
				e.ambient_light_energy = w.en
				e.fog_light_color = w.fog
				e.fog_density = w.fd
				e.fog_sky_affect = w.sky
				e.fog_enabled = w.fog_on
				e.adjustment_saturation = w.sat
				e.adjustment_color_correction = w.cc
				e.tonemap_exposure = w.exp
				e.background_mode = w.bg
				e.background_color = w.bgc
		for l in _suns_was:
			if is_instance_valid(l):
				(l as DirectionalLight3D).light_energy = float(_suns_was[l])
		for w in _weathers:
			if is_instance_valid(w):
				w.process_mode = _weathers[w][0]
				(w as Node3D).visible = bool(_weathers[w][1])
		_weathers.clear()
		_envs_was.clear()
		_suns_was.clear()

func _apply_mood() -> void:
	for e in _envs_was:
		if is_instance_valid(e):
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = mood.ambient
			e.ambient_light_energy = float(mood.ambient_energy)
			e.fog_enabled = true
			e.fog_light_color = mood.fog
			e.fog_density = float(mood.fog_density)
			e.fog_sky_affect = 0.0 if (mood.background as Color).a > 0.0 else 0.6
			e.adjustment_saturation = 1.05
			e.adjustment_color_correction = null
			e.tonemap_exposure = float(mood.exposure)
			if (mood.background as Color).a > 0.0:
				e.background_mode = Environment.BG_COLOR
				e.background_color = mood.background
	if float(mood.sun) >= 0.0:
		for l in _suns_was:
			if is_instance_valid(l):
				(l as DirectionalLight3D).light_energy = float(mood.sun)

func _exit_tree() -> void:
	for b in _mine.duplicate():
		_unsolid(b)
	_restore_footprint()
	if is_inside_tree():
		set_mood(false)
