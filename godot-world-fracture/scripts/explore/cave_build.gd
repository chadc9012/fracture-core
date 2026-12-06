extends RefCounted
## The places under the world, built into an interior_view.gd (kind "cave", style = the site's id in caves.gd): a long
## winding passage that opens into a chamber, then a seal, then the next chamber, as deep as the site goes. The look
## comes from the site's kind:
##   tunnel — a storm drain and the bricked-up metro under a city: concrete, brick, pipes, a water channel, sodium lamps
##   cave   — raw rock, stalactites, a land's own crystals glowing (sand-gold, ice-blue, fungus-green, root-amber, lava-red)
##   sea    — a flooded cave: you're in a dive suit; blue murk, kelp, bubbles rising, light rippling down
##   vault  — the Undervault: black stone, a glyph ring, the eye in the floor
## Seals stand across the way between chambers: open, they're a broken arch; shut, a slab with what opens it written on
## it (caves.gd `why_sealed`). Every secret is a spot (ENTER searches it, once). The Underline holds the shaft down to the
## Undervault.

const Caves := preload("res://scripts/explore/caves.gd")
const Materials := preload("res://scripts/city/materials.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

const L := 46.0            # one chamber's length (z)
const HALF := 13.0         # the widest the room lets you go (x)

## the glow of each land's rock
const GLOW := { "solara": Color(1.0, 0.7, 0.3), "frostspire": Color(0.45, 0.85, 1.0), "swamps": Color(0.45, 1.0, 0.6),
	"veridan": Color(1.0, 0.75, 0.35), "ember": Color(1.0, 0.35, 0.12), "thalassia": Color(0.3, 0.8, 1.0),
	"nexus": Color(1.0, 0.62, 0.25), "neon": Color(1.0, 0.3, 0.8), "": Color(0.7, 0.45, 1.0) }
const ROCK := { "solara": Color(0.86, 0.7, 0.52), "frostspire": Color(0.72, 0.82, 0.92), "swamps": Color(0.52, 0.56, 0.46),
	"veridan": Color(0.6, 0.54, 0.44), "ember": Color(0.46, 0.36, 0.31), "thalassia": Color(0.46, 0.56, 0.62), "": Color(0.2, 0.2, 0.24) }

static func title(site_id: String) -> String:
	return String(Caves.site(site_id).get("name", "UNDER THE WORLD"))

static func build(v) -> void:
	var s := Caves.site(String(v.style))
	if s.is_empty():
		v.style = "underline"
		s = Caves.site("underline")
	var kind := String(s.kind)
	var land := String(s.land)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cave:" + String(v.style))
	var p: Dictionary = v.profile
	if Caves.discover(p, String(v.style)):
		Gear.profile_save(p)
		v.data["first"] = true
	var root := Node3D.new()
	root.name = "CaveRoot"
	v.world.add_child(root)
	v.data["root"] = root
	var n: int = (s.chambers as Array).size()
	var depth := n * L
	v.cam_far = 160.0
	v.room = Rect2(-HALF, -depth + 1.5, HALF * 2.0, depth + 5.0)
	v.spawn = Vector3(0, 0, 2.5)
	_env(v, root, kind, land)
	var rock = _rock(kind, land)
	var floor_m = _floor(kind, land)
	# the floor, the way in behind you
	v.box(Vector3(HALF * 2.0 + 8.0, 0.4, depth + 14.0), Vector3(0, -0.2, -depth * 0.5 + 3.0), floor_m, false)
	_way_in(v, root, kind, rock)
	v.data["seals"] = {}
	for ci in n:
		var z0 := -ci * L
		var z1 := z0 - L
		_walls(v, rng, kind, land, z0, z1, rock)
		_ceiling(v, rng, kind, land, z0, z1, rock)
		_dress(v, root, rng, kind, land, z0, z1)
		var ch: Dictionary = s.chambers[ci]
		v.sign(String(ch.name), Vector3(0, 6.2, z0 - 16.0), 0.0, GLOW.get(land, GLOW[""]), 48, true)
		if ci > 0:
			_seal(v, p, ci, z0, kind, land, rock)
		_secrets(v, p, rng, ch, ci, z0, z1, kind, land)
	# the far end: the rock closes it
	v.box(Vector3(HALF * 2.0 + 6.0, 14.0, 2.0), Vector3(0, 7.0, -depth - 0.5), rock)
	if String(v.style) == "underline":
		_shaft(v, p, rock)
	if String(v.style) == "undervault":
		_eye(v, root)
	v.spot("exit", "BACK UP" if kind != "sea" else "SURFACE", Vector3(0, 0, 4.0), 2.2)
	v.title = title(String(v.style))
	var prog := Caves.progress(p, String(v.style))
	v.data["first_line"] = "%s · %s   (%d of %d searched)" % [title(String(v.style)), String(s.line), int(prog.taken), int(prog.secrets)]

# ------------------------------------------------------------------------------------------------ the air
static func _env(v, root: Node3D, kind: String, land: String) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	match kind:
		"sea":
			env.background_color = Color(0.01, 0.06, 0.1)
			env.ambient_light_color = Color(0.25, 0.5, 0.65)
			env.ambient_light_energy = 0.7
			env.fog_light_color = Color(0.04, 0.22, 0.32)
			env.fog_density = 0.045
		"tunnel":
			env.background_color = Color(0.02, 0.02, 0.02)
			env.ambient_light_color = Color(0.5, 0.46, 0.4)
			env.ambient_light_energy = 0.45
			env.fog_light_color = Color(0.12, 0.1, 0.08)
			env.fog_density = 0.025
		"vault":
			env.background_color = Color(0.0, 0.0, 0.01)
			env.ambient_light_color = Color(0.35, 0.25, 0.5)
			env.ambient_light_energy = 0.5
			env.fog_light_color = Color(0.1, 0.05, 0.16)
			env.fog_density = 0.03
		_:
			env.background_color = Color(0.01, 0.01, 0.012)
			env.ambient_light_color = (ROCK.get(land, ROCK[""]) as Color).lerp(GLOW.get(land, GLOW[""]), 0.3)
			env.ambient_light_energy = 0.55
			env.fog_light_color = (GLOW.get(land, GLOW[""]) as Color) * 0.18
			env.fog_density = 0.022
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

static func _rock(kind: String, land: String) -> Material:
	match kind:
		"tunnel":
			return Materials.pbr("cracked_concrete_wall", Color(0.62, 0.6, 0.56), 3.0)
		"vault":
			return Materials.pbr("rock_wall_08", Color(0.22, 0.2, 0.26), 4.0)
		"sea":
			return Materials.pbr("rock_wall_08", Color(0.5, 0.62, 0.66), 4.0)
	return Materials.pbr("rock_wall_08", ROCK.get(land, ROCK[""]), 4.0)

static func _floor(kind: String, land: String) -> Material:
	match kind:
		"tunnel":
			return Materials.pbr("concrete_floor_worn_001", Color(0.55, 0.53, 0.5), 3.0)
		"sea":
			return Materials.pbr("coast_sand_01", Color(0.5, 0.62, 0.66), 3.0)
		"vault":
			return Materials.pbr("marble_01", Color(0.16, 0.15, 0.2), 4.0)
	if land == "frostspire":
		return Materials.pbr("rocky_trail", Color(0.82, 0.9, 1.0), 3.0)
	if land == "swamps":
		return Materials.pbr("brown_mud_leaves_01", Color(0.6, 0.62, 0.5), 3.0)
	return Materials.pbr("rocky_trail", ROCK.get(land, ROCK[""]), 3.0)

# ------------------------------------------------------------------------------------------------ the shape
## the way in, behind the spawn: daylight down a shaft (cave), a ladder from a manhole (tunnel), the dive line (sea)
static func _way_in(v, root: Node3D, kind: String, rock: Material) -> void:
	v.box(Vector3(HALF * 2.0 + 6.0, 14.0, 2.0), Vector3(0, 7.0, 7.5), rock)
	match kind:
		"tunnel":
			var steel = v.mat(Color(0.35, 0.33, 0.3), 0.5, 0.8)
			for k in 10:
				v.box(Vector3(0.9, 0.06, 0.06), Vector3(0, 0.5 + k * 0.6, 6.3), steel, false)
			for sx: float in [-0.45, 0.45]:
				v.box(Vector3(0.06, 7.0, 0.06), Vector3(sx, 3.5, 6.3), steel, false)
			v.light(Vector3(0, 6.0, 5.6), Color(0.9, 0.95, 1.0), 1.2, 8.0)
		"sea":
			var line = v.glow(Color(1.0, 0.85, 0.3), 1.2)
			v.box(Vector3(0.05, 10.0, 0.05), Vector3(0.8, 5.0, 5.0), line, false)
			v.light(Vector3(0, 9.0, 4.0), Color(0.5, 0.85, 1.0), 1.6, 16.0)
		_:
			var sun := SpotLight3D.new()
			sun.light_color = Color(1.0, 0.92, 0.78)
			sun.light_energy = 6.0
			sun.spot_range = 30.0
			sun.spot_angle = 22.0
			sun.position = Vector3(0, 14.0, 4.0)
			sun.rotation_degrees = Vector3(-80, 0, 0)
			sun.shadow_enabled = true
			root.add_child(sun)

## the passage's sides: rock (or concrete) in uneven slabs, pinching in and opening out, all of it solid
static func _walls(v, rng: RandomNumberGenerator, kind: String, land: String, z0: float, z1: float, rock: Material) -> void:
	var z := z0
	while z > z1:
		var l := rng.randf_range(3.0, 6.0)
		var mid := z - l * 0.5
		# the chamber bellies out in its middle; near the seals it pinches to a passage
		var t := clampf(absf(mid - (z0 + z1) * 0.5) / (L * 0.5), 0.0, 1.0)
		var half := lerpf(HALF - 0.6, 5.5, t * t) + rng.randf_range(-0.8, 0.8)
		if kind == "tunnel":
			half = 5.0 if t > 0.55 else HALF - 3.0
		for side: float in [-1.0, 1.0]:
			var h := rng.randf_range(7.0, 11.0) if kind != "tunnel" else 6.0
			var w := HALF + 6.0 - half
			var b: MeshInstance3D = v.box(Vector3(w, h, l + 0.4), Vector3(side * (half + w * 0.5), h * 0.5, mid), rock)
			if kind != "tunnel":
				b.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.12, 0.12), side * rng.randf_range(0.0, 0.1))
				# boulders at the foot
				if rng.randf() < 0.45:
					var bb: MeshInstance3D = v.box(Vector3.ONE * rng.randf_range(1.0, 2.2), Vector3(side * (half - 0.4), 0.5, mid + rng.randf_range(-1.5, 1.5)), rock)
					bb.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
			elif rng.randf() < 0.5:
				# pipes along the tunnel wall
				var pipe = Materials.pbr("rusty_metal_02", Color(0.7, 0.62, 0.55), 1.0, 1.0, 0.6)
				var pp: MeshInstance3D = v.cyl(0.22, l + 0.3, Vector3(side * (half - 0.3), 3.6, mid + l * 0.5), pipe, false)
				pp.rotation.x = PI * 0.5
		z -= l

