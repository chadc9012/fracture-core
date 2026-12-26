extends RefCounted
## THE EMBERLANDS (owner, Dec 26 09:49: "Mad Max feel in the desert environment, districts in both Nexus and in Neon
## City … as close to my reference photos as possible"; docs/reference/world-dec26 row 3, picture 16 lava-canyon-badlands):
## Neon City's desert edge, at the end of the Ember Run convoy from the avenue. Built into an interior_view.gd with an open
## sky, like the hood.
##
## As in picture 16: a dusk under a bruised purple-brown sky with an orange horizon, black basalt — twisted stacks, jagged
## spires, broken mesas and canyon walls — lava glowing in the cracks of the ground, embers rising, purple-grey smoke
## columns, dry spiky agave and scrub, a rocky dirt trail running out into it. The Mad Max part: LAST LIGHT, the scrap
## outpost the convoy stops at — walls of rusted sheet and car hulks, a gate of stacked wrecks under a spiked bar, a
## watchtower, a war rig with its tanker, fuel drums, burn barrels, tyre stacks, string lamps. Original names only.
## ENTER: the convoy back to the city, the fuel window, the rig's driver, the lookout at the canyon's lip.

const Materials := preload("res://scripts/city/materials.gd")
const PhProps := preload("res://scripts/city/ph_props.gd")
const Burnt := preload("res://scripts/fx/burnt.gd")

const NAME := "THE EMBERLANDS"
const OUTPOST := "LAST LIGHT"
const HALF_W := 92.0                 # the walkable width either side of the trail
const END := -270.0                  # the canyon's lip, where the walk ends
const GATE_Z := -34.0
const OUTPOST_END := -78.0
const LAVA := Color(1.0, 0.38, 0.08)
const EMBER := Color(1.0, 0.55, 0.15)
const RUST := Color(0.48, 0.27, 0.16)
const SUPPLIES := [["Jerrycan of fuel", 40], ["Canteen of water", 6], ["Dust goggles", 25], ["Spiced lizard skewer", 8]]

static func title(_style: String) -> String:
	return "%s · NEON CITY'S DESERT EDGE" % NAME

static func build(v) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("emberlands")
	_sky(v)
	v.cam_far = 1600.0
	v.room = Rect2(-HALF_W, END, HALF_W * 2.0, -END - 1.0)
	v.spawn = Vector3(2.0, 0, -6.0)
	v.data["spires"] = 0
	v.data["fissures"] = 0
	v.data["scrap"] = 0
	_ground(v, rng)
	_convoy(v)
	_outpost(v, rng)
	_badlands(v, rng)
	_walls(v, rng)
	_far(v, rng)
	_scrub(v, rng)
	_air(v, rng)

## dusk in the badlands: a bruised purple-brown sky, the sun down behind the mesas in an orange band, dust in the air
static func _sky(v) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.09, 0.07, 0.15)
	sm.sky_horizon_color = Color(0.62, 0.32, 0.22)
	# the storm clouds over it all: a soft noise laid over the sky, dark and heavy, thinning at the horizon's glow
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.004
	nz.fractal_octaves = 5
	var cover := NoiseTexture2D.new()
	cover.width = 1024
	cover.height = 512
	cover.seamless = true
	cover.noise = nz
	sm.sky_cover = cover
	sm.sky_cover_modulate = Color(0.16, 0.12, 0.16, 0.95)
	sm.sky_curve = 0.12
	sm.ground_horizon_color = Color(0.42, 0.24, 0.16)
	sm.ground_bottom_color = Color(0.06, 0.04, 0.04)
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.36, 0.22, 0.22)       # dust lit by the low sun and the lava, purple in the shadow
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.25
	env.fog_height = 6.0
	env.fog_height_density = 0.04                      # the haze pools in the canyon floor
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	v.world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-9, 160, 0)          # low, ahead down the canyon: the spires stand against it
	sun.light_color = Color(1.0, 0.56, 0.32)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	v.world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-40, -20, 0)        # the purple sky's cold fill
	fill.light_color = Color(0.45, 0.4, 0.75)
	fill.light_energy = 0.25
	v.world.add_child(fill)

