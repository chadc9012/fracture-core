extends RefCounted
## THE HOOD (owner's list, Dec 5 19:34: "a slums district south of Nexus and Neon City"): the poor side of town at the end
## of the Southside bus, built into an interior_view.gd with an open sky. Nexus City's is THE LOWLINE (dry, hazy, cracked
## concrete and rust under the overpass), Neon City's is PALM HOLLOW (faded pastel stucco, scraggly palms, a humid dusk).
## One cracked road runs south from the bus stop to the overpass that closes it; two dirt alleys cross it. Either side:
## tight rows of worn low-rise (corrugated roofs, barred windows, dishes, AC units, water tanks, laundry), the corner
## store, the fenced court, the vacant lot round a burn barrel, wires overhead on leaning poles, graffiti, trash, people
## hanging out. Original names only. ENTER: the bus back, the store, the hoops, the barrel.

const WindCloth := preload("res://scripts/vfx/wind_cloth.gd")
const Ladder := preload("res://scripts/world/ladder.gd")
const Materials := preload("res://scripts/city/materials.gd")

const NAME := { "nexus": "THE LOWLINE", "neon": "PALM HOLLOW", "coast": "PALM HOLLOW" }
const STORE := { "nexus": "LOWLINE CORNER MART", "neon": "HOLLOW BODEGA", "coast": "HOLLOW BODEGA" }
const ROAD_HALF := 5.0
const RoadKit := preload("res://scripts/world/road_kit.gd")
const WALK := 3.0
const ALLEYS := [-60.0, -120.0]      # the dirt cross streets (z)
const ALLEY_HALF := 3.0
const SOUTH := -168.0                # the overpass that closes the road
const SIDE_OUT := 64.0
const PH := "res://models/ph/%s/%s_1k.gltf"
const SNACKS := [["Hot chips", 3], ["Grape soda", 2], ["Beef patty", 5], ["Lotto scratcher", 5]]

static func title(style: String) -> String:
	return "%s · SOUTHSIDE" % String(NAME.get(style, "THE LOWLINE"))

static func neon(style: String) -> bool:
	return style == "neon" or style == "coast"

static func build(v) -> void:
	var tropic := neon(String(v.style))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hood:" + ("neon" if tropic else "nexus"))
	_sky(v, tropic)
	v.cam_far = 1400.0
	v.room = Rect2(-SIDE_OUT + 2.0, SOUTH + 3.0, (SIDE_OUT - 2.0) * 2.0, -SOUTH - 1.0)
	v.spawn = Vector3(1.5, 0, -4.0)
	v.data["houses"] = 0
	_ground(v, rng, tropic)
	_bus_stop(v, tropic)
	# the rows of houses: the road's two sides, three blocks each between the alleys
	var blocks := [[-2.0, ALLEYS[0] + ALLEY_HALF], [ALLEYS[0] - ALLEY_HALF, ALLEYS[1] + ALLEY_HALF], [ALLEYS[1] - ALLEY_HALF, SOUTH + 6.0]]
	for side: float in [-1.0, 1.0]:
		for bi in blocks.size():
			var z0: float = blocks[bi][0]
			var z1: float = blocks[bi][1]
			if side > 0.0 and bi == 0:
				_vacant_lot(v, rng, z0, z1)
				_row(v, rng, side, z0, z1, tropic, ROAD_HALF + WALK + 30.0)
			elif side > 0.0 and bi == 1:
				_court(v, z0, z1, tropic)
				_row(v, rng, side, z0, z1, tropic, ROAD_HALF + WALK + 34.0)
			elif side < 0.0 and bi == 0:
				_store(v, z1, tropic)
				_row(v, rng, side, z0, z1 + 16.0, tropic)
				_row(v, rng, side, z0, z1, tropic, ROAD_HALF + WALK + 18.0)
			else:
				_row(v, rng, side, z0, z1, tropic)
				_row(v, rng, side, z0, z1, tropic, ROAD_HALF + WALK + 18.0)
	_poles(v, rng)
	_lamps(v, rng, tropic)
	_overpass(v)
	_skyline(v, rng, tropic)
	_clutter(v, rng, tropic)
	if tropic:
		for at in [Vector3(-9.5, 0, -30.0), Vector3(9.4, 0, -66.0), Vector3(-9.2, 0, -96.0), Vector3(9.6, 0, -140.0), Vector3(-30.0, 0, -122.0)]:
			_palm(v, rng, at)
	_people(v, rng)

## a hazy late afternoon (the Lowline) or a humid pink dusk (Palm Hollow)
static func _sky(v, tropic: bool) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.42, 0.62) if not tropic else Color(0.24, 0.26, 0.52)
	sm.sky_horizon_color = Color(0.86, 0.74, 0.58) if not tropic else Color(1.0, 0.62, 0.56)
	sm.ground_horizon_color = Color(0.55, 0.5, 0.44)
	sm.ground_bottom_color = Color(0.12, 0.11, 0.1)
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.68, 0.55) if not tropic else Color(0.9, 0.6, 0.62)
	env.fog_density = 0.0028 if not tropic else 0.0022    # smog / sea haze
	env.fog_sky_affect = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85 if not tropic else 1.0
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	v.world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 50, 0) if not tropic else Vector3(-11, -60, 0)
	sun.light_color = Color(1.0, 0.86, 0.66) if not tropic else Color(1.0, 0.7, 0.55)
	sun.light_energy = 1.25 if not tropic else 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	v.world.add_child(sun)