## the roof: slabs overhead with stalactites hanging (or the tunnel's concrete vault with its lamps)
static func _ceiling(v, rng: RandomNumberGenerator, kind: String, land: String, z0: float, z1: float, rock: Material) -> void:
	var y := 9.5 if kind != "tunnel" else 6.0
	v.box(Vector3(HALF * 2.0 + 8.0, 2.0, L + 0.5), Vector3(0, y + 1.0, (z0 + z1) * 0.5), rock, false)
	if kind == "tunnel":
		return
	var tip = rock
	if land == "frostspire" or kind == "sea":
		tip = Materials.pbr("rock_wall_08", (ROCK.get(land, ROCK[""]) as Color).lightened(0.25), 2.0)
	for i in 22:
		var at := Vector3(rng.randf_range(-HALF + 1.0, HALF - 1.0), y, rng.randf_range(z1 + 2.0, z0 - 2.0))
		var h := rng.randf_range(1.2, 4.2)
		var st: MeshInstance3D = v.cyl(rng.randf_range(0.25, 0.7), h, at - Vector3(0, h, 0), tip, false, 0.02)
		st.rotation.x = PI      # point down
		st.position.y = y
	# stalagmites, keeping clear of the middle line you walk
	for i in 8:
		var sx := (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(4.0, HALF - 1.5)
		var at := Vector3(sx, 0, rng.randf_range(z1 + 4.0, z0 - 4.0))
		v.cyl(rng.randf_range(0.3, 0.8), rng.randf_range(0.8, 2.6), at, tip, true, 0.05)

## the life of the place: crystals and their light (cave), lamps and the channel (tunnel), kelp and bubbles (sea)
static func _dress(v, root: Node3D, rng: RandomNumberGenerator, kind: String, land: String, z0: float, z1: float) -> void:
	var gc: Color = GLOW.get(land, GLOW[""])
	match kind:
		"tunnel":
			var water = v.mat(Color(0.12, 0.14, 0.12, 1.0), 0.05, 0.1)
			v.box(Vector3(2.0, 0.05, L), Vector3(0, 0.03, (z0 + z1) * 0.5), water, false)
			var z := z0 - 6.0
			var side := 1.0
			while z > z1 + 2.0:
				var dead := rng.randf() < 0.25
				v.box(Vector3(0.3, 0.2, 0.9), Vector3(side * 4.2, 5.6, z), v.mat(Color(0.2, 0.2, 0.2)) if dead else v.glow(gc, 1.8), false)
				if not dead:
					v.light(Vector3(side * 3.6, 5.0, z), gc, 1.0, 12.0)
				side = -side
				z -= rng.randf_range(10.0, 14.0)
			for k in 3:
				var tags := ["fracture", "grind-kings", "neon-rats", "no-questions", "outlaw", "rush", "zap"]
				_decal(v, "res://textures/graffiti/%s.png" % tags[rng.randi() % tags.size()], Vector3((1.0 if k % 2 == 0 else -1.0) * 4.9, 1.6, rng.randf_range(z1 + 4.0, z0 - 4.0)), (-1.0 if k % 2 == 0 else 1.0) * PI * 0.5, 2.8, 1.4)
		"sea":
			var kelp = v.mat(Color(0.2, 0.42, 0.22), 0.8)
			var sway: Array = []
			for i in 26:
				var at := Vector3(rng.randf_range(-HALF + 1.5, HALF - 1.5), 0, rng.randf_range(z1 + 2.0, z0 - 2.0))
				if absf(at.x) < 2.0:
					continue
				var h := rng.randf_range(2.5, 6.0)
				var k: MeshInstance3D = v.box(Vector3(0.25, h, 0.06), at + Vector3(0, h * 0.5, 0), kelp, false, true)
				sway.append([k, rng.randf() * TAU])
			var bubbles: Array = []
			var bm = v.glass(Color(0.75, 0.9, 1.0, 0.35))
			for i in 30:
				var b := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = rng.randf_range(0.03, 0.09)
				sm.height = sm.radius * 2.0
				b.mesh = sm
				b.material_override = bm
				b.position = Vector3(rng.randf_range(-HALF, HALF), rng.randf_range(0.0, 9.0), rng.randf_range(z1, z0))
				root.add_child(b)
				bubbles.append(b)
			var ripple: OmniLight3D = v.light(Vector3(0, 8.0, (z0 + z1) * 0.5), Color(0.4, 0.85, 1.0), 1.8, 26.0)
			var tt := [0.0]
			v.animate.append(func(dt: float) -> void:
				tt[0] += dt
				for s in sway:
					(s[0] as MeshInstance3D).rotation.z = 0.12 * sin(tt[0] * 1.3 + float(s[1]))
				for b: MeshInstance3D in bubbles:
					b.position.y += dt * 0.8
					if b.position.y > 9.5:
						b.position.y = 0.2
				ripple.light_energy = 1.8 + 0.4 * sin(tt[0] * 2.1))
			_crystals(v, rng, gc, z0, z1, 4)
		"vault":
			_crystals(v, rng, gc, z0, z1, 10)
		_:
			_crystals(v, rng, gc, z0, z1, 7)
			if land == "ember":
				var lava = v.glow(Color(1.0, 0.35, 0.08), 3.0)
				for i in 3:
					var at := Vector3((1.0 if i % 2 == 0 else -1.0) * rng.randf_range(5.0, 9.0), 0.02, rng.randf_range(z1 + 6.0, z0 - 6.0))
					v.box(Vector3(rng.randf_range(2.0, 3.5), 0.04, rng.randf_range(2.0, 5.0)), at, lava, false)
					v.light(at + Vector3(0, 1.0, 0), Color(1.0, 0.4, 0.1), 2.2, 10.0)
			if land == "swamps":
				var pool = v.mat(Color(0.08, 0.12, 0.08, 1.0), 0.04, 0.1)
				for i in 3:
					v.box(Vector3(rng.randf_range(3.0, 6.0), 0.03, rng.randf_range(3.0, 6.0)), Vector3((1.0 if i % 2 == 0 else -1.0) * rng.randf_range(4.0, 8.0), 0.02, rng.randf_range(z1 + 5.0, z0 - 5.0)), pool, false)

static func _crystals(v, rng: RandomNumberGenerator, gc: Color, z0: float, z1: float, count: int) -> void:
	var m = v.glow(gc, 2.2)
	for i in count:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var at := Vector3(side * rng.randf_range(HALF * 0.45, HALF - 1.0), 0, rng.randf_range(z1 + 3.0, z0 - 3.0))
		for k in 3:
			var c: MeshInstance3D = v.cyl(rng.randf_range(0.12, 0.3), rng.randf_range(0.6, 1.8), at + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)), m, false, 0.01)
			c.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
		if i % 2 == 0:
			v.light(at + Vector3(-side * 1.0, 1.2, 0), gc, 1.5, 11.0)