# ------------------------------------------------------------------------------------------------ the ground
static func _ground(v, rng: RandomNumberGenerator) -> void:
	var dirt = Materials.pbr("burned_ground_01", Color(0.42, 0.32, 0.28), 6.0, 1.4)
	var rocks = Materials.pbr("dry_ground_rocks", Color(0.3, 0.25, 0.23), 5.0, 1.4)
	var trail = Materials.pbr("rocky_trail", Color(0.55, 0.42, 0.34), 3.0, 1.4)
	dirt = _matte(dirt)
	rocks = _matte(rocks)
	trail = _matte(trail)
	v.box(Vector3(900, 0.2, 900), Vector3(0, -0.1, -200), dirt, false)
	# patches of broken rock over the burnt earth
	for i in 26:
		var at := Vector3(rng.randf_range(-HALF_W, HALF_W), 0.005, rng.randf_range(END, -10.0))
		if absf(at.x - _trail_x(at.z)) < 7.0:
			continue
		var p: MeshInstance3D = v.box(Vector3(rng.randf_range(8, 22), 0.02, rng.randf_range(8, 22)), at, rocks, false)
		p.rotation.y = rng.randf() * TAU
	# the floor is broken all over (the picture's foreground): tilted plates and ledges of basalt, low enough to read as
	# ground, not walls
	var plate = _matte(Materials.pbr("dark_rock", Color(0.2, 0.17, 0.16), 1.5, 1.4))
	for i in 160:
		var at := Vector3(rng.randf_range(-HALF_W, HALF_W), 0, rng.randf_range(END, OUTPOST_END + 10.0))
		if absf(at.x - _trail_x(at.z)) < 5.5:
			continue
		var sz := Vector3(rng.randf_range(1.0, 4.5), rng.randf_range(0.25, 1.1), rng.randf_range(1.0, 3.5))
		var pl: MeshInstance3D = v.box(sz, at + Vector3(0, sz.y * 0.3, 0), plate, sz.y > 0.8)
		pl.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
	# the trail: a rocky dirt track winding out from the convoy's stop to the canyon's lip
	var z := 2.0
	while z > END:
		var z2 := z - 10.0
		var a := Vector3(_trail_x(z), 0.012, z)
		var b := Vector3(_trail_x(z2), 0.012, z2)
		var seg: MeshInstance3D = v.box(Vector3(6.5, 0.02, a.distance_to(b) + 0.6), (a + b) * 0.5, trail, false)
		seg.rotation.y = atan2(b.x - a.x, b.z - a.z)
		z = z2

## the trail's line: straight through the outpost, then winding between the stacks
static func _trail_x(z: float) -> float:
	if z > OUTPOST_END:
		return 0.0
	var t := (OUTPOST_END - z)
	return sin(t / 38.0) * 14.0 * clampf(t / 40.0, 0.0, 1.0)

# ------------------------------------------------------------------------------------------------ the convoy
## the Ember Run convoy that brought you: a scarred armoured bus at the stop, its engine ticking (ENTER: back to the city)
static func _convoy(v) -> void:
	var hull = Materials.pbr("rusty_metal_sheet", Color(0.62, 0.42, 0.3), 1.5, 0.85, 0.5)
	var dark = v.mat(Color(0.08, 0.07, 0.07), 0.6, 0.4)
	var at := Vector3(-6.5, 0, 0.0)
	v.box(Vector3(3.0, 2.6, 11.0), at + Vector3(0, 1.75, 0), hull)
	v.box(Vector3(2.9, 0.9, 10.6), at + Vector3(0, 2.4, 0), v.glass(Color(0.25, 0.2, 0.18, 0.6)), false)
	for i in 4:
		v.cyl(0.6, 0.55, at + Vector3(-1.5 if i % 2 == 0 else 1.5, 0.0, -3.6 if i < 2 else 3.6), dark, false).rotation.z = PI * 0.5
	# armour: welded plates over the windows and a spiked ram
	for k in 5:
		v.box(Vector3(0.08, 0.7, 1.6), at + Vector3(1.55, 2.3, -4.0 + k * 2.0), hull, false)
	for k in 7:
		var sp: MeshInstance3D = v.cyl(0.09, 0.9, at + Vector3(-1.2 + k * 0.4, 0.9, -5.8), dark, false, 0.0)
		sp.rotation.x = -PI * 0.5
	v.light(at + Vector3(0, 1.2, -6.2), Color(1.0, 0.8, 0.5), 2.0, 12.0)
	v.sign("EMBER RUN", at + Vector3(1.6, 3.35, 0), PI * 0.5, EMBER, 72)
	v.spot("exit", "THE EMBER RUN · BACK TO NEON CITY", at + Vector3(2.4, 0, 0), 3.2)