## a long thin piece from a to b (wires, rails, bars at an angle)
static func seg(v, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = v.box(Vector3(r, r, maxf(0.01, a.distance_to(b))), (a + b) * 0.5, m, false)
	var d := b - a
	if d.length() > 0.001:
		var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.FORWARD
		mi.basis = Basis.looking_at(d, up)
	return mi

## a picture laid on a wall: graffiti, posters (a quad facing `yaw`)
static func decal(v, tex_path: String, at: Vector3, yaw: float, w: float, h: float, tint := Color.WHITE) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.roughness = 0.9
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.static_root.add_child(mi)

# ------------------------------------------------------------------------------------------------ the ground
static func _ground(v, rng: RandomNumberGenerator, tropic: bool) -> void:
	var dirt = Materials.pbr("dirt" if not tropic else "coast_sand_02", Color(0.82, 0.76, 0.68) if not tropic else Color(0.86, 0.8, 0.7), 3.0)
	var road = Materials.pbr("clean_asphalt", Color(0.72, 0.7, 0.68), 5.0, 1.15)
	var patch = Materials.pbr("asphalt_02", Color(0.34, 0.33, 0.32), 3.0, 1.0)
	var walk = Materials.pbr("dirty_concrete", Color(0.78, 0.75, 0.7), 2.5)
	var gravel = Materials.pbr("gravel_concrete", Color(0.7, 0.66, 0.6), 2.0)
	var len := -SOUTH + 12.0
	var zc := SOUTH * 0.5
	# everything off the road is dirt and broken ground
	v.box(Vector3(SIDE_OUT * 2.0 + 40.0, 0.4, len + 40.0), Vector3(0, -0.2, zc), dirt, false)
	# the road kit's worn street (owner, Dec 6: "take over and fix all the roads"; his back-alley picture): tired asphalt,
	# sealed cracks, patches, a centre dash worn half away; the potholes below stay on top of it
	var kit: Material = RoadKit.material_world("rural", { "half_width": ROAD_HALF, "wear": 0.95 })
	v.box(Vector3(ROAD_HALF * 2.0, 0.06, len), Vector3(0, 0.03, zc), kit if kit else road, false)
	# the walks: cracked slabs with pieces missing (dirt shows through)
	for side: float in [-1.0, 1.0]:
		var z := 0.0
		while z > SOUTH + 4.0:
			var l := rng.randf_range(1.6, 3.2)
			var ok_alley := true
			for a: float in ALLEYS:
				if absf(z - l * 0.5 - a) < ALLEY_HALF + 1.2:
					ok_alley = false
			if ok_alley and rng.randf() > 0.12:
				var slab: MeshInstance3D = v.box(Vector3(WALK - 0.1, 0.14, l - 0.08), Vector3(side * (ROAD_HALF + WALK * 0.5), 0.07, z - l * 0.5), walk, false)
				slab.rotation.y = rng.randf_range(-0.02, 0.02)
				# the kerb, chipped: not every piece
				if rng.randf() > 0.2:
					v.box(Vector3(0.18, 0.16, l - 0.1), Vector3(side * (ROAD_HALF + 0.09), 0.08, z - l * 0.5), Materials.pbr("cracked_concrete_wall", Color(0.7, 0.68, 0.64), 1.5), false)
			z -= l
	# the alleys: gravel and mud across to the backs of the blocks
	for a: float in ALLEYS:
		for side: float in [-1.0, 1.0]:
			v.box(Vector3(SIDE_OUT - ROAD_HALF, 0.05, ALLEY_HALF * 2.0), Vector3(side * (ROAD_HALF + (SIDE_OUT - ROAD_HALF) * 0.5), 0.025, a), gravel, false)
	# patches and potholes down the road (dark, some holding water), and the crack lines
	var water = v.mat(Color(0.1, 0.11, 0.12, 1.0), 0.06, 0.2)
	for i in 26:
		var at := Vector3(rng.randf_range(-ROAD_HALF + 0.8, ROAD_HALF - 0.8), 0.062, rng.randf_range(SOUTH + 4.0, -3.0))
		if rng.randf() < 0.45:
			var p: MeshInstance3D = v.box(Vector3(rng.randf_range(1.2, 3.4), 0.012, rng.randf_range(1.0, 3.0)), at, patch, false)
			p.rotation.y = rng.randf_range(0, PI)
		else:
			var r := rng.randf_range(0.35, 0.9)
			v.cyl(r, 0.012, at - Vector3(0, 0.006, 0), water if rng.randf() < 0.5 else v.mat(Color(0.16, 0.15, 0.14), 0.95), false)
			v.cyl(r + 0.18, 0.008, at - Vector3(0, 0.009, 0), v.mat(Color(0.3, 0.28, 0.26), 1.0), false)
	var crack = v.mat(Color(0.12, 0.12, 0.12), 1.0)
	for i in 40:
		var a := Vector3(rng.randf_range(-ROAD_HALF + 0.3, ROAD_HALF - 0.3), 0.063, rng.randf_range(SOUTH + 4.0, -2.0))
		var b := a + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-2.5, 2.5))
		b.x = clampf(b.x, -ROAD_HALF + 0.2, ROAD_HALF - 0.2)
		seg(v, a, b, 0.05, crack).scale.y = 0.2

# ------------------------------------------------------------------------------------------------ the houses
## a row of houses fronting the road on `side` from z0 down to z1, their fronts `front` metres from the road's middle
static func _row(v, rng: RandomNumberGenerator, side: float, z0: float, z1: float, tropic: bool, front := ROAD_HALF + WALK + 1.2) -> void:
	var z := z0 - rng.randf_range(0.5, 2.0)
	while z - 7.0 > z1:
		var w := minf(rng.randf_range(7.0, 12.0), z - z1 - 0.5)
		if w < 6.0:
			break
		var d := rng.randf_range(9.0, 13.0)
		var floors := 1 + int(rng.randf() < 0.55) + int(rng.randf() < 0.18)
		var set_back := front + rng.randf_range(0.0, 2.5)
		_house(v, rng, Vector3(side * (set_back + d * 0.5), 0, z - w * 0.5), w, d, floors, side, tropic)
		z -= w + rng.randf_range(0.0, 1.6)