static func _decal(v, tex_path: String, at: Vector3, yaw: float, w: float, h: float) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	v.static_root.add_child(mi)

# ------------------------------------------------------------------------------------------------ seals and secrets
## the seal at the start of chamber `ci` (z0): an arch; shut, a slab in it with what opens it carved on
static func _seal(v, p: Dictionary, ci: int, z0: float, kind: String, land: String, rock: Material) -> void:
	var gc: Color = GLOW.get(land, GLOW[""])
	for sx: float in [-1.0, 1.0]:
		v.box(Vector3(HALF - 2.0, 9.0, 2.0), Vector3(sx * (2.0 + (HALF - 2.0) * 0.5), 4.5, z0), rock)
	v.box(Vector3(4.0, 3.0, 2.0), Vector3(0, 7.5, z0), rock, false)
	var why := Caves.why_sealed(p, String(v.style), ci)
	if why == "":
		v.box(Vector3(4.2, 0.1, 0.1), Vector3(0, 6.0, z0 + 1.05), v.glow(gc, 2.0), false)
		return
	var slab: MeshInstance3D = v.box(Vector3(4.0, 6.0, 0.8), Vector3(0, 3.0, z0), Materials.pbr("rock_wall_08", Color(0.3, 0.3, 0.34), 2.0) if kind != "tunnel" else Materials.pbr("painted_metal_shutter", Color(0.5, 0.48, 0.44), 2.0))
	var idx: int = v.obstacles.size() - 1
	v.box(Vector3(2.2, 2.2, 0.05), Vector3(0, 3.2, z0 + 0.43), v.glow(gc * 0.8, 1.6), false)
	v.sign(why, Vector3(0, 1.1, z0 + 0.5), 0.0, Color(1.0, 0.85, 0.6), 36, true)
	v.spot("seal:%d" % ci, why, Vector3(0, 0, z0 + 2.4), 2.4)
	(v.data["seals"] as Dictionary)[ci] = { "slab": slab, "box": idx }