# ------------------------------------------------------------------------------------------------ the outpost
## LAST LIGHT: scrap walls either side of the trail, a gate of stacked hulks under a spiked bar, the fuel window, a
## watchtower, the war rig and its tanker, drums, barrels, tyres, a string of lamps
static func _outpost(v, rng: RandomNumberGenerator) -> void:
	var sheet = Materials.pbr("rusty_metal_sheet", Color(0.75, 0.55, 0.42), 1.2, 0.9, 0.4)
	var iron = Materials.pbr("corrugated_iron", Color(0.6, 0.45, 0.36), 1.0, 0.85, 0.5)
	var rust = Materials.pbr("rusty_metal_02", Color(0.7, 0.5, 0.4), 1.0, 0.8, 0.5)
	var wood = Materials.pbr("wood_planks_dirt", Color(0.55, 0.42, 0.32), 1.0)
	var tyre = v.mat(Color(0.05, 0.05, 0.05), 0.9)
	# the walls: leaning rusted sheets, every one a little off true, run out from the gate
	for side: float in [-1.0, 1.0]:
		var x := 6.0
		while x < 46.0:
			var w := rng.randf_range(2.2, 3.6)
			var h := rng.randf_range(3.0, 4.6)
			var p: MeshInstance3D = v.box(Vector3(w, h, 0.12), Vector3(side * (x + w * 0.5), h * 0.5, GATE_Z + rng.randf_range(-0.3, 0.3)), sheet if rng.randf() < 0.6 else iron)
			p.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.05, 0.05))
			v.data["scrap"] = int(v.data["scrap"]) + 1
			x += w - 0.2
			if rng.randf() < 0.3:
				_tyres(v, Vector3(side * x, 0, GATE_Z + 1.2), tyre, rng.randi_range(3, 5))
		# the side walls back to the canyon's edge of the outpost
		var z := GATE_Z - 2.0
		while z > OUTPOST_END:
			var w2 := rng.randf_range(2.4, 3.8)
			var p2: MeshInstance3D = v.box(Vector3(0.12, rng.randf_range(2.6, 4.0), w2), Vector3(side * 46.0, 1.7, z - w2 * 0.5), sheet if rng.randf() < 0.5 else iron)
			p2.rotation.z = rng.randf_range(-0.07, 0.07)
			v.data["scrap"] = int(v.data["scrap"]) + 1
			z -= w2 - 0.2
	# the gate: a burnt car on each side, a second hulk on its roof on top, a beam of spikes over the trail
	for side: float in [-1.0, 1.0]:
		var c: Node3D = Burnt.burnt_car(int(side * 3.0) + 7, false)
		c.position = Vector3(side * 4.2, 0, GATE_Z)
		c.rotation.y = PI * 0.5
		v.static_root.add_child(c)
		v.obstacles.append(AABB(Vector3(side * 4.2 - 2.3, 0, GATE_Z - 1.1), Vector3(4.6, 1.6, 2.2)))
		var top: Node3D = Burnt.burnt_car(int(side * 5.0) + 11, false)
		top.position = Vector3(side * 4.2, 3.0, GATE_Z)
		top.rotation = Vector3(0, PI * 0.5, PI)
		v.static_root.add_child(top)
		v.data["wrecks"] = int(v.data.get("wrecks", 0)) + 2
		v.cyl(0.18, 6.8, Vector3(side * 2.4, 0, GATE_Z), rust, true)
	v.box(Vector3(5.4, 0.5, 0.5), Vector3(0, 6.6, GATE_Z), rust, false)
	for k in 9:
		var sp: MeshInstance3D = v.cyl(0.07, 0.8, Vector3(-2.4 + k * 0.6, 6.85, GATE_Z), v.mat(Color(0.2, 0.18, 0.16), 0.5, 0.7), false, 0.0)
		sp.rotation.z = rng.randf_range(-0.3, 0.3)
	v.sign(OUTPOST, Vector3(0, 7.7, GATE_Z + 0.3), 0.0, EMBER, 120)
	v.sign("FUEL · WATER · NO GUNS PAST THE WIRE", Vector3(0, 5.9, GATE_Z + 0.35), 0.0, Color(0.95, 0.85, 0.7), 40, false)
	# the fuel window: a shack of corrugated iron and planks with a lamp over the hatch
	var fx := -14.0
	var fz := GATE_Z - 10.0
	v.box(Vector3(6.0, 3.2, 5.0), Vector3(fx, 1.6, fz), iron)
	v.box(Vector3(6.6, 0.15, 5.6), Vector3(fx, 3.3, fz), sheet, false)
	v.box(Vector3(2.0, 1.0, 0.1), Vector3(fx + 1.0, 1.6, fz + 2.55), v.glow(Color(1.0, 0.7, 0.35), 1.2), false)
	v.box(Vector3(2.4, 0.12, 0.6), Vector3(fx + 1.0, 1.05, fz + 2.8), wood, false)
	v.light(Vector3(fx + 1.0, 2.6, fz + 3.4), Color(1.0, 0.62, 0.3), 2.2, 10.0)
	v.sign("FUEL", Vector3(fx + 1.0, 2.6, fz + 2.6), 0.0, EMBER, 64)
	v.spot("fuel", "LAST LIGHT · FUEL WINDOW", Vector3(fx + 1.0, 0, fz + 4.0))
	for k in 6:
		_drum(v, Vector3(fx - 2.6 + (k % 3) * 0.75, 0, fz + 3.0 + (k / 3) * 0.75), rng)
	# the watchtower: a scaffold of rusted poles, a plank deck, a sheet roof and a searchlight
	var tx := 16.0
	var tz := GATE_Z - 6.0
	for c2: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]:
		v.cyl(0.12, 9.0, Vector3(tx + c2.x, 0, tz + c2.y), rust, true)
	for h in [3.0, 6.0]:
		for s in [-1.4, 1.4]:
			_seg(v, Vector3(tx - 1.4, h, tz + s), Vector3(tx + 1.4, h + 2.0, tz + s), 0.08, rust)
	v.box(Vector3(3.6, 0.2, 3.6), Vector3(tx, 9.0, tz), wood, false)
	v.box(Vector3(4.0, 0.12, 4.0), Vector3(tx, 11.2, tz), sheet, false)
	var sl := SpotLight3D.new()
	sl.position = Vector3(tx, 10.2, tz - 1.6)
	sl.rotation_degrees = Vector3(-14, 10, 0)
	sl.light_color = Color(1.0, 0.85, 0.6)
	sl.light_energy = 6.0
	sl.spot_range = 90.0
	sl.spot_angle = 14.0
	v.world.add_child(sl)
	# the war rig: a flat-nosed cab, a ribbed tanker, a spiked plough, a tall exhaust stack
	_war_rig(v, Vector3(-22.0, 0, GATE_Z - 30.0), 0.35, rng)
	v.spot("rig", "THE RIG'S DRIVER", Vector3(-15.0, 0, GATE_Z - 26.0))
	# burnt-out cars about the yard, burn barrels with fires, tyre stacks
	for i in 5:
		var wk: Node3D = Burnt.burnt_car(i * 3 + 1, i == 2)
		var at := Vector3([-34.0, 28.0, 36.0, -38.0, 22.0][i], 0, [GATE_Z - 14.0, GATE_Z - 22.0, GATE_Z - 38.0, GATE_Z - 40.0, -6.0][i])
		wk.position = at
		wk.rotation.y = rng.randf() * TAU
		v.static_root.add_child(wk)
		v.obstacles.append(AABB(at - Vector3(2.4, 0, 2.4), Vector3(4.8, 1.6, 4.8)))
		v.data["wrecks"] = int(v.data.get("wrecks", 0)) + 1
	for at: Vector3 in [Vector3(4.5, 0, GATE_Z - 6.0), Vector3(-5.0, 0, GATE_Z - 20.0), Vector3(8.0, 0, GATE_Z - 33.0), Vector3(-9.0, 0, -12.0)]:
		v.cyl(0.32, 0.95, at, rust, true)
		var f: Node3D = Burnt.fire(0.45)
		f.position = at + Vector3(0, 0.95, 0)
		v.world.add_child(f)
		v.data["fires"] = int(v.data.get("fires", 0)) + 1
		v.light(at + Vector3(0, 1.6, 0), Color(1.0, 0.5, 0.2), 1.8, 9.0)
	for i in 7:
		_tyres(v, Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(OUTPOST_END + 4.0, GATE_Z - 4.0)), tyre, rng.randi_range(2, 6))
	# a string of lamps across the yard from the tower to the fuel shack
	var a := Vector3(tx, 8.0, tz)
	var b := Vector3(fx, 3.4, fz)
	for k in 9:
		var t := float(k + 1) / 10.0
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 1.6, 0)
		v.box(Vector3(0.16, 0.2, 0.16), p, v.glow(Color(1.0, 0.72, 0.4), 3.0), false)
	v.light(a.lerp(b, 0.5) - Vector3(0, 1.2, 0), Color(1.0, 0.68, 0.38), 1.4, 16.0)