const WALLS_NEXUS := [["cracked_concrete_wall", Color(0.82, 0.78, 0.72)], ["painted_brick", Color(0.85, 0.8, 0.74)], ["grey_plaster", Color(0.84, 0.8, 0.74)],
	["red_brick_03", Color(0.85, 0.8, 0.76)], ["concrete_wall_008", Color(0.72, 0.7, 0.66)], ["painted_plaster_wall", Color(0.74, 0.7, 0.62)],
	["factory_wall", Color(0.8, 0.76, 0.7)]]
const WALLS_NEON := [["white_stucco", Color(0.98, 0.78, 0.72)], ["white_stucco", Color(0.7, 0.9, 0.86)],
	["plastered_wall_04", Color(1.0, 0.92, 0.66)], ["painted_plaster_wall", Color(0.84, 0.78, 0.96)], ["cracked_concrete_wall", Color(0.92, 0.88, 0.8)],
	["plastered_wall_04", Color(0.72, 0.84, 0.96)]]

## one worn house: walls, a rusted tin roof hanging over, barred windows, a door, and whatever's on it
static func _house(v, rng: RandomNumberGenerator, c: Vector3, w: float, d: float, floors: int, side: float, tropic: bool) -> void:
	v.data["houses"] = int(v.data.get("houses", 0)) + 1
	var walls: Array = WALLS_NEON if tropic else WALLS_NEXUS
	var pick: Array = walls[rng.randi() % walls.size()]
	var wall = Materials.pbr(String(pick[0]), (pick[1] as Color) * rng.randf_range(0.86, 1.0), 2.5)
	var h := floors * 3.1
	v.box(Vector3(d, h, w), c + Vector3(0, h * 0.5, 0), wall)
	# a stained band at the foot (damp), a parapet or a tin roof hanging over the front
	v.box(Vector3(d + 0.04, 0.7, w + 0.04), c + Vector3(0, 0.35, 0), Materials.pbr("dirty_concrete", Color(0.5, 0.47, 0.42), 1.5), false)
	var face := c.x - side * d * 0.5           # the front wall's plane (x)
	var out := -side                            # out of the front, toward the road
	if rng.randf() < 0.7:
		var roof = Materials.pbr("corrugated_iron" if rng.randf() < 0.6 else "rusty_metal_sheet", Color(0.8, 0.76, 0.72), 2.0, 1.0, 0.4)
		var r: MeshInstance3D = v.box(Vector3(d + 1.6, 0.08, w + 0.8), c + Vector3(out * 0.4, h + 0.35, 0), roof, false)
		r.rotation.z = side * 0.08
	else:
		v.box(Vector3(d + 0.1, 0.5, w + 0.1), c + Vector3(0, h + 0.25, 0), wall, false)
		# every other flat roof has a steel ladder up its side wall (owner, Dec 29: "Climb up ladders"): the roofs are
		# walkable, the tanks and the views up there (picked by the house's place, not the dice: the street stays as it was)
		if int(absf(c.x * 7.0 + c.z * 3.0)) % 2 == 0:
			var lad := Ladder.new()
			lad.height = h
			var sz := 1.0 if int(absf(c.z)) % 2 == 0 else -1.0
			lad.position = c + Vector3(-side * d * 0.2, 0, sz * (w * 0.5 + 0.03))
			lad.rotation.y = 0.0 if sz > 0.0 else PI
			v.world.add_child(lad)
		# a rooftop water tank on legs, black plastic
		if rng.randf() < 0.6:
			var tp := c + Vector3(rng.randf_range(-d * 0.25, d * 0.25), h + 0.5, rng.randf_range(-w * 0.25, w * 0.25))
			for k in 4:
				v.cyl(0.05, 1.0, tp + Vector3((k % 2) * 1.0 - 0.5, 0, (k / 2) * 1.0 - 0.5), v.mat(Color(0.3, 0.28, 0.26), 0.6, 0.6), false)
			v.cyl(0.8, 1.4, tp + Vector3(0, 1.0, 0), v.mat(Color(0.08, 0.08, 0.09), 0.5), false)
	# windows: dark glass behind bars, a few boarded up, some lit
	for f in floors:
		var y := 1.6 + f * 3.1
		var n := int(w / 3.2)
		for k in n:
			var zz := c.z - w * 0.5 + (k + 0.5) * w / n
			if f == 0 and k == n / 2:
				continue   # the door's place
			var at := Vector3(face + out * 0.06, y, zz)
			var r := rng.randf()
			if r < 0.15:
				var plank: MeshInstance3D = v.box(Vector3(0.06, 1.3, 1.1), at, Materials.pbr("brown_planks_03", Color(0.7, 0.62, 0.5), 1.0), false)
				plank.rotation.x = rng.randf_range(-0.08, 0.08)
			else:
				v.box(Vector3(0.06, 1.3, 1.1), at, v.glow(Color(1.0, 0.78, 0.45), 0.6) if r > 0.85 else v.mat(Color(0.08, 0.09, 0.1), 0.15, 0.3), false)
				v.box(Vector3(0.1, 0.08, 1.3), at + Vector3(out * 0.04, -0.7, 0), Materials.pbr("dirty_concrete", Color(0.6, 0.58, 0.55), 1.0), false)
				if f == 0 or rng.randf() < 0.5:
					for b in 5:
						v.box(Vector3(0.04, 1.36, 0.04), at + Vector3(out * 0.08, 0, -0.5 + b * 0.25), v.mat(Color(0.12, 0.12, 0.13), 0.5, 0.7), false)
	# the door: a steel security gate over a plank door, a step
	var door_at := Vector3(face + out * 0.05, 1.1, c.z - w * 0.5 + (int(w / 3.2) / 2 + 0.5) * w / maxi(1, int(w / 3.2)))
	v.box(Vector3(0.08, 2.2, 1.1), door_at, Materials.pbr("painted_metal_shutter" if rng.randf() < 0.5 else "brown_planks_03", Color(0.7, 0.66, 0.6), 1.2), false)
	v.box(Vector3(0.6, 0.18, 1.5), Vector3(face + out * 0.3, 0.09, door_at.z), Materials.pbr("dirty_concrete", Color(0.66, 0.63, 0.58), 1.0), false)
	# a satellite dish on the corner, an AC unit hung on the front, a light over the door
	if rng.randf() < 0.55:
		var dp := Vector3(face + out * 0.4, h - 0.4, c.z + w * 0.5 - 0.8)
		var dish: MeshInstance3D = v.cyl(0.45, 0.05, dp, v.mat(Color(0.82, 0.82, 0.8), 0.5, 0.2), false)
		dish.rotation = Vector3(0.0, 0.0, side * 1.1)
		seg(v, dp + Vector3(-out * 0.3, 0, 0), dp + Vector3(out * 0.2, 0.1, 0), 0.04, v.mat(Color(0.3, 0.3, 0.3), 0.5, 0.6))
	if rng.randf() < 0.5:
		v.model(PH % ["exterior_aircon_unit", "exterior_aircon_unit"], Vector3(face + out * 0.35, 2.4 + (floors - 1) * 3.1 * float(rng.randf() < 0.5), c.z - w * 0.3), PI * 0.5 * (1.0 if side < 0 else -1.0) + PI, 0.9, false)
	v.box(Vector3(0.2, 0.12, 0.3), Vector3(face + out * 0.15, 2.5, door_at.z), v.glow(Color(1.0, 0.75, 0.4), 1.6), false)
	# laundry on a line between the house and a post
	if rng.randf() < 0.3:
		var a := Vector3(face + out * 0.1, 2.6, c.z - w * 0.4)
		var b := a + Vector3(out * 2.4, -0.2, 0)
		v.cyl(0.05, 2.6, Vector3(b.x, 0, b.z), v.mat(Color(0.4, 0.38, 0.36), 0.7, 0.5), false)
		seg(v, a, b, 0.02, v.mat(Color(0.85, 0.85, 0.82), 0.9))
		for k in 3:
			var cl: Color = [Color(0.85, 0.2, 0.2), Color(0.2, 0.4, 0.85), Color(0.95, 0.9, 0.8), Color(0.95, 0.75, 0.2)][rng.randi() % 4]
			# the washing blows on the line (owner, Dec 26: "moves loose clothing")
			var shirt: MeshInstance3D = v.box(Vector3(0.5, 0.7, 0.04), a.lerp(b, 0.25 + k * 0.25) + Vector3(0, -0.4, 0), v.mat(cl, 0.95), false)
			shirt.rotation.y = PI * 0.5
			WindCloth.apply(shirt)
	# graffiti on some fronts
	if rng.randf() < 0.35:
		var tags := ["fracture", "grind-kings", "neon-rats", "no-questions", "outlaw", "rush", "zap"]
		decal(v, "res://textures/graffiti/%s.png" % tags[rng.randi() % tags.size()], Vector3(face + out * 0.09, rng.randf_range(1.1, 1.7), c.z + rng.randf_range(-w * 0.3, w * 0.3)),
			-side * PI * 0.5, rng.randf_range(2.0, 3.4), rng.randf_range(1.1, 1.8))