## the chamber's secrets along its sides: each a prop and a spot (ENTER searches it); searched ones lie open
static func _secrets(v, p: Dictionary, rng: RandomNumberGenerator, ch: Dictionary, ci: int, z0: float, z1: float, kind: String, land: String) -> void:
	var gc: Color = GLOW.get(land, GLOW[""])
	var secrets: Array = ch.secrets
	var taken: Array = Caves.taken(p)
	var crate = Materials.pbr("brown_planks_03", Color(0.7, 0.6, 0.48), 1.0)
	var steel = Materials.pbr("metal_plate", Color(0.55, 0.55, 0.58), 1.0, 1.0, 0.7)
	for i in secrets.size():
		var sc: Dictionary = secrets[i]
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := lerpf(z0 - 12.0, z1 + 12.0, (i + 0.5) / secrets.size())
		var at := Vector3(side * 6.5, 0, z)
		var done := taken.has(String(sc.id))
		match String(sc.kind):
			"cache":
				v.box(Vector3(1.1, 0.7, 0.8), at + Vector3(0, 0.35, 0), crate)
				if not done:
					v.box(Vector3(1.12, 0.08, 0.82), at + Vector3(0, 0.72, 0), steel, false)
			"relic":
				v.box(Vector3(1.4, 0.8, 0.9), at + Vector3(0, 0.4, 0), steel)
				v.box(Vector3(1.42, 0.06, 0.92), at + Vector3(0, 0.6, 0), v.glow(Color(1.0, 0.8, 0.3), 1.5 if not done else 0.2), false)
			"lore":
				var tablet: MeshInstance3D = v.box(Vector3(0.25, 1.8, 1.3), at + Vector3(side * 0.6, 0.9, 0), Materials.pbr("rock_wall_08", Color(0.4, 0.4, 0.44), 1.0))
				tablet.rotation.z = side * 0.08
				v.box(Vector3(0.05, 1.2, 0.9), at + Vector3(side * 0.6 - side * 0.14, 1.0, 0), v.glow(gc, 1.4 if not done else 0.3), false)
			"key":
				v.cyl(0.35, 1.0, at, Materials.pbr("rock_wall_08", Color(0.35, 0.35, 0.4), 1.0))
				if not done:
					var k: MeshInstance3D = v.box(Vector3(0.3, 0.3, 0.3), at + Vector3(0, 1.35, 0), v.glow(gc, 3.0), false, true)
					var tt := [rng.randf() * 5.0]
					v.animate.append(func(dt: float) -> void:
						tt[0] += dt
						k.rotation.y = tt[0] * 1.5
						k.position.y = at.y + 1.35 + 0.08 * sin(tt[0] * 2.0))
		if not done:
			v.light(at + Vector3(-side * 1.2, 1.4, 0), gc, 0.9, 5.0)
		var label: String = { "cache": "SEARCH", "relic": "OPEN", "lore": "READ", "key": "TAKE" }.get(String(sc.kind), "SEARCH")
		v.spot("sec:%s" % String(sc.id), ("%s · %s" % [label, String(sc.text)]) if not done else "(searched)", at + Vector3(-side * 1.6, 0, 0), 2.0)