## (the hood's long-thin-piece helper)
static func _seg(v, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	preload("res://scripts/city/hood.gd").seg(v, a, b, r, m)

static func _tyres(v, at: Vector3, m: Material, n: int) -> void:
	for k in n:
		var t: MeshInstance3D = v.cyl(0.42, 0.26, at + Vector3(0, k * 0.26, 0), m, k == 0, 0.42)
		t.rotation.y = k * 0.4

static func _drum(v, at: Vector3, rng: RandomNumberGenerator) -> void:
	var cols := [Color(0.55, 0.12, 0.08), Color(0.2, 0.25, 0.2), Color(0.45, 0.32, 0.12)]
	v.cyl(0.3, 0.9, at, Materials.pbr("rusty_metal_02", cols[rng.randi() % cols.size()], 1.0, 0.75, 0.5), true)

static func _war_rig(v, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var hull = Materials.pbr("rusty_metal_sheet", Color(0.4, 0.3, 0.24), 1.5, 0.8, 0.6)
	var black = v.mat(Color(0.06, 0.06, 0.06), 0.55, 0.5)
	var chrome = v.mat(Color(0.65, 0.62, 0.58), 0.25, 1.0)
	var parts := [
		[Vector3(2.6, 2.4, 3.2), Vector3(0, 1.9, -5.2), hull],         # the cab
		[Vector3(2.4, 0.4, 13.0), Vector3(0, 0.9, 1.0), black],        # the chassis
		[Vector3(2.7, 0.3, 1.0), Vector3(0, 1.0, -7.2), chrome],       # the bumper
		[Vector3(1.0, 1.2, 0.5), Vector3(0, 2.4, -6.85), black],       # the grille
	]
	for p in parts:
		var mi: MeshInstance3D = v.box(p[0], at + b * (p[1] as Vector3), p[2], false)
		mi.basis = b
	# the tanker: a long cylinder with ribs
	var tank: MeshInstance3D = v.cyl(1.25, 9.0, Vector3.ZERO, Materials.pbr("rusty_metal_02", Color(0.6, 0.5, 0.42), 2.0, 0.7, 0.6), false)
	tank.basis = b * Basis(Vector3(1, 0, 0), PI * 0.5)
	tank.position = at + b * Vector3(0, 2.4, 2.2)
	for k in 6:
		var rib: MeshInstance3D = v.cyl(1.32, 0.18, Vector3.ZERO, black, false)
		rib.basis = b * Basis(Vector3(1, 0, 0), PI * 0.5)
		rib.position = at + b * Vector3(0, 2.4, -1.8 + k * 1.6)
	# the plough of spikes and the exhaust stacks
	for k in 7:
		var sp: MeshInstance3D = v.cyl(0.1, 1.1, Vector3.ZERO, chrome, false, 0.0)
		sp.basis = b * Basis(Vector3(1, 0, 0), -PI * 0.5)
		sp.position = at + b * Vector3(-1.2 + k * 0.4, 0.8 + (k % 2) * 0.3, -7.8)
	for s in [-1.0, 1.0]:
		var st: MeshInstance3D = v.cyl(0.14, 2.6, Vector3.ZERO, chrome, false)
		st.position = at + b * Vector3(s * 1.25, 3.9, -3.7)
		for w in 6:
			var wheel: MeshInstance3D = v.cyl(0.62, 0.5, Vector3.ZERO, black, false)
			wheel.basis = b * Basis(Vector3(0, 0, 1), PI * 0.5)
			wheel.position = at + b * Vector3(s * 1.3, 0.62, -5.0 + [0, 4.2, 5.6, 7.0, 6.4, 3.0][w])
	v.obstacles.append(AABB(at - Vector3(4.5, 0, 8.0), Vector3(9.0, 3.8, 16.0)))
	var smoke := _smoke_column(Color(0.18, 0.16, 0.16), 0.5)
	smoke.position = at + b * Vector3(1.25, 5.2, -3.7)
	v.world.add_child(smoke)

# ------------------------------------------------------------------------------------------------ the badlands
## out past the outpost: basalt stacks (twisted, stepped, jagged), lava in the cracks, broken rock
static func _badlands(v, rng: RandomNumberGenerator) -> void:
	var basalt = Materials.pbr("dark_rock", Color(0.16, 0.14, 0.14), 2.0, 1.3)
	var face = Materials.pbr("rock_face_03", Color(0.15, 0.13, 0.13), 1.5, 1.3)
	var n := 0
	var tries := 0
	while n < 34 and tries < 400:
		tries += 1
		var at := Vector3(rng.randf_range(-HALF_W + 4.0, HALF_W - 4.0), 0, rng.randf_range(END + 6.0, OUTPOST_END - 6.0))
		if absf(at.x - _trail_x(at.z)) < 9.0:
			continue
		var kind := rng.randi() % 3
		if kind == 0:
			_twisted_stack(v, at, rng, basalt)
		elif kind == 1:
			_spire(v, at, rng, face)
		else:
			_mesa_chunk(v, at, rng, basalt)
		n += 1
	v.data["spires"] = n
	# lava: glowing fissures zigzagging through the ground, brightest where they open, each lit
	var lava = v.glow(LAVA, 6.0)
	var crust = v.glow(Color(0.7, 0.16, 0.04), 2.2)
	var f := 0
	tries = 0
	while f < 16 and tries < 200:
		tries += 1
		var at := Vector3(rng.randf_range(-HALF_W + 6.0, HALF_W - 6.0), 0, rng.randf_range(END + 8.0, OUTPOST_END - 4.0))
		if absf(at.x - _trail_x(at.z)) < 6.0:
			continue
		var dir := rng.randf() * TAU
		var p := at
		var segs := rng.randi_range(5, 9)
		for k in segs:
			dir += rng.randf_range(-0.8, 0.8)
			var l := rng.randf_range(1.6, 3.6)
			var q := p + Vector3(sin(dir), 0, cos(dir)) * l
			var wide := 0.6 * sin(PI * (float(k) + 0.5) / segs) + 0.12
			var m: MeshInstance3D = v.box(Vector3(wide, 0.06, l + 0.15), (p + q) * 0.5 + Vector3(0, 0.02, 0), lava, false)
			m.rotation.y = dir
			var glow_edge: MeshInstance3D = v.box(Vector3(wide * 3.0, 0.03, l + 0.4), (p + q) * 0.5 + Vector3(0, 0.01, 0), crust, false)
			glow_edge.rotation.y = dir
			p = q
		v.light(at.lerp(p, 0.5) + Vector3(0, 0.8, 0), Color(1.0, 0.42, 0.12), 2.4, 12.0)
		var em := _embers(4.0)
		em.position = at.lerp(p, 0.5)
		v.world.add_child(em)
		f += 1
	v.data["fissures"] = f
	# a lava pool at the canyon's lip, under the lookout
	var pool: MeshInstance3D = v.cyl(7.0, 0.05, Vector3(28.0, 0.01, END + 14.0), lava, false)
	pool.scale = Vector3(1.6, 1, 0.8)
	v.light(Vector3(28.0, 2.5, END + 14.0), Color(1.0, 0.4, 0.1), 4.0, 30.0)
	# loose basalt and scanned boulders, darkened, scattered over the floor
	var rocks := ["boulder_01", "namaqualand_boulder_02", "namaqualand_boulder_05", "coast_rocks_05"]
	for i in 30:
		var at := Vector3(rng.randf_range(-HALF_W, HALF_W), 0, rng.randf_range(END, OUTPOST_END))
		if absf(at.x - _trail_x(at.z)) < 5.0:
			continue
		var nm: String = rocks[i % rocks.size()]
		if PhProps.has(nm):
			var r: Node3D = PhProps.make(nm)
			r.position = at
			r.rotation.y = rng.randf() * TAU
			r.scale *= rng.randf_range(0.6, 1.8)
			_darken(r, 0.45)
			v.static_root.add_child(r)
		else:
			v.box(Vector3.ONE * rng.randf_range(0.6, 1.6), at + Vector3(0, 0.4, 0), basalt, false)
	# the lookout: a ledge of flat basalt at the lip, over the lava pool and the canyon beyond
	v.box(Vector3(8.0, 0.6, 5.0), Vector3(_trail_x(END + 6.0), 0.3, END + 4.0), basalt, false)
	v.spot("lookout", "THE LIP · LOOK OUT OVER THE BADLANDS", Vector3(_trail_x(END + 6.0), 0, END + 5.0), 3.4)

## a twisted stack: rounded slabs piled and turned, wider and narrower by turns (the corkscrew pillars in the picture)
static func _twisted_stack(v, at: Vector3, rng: RandomNumberGenerator, m: Material) -> void:
	var h := 0.0
	var n := rng.randi_range(5, 10)
	var r0 := rng.randf_range(1.4, 2.6)
	var turn := 0.0
	for k in n:
		var r := r0 * (0.7 + 0.35 * sin(k * 1.3 + rng.randf())) * (1.0 - 0.04 * k)
		var sh := rng.randf_range(0.9, 1.7)
		var slab: MeshInstance3D = v.cyl(r, sh, at + Vector3(sin(turn) * 0.4, h, cos(turn) * 0.4), m, k == 0, r * rng.randf_range(0.75, 1.05))
		(slab.mesh as CylinderMesh).radial_segments = 6
		slab.scale = Vector3(1.0, 1.0, rng.randf_range(0.55, 0.85))
		slab.rotation.y = turn
		turn += rng.randf_range(0.35, 0.8)
		h += sh * 0.92
	# a cap that hangs over (the "mushroom" tops)
	var cap: MeshInstance3D = v.cyl(r0 * 0.95, 0.7, at + Vector3(0.3, h, 0), m, false, r0 * 0.55)
	(cap.mesh as CylinderMesh).radial_segments = 6
	cap.rotation.z = rng.randf_range(-0.2, 0.2)

## a jagged spire: a few tall tapered shards leaning together
static func _spire(v, at: Vector3, rng: RandomNumberGenerator, m: Material) -> void:
	var shards := rng.randi_range(2, 4)
	for k in shards:
		var h := rng.randf_range(9.0, 26.0) * (1.0 if k == 0 else 0.6)
		var r := rng.randf_range(1.2, 2.4) * (1.0 if k == 0 else 0.7)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r * 0.08
		cm.bottom_radius = r
		cm.height = h
		cm.radial_segments = 5
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = m
		var off := Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)) * float(k)
		mi.position = at + off + Vector3(0, h * 0.5, 0)
		mi.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		v.static_root.add_child(mi)
		v.obstacles.append(AABB(at + off - Vector3(r, 0, r), Vector3(r * 2.0, h, r * 2.0)))