# ------------------------------------------------------------------------------------------------ the places
## the corner store on the near west corner of the first alley: lit sign, awning, ice chest, the clerk at the door
static func _store(v, alley_edge: float, tropic: bool) -> void:
	var c := Vector3(-(ROAD_HALF + WALK + 1.0 + 6.0), 0, alley_edge + 7.0)
	var wall = Materials.pbr("painted_plaster_wall", Color(0.96, 0.92, 0.82) if tropic else Color(0.8, 0.78, 0.72), 2.0)
	v.box(Vector3(12.0, 4.0, 14.0), c + Vector3(0, 2.0, 0), wall)
	var face := c.x + 6.0
	v.box(Vector3(0.06, 2.2, 5.0), Vector3(face + 0.04, 1.5, c.z + 2.0), v.glow(Color(1.0, 0.94, 0.8), 0.9), false)
	v.box(Vector3(0.08, 2.4, 1.4), Vector3(face + 0.05, 1.2, c.z - 3.0), v.mat(Color(0.1, 0.1, 0.12), 0.2, 0.4), false)
	for b in 10:
		v.box(Vector3(0.04, 2.3, 0.04), Vector3(face + 0.1, 1.5, c.z - 0.4 + b * 0.5), v.mat(Color(0.12, 0.12, 0.13), 0.5, 0.7), false)
	var awn: MeshInstance3D = v.box(Vector3(2.2, 0.08, 13.0), Vector3(face + 1.0, 3.2, c.z), v.mat(Color(0.85, 0.15, 0.12) if not tropic else Color(0.1, 0.62, 0.55), 0.8), false)
	awn.rotation.z = -0.18
	v.box(Vector3(0.12, 1.0, 9.0), Vector3(face + 0.08, 4.5, c.z), v.mat(Color(0.08, 0.08, 0.09), 0.5), false)
	var col := Color(1.0, 0.3, 0.2) if not tropic else Color(0.2, 1.0, 0.75)
	v.sign(String(STORE.get(String(v.style), "CORNER MART")), Vector3(face + 0.16, 4.55, c.z), PI * 0.5, col, 96, true)
	v.sign("OPEN 24 HRS · ATM · LOTTO", Vector3(face + 0.08, 2.75, c.z + 2.0), PI * 0.5, Color(0.5, 0.9, 1.0), 40, true)
	v.light(Vector3(face + 1.6, 2.8, c.z), Color(1.0, 0.9, 0.75), 1.1, 9.0)
	# an ice chest and a crate stack out front
	v.box(Vector3(0.8, 0.9, 1.6), Vector3(face + 0.7, 0.45, c.z + 5.4), v.mat(Color(0.9, 0.92, 0.95), 0.4, 0.1))
	v.sign("ICE", Vector3(face + 1.12, 0.6, c.z + 5.4), PI * 0.5, Color(0.3, 0.6, 1.0), 48, false)
	v.box(Vector3(0.9, 0.6, 0.9), Vector3(face + 0.7, 0.3, c.z - 5.6), Materials.pbr("brown_planks_03", Color(0.8, 0.7, 0.55), 1.0))
	v.staff([[Vector3(face + 0.9, 0, c.z - 1.6), PI * 0.5, "uniform-bartender", "male"]])
	v.spot("store", "%s · SNACKS" % String(STORE.get(String(v.style), "CORNER MART")), Vector3(face + 2.4, 0, c.z - 1.6), 2.2)
	v.data["store"] = 0