## the shaft down to the Undervault (in the Underline's first chamber)
static func _shaft(v, p: Dictionary, rock: Material) -> void:
	var at := Vector3(-8.5, 0, -30.0)
	var why := Caves.why_sealed(p, "undervault", 0)
	v.cyl(1.6, 0.25, at, Materials.pbr("rusty_metal_02", Color(0.5, 0.45, 0.4), 1.0, 1.0, 0.6), false)
	v.box(Vector3(0.1, 0.05, 3.0), at + Vector3(0, 0.27, 0), v.glow(GLOW[""] if why == "" else Color(0.3, 0.3, 0.3), 1.6), false)
	v.sign("SHAFT 0 · NO ACCESS", at + Vector3(1.8, 1.6, 0), PI * 0.5, Color(1.0, 0.75, 0.4), 32, true)
	v.spot("undervault", "DESCEND · THE UNDERVAULT" if why == "" else why, at + Vector3(2.0, 0, 0), 2.0)

## the Undervault's floor: the eye in a cracked ring, turning
static func _eye(v, root: Node3D) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 4.2
	t.outer_radius = 4.6
	ring.mesh = t
	ring.material_override = v.glow(GLOW[""], 3.0)
	ring.position = Vector3(0, 0.05, -24.0)
	root.add_child(ring)
	var pupil: MeshInstance3D = v.cyl(1.2, 0.04, Vector3(0, 0.02, -24.0), v.glow(Color(1.0, 0.85, 0.4), 4.0), false)
	v.light(Vector3(0, 3.0, -24.0), GLOW[""], 3.0, 18.0)
	v.animate.append(func(dt: float) -> void:
		ring.rotation.y += dt * 0.3)

