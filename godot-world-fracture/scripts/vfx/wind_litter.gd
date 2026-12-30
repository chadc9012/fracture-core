extends Node3D
## Litter and leaves in the wind (owner, Dec 26: "Wind or a breeze that moves … leafs … trash on the street if any and
## any loose item that a breeze can move"): scraps of paper and fallen leaves lying round the player that the wind takes
## — still in calm air, skittering along the ground in a breeze (stopping and starting with the gusts), lifted, tumbling
## and set down again in a stiff wind; in the woods leaves also come down out of the canopy, drifting and fluttering
## downwind as they fall. Pieces that end up far behind come back upwind, so the ground round the player is never bare
## and nothing is simulated anywhere else. The wind is weather.gd's (`last_wind`, the same that bends the trees and the
## grass); indoors it is calm, so nothing stirs.
##   var wl := WindLitter.new(); add_child(wl); wl.setup(player, ground_callable, "street" | "forest" | "tropical")
## One MultiMesh per look (paper / leaves): a few dozen quads, one draw each.
const WeatherRules := preload("res://scripts/world/weather.gd")
const Phone := preload("res://scripts/phone.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## the sound of it (owner, Dec 29: "wind blowing leafs on the ground"): leaves skittering over the ground when a gust
## moves the pieces near you (leaves_skitter, louder the more of them go), and in the woods the canopy hissing in the
## wind (the leaves_wind loop, its level with the wind) — tools/make_world_sfx.py
const HEAR := 9.0
var skitters := 0           # skitter sounds played (tests)
var canopy_db := -80.0      # the canopy loop's level now (tests)
var _skit_wait := 0.0
var _moving_was := 0
var _canopy_on := false

const RADIUS := 28.0        # the ring round the player the pieces live in
const G := 9.8

## per kind: paper scraps, leaves on the ground, leaves falling from the canopy
const KINDS := {
	"street": { "paper": 26, "leaves": 14, "falling": 0, "leaf_cols": [Color(0.55, 0.42, 0.24), Color(0.62, 0.5, 0.28), Color(0.45, 0.36, 0.22)] },
	"forest": { "paper": 0, "leaves": 46, "falling": 14, "leaf_cols": [Color(0.62, 0.38, 0.14), Color(0.7, 0.55, 0.18), Color(0.45, 0.3, 0.15), Color(0.42, 0.5, 0.2)] },
	"tropical": { "paper": 0, "leaves": 26, "falling": 6, "leaf_cols": [Color(0.38, 0.52, 0.2), Color(0.55, 0.5, 0.22), Color(0.48, 0.38, 0.2)] },
}

class Piece:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var basis := Basis()
	var spin := Vector3.ZERO     # rad/s about world axes
	var air := false
	var drag := 1.0              # how readily it catches the wind
	var phase := 0.0
	var paper := false
	var falling := false         # a leaf that came down from the canopy (keeps coming down)

var target: Node3D
var ground: Callable = func(_x: float, _z: float) -> float: return 0.0
var kind := "street"
var pieces: Array[Piece] = []
var _mm := {}                # "paper" / "leaf" -> MultiMesh
var _rng := RandomNumberGenerator.new()
var _t := 0.0
## for tests: a wind of our own instead of weather.gd's last one
var wind_override := Vector4.INF

func setup(who: Node3D, ground_at: Callable, land_kind := "street", seed_v := 7) -> void:
	target = who
	ground = ground_at
	kind = land_kind if KINDS.has(land_kind) else "street"
	_rng.seed = seed_v
	var k: Dictionary = KINDS[kind]
	var thin := 0.5 if Phone.on_phone() else 1.0
	var centre := _centre()
	for i in int(int(k.paper) * thin):
		pieces.append(_new(true, false, centre, true))
	for i in int(int(k.leaves) * thin):
		pieces.append(_new(false, false, centre, true))
	for i in int(int(k.falling) * thin):
		pieces.append(_new(false, true, centre, true))
	_build_meshes(k)
	_draw()

func _centre() -> Vector3:
	return target.global_position if target and is_instance_valid(target) else global_position

func _new(paper: bool, falling: bool, centre: Vector3, anywhere: bool) -> Piece:
	var p := Piece.new()
	p.paper = paper
	p.falling = falling
	p.drag = _rng.randf_range(0.7, 1.3) * (1.0 if paper else 1.25)
	p.phase = _rng.randf() * 100.0
	_place(p, centre, anywhere)
	return p

## a piece put down round the player: anywhere in the ring at the start, upwind of the player when it comes back
func _place(p: Piece, centre: Vector3, anywhere: bool) -> void:
	var a := _rng.randf() * TAU
	var r := sqrt(_rng.randf()) * RADIUS if anywhere else RADIUS * _rng.randf_range(0.75, 0.95)
	var off := Vector2(cos(a), sin(a)) * r
	if not anywhere:
		var w := _wind()
		var up := -Vector2(w.x, w.y)
		if up.length() > 0.01:
			# back upwind of the player, within a half-circle that faces into the wind
			var ang := up.angle() + _rng.randf_range(-1.2, 1.2)
			off = Vector2(cos(ang), sin(ang)) * r
	var x := centre.x + off.x
	var z := centre.z + off.y
	var gy := float(ground.call(x, z))
	p.vel = Vector3.ZERO
	p.spin = Vector3.ZERO
	if p.falling:
		p.air = true
		p.pos = Vector3(x, gy + _rng.randf_range(3.0, 9.0), z)
		p.basis = Basis(Vector3(_rng.randf() - 0.5, 1.0, _rng.randf() - 0.5).normalized(), _rng.randf() * TAU)
	else:
		p.air = false
		p.pos = Vector3(x, gy + 0.01, z)
		p.basis = Basis(Vector3.UP, _rng.randf() * TAU)

func _wind() -> Vector4:
	return wind_override if wind_override != Vector4.INF else WeatherRules.last_wind

func _build_meshes(k: Dictionary) -> void:
	var looks := {}
	for p in pieces:
		looks["paper" if p.paper else "leaf"] = true
	for look: String in looks:
		var q := QuadMesh.new()
		q.size = Vector2(0.22, 0.28) if look == "paper" else Vector2(0.09, 0.12)
		q.orientation = PlaneMesh.FACE_Y
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		if look == "leaf":
			m.albedo_texture = _leaf_texture()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		else:
			m.albedo_texture = _paper_texture()
		q.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q
		var list := pieces.filter(func(p: Piece) -> bool: return p.paper == (look == "paper"))
		mm.instance_count = list.size()
		var cols: Array = k.leaf_cols
		for i in list.size():
			var c: Color = Color(0.88, 0.86, 0.8) if look == "paper" else cols[_rng.randi() % cols.size()]
			if look == "paper":
				c = c.darkened(_rng.randf() * 0.25)
			mm.set_instance_color(i, c)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mm[look] = mm

## a leaf: a pointed oval with a midrib, white (the instance colour tints it)
static func _leaf_texture() -> Texture2D:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var w := 0.62 * (1.0 - v * v) * (1.0 - 0.25 * v)
			var inside := absf(u) < w
			var rib := absf(u) < 0.05 and v > -0.9
			var shade := 0.85 if rib else (1.0 - 0.15 * absf(u) / maxf(w, 0.01))
			img.set_pixel(x, y, Color(shade, shade, shade, 1.0 if inside else 0.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## a scrap of newsprint: grey lines of type on off-white, a dog-eared corner
static func _paper_texture() -> Texture2D:
	var w := 32
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var line := (y % 4 < 1) and x > 3 and x < w - 3 and y > 4 and y < h - 4 and ((x * 7 + y * 3) % 11 != 0)
			var c := 0.62 if line else 1.0
			img.set_pixel(x, y, Color(c, c, c, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _process(dt: float) -> void:
	step(minf(dt, 0.05))

## the pieces moved by the wind for `dt` seconds
func step(dt: float) -> void:
	_t += dt
	var w := _wind()
	var dir := Vector3(w.x, 0.0, w.y)
	dir = dir.normalized() if dir.length() > 0.001 else Vector3(1, 0, 0)
	var eff := w.z * (0.55 + 0.65 * w.w)          # the strength with its gusts, as the shaders take it
	var centre := _centre()
	for p in pieces:
		# a gust that comes and goes for each piece: they start and stop at different moments, not in step
		var skitter := clampf(0.5 + 0.7 * sin(_t * 1.7 + p.phase) * sin(_t * 0.63 + p.phase * 1.3), 0.0, 1.0)
		var thresh := 0.22 if p.paper else 0.18
		var push := maxf(0.0, eff - thresh) * p.drag
		if p.air:
			# carried: downwind at near the wind's pace, falling slowly, fluttering side to side
			var side := Vector3(-dir.z, 0.0, dir.x)
			var flutter := sin(_t * 3.1 + p.phase) * (0.6 if not p.paper else 0.35)
			var want := dir * (0.4 + eff * 5.5) * p.drag + side * flutter
			p.vel.x = lerpf(p.vel.x, want.x, minf(1.0, dt * 2.2))
			p.vel.z = lerpf(p.vel.z, want.z, minf(1.0, dt * 2.2))
			p.vel.y = maxf(p.vel.y - G * 0.35 * dt, -(0.7 if not p.paper else 1.1) + sin(_t * 2.3 + p.phase) * 0.25)
			p.spin = p.spin.lerp(Vector3(sin(p.phase), 0.6, cos(p.phase)) * (2.5 + eff * 5.0), minf(1.0, dt * 2.0))
			p.pos += p.vel * dt
			var gy := float(ground.call(p.pos.x, p.pos.z))
			if p.pos.y <= gy + 0.01:
				p.pos.y = gy + 0.01
				p.air = false
				p.vel.y = 0.0
		else:
			var gy2 := float(ground.call(p.pos.x, p.pos.z))
			p.pos.y = gy2 + 0.01
			var h := Vector3(p.vel.x, 0, p.vel.z)
			if push > 0.0 and skitter > 0.15:
				# skittering downwind along the ground, a touch of drift either side
				var want2 := (dir + Vector3(-dir.z, 0, dir.x) * sin(p.phase + _t * 0.9) * 0.25) * push * 5.0 * skitter
				h = h.lerp(want2, minf(1.0, dt * 3.5))
				# a stiff gust lifts it
				if push > 0.25 and _rng.randf() < dt * push * 0.8 * skitter:
					p.air = true
					p.vel = h + Vector3(0, _rng.randf_range(1.2, 2.6) * (0.7 if p.paper else 1.0), 0)
			else:
				h = h.move_toward(Vector3.ZERO, 3.0 * dt)
			p.vel.x = h.x
			p.vel.z = h.z
			p.pos += h * dt
			# paper tumbles end over end as it goes; a leaf mostly spins flat
			var roll := Vector3(dir.z, 0, -dir.x) * h.length() * (3.0 if p.paper else 1.2)
			p.spin = p.spin.lerp(roll + Vector3(0, h.length() * 1.5, 0), minf(1.0, dt * 4.0))
		if p.spin.length() > 0.001:
			p.basis = Basis(p.spin.normalized(), p.spin.length() * dt) * p.basis
		if not p.air and Vector3(p.vel.x, 0, p.vel.z).length() < 0.05:
			# come to rest: lie flat again
			var flat := Basis(Vector3.UP, atan2(p.basis.z.x, p.basis.z.z))
			p.basis = p.basis.slerp(flat, minf(1.0, dt * 6.0)).orthonormalized()
			p.spin = Vector3.ZERO
		# far behind the player: back upwind; a falling leaf that has come down is let go from the canopy again
		var d := Vector2(p.pos.x - centre.x, p.pos.z - centre.z)
		if d.length() > RADIUS * 1.15 or (p.falling and not p.air and _rng.randf() < dt * 0.15):
			_place(p, centre, false)
	_sound(dt, eff, centre)
	_draw()

## the leaves on the ground and in the trees, heard
func _sound(dt: float, eff: float, centre: Vector3) -> void:
	var moving := 0
	for p in pieces:
		if not p.air and not p.falling and Vector3(p.vel.x, 0, p.vel.z).length() > 0.5 and Vector2(p.pos.x - centre.x, p.pos.z - centre.z).length() < HEAR:
			moving += 1
	_skit_wait = maxf(_skit_wait - dt, 0.0)
	# a gust getting them going, or a run of them still going: a skitter, louder for more
	if moving >= 2 and _skit_wait <= 0.0 and (moving > _moving_was or _rng.randf() < dt * 1.2):
		_skit_wait = _rng.randf_range(0.5, 1.3)
		skitters += 1
		Sound.sfx("leaves_skitter", -20.0 + 8.0 * clampf(moving / 8.0, 0.0, 1.0), 0.12)
	_moving_was = moving
	if kind != "street" and is_inside_tree():
		var want := -60.0 if eff < 0.08 else lerpf(-30.0, -12.0, clampf(eff, 0.0, 1.0))
		if not _canopy_on:
			_canopy_on = true
			canopy_db = -60.0
			Sound.loop("canopy", "leaves_wind", canopy_db, 1.0)
		canopy_db = move_toward(canopy_db, want, 20.0 * dt)
		Sound.loop_set("canopy", 0.9 + 0.2 * clampf(eff, 0.0, 1.0), canopy_db)

func _exit_tree() -> void:
	Sound.loop_stop("canopy")
	canopy_db = -80.0
	_canopy_on = false

func _draw() -> void:
	var idx := { "paper": 0, "leaf": 0 }
	for p in pieces:
		var look := "paper" if p.paper else "leaf"
		var mm: MultiMesh = _mm.get(look)
		if mm == null:
			continue
		mm.set_instance_transform(int(idx[look]), Transform3D(p.basis.orthonormalized(), p.pos - global_position))
		idx[look] = int(idx[look]) + 1

## how many are lying still / skittering / in the air (tests)
func census() -> Dictionary:
	var c := { "still": 0, "moving": 0, "air": 0 }
	for p in pieces:
		if p.air:
			c.air += 1
		elif Vector3(p.vel.x, 0, p.vel.z).length() > 0.05:
			c.moving += 1
		else:
			c.still += 1
	return c
