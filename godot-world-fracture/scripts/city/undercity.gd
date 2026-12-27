extends RefCounted
## THE DEEP (owner, Dec 26 09:49: "a futurist sci-fi city with modern designs, think Destiny and think GTA … underground
## city"; docs/reference/world-dec26 row 2): the underground city under Nexus, down the Deep Lift from the avenue. Built into
## an interior_view.gd, like the hood and the Emberlands.
##
## The look, from his pictures: 04 (the race street) for the elevated rail on steel pylons with cyan light strips running
## its length, glowing bollards along the kerbs, awnings and café tables; 09 (the back alley at night) for wet asphalt with
## puddles, fire escapes and balconies, hanging wires, lamps on the walls, neon shop signs, bins and steam. All of it in a
## cavern: towers built up into the rock to the roof, their windows lit floor by floor, holo ads down their faces, bridges
## across the street high up, a shaft of daylight falling from the avenue, haze in the air. Original names only.
## ENTER: the lift back up, the noodle bar, the night market, the arcade, the rail platform.

const Materials := preload("res://scripts/city/materials.gd")
const Hood := preload("res://scripts/city/hood.gd")

const NAME := "THE DEEP"
const LEN := 230.0                 # the street's length into the cavern
const ROOF := 62.0                 # the cavern roof
const STREET := 9.0                # half-width of the street, kerb to kerb
const WALK := 5.0                  # the pavements
const RAIL_X := 12.5               # the elevated rail's line, over the right pavement
const RAIL_Y := 10.0
const MARKET_Z := -118.0           # the night market's cross-lane
const SHAFT_Z := -150.0            # where daylight falls through from the avenue
const CYAN := Color(0.25, 0.95, 1.0)
const NEONS := [
	["NOODLE DEEP", Color(1.0, 0.35, 0.3)], ["LAUNDRY 24", Color(0.4, 1.0, 0.85)], ["SUBLEVEL CLINIC", Color(0.5, 0.8, 1.0)],
	["HOLO ARCADE", Color(1.0, 0.3, 0.9)], ["THE VAULT BAR", Color(1.0, 0.75, 0.3)], ["CHROME & INK", Color(0.75, 0.45, 1.0)],
	["PAWN · CREDITS", Color(0.95, 0.95, 0.4)], ["DEEP DUMPLING", Color(1.0, 0.5, 0.2)], ["SLEEP PODS", Color(0.35, 0.7, 1.0)],
	["RIGGER PARTS", Color(0.4, 1.0, 0.5)], ["KARAOKE 9", Color(1.0, 0.4, 0.6)], ["24H PHARMACY", Color(0.3, 1.0, 0.6)],
]
const ADS := [["NEXUS RISES", Color(0.3, 0.8, 1.0)], ["DRINK VOLT", Color(1.0, 0.3, 0.8)], ["FRACTURE-SAFE HOUSING", Color(0.9, 0.7, 0.3)], ["CHROMA FIT", Color(0.4, 1.0, 0.6)]]
const STALLS := [["Spiced skewer", 7], ["Bao, three", 9], ["Cold tea", 4], ["Bootleg holo-chip", 35], ["Rebuilt earpiece", 60]]

static func title(_style: String) -> String:
	return "%s · THE UNDERCITY BELOW NEXUS" % NAME

static func build(v) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("the-deep")
	_air(v)
	v.cam_far = 600.0
	v.room = Rect2(-STREET - WALK, -LEN, (STREET + WALK) * 2.0, LEN - 1.0)
	v.spawn = Vector3(0.0, 0, -7.0)
	v.data["towers"] = 0
	v.data["neon"] = 0
	v.data["ads"] = 0
	_street(v, rng)
	_lift(v)
	_towers(v, rng)
	_rail(v, rng)
	_market(v, rng)
	_bridges(v, rng)
	_cavern(v, rng)
	_street_life(v, rng)