# ------------------------------------------------------------------------------------------------ ENTER
static func use(v, id: String) -> bool:
	var p: Dictionary = v.profile
	if id.begins_with("sec:"):
		var r := Caves.take(p, String(v.style), id.substr(4))
		if bool(r.get("relic", false)):
			var gear := Gear.load_save()
			var it := Gear.roll_drop(gear, "boss", 0.0, Gear.operator_power(gear, Caves.level(p)), hash(String(v.style) + id))
			if not it.is_empty():
				Gear.save(gear)
				r.line = "%s — %s" % [String(r.line), Gear.drop_text(it)]
		Gear.profile_save(p)
		v.controls.toast(String(r.line))
		if bool(r.get("ok", false)):
			_mark_taken(v, id)
			_reopen(v, p)
		return true
	if id.begins_with("seal:"):
		v.controls.toast(Caves.why_sealed(p, String(v.style), int(id.substr(5))))
		return true
	if id == "undervault":
		var why := Caves.why_sealed(p, "undervault", 0)
		if why != "":
			v.controls.toast(why)
			return true
		rebuild(v, "undervault")
		return true
	return false

static func _mark_taken(v, id: String) -> void:
	for s in v.spots:
		if String(s.id) == id:
			s.label = "(searched)"

## a seal that opened while you were down here (a level from a cache): the slab drops away
static func _reopen(v, p: Dictionary) -> void:
	var seals: Dictionary = v.data.get("seals", {})
	for ci in seals.keys():
		if Caves.is_open(p, String(v.style), int(ci)):
			var s: Dictionary = seals[ci]
			(s.slab as MeshInstance3D).visible = false
			v.obstacles[int(s.box)] = AABB(Vector3(0, -100, 0), Vector3.ZERO)
			for sp in v.spots:
				if String(sp.id) == "seal:%d" % int(ci):
					sp.label = "THE SEAL GRINDS OPEN"
			seals.erase(ci)
			v.controls.toast("Somewhere ahead, a seal grinds open.")

## goes down (or anywhere else under the world) without leaving the view: the place is torn down and built again
static func rebuild(v, site_id: String) -> void:
	for c in v.static_root.get_children():
		c.queue_free()
	# everything the last place put in the world (its lights, kelp, the sky) but the view's own camera and operator
	for c in v.world.get_children():
		if c != v.static_root and c != v.cam and c != v.operator:
			c.queue_free()
	v.obstacles.clear()
	v.spots.clear()
	v.animate.clear()
	v.data = {}
	v.style = site_id
	build(v)
	v.operator.bounds = v.room
	v.operator.position = v.spawn
	v.controls.toast(String(v.data.get("first_line", "")))