## a broken mesa chunk: stepped blocks of basalt, cracked and offset
static func _mesa_chunk(v, at: Vector3, rng: RandomNumberGenerator, m: Material) -> void:
	var w := rng.randf_range(5.0, 11.0)
	var d := rng.randf_range(4.0, 9.0)
	var h := 0.0
	var steps := rng.randi_range(2, 4)
	for k in steps:
		var sh := rng.randf_range(1.8, 4.5)
		var b: MeshInstance3D = v.box(Vector3(w, sh, d), at + Vector3(rng.randf_range(-0.8, 0.8), h + sh * 0.5, rng.randf_range(-0.8, 0.8)), m, k == 0)
		b.rotation = Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * 0.6, rng.randf_range(-0.05, 0.05))
		h += sh
		w *= rng.randf_range(0.6, 0.85)
		d *= rng.randf_range(0.6, 0.85)

## the canyon walls closing the sides and the far end: scanned cliff faces, darkened to basalt, stacked high
static func _walls(v, rng: RandomNumberGenerator) -> void:
	var basalt = Materials.pbr("cliff_side", Color(0.16, 0.13, 0.13), 3.0, 1.3)
	for side: float in [-1.0, 1.0]:
		var z := 4.0
		while z > END - 40.0:
			# a buttress of columnar basalt: a few tall many-sided columns side by side, broken off at different heights,
			# stepping up the further out they stand
			var tall := (0.5 if z > OUTPOST_END else 1.0) * rng.randf_range(14.0, 40.0)
			for k in rng.randi_range(3, 6):
				var r := rng.randf_range(2.2, 4.5)
				var h := tall * rng.randf_range(0.55, 1.0)
				var at := Vector3(side * (HALF_W + 6.0 + rng.randf_range(0.0, 14.0)), 0, z - rng.randf_range(0.0, 10.0))
				var mi := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.bottom_radius = r
				cm.top_radius = r * rng.randf_range(0.55, 0.9)
				cm.height = h
				cm.radial_segments = rng.randi_range(5, 7)
				cm.rings = 1
				mi.mesh = cm
				mi.material_override = basalt
				mi.position = at + Vector3(0, h * 0.5, 0)
				mi.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, side * rng.randf_range(-0.12, 0.02))
				v.static_root.add_child(mi)
			z -= rng.randf_range(9.0, 16.0)
		# a back ridge behind them, higher, in the haze
		var z2 := 0.0
		while z2 > END - 60.0:
			var h2 := rng.randf_range(40.0, 75.0)
			var rr: MeshInstance3D = v.cyl(rng.randf_range(14.0, 24.0), h2, Vector3(side * (HALF_W + 40.0 + rng.randf_range(0.0, 20.0)), 0, z2), basalt, false, rng.randf_range(4.0, 10.0))
			(rr.mesh as CylinderMesh).radial_segments = 6
			z2 -= rng.randf_range(24.0, 40.0)
		if PhProps.has("namaqualand_cliff_01"):
			for k in 4:
				var c: Node3D = PhProps.make("namaqualand_cliff_01")
				c.position = Vector3(side * (HALF_W + 2.0), 0, -40.0 - k * 60.0)
				c.rotation.y = (PI * 0.5 if side < 0.0 else -PI * 0.5) + rng.randf_range(-0.3, 0.3)
				c.scale *= rng.randf_range(3.0, 4.5)
				_darken(c, 0.25)
				v.static_root.add_child(c)