## no sky: the cavern's own dark, a cold blue haze lit by the neon, daylight only down the shaft
static func _air(v) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.26, 0.3, 0.42)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.14, 0.22)
	env.fog_density = 0.011
	env.fog_height = 30.0
	env.fog_height_density = 0.01
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	v.world.add_child(we)
	# the daylight down the shaft from the avenue: a tight bright spot
	var sun := SpotLight3D.new()
	sun.position = Vector3(0, ROOF + 4.0, SHAFT_Z)
	sun.rotation_degrees = Vector3(-90, 0, 0)
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 18.0
	sun.spot_range = ROOF + 20.0
	sun.spot_angle = 11.0
	sun.shadow_enabled = true
	v.world.add_child(sun)

# ------------------------------------------------------------------------------------------------ the street
static func _street(v, rng: RandomNumberGenerator) -> void:
	var road = Materials.pbr("worn_asphalt", Color(0.42, 0.42, 0.45), 4.0, 0.55)
	var pave = Materials.pbr("concrete_pavement", Color(0.5, 0.5, 0.52), 3.0, 0.7)
	var kerb = Materials.pbr("brushed_concrete", Color(0.55, 0.55, 0.56), 1.0)
	v.box(Vector3(STREET * 2.0, 0.2, LEN + 10.0), Vector3(0, -0.1, -LEN * 0.5), road, false)
	for side: float in [-1.0, 1.0]:
		v.box(Vector3(WALK, 0.3, LEN + 10.0), Vector3(side * (STREET + WALK * 0.5), 0.05, -LEN * 0.5), pave, false)
		v.box(Vector3(0.3, 0.32, LEN + 10.0), Vector3(side * (STREET + 0.15), 0.06, -LEN * 0.5), kerb, false)
	# lane lines: the double yellow down the middle, broken white either side
	var yel = v.glow(Color(0.85, 0.65, 0.15), 0.35)
	var wht = v.mat(Color(0.75, 0.75, 0.72), 0.6)
	for k in [-0.12, 0.12]:
		v.box(Vector3(0.1, 0.02, LEN), Vector3(k, 0.005, -LEN * 0.5), yel, false)
	var z := -2.0
	while z > -LEN:
		for x in [-STREET * 0.5, STREET * 0.5]:
			v.box(Vector3(0.12, 0.02, 3.0), Vector3(x, 0.005, z - 1.5), wht, false)
		z -= 9.0
	# wet: puddles of near-mirror black on the road and in the gutters, catching the neon
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.02, 0.025, 0.035)
	wet.roughness = 0.04
	wet.metallic = 0.3
	for i in 46:
		var at := Vector3(rng.randf_range(-STREET + 0.5, STREET - 0.5), 0.012, rng.randf_range(-LEN + 4.0, -4.0))
		if rng.randf() < 0.4:
			at.x = (STREET - 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p: MeshInstance3D = v.cyl(rng.randf_range(0.6, 2.4), 0.01, at, wet, false)
		p.scale = Vector3(1.0, 1.0, rng.randf_range(0.4, 1.0))
		p.rotation.y = rng.randf() * TAU
	# glowing bollards along both kerbs (picture 04)
	var bol = v.mat(Color(0.12, 0.13, 0.15), 0.4, 0.7)
	var cap = v.glow(CYAN, 4.0)
	z = -6.0
	while z > -LEN:
		for side: float in [-1.0, 1.0]:
			if absf(z - MARKET_Z) < 9.0:
				continue
			v.cyl(0.16, 0.95, Vector3(side * (STREET + 0.6), 0.2, z), bol, true)
			v.cyl(0.165, 0.12, Vector3(side * (STREET + 0.6), 1.12, z), cap, false)
		z -= 7.0
	# street lamps on the pavements: warm, every 16 m, alternating sides
	var pole = v.mat(Color(0.1, 0.1, 0.11), 0.5, 0.8)
	z = -10.0
	var s := 1.0
	while z > -LEN:
		var x := s * (STREET + WALK - 0.6)
		v.cyl(0.1, 6.5, Vector3(x, 0.2, z), pole, true)
		v.box(Vector3(1.6, 0.12, 0.3), Vector3(x - s * 0.8, 6.6, z), pole, false)
		v.box(Vector3(0.6, 0.08, 0.25), Vector3(x - s * 1.3, 6.5, z), v.glow(Color(1.0, 0.82, 0.55), 5.0), false)
		v.light(Vector3(x - s * 1.3, 6.0, z), Color(1.0, 0.8, 0.55), 4.5, 20.0)
		z -= 12.0
		s = -s

# ------------------------------------------------------------------------------------------------ the lift
## the Deep Lift: a glass-and-steel cage in a lit shaft at the street's head, back up to the avenue (ENTER)
static func _lift(v) -> void:
	var steel = Materials.pbr("metal_plate", Color(0.45, 0.47, 0.5), 1.0, 0.6, 0.8)
	var at := Vector3(0, 0, 4.0)
	for x: float in [-3.2, 3.2]:
		v.box(Vector3(0.4, ROOF, 0.4), at + Vector3(x, ROOF * 0.5, -2.0), steel)
		v.box(Vector3(0.4, ROOF, 0.4), at + Vector3(x, ROOF * 0.5, 2.0), steel)
	v.box(Vector3(6.0, 3.2, 3.6), at + Vector3(0, 1.8, 0), v.glass(Color(0.6, 0.85, 0.95, 0.18)), false)
	v.box(Vector3(6.2, 0.25, 4.0), at + Vector3(0, 3.5, 0), steel, false)
	v.box(Vector3(5.6, 0.08, 0.08), at + Vector3(0, 3.3, -1.85), v.glow(CYAN, 5.0), false)
	v.light(at + Vector3(0, 2.8, 0), Color(0.75, 0.95, 1.0), 2.5, 10.0)
	v.box(Vector3(6.8, 0.3, 0.3), at + Vector3(0, 0.15, -2.2), steel, false)
	v.sign("DEEP LIFT · AVENUE LEVEL", at + Vector3(0, 4.3, -2.1), 0.0, CYAN, 70)
	v.spot("exit", "THE DEEP LIFT · BACK UP TO THE AVENUE", at + Vector3(0, 0, -3.2), 3.0)
	v.obstacles.append(AABB(at + Vector3(-3.4, 0, -1.9), Vector3(6.8, 4.0, 4.0)))

# ------------------------------------------------------------------------------------------------ the towers
## both sides of the street: towers to the roof, built against the rock — a shop front at street level with its neon, fire
## escapes and balconies over it, then floors of lit windows, a holo ad down the face of every third one
static func _towers(v, rng: RandomNumberGenerator) -> void:
	var faces := ["concrete_tile_facade", "rectangular_facade_tiles", "brick_wall_10", "concrete_wall_008", "factory_wall", "painted_brick"]
	var iron = v.mat(Color(0.08, 0.08, 0.09), 0.5, 0.8)
	var shutter = Materials.pbr("painted_metal_shutter", Color(0.55, 0.55, 0.58), 1.0, 0.7, 0.4)
	var n := 0
	for side: float in [-1.0, 1.0]:
		var z := -4.0
		while z > -LEN:
			var w := rng.randf_range(14.0, 24.0)
			if z - w < MARKET_Z + 7.0 and z > MARKET_Z - 7.0:
				# the market's lane runs between the towers here
				z = MARKET_Z - 7.0
				continue
			var d := rng.randf_range(14.0, 22.0)
			var h := rng.randf_range(34.0, ROOF)
			var x0 := side * (STREET + WALK)
			var cz := z - w * 0.5
			var face = Materials.pbr(faces[rng.randi() % faces.size()], Color(0.5, 0.5, 0.54).lerp(Color(0.58, 0.48, 0.42), rng.randf()), 4.0, 0.9)
			v.box(Vector3(d, h, w - 0.4), Vector3(x0 + side * d * 0.5, h * 0.5, cz), face)
			n += 1
			# the shop front: a shutter or a lit glass front, its neon over it
			var lit := rng.randf() < 0.65
			if lit:
				var warm := Color(1.0, 0.78, 0.5) if rng.randf() < 0.6 else Color(0.6, 0.85, 1.0)
				v.box(Vector3(0.1, 3.0, w * 0.6), Vector3(x0 + side * 0.05, 1.8, cz), v.glow(warm, 0.45), false)
				v.light(Vector3(x0 - side * 1.5, 2.2, cz), warm, 1.6, 8.0)
			else:
				v.box(Vector3(0.1, 3.0, w * 0.6), Vector3(x0 + side * 0.05, 1.8, cz), shutter, false)
			var ne: Array = NEONS[(n * 5 + (1 if side > 0.0 else 0)) % NEONS.size()]
			v.sign(String(ne[0]), Vector3(x0 - side * 0.15, 4.0, cz), -side * PI * 0.5, ne[1], 72)
			v.light(Vector3(x0 - side * 1.2, 4.0, cz), ne[1], 1.8, 9.0)
			v.data["neon"] = int(v.data["neon"]) + 1
			# an awning over the door, café tables under some (picture 04)
			if rng.randf() < 0.5:
				var aw: MeshInstance3D = v.box(Vector3(2.4, 0.12, w * 0.55), Vector3(x0 - side * 1.2, 3.3, cz), v.mat(Color(0.18, 0.2, 0.22), 0.7), false)
				aw.rotation.z = side * 0.18
			# fire escapes and balconies up the lower floors (picture 09)
			if rng.randf() < 0.7:
				for f in rng.randi_range(2, 4):
					var y := 6.0 + f * 3.4
					var bz := cz + rng.randf_range(-w * 0.2, w * 0.2)
					v.box(Vector3(1.4, 0.08, 4.0), Vector3(x0 - side * 0.7, y, bz), iron, false)
					v.box(Vector3(0.05, 1.0, 4.0), Vector3(x0 - side * 1.4, y + 0.5, bz), iron, false)
					var st: MeshInstance3D = v.box(Vector3(0.7, 0.06, 4.2), Vector3(x0 - side * 0.7, y - 1.7, bz), iron, false)
					st.rotation.x = 0.7 * (1.0 if f % 2 == 0 else -1.0)
			# floors of windows: lit strips, some dark, warm and cold
			var fy := 6.5
			while fy < h - 2.0:
				var segs := int(w / 3.0)
				for k in segs:
					if rng.randf() < 0.45:
						continue
					var wc := Color(1.0, 0.82, 0.58) if rng.randf() < 0.6 else Color(0.62, 0.82, 1.0)
					v.box(Vector3(0.06, 1.2, 1.5), Vector3(x0 - side * 0.03, fy, z - 1.5 - k * 3.0), v.glow(wc, rng.randf_range(0.18, 0.5)), false)
				fy += 3.4
			# the holo ad: a tall glowing panel down the face, its words on it
			if n % 3 == 0:
				var ad: Array = ADS[(n / 3) % ADS.size()]
				var ah := rng.randf_range(10.0, 16.0)
				var ay := rng.randf_range(16.0, h - ah * 0.5 - 2.0)
				var panel = v.glow(ad[1], 1.8)
				panel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				panel.albedo_color = Color(ad[1].r, ad[1].g, ad[1].b, 0.55)
				v.box(Vector3(0.05, ah, 5.0), Vector3(x0 - side * 0.6, ay, cz), panel, false)
				var lab: Label3D = v.sign(String(ad[0]), Vector3(x0 - side * 0.65, ay, cz), -side * PI * 0.5, Color(1, 1, 1), 96)
				lab.rotation.z = PI * 0.5
				v.light(Vector3(x0 - side * 4.0, ay, cz), ad[1], 4.0, 22.0)
				v.data["ads"] = int(v.data["ads"]) + 1
			z -= w
	v.data["towers"] = n
	# bins, dumpsters and bags along the walls (picture 09)
	var dump = Materials.pbr("green_metal_rust", Color(0.5, 0.6, 0.5), 1.0, 0.7, 0.5)
	var bag = v.mat(Color(0.03, 0.03, 0.035), 0.3)
	for i in 22:
		var side := 1.0 if i % 2 == 0 else -1.0
		var bz := rng.randf_range(-LEN + 6.0, -12.0)
		if absf(bz - MARKET_Z) < 9.0:
			continue
		var bx := side * (STREET + WALK - 1.0)
		if rng.randf() < 0.5:
			v.box(Vector3(1.4, 1.3, 2.0), Vector3(bx, 0.85, bz), dump)
		else:
			v.cyl(0.35, 1.0, Vector3(bx, 0.2, bz), Materials.pbr("green_metal_rust", Color(0.3, 0.4, 0.5), 1.0), true)
		for b in rng.randi_range(1, 3):
			var bg: MeshInstance3D = v.cyl(0.32, 0.55, Vector3(bx - side * 0.7, 0.2, bz + rng.randf_range(-1.2, 1.2)), bag, false)
			bg.scale = Vector3(1.0, 1.0, 0.8)

# ------------------------------------------------------------------------------------------------ the rail
## the elevated rail over the right pavement (picture 04): a steel girder on pylons, cyan strips along both edges, a
## platform at the market with a train standing in it
static func _rail(v, rng: RandomNumberGenerator) -> void:
	var steel = Materials.pbr("metal_plate_02", Color(0.42, 0.44, 0.48), 2.0, 0.5, 0.8)
	var strip = v.glow(CYAN, 6.0)
	v.box(Vector3(4.0, 1.4, LEN + 20.0), Vector3(RAIL_X, RAIL_Y, -LEN * 0.5), steel, false)
	for side: float in [-1.0, 1.0]:
		v.box(Vector3(0.1, 0.12, LEN + 20.0), Vector3(RAIL_X + side * 2.02, RAIL_Y - 0.4, -LEN * 0.5), strip, false)
		v.box(Vector3(0.08, 0.08, LEN + 20.0), Vector3(RAIL_X + side * 1.5, RAIL_Y + 0.75, -LEN * 0.5), strip, false)
	var z := -8.0
	while z > -LEN:
		v.box(Vector3(1.0, RAIL_Y - 0.7, 1.0), Vector3(RAIL_X, (RAIL_Y - 0.7) * 0.5, z), steel)
		v.box(Vector3(4.4, 0.6, 1.2), Vector3(RAIL_X, RAIL_Y - 0.9, z), steel, false)
		z -= 22.0
	for k in 10:
		v.light(Vector3(RAIL_X, RAIL_Y - 1.4, -12.0 - k * 22.0), CYAN, 1.4, 10.0)
	# the platform and its train
	var pz := MARKET_Z - 12.0
	v.box(Vector3(3.2, 0.3, 30.0), Vector3(RAIL_X - 3.4, RAIL_Y + 0.6, pz), steel, false)
	v.box(Vector3(0.06, 1.0, 30.0), Vector3(RAIL_X - 4.95, RAIL_Y + 1.25, pz), v.glass(), false)
	var body = v.mat(Color(0.85, 0.87, 0.9), 0.3, 0.6)
	var win = v.glow(Color(0.75, 0.92, 1.0), 1.4)
	for car in 3:
		var cz := pz + 9.0 - car * 9.4
		v.box(Vector3(3.0, 3.0, 9.0), Vector3(RAIL_X, RAIL_Y + 2.2, cz), body, false)
		v.box(Vector3(3.04, 0.9, 7.6), Vector3(RAIL_X, RAIL_Y + 2.6, cz), win, false)
		v.box(Vector3(3.06, 0.08, 9.0), Vector3(RAIL_X, RAIL_Y + 1.1, cz), strip, false)
	v.sign("DEEPLINE · MARKET STOP", Vector3(RAIL_X - 2.0, RAIL_Y + 4.4, pz), -PI * 0.5, CYAN, 64)
	v.spot("rail", "DEEPLINE · MARKET STOP", Vector3(STREET + WALK - 1.4, 0, pz), 3.0)

# ------------------------------------------------------------------------------------------------ the night market
## the cross-lane at MARKET_Z: stalls under striped awnings, lanterns strung over, steam off the woks, the noodle bar and
## the arcade at its corners
static func _market(v, rng: RandomNumberGenerator) -> void:
	var wood = Materials.pbr("brown_planks_03", Color(0.55, 0.42, 0.32), 1.0)
	var cloths := [Color(0.75, 0.15, 0.12), Color(0.12, 0.45, 0.6), Color(0.85, 0.6, 0.15), Color(0.3, 0.55, 0.25)]
	var tile = Materials.pbr("interlocking_concrete_pavers", Color(0.45, 0.45, 0.47), 2.0, 0.6)
	v.box(Vector3(60.0, 0.32, 12.0), Vector3(0, 0.06, MARKET_Z), tile, false)
	var i := 0
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var at := Vector3(side * (STREET + 4.0 + k * 4.4), 0, MARKET_Z + (3.2 if k % 2 == 0 else -3.2))
			v.box(Vector3(3.2, 1.0, 1.6), at + Vector3(0, 0.5, 0), wood)
			for p: Vector2 in [Vector2(-1.5, -0.7), Vector2(1.5, -0.7), Vector2(-1.5, 0.7), Vector2(1.5, 0.7)]:
				v.cyl(0.05, 2.4, at + Vector3(p.x, 0, p.y), v.mat(Color(0.1, 0.1, 0.1), 0.6), false)
			v.box(Vector3(3.6, 0.08, 2.2), at + Vector3(0, 2.45, 0), v.mat(cloths[(i + k) % cloths.size()], 0.8), false)
			v.box(Vector3(3.0, 0.3, 1.4), at + Vector3(0, 1.15, 0), v.mat(Color(0.7, 0.55, 0.35).lerp(Color(0.9, 0.3, 0.2), rng.randf()), 0.8), false)
			v.light(at + Vector3(0, 2.2, 0), Color(1.0, 0.75, 0.45), 1.2, 6.0)
			i += 1
	v.spot("market", "THE NIGHT MARKET", Vector3(-STREET - 4.0, 0, MARKET_Z), 3.0)
	# lanterns strung across the lane
	for row in 3:
		var y := 6.0 + row * 0.5
		for k in 16:
			var x := -30.0 + k * 4.0
			var lc: Color = [Color(1.0, 0.3, 0.2), Color(1.0, 0.7, 0.3), Color(0.4, 0.9, 1.0)][(k + row) % 3]
			v.cyl(0.25, 0.45, Vector3(x, y - sin(float(k) / 15.0 * PI) * 0.8, MARKET_Z - 4.0 + row * 4.0), v.glow(lc, 3.0), false, 0.18)
	for k in 4:
		v.light(Vector3(-20.0 + k * 13.0, 5.0, MARKET_Z), Color(1.0, 0.6, 0.35), 2.0, 14.0)
	# steam off the cooking
	for k in 4:
		var st := _steam()
		st.position = Vector3((-1.0 if k % 2 == 0 else 1.0) * (STREET + 6.0 + k * 3.0), 1.3, MARKET_Z + (3.2 if k < 2 else -3.2))
		v.world.add_child(st)
	# the noodle bar (left corner) and the arcade (right corner)
	v.spot("noodles", "NOODLE DEEP · THE COUNTER", Vector3(-STREET - 1.2, 0, MARKET_Z + 9.0), 2.6)
	v.spot("arcade", "HOLO ARCADE", Vector3(STREET + 1.2, 0, MARKET_Z - 9.0), 2.6)
	v.sign("NOODLE DEEP", Vector3(-STREET - 2.0, 3.6, MARKET_Z + 6.2), 0.0, Color(1.0, 0.35, 0.3), 80)
	v.sign("HOLO ARCADE", Vector3(STREET + 2.0, 3.6, MARKET_Z - 6.2), 0.0, Color(1.0, 0.3, 0.9), 80)

# ------------------------------------------------------------------------------------------------ bridges, cables
## walkways across the street high up between the towers, and the cables strung between them
static func _bridges(v, rng: RandomNumberGenerator) -> void:
	var steel = Materials.pbr("metal_plate", Color(0.4, 0.42, 0.45), 1.0, 0.5, 0.8)
	var strip = v.glow(Color(1.0, 0.45, 0.85), 4.0)
	for bz: float in [-62.0, -176.0]:
		for y: float in [22.0, 36.0]:
			var w := (STREET + WALK) * 2.0
			v.box(Vector3(w, 0.5, 3.0), Vector3(0, y, bz), steel, false)
			v.box(Vector3(w, 1.2, 0.05), Vector3(0, y + 0.85, bz - 1.5), v.glass(Color(0.6, 0.8, 0.9, 0.2)), false)
			v.box(Vector3(w, 0.06, 0.08), Vector3(0, y - 0.28, bz - 1.5), strip, false)
			v.box(Vector3(w, 0.06, 0.08), Vector3(0, y - 0.28, bz + 1.5), strip, false)
			bz += 6.0
	# hanging cables between the towers over the street (picture 09)
	var cable = v.mat(Color(0.03, 0.03, 0.03), 0.6)
	for i in 24:
		var z := rng.randf_range(-LEN + 4.0, -8.0)
		var y := rng.randf_range(8.0, 15.0)
		var a := Vector3(-(STREET + WALK), y, z)
		var b := Vector3(STREET + WALK, y + rng.randf_range(-1.5, 1.5), z + rng.randf_range(-4.0, 4.0))
		var segs := 8
		for k in segs:
			var t0 := float(k) / segs
			var t1 := float(k + 1) / segs
			var p0 := a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * 1.4, 0)
			var p1 := a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * 1.4, 0)
			Hood.seg(v, p0, p1, 0.025, cable)