## the court: cracked asphalt, faded lines, two hoops with bent rims, the fence round it with a way in from the walk
static func _court(v, z0: float, z1: float, tropic: bool) -> void:
	var x0 := ROAD_HALF + WALK + 3.0
	var cw := 15.0
	var cl := minf(28.0, z0 - z1 - 4.0)
	var c := Vector3(x0 + cw * 0.5, 0, (z0 + z1) * 0.5)
	v.box(Vector3(cw + 2.0, 0.08, cl + 2.0), c + Vector3(0, 0.04, 0), Materials.pbr("asphalt_02", Color(0.5, 0.52, 0.56) if not tropic else Color(0.42, 0.5, 0.62), 3.0), false)
	var line = v.mat(Color(0.86, 0.84, 0.78), 0.9)
	for zz: float in [-cl * 0.5 + 0.6, cl * 0.5 - 0.6, 0.0]:
		v.box(Vector3(cw - 1.2, 0.01, 0.08), c + Vector3(0, 0.085, zz), line, false)
	for xx: float in [-cw * 0.5 + 0.6, cw * 0.5 - 0.6]:
		v.box(Vector3(0.08, 0.01, cl - 1.2), c + Vector3(xx, 0.085, 0), line, false)
	v.cyl(1.8, 0.01, c + Vector3(0, 0.08, 0), line, false)
	var steel = v.mat(Color(0.32, 0.33, 0.35), 0.5, 0.8)
	for e: float in [-1.0, 1.0]:
		var base := c + Vector3(0, 0, e * (cl * 0.5 + 0.4))
		v.cyl(0.1, 3.4, base, steel)
		seg(v, base + Vector3(0, 3.3, 0), base + Vector3(0, 3.3, -e * 1.0), 0.08, steel)
		v.box(Vector3(1.8, 1.05, 0.05), base + Vector3(0, 3.45, -e * 1.0), v.mat(Color(0.92, 0.92, 0.9), 0.6), false)
		var rim := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.2
		t.outer_radius = 0.24
		rim.mesh = t
		rim.material_override = v.mat(Color(0.9, 0.35, 0.1), 0.5, 0.6)
		rim.position = base + Vector3(0, 3.05, -e * 1.3)
		rim.rotation.x = e * 0.12         # bent
		v.static_root.add_child(rim)
	# the chain-link fence: posts, a top rail and see-through mesh, open on the walk side
	var fence = v.mat(Color(0.55, 0.57, 0.58, 0.35), 0.6, 0.7)
	fence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fx0 := x0 - 1.0
	var fx1 := x0 + cw + 1.0
	var fz0 := c.z + cl * 0.5 + 1.0
	var fz1 := c.z - cl * 0.5 - 1.0
	for run in [[Vector3(fx0, 0, fz0), Vector3(fx1, 0, fz0)], [Vector3(fx1, 0, fz0), Vector3(fx1, 0, fz1)], [Vector3(fx1, 0, fz1), Vector3(fx0, 0, fz1)],
			[Vector3(fx0, 0, fz1), Vector3(fx0, 0, c.z - 2.5)], [Vector3(fx0, 0, c.z + 2.5), Vector3(fx0, 0, fz0)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var n := maxi(1, int(a.distance_to(b) / 3.0))
		for k in n + 1:
			v.cyl(0.05, 3.0, a.lerp(b, float(k) / n), steel, false)
		seg(v, a + Vector3(0, 3.0, 0), b + Vector3(0, 3.0, 0), 0.05, steel)
		var mid := (a + b) * 0.5 + Vector3(0, 1.5, 0)
		var sz := Vector3(absf(b.x - a.x) + 0.04, 3.0, absf(b.z - a.z) + 0.04)
		v.box(sz, mid, fence)
	v.sign("NO LOITERING", Vector3(fx0 - 0.06, 2.2, c.z + 5.0), -PI * 0.5, Color(0.9, 0.9, 0.85), 40, false)
	v.spot("hoops", "SHOOT HOOPS", c + Vector3(0, 0, cl * 0.5 - 6.0), 2.4)
	v.data["court"] = c
	v.data["hoops"] = [0, 0]

## the vacant lot: mud, a sagging fence, tyres, a stripped sofa, concrete barriers, the burn barrel people stand round
static func _vacant_lot(v, rng: RandomNumberGenerator, z0: float, z1: float) -> void:
	var x0 := ROAD_HALF + WALK + 1.0
	var c := Vector3(x0 + 14.0, 0, (z0 + z1) * 0.5)
	v.box(Vector3(28.0, 0.05, z0 - z1 - 2.0), c + Vector3(0, 0.025, 0), Materials.pbr("burned_ground_01", Color(0.8, 0.74, 0.66), 3.0), false)
	var steel = v.mat(Color(0.38, 0.37, 0.36), 0.6, 0.7)
	var fence = v.mat(Color(0.5, 0.5, 0.5, 0.3), 0.6, 0.7)
	fence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# the fence along the walk, leaning, with a torn gap
	var z := z0 - 1.0
	while z > z1 + 1.0:
		var l := minf(3.0, z - z1 - 1.0)
		if absf(z - l * 0.5 - c.z) > 2.5:
			var p: MeshInstance3D = v.box(Vector3(0.04, 2.2, l), Vector3(x0, 1.1, z - l * 0.5), fence, false)
			p.rotation.z = rng.randf_range(-0.12, 0.08)
			v.cyl(0.05, 2.3, Vector3(x0, 0, z), steel, false)
		z -= l
	# tyres in a heap, barriers, a sofa, bags
	for k in 7:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22
		tm.outer_radius = 0.38
		t.mesh = tm
		t.material_override = v.mat(Color(0.06, 0.06, 0.06), 0.9)
		t.position = c + Vector3(8.0 + rng.randf_range(-1.0, 1.0), 0.12 + (k / 3) * 0.2, -6.0 + rng.randf_range(-1.0, 1.0))
		t.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
		v.static_root.add_child(t)
	v.obstacles.append(AABB(c + Vector3(6.8, 0, -7.2), Vector3(2.4, 0.8, 2.4)))
	for k in 3:
		v.model(PH % ["concrete_road_barrier", "concrete_road_barrier"], c + Vector3(-4.0 + k * 3.4, 0, z1 - c.z + 3.0), rng.randf_range(-0.3, 0.3), 2.0)
	var sofa := c + Vector3(-6.0, 0, 6.0)
	v.box(Vector3(2.2, 0.45, 0.9), sofa + Vector3(0, 0.25, 0), Materials.surface("fabric_pattern_07", Color(0.4, 0.3, 0.25), 0.6))
	v.box(Vector3(2.2, 0.6, 0.25), sofa + Vector3(0, 0.7, -0.35), Materials.surface("fabric_pattern_07", Color(0.38, 0.28, 0.24), 0.6), false)
	# the burn barrel, its fire flickering (the light changes, so it stays out of the batch)
	var bar := c + Vector3(0.0, 0, 0.0)
	v.cyl(0.32, 0.9, bar, Materials.pbr("rusty_metal_02", Color(0.8, 0.7, 0.6), 1.0, 1.0, 0.5))
	var flame: MeshInstance3D = v.box(Vector3(0.45, 0.5, 0.45), bar + Vector3(0, 1.05, 0), v.glow(Color(1.0, 0.5, 0.15), 4.0), false, true)
	var fire: OmniLight3D = v.light(bar + Vector3(0, 1.4, 0), Color(1.0, 0.55, 0.2), 2.2, 11.0)
	var tt := [rng.randf() * 10.0]
	v.animate.append(func(dt: float) -> void:
		tt[0] += dt
		var f: float = 0.75 + 0.25 * sin(tt[0] * 13.0) * sin(tt[0] * 7.3 + 1.0)
		fire.light_energy = 2.2 * f
		flame.scale = Vector3(1.0, 0.8 + 0.4 * f, 1.0))
	v.spot("barrel", "WARM YOUR HANDS", bar + Vector3(-1.6, 0, 0), 2.0)
	v.data["barrel"] = bar

## the bus stop you got off at (ENTER rides back to the avenue)
static func _bus_stop(v, tropic: bool) -> void:
	var at := Vector3(ROAD_HALF + 1.6, 0, -1.5)
	var steel = v.mat(Color(0.3, 0.31, 0.33), 0.5, 0.7)
	for zz: float in [-1.6, 1.6]:
		v.cyl(0.06, 2.6, at + Vector3(0.6, 0, zz), steel, false)
	v.box(Vector3(1.6, 0.08, 3.6), at + Vector3(0.2, 2.62, 0), steel, false)
	v.box(Vector3(0.04, 1.6, 3.2), at + Vector3(0.9, 1.5, 0), v.glass(Color(0.6, 0.65, 0.7, 0.35)), false)
	v.box(Vector3(0.45, 0.08, 2.6), at + Vector3(0.6, 0.5, 0), Materials.pbr("brown_planks_03", Color(0.7, 0.6, 0.5), 1.0), false)
	v.cyl(0.05, 3.2, at + Vector3(-0.6, 0, 2.2), steel, false)
	v.box(Vector3(0.06, 0.6, 0.6), at + Vector3(-0.6, 3.0, 2.2), v.glow(Color(0.3, 0.6, 1.0), 1.0), false)
	v.sign("SOUTHSIDE BUS · TO THE AVENUE", at + Vector3(0.2, 2.9, 0), -PI * 0.5, Color(0.9, 0.95, 1.0), 40, true)
	v.sign(title(String(v.style)), Vector3(0, 6.0, -12.0), 0.0, Color(1.0, 0.82, 0.45) if not tropic else Color(1.0, 0.55, 0.75), 110, true)
	v.spot("exit", "BUS · BACK TO THE AVENUE", at + Vector3(-1.2, 0, 0), 2.2)

# ------------------------------------------------------------------------------------------------ overhead and around
## the wooden poles down both walks, leaning a little, the wires sagging between them and across to the houses
static func _poles(v, rng: RandomNumberGenerator) -> void:
	var wood = Materials.pbr("pine_bark", Color(0.55, 0.48, 0.4), 1.0)
	var wire = v.mat(Color(0.05, 0.05, 0.05), 0.6)
	var tops := { -1.0: [], 1.0: [] }
	for side: float in [-1.0, 1.0]:
		var z := -6.0 - (11.0 if side > 0 else 0.0)
		while z > SOUTH + 6.0:
			var base := Vector3(side * (ROAD_HALF + 0.5), 0, z)
			var lean := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
			var top := base + Vector3(0, 8.5, 0) + lean
			seg(v, base, top, 0.26, wood)
			v.obstacles.append(AABB(base - Vector3(0.16, 0, 0.16), Vector3(0.32, 8.0, 0.32)))
			seg(v, top + Vector3(0, -0.5, -1.0), top + Vector3(0, -0.5, 1.0), 0.12, wood)
			v.cyl(0.18, 0.7, top + Vector3(side * 0.3, -1.8, 0), v.mat(Color(0.45, 0.47, 0.48), 0.5, 0.6), false)   # the transformer can
			tops[side].append(top + Vector3(0, -0.5, 0))
			z -= rng.randf_range(20.0, 24.0)
	for side: float in [-1.0, 1.0]:
		var t: Array = tops[side]
		for i in t.size() - 1:
			for off: float in [-0.8, 0.8]:
				_sag(v, (t[i] as Vector3) + Vector3(0, 0, off), (t[i + 1] as Vector3) + Vector3(0, 0, off), 0.6, wire)
		# drops to the houses, and a few across the road
		for i in t.size():
			if rng.randf() < 0.6:
				var p: Vector3 = t[i]
				_sag(v, p, Vector3(side * (ROAD_HALF + WALK + 3.0), 5.2, p.z + rng.randf_range(-4.0, 4.0)), 0.4, wire)
			if rng.randf() < 0.4 and i < (tops[-side] as Array).size():
				_sag(v, t[i], tops[-side][i], 0.9, wire)
	# a pair of sneakers hung over a wire
	if (tops[1.0] as Array).size() > 2:
		var hang: Vector3 = (tops[1.0][1] as Vector3).lerp(tops[1.0][2], 0.5) + Vector3(0, -1.2, 0.8)
		seg(v, hang, hang + Vector3(0, 0.9, 0), 0.015, wire)
		for k in 2:
			v.box(Vector3(0.12, 0.12, 0.3), hang + Vector3(0.1 * k - 0.05, -0.05, 0), v.mat(Color(0.95, 0.95, 0.95), 0.8), false)

static func _sag(v, a: Vector3, b: Vector3, drop: float, m: Material) -> void:
	var n := 5
	for k in n:
		var t0 := float(k) / n
		var t1 := float(k + 1) / n
		var p0 := a.lerp(b, t0) - Vector3(0, drop * 4.0 * t0 * (1.0 - t0), 0)
		var p1 := a.lerp(b, t1) - Vector3(0, drop * 4.0 * t1 * (1.0 - t1), 0)
		seg(v, p0, p1, 0.025, m)

## sodium lamps, the odd one dead
static func _lamps(v, rng: RandomNumberGenerator, tropic: bool) -> void:
	var steel = v.mat(Color(0.28, 0.29, 0.3), 0.5, 0.7)
	var z := -14.0
	var side := 1.0
	while z > SOUTH + 8.0:
		var base := Vector3(side * (ROAD_HALF + WALK - 0.4), 0, z)
		v.cyl(0.08, 6.5, base, steel)
		var head := base + Vector3(-side * 1.4, 6.4, 0)
		seg(v, base + Vector3(0, 6.4, 0), head, 0.08, steel)
		var dead := rng.randf() < 0.3
		v.box(Vector3(0.6, 0.15, 0.3), head + Vector3(0, -0.1, 0), v.mat(Color(0.2, 0.2, 0.2), 0.5) if dead else v.glow(Color(1.0, 0.62, 0.25) if not tropic else Color(1.0, 0.75, 0.5), 2.0), false)
		if not dead:
			v.light(head + Vector3(0, -0.5, 0), Color(1.0, 0.65, 0.3), 1.1, 14.0)
		side = -side
		z -= rng.randf_range(26.0, 32.0)

## the overpass that closes the road: a concrete deck on pillars, tagged, with the freeway's traffic glow
static func _overpass(v) -> void:
	var conc = Materials.pbr("concrete_wall_008", Color(0.7, 0.68, 0.64), 3.0)
	var zc := SOUTH - 2.0
	v.box(Vector3(SIDE_OUT * 2.0 + 60.0, 1.8, 14.0), Vector3(0, 9.0, zc), conc, false)
	v.box(Vector3(SIDE_OUT * 2.0 + 60.0, 1.0, 0.4), Vector3(0, 10.4, zc + 6.8), conc, false)
	for x in range(-80, 81, 20):
		v.box(Vector3(1.6, 8.2, 1.6), Vector3(x, 4.1, zc), conc)
	# under it: a wall and chain-link (the room's end)
	v.box(Vector3(SIDE_OUT * 2.0, 2.4, 0.4), Vector3(0, 1.2, SOUTH + 1.0), Materials.pbr("cracked_concrete_wall", Color(0.72, 0.7, 0.66), 2.0))
	decal(v, "res://textures/graffiti/neon-rats.png", Vector3(-4.0, 1.4, SOUTH + 1.22), 0.0, 4.0, 1.8)
	decal(v, "res://textures/graffiti/outlaw.png", Vector3(6.0, 1.4, SOUTH + 1.22), 0.0, 3.6, 1.6)
	decal(v, "res://textures/graffiti/grind-kings.png", Vector3(0, 8.6, zc + 7.02), 0.0, 6.0, 1.6)

## the city's towers behind you, up the road you came down (north is +z here: the avenue is behind the bus stop)
static func _skyline(v, rng: RandomNumberGenerator, tropic: bool) -> void:
	for i in 26:
		var x := rng.randf_range(-260.0, 260.0)
		var z := rng.randf_range(160.0, 420.0)
		var h := rng.randf_range(60.0, 210.0)
		var w := rng.randf_range(18.0, 40.0)
		var c := Color(0.48, 0.56, 0.66) if not tropic else Color(0.62, 0.52, 0.66)
		v.box(Vector3(w, h, w), Vector3(x, h * 0.5, z), v.mat(c * rng.randf_range(0.85, 1.1), 0.4, 0.3), false)
	# the backs of the blocks either side: a wall of low roofs so the hood doesn't end at the room's edge
	for side: float in [-1.0, 1.0]:
		var z := 0.0
		while z > SOUTH:
			var w := rng.randf_range(8.0, 14.0)
			var h := rng.randf_range(3.0, 8.0)
			v.box(Vector3(14.0, h, w), Vector3(side * (SIDE_OUT + 7.0), h * 0.5, z - w * 0.5), Materials.pbr("cracked_concrete_wall", Color(0.7, 0.66, 0.6), 3.0), false)
			z -= w

## trash cans, bags, a hydrant, utility boxes, shopping carts' worth of junk along the walks
static func _clutter(v, rng: RandomNumberGenerator, tropic: bool) -> void:
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(SOUTH + 8.0, -8.0)
		var bad := false
		for a: float in ALLEYS:
			if absf(z - a) < ALLEY_HALF + 1.0:
				bad = true
		if bad:
			continue
		var at := Vector3(side * (ROAD_HALF + WALK - 0.5), 0.14, z)
		match i % 4:
			0, 1:
				v.model(PH % ["metal_trash_can", "metal_trash_can"], at, rng.randf() * TAU, 0.7)
				for k in 3:
					var bag := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = 0.35
					sm.height = 0.5
					bag.mesh = sm
					bag.material_override = v.mat(Color(0.05, 0.05, 0.06), 0.25)
					bag.position = at + Vector3(rng.randf_range(-0.6, 0.6), 0.2, rng.randf_range(0.5, 1.3))
					v.static_root.add_child(bag)
			2:
				v.model(PH % ["fire_hydrant", "fire_hydrant"], at, rng.randf() * TAU, 0.45)
			3:
				v.model(PH % ["utility_box_01", "utility_box_01"], at + Vector3(side * 0.4, 0, 0), PI * 0.5 * side, 1.0)

static func _palm(v, rng: RandomNumberGenerator, at: Vector3) -> void:
	var bark = Materials.pbr("bark_willow_02", Color(0.72, 0.64, 0.54), 1.0)
	var lean := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
	var top := at + Vector3(0, rng.randf_range(7.0, 10.0), 0) + lean
	seg(v, at, top, 0.32, bark)
	v.obstacles.append(AABB(at - Vector3(0.2, 0, 0.2), Vector3(0.4, 3.0, 0.4)))
	var frond = v.mat(Color(0.36, 0.5, 0.22), 0.85)
	var dry = v.mat(Color(0.55, 0.48, 0.28), 0.9)
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf() * 0.3
		var tip := top + Vector3(cos(a) * 3.0, rng.randf_range(-1.6, -0.6), sin(a) * 3.0)
		var f: MeshInstance3D = seg(v, top, tip, 0.1, dry if k % 3 == 0 else frond)
		f.scale.x = 6.0

## people hanging out: on the stoops, round the barrel, at the court, by the store
static func _people(v, rng: RandomNumberGenerator) -> void:
	var at := []
	var bar: Vector3 = v.data.get("barrel", Vector3(22, 0, -30))
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		at.append([bar + Vector3(cos(a) * 1.6, 0, sin(a) * 1.6), -a - PI * 0.5])
	var court: Vector3 = v.data.get("court", Vector3(16, 0, -90))
	for k in 6:
		at.append([court + Vector3(rng.randf_range(-5.0, 5.0), 0, rng.randf_range(-10.0, 10.0)), rng.randf() * TAU])
	for k in 14:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var z := rng.randf_range(SOUTH + 10.0, -10.0)
		at.append([Vector3(side * (ROAD_HALF + WALK * 0.6), 0, z), PI * 0.5 * side])
	v.people(at, 31)

# ------------------------------------------------------------------------------------------------ ENTER
static func use(v, id: String) -> bool:
	match id:
		"store":
			var s: Array = SNACKS[int(v.data.get("store", 0)) % SNACKS.size()]
			v.data["store"] = int(v.data.get("store", 0)) + 1
			if v.pay(int(s[1]), String(s[0])):
				v.controls.toast("Clerk: \"%s. Anything else?\"" % String(s[0]))
			return true
		"hoops":
			var h: Array = v.data.get("hoops", [0, 0])
			h[1] += 1
			var made := randf() < 0.45
			if made:
				h[0] += 1
			v.data["hoops"] = h
			v.controls.toast(("Swish. " if made else "Off the bent rim. ") + "%d of %d" % [h[0], h[1]])
			return true
		"barrel":
			v.controls.toast("\"Cold one tonight. You ain't from round here, huh?\"")
			return true
	return false