## far out: mesas and spires in silhouette through the haze, and the smoke of the deep vents
static func _far(v, rng: RandomNumberGenerator) -> void:
	var dark = v.mat(Color(0.07, 0.05, 0.06), 1.0)
	for i in 30:
		var a := rng.randf_range(-1.2, 1.2)
		var dist := rng.randf_range(380.0, 900.0)
		var at := Vector3(sin(a) * dist, 0, END - 40.0 - cos(a) * dist * 0.6)
		if rng.randf() < 0.5:
			var h := rng.randf_range(40.0, 120.0)
			var w := rng.randf_range(30.0, 90.0)
			var me: MeshInstance3D = v.cyl(w, h, at, dark, false, w * rng.randf_range(0.6, 0.85))
			(me.mesh as CylinderMesh).radial_segments = 7
			me.scale = Vector3(1.0, 1.0, rng.randf_range(0.4, 0.7))
			me.rotation.y = rng.randf() * TAU
		else:
			_spire(v, at, rng, dark)
	for i in 5:
		var s := _smoke_column(Color(0.24, 0.18, 0.26), 3.5)
		s.position = Vector3(rng.randf_range(-260.0, 260.0), 4.0, END - rng.randf_range(120.0, 500.0))
		v.world.add_child(s)
		var glow := OmniLight3D.new()
		glow.position = s.position + Vector3(0, 4.0, 0)
		glow.light_color = Color(1.0, 0.4, 0.12)
		glow.light_energy = 6.0
		glow.omni_range = 70.0
		v.world.add_child(glow)