# ------------------------------------------------------------------------------------------------ the cavern
## the rock: the roof over everything, the far wall closing the street's end, hanging lamps, the shaft of daylight
static func _cavern(v, rng: RandomNumberGenerator) -> void:
	var rock = Materials.pbr("rock_wall_08", Color(0.3, 0.3, 0.32), 8.0, 1.0)
	var w := (STREET + WALK) * 2.0 + 60.0
	v.box(Vector3(w, 6.0, LEN + 40.0), Vector3(0, ROOF + 3.0, -LEN * 0.5), rock, false)
	v.box(Vector3(w, ROOF + 8.0, 6.0), Vector3(0, ROOF * 0.5, -LEN - 6.0), rock, false)
	# the roof's bulk broken up: hanging rock, struts, pipes running its length
	for i in 26:
		var at := Vector3(rng.randf_range(-w * 0.4, w * 0.4), ROOF - rng.randf_range(1.0, 5.0), rng.randf_range(-LEN, 0.0))
		var r: MeshInstance3D = v.cyl(rng.randf_range(2.0, 6.0), rng.randf_range(3.0, 9.0), at - Vector3(0, 4.0, 0), rock, false, 0.4)
		r.rotation.x = PI
	var pipe = Materials.pbr("rusty_metal_02", Color(0.5, 0.45, 0.42), 2.0, 0.6, 0.6)
	for x: float in [-7.0, -4.0, 5.0, 8.5]:
		var p: MeshInstance3D = v.cyl(rng.randf_range(0.35, 0.8), LEN + 20.0, Vector3(x, ROOF - 2.5, -LEN * 0.5), pipe, false)
		p.rotation.x = PI * 0.5
		p.position = Vector3(x, ROOF - 2.5, -LEN * 0.5)
	# work lamps hanging on chains from the roof: pools of cold light down onto the towers' tops
	for k in 10:
		var at := Vector3(rng.randf_range(-12.0, 12.0), ROOF - 8.0, -14.0 - k * 22.0)
		v.box(Vector3(0.05, 6.0, 0.05), at + Vector3(0, 3.0, 0), v.mat(Color(0.05, 0.05, 0.05)), false)
		v.box(Vector3(1.2, 0.3, 0.6), at, v.glow(Color(0.85, 0.92, 1.0), 4.0), false)
		v.light(at - Vector3(0, 0.5, 0), Color(0.8, 0.9, 1.0), 3.0, 26.0)
	# the shaft: a ring cut through the roof and a beam of daylight with dust turning in it
	v.cyl(5.0, 0.6, Vector3(0, ROOF, SHAFT_Z), v.glow(Color(1.0, 0.95, 0.8), 3.0), false)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 4.6
	cm.bottom_radius = 7.0
	cm.height = ROOF
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.92, 0.75, 0.07)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, ROOF * 0.5, SHAFT_Z)
	v.world.add_child(beam)
	var dust := CPUParticles3D.new()
	dust.amount = 90
	dust.lifetime = 10.0
	dust.preprocess = 10.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(5.0, ROOF * 0.45, 5.0)
	dust.position = Vector3(0, ROOF * 0.5, SHAFT_Z)
	dust.gravity = Vector3(0, -0.05, 0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.3
	dust.spread = 180.0
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = Color(1.0, 0.95, 0.8, 0.8)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = qm
	dust.mesh = q
	v.world.add_child(dust)

# ------------------------------------------------------------------------------------------------ street life
## parked cars along the kerbs, steam out of the gratings, a few café tables
static func _street_life(v, rng: RandomNumberGenerator) -> void:
	var grate = Materials.pbr("metal_grate_rusty", Color(0.5, 0.5, 0.5), 1.0, 0.7, 0.6)
	for k in 7:
		var at := Vector3(rng.randf_range(-STREET + 2.0, STREET - 2.0), 0.01, -20.0 - k * 29.0)
		v.box(Vector3(1.6, 0.02, 1.0), at, grate, false)
		var st := _steam()
		st.position = at
		v.world.add_child(st)
	var chairs = v.mat(Color(0.25, 0.2, 0.16), 0.7)
	for k in 6:
		var at := Vector3(-(STREET + 2.4), 0.2, -26.0 - k * 4.0 - (60.0 if k > 2 else 0.0))
		v.cyl(0.4, 0.06, at + Vector3(0, 0.72, 0), chairs, false)
		v.cyl(0.05, 0.72, at, chairs, false)
		for s: float in [-0.7, 0.7]:
			v.box(Vector3(0.42, 0.45, 0.42), at + Vector3(s, 0.22, 0), chairs, false)
	if v.has_method("parked_car"):
		for k in 6:
			v.parked_car(Vector3((STREET - 1.4) * (1.0 if k % 2 == 0 else -1.0), 0, -30.0 - k * 31.0), PI if k % 2 == 0 else 0.0)

static func _steam() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 18
	p.lifetime = 3.5
	p.preprocess = 3.5
	p.direction = Vector3(0, 1, 0)
	p.spread = 14.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.1, 0.15, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://scripts/city/wasteland.gd")._puff()
	m.albedo_color = Color(0.75, 0.78, 0.85, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	return p

static func use(v, id: String) -> bool:
	match id:
		"noodles":
			if v.pay(12, "Deep bowl, extra chilli"):
				v.controls.toast("The cook slides the bowl over without looking up: \"Rail's late again. Eat slow.\"")
			return true
		"market":
			var s: Array = STALLS[int(v.data.get("market", 0)) % STALLS.size()]
			v.data["market"] = int(v.data.get("market", 0)) + 1
			if v.pay(int(s[1]), String(s[0])):
				v.controls.toast("%s, wrapped in old ad-film. The stallholder's already calling the next one." % String(s[0]))
			return true
		"arcade":
			v.controls.toast("Holo cabinets flicker in the dark. Somebody's set the high score on FRACTURE RUN to 9,999,990 and left their name as ???.")
			return true
		"rail":
			v.controls.toast("The Deepline board: next train to the Underline junction — DELAYED. It always says delayed.")
			return true
	return false