## dry desert plants: spiky agave and dead scrub in the cracks
static func _scrub(v, rng: RandomNumberGenerator) -> void:
	var leaf = v.mat(Color(0.32, 0.36, 0.26), 0.9)
	var dry = v.mat(Color(0.36, 0.28, 0.2), 1.0)
	for i in 70:
		var at := Vector3(rng.randf_range(-HALF_W, HALF_W), 0, rng.randf_range(END, -6.0))
		if absf(at.x - _trail_x(at.z)) < 4.0 or (at.z > OUTPOST_END and at.z < GATE_Z + 2.0 and absf(at.x) < 46.0):
			continue
		var m: Material = leaf if rng.randf() < 0.6 else dry
		var blades := rng.randi_range(7, 12)
		for k in blades:
			var mi := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.12, rng.randf_range(0.5, 1.1), 0.05)
			mi.mesh = pm
			mi.material_override = m
			var yaw := TAU * k / blades + rng.randf() * 0.3
			mi.position = at + Vector3(sin(yaw) * 0.08, pm.size.y * 0.45, cos(yaw) * 0.08)
			mi.rotation = Vector3(rng.randf_range(0.35, 0.9), yaw, 0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			v.static_root.add_child(mi)

## the air: embers drifting up everywhere, dust blowing along the floor
static func _air(v, rng: RandomNumberGenerator) -> void:
	var em := _embers(80.0, 260)
	em.position = Vector3(0, 0, -140.0)
	v.world.add_child(em)
	var dust := CPUParticles3D.new()
	dust.amount = 120
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(HALF_W, 1.0, 140.0)
	dust.position = Vector3(0, 0.8, -130.0)
	dust.direction = Vector3(1, 0.05, -0.3)
	dust.spread = 20.0
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 5.0
	dust.gravity = Vector3.ZERO
	var dq := QuadMesh.new()
	dq.size = Vector2(3.0, 1.4)
	var dm := StandardMaterial3D.new()
	dm.albedo_texture = _puff()
	dm.albedo_color = Color(0.5, 0.36, 0.3, 0.16)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dq.material = dm
	dust.mesh = dq
	v.world.add_child(dust)

## embers rising off the lava: bright sparks that drift up and fade
static func _embers(spread: float, amount := 24) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(spread, 0.5, spread)
	p.direction = Vector3(0, 1, 0)
	p.spread = 25.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0.3, 0.2, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.albedo_color = EMBER
	m.emission_enabled = true
	m.emission = EMBER
	m.emission_energy_multiplier = 5.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 0.4, 0.1, 0))
	p.color_ramp = g
	return p

## a column of smoke: big soft puffs climbing and spreading
static func _smoke_column(c: Color, scale: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 28
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 12.0
	p.initial_velocity_min = 1.2 * scale
	p.initial_velocity_max = 2.2 * scale
	p.gravity = Vector3(0.4 * scale, 0.1, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.0) * scale
	var m := StandardMaterial3D.new()
	m.albedo_texture = _puff()
	m.albedo_color = Color(c.r, c.g, c.b, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.15, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	return p

## a soft round puff (smoke, dust): white at the middle, clear at the edge
static var _puff_tex: Texture2D
static func _puff() -> Texture2D:
	if _puff_tex:
		return _puff_tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_puff_tex = t
	return t

## the ground's own copy of a set with the glare taken off (dry rock and dirt don't shine at a low sun)
static func _matte(m: Material) -> Material:
	var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	d.metallic_specular = 0.12
	d.roughness = 1.0
	return d

## a scanned prop's own textures, pulled down toward black basalt
static func _darken(n: Node3D, k: float) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.get_surface_override_material_count():
			var src: Material = m.get_active_material(s)
			if src is BaseMaterial3D:
				var d := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_color = d.albedo_color * Color(k, k * 0.95, k * 0.95)
				m.set_surface_override_material(s, d)

static func use(v, id: String) -> bool:
	match id:
		"fuel":
			var s: Array = SUPPLIES[int(v.data.get("fuel", 0)) % SUPPLIES.size()]
			v.data["fuel"] = int(v.data.get("fuel", 0)) + 1
			if v.pay(int(s[1]), String(s[0])):
				v.controls.toast("The hatch slides open: \"%s. Pay's in Nex — water's worth more than you out here.\"" % String(s[0]))
			return true
		"rig":
			var lines := ["\"The Run goes back at dark. Miss it and you walk — nobody walks.\"",
				"\"Glass storms off the lip tonight. Keep your goggles on.\"",
				"\"That tanker's half the city's fuel. You touch it, you're road paint.\""]
			v.controls.toast("The driver: " + lines[int(v.data.get("rig", 0)) % lines.size()])
			v.data["rig"] = int(v.data.get("rig", 0)) + 1
			return true
		"lookout":
			v.controls.toast("The Emberlands run on to the horizon: black spires in the smoke, the ground split and glowing. Neon City's light is a smudge behind you.")
			return true
	return false
