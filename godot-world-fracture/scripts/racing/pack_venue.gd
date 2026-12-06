extends Node3D
## A Track Pack 01 venue (the owner's eight tracks, Nov 11): builds one of their 12–86 km laps as a place to race —
## the sky and light of its region, the road laid along their centre line in 400 m pieces that draw only near the car
## (asphalt, shoulders, edge lines, a dashed centre; kerbs on the Grand Prix, a buoy lane on the water), pillars under
## the raised highways, scenery scattered along it by environment (neon towers and street lights in Neon City, stands and
## blocks round the Grand Prix, dunes and rocks on the Glass Flats, pines and drifts at Frostveil, palms and the sea on the
## coast, islands round the hover lane), the owner's 12 checkpoints as arches, and a ground that follows the car.
## race_view.gd hosts it (track.pack()); `follow(p)` each frame. Nothing here collides: off the road, the car slows.

const Track := preload("res://scripts/racing/track.gd")
const Flora := preload("res://scripts/region_flora.gd")
const SeriesDress := preload("res://scripts/racing/series_dress.gd")
const RoadKit := preload("res://scripts/world/road_kit.gd")
const GroundKit := preload("res://scripts/world/ground_kit.gd")
## per environment: the photographed sky (GroundKit.sky, Poly Haven), its light, and the ground's look (GroundKit.LOOKS)
## — the owner's reference pictures (Dec 6): real skies and real ground instead of colour gradients and flat colour
const WORLD := {
	"city": ["kloppenheim_02_puresky", 0.6, ""], "highway-night": ["kloppenheim_02_puresky", 0.6, ""],
	"circuit": ["kloofendal_38d_partly_cloudy_puresky", 1.0, "meadow"], "highway": ["qwantani_sunset_puresky", 1.0, "dry"],
	"desert": ["syferfontein_18d_clear_puresky", 1.0, "dry"], "snow": ["snow_field_puresky", 1.0, "snow"],
	"coast": ["kloofendal_48d_partly_cloudy_puresky", 1.0, "beach"], "forest": ["kloofendal_misty_morning_puresky", 1.0, "forest"],
	"mountain": ["qwantani_late_afternoon_puresky", 1.0, "grass"], "volcano": ["industrial_sunset_puresky", 0.9, "lava"],
	"fracture": ["qwantani_dusk_2_puresky", 0.8, "rock"], "water": ["qwantani_sunset_puresky", 1.0, ""],
}
## the Poly Haven rock scans each land scatters (models/ph, ~3k triangles)
const ROCKS := { "desert": ["namaqualand_boulder_02", "namaqualand_boulder_05"], "mountain": ["boulder_01", "rock_moss_set_01", "namaqualand_boulder_05"],
	"snow": ["boulder_01", "namaqualand_boulder_02"], "forest": ["rock_moss_set_01", "boulder_01"], "circuit": ["boulder_01"],
	"highway": ["namaqualand_boulder_02"], "coast": ["coast_rocks_05"] }
## the road kit's style per environment (road_kit.gd; owner, Dec 6: roads as clean as NFS / GTA / Forza / Midnight Club);
## the desert rally keeps its packed-sand road and the water lane its buoys
const ROAD_STYLE := { "city": "city", "highway-night": "highway", "highway": "highway", "circuit": "circuit", "coast": "coast",
	"mountain": "mountain", "forest": "coast", "snow": "mountain", "volcano": "dirt", "fracture": "circuit", "desert": "dirt" }
const Phone := preload("res://scripts/phone.gd")
const CHUNK := 400.0
const SAMPLE := 8.0
const DRAW := 1800.0

## per environment: sky top / horizon, sun colour / energy / pitch, fog colour / density, ground, shoulder, night
const ENVS := {
	"city": { "top": Color(0.02, 0.01, 0.06), "horizon": Color(0.2, 0.06, 0.25), "sun": Color(0.55, 0.6, 1.0), "sun_e": 0.35, "pitch": -50.0,
		"fog": Color(0.3, 0.1, 0.38), "fog_d": 0.0022, "ground": Color(0.07, 0.07, 0.09), "shoulder": Color(0.16, 0.15, 0.18), "night": true },
	"highway-night": { "top": Color(0.02, 0.02, 0.07), "horizon": Color(0.25, 0.1, 0.3), "sun": Color(0.55, 0.6, 1.0), "sun_e": 0.35, "pitch": -45.0,
		"fog": Color(0.22, 0.1, 0.3), "fog_d": 0.0015, "ground": Color(0.06, 0.07, 0.08), "shoulder": Color(0.2, 0.2, 0.22), "night": true },
	"circuit": { "top": Color(0.2, 0.42, 0.75), "horizon": Color(0.78, 0.8, 0.82), "sun": Color(1.0, 0.95, 0.85), "sun_e": 2.2, "pitch": -55.0,
		"fog": Color(0.75, 0.8, 0.85), "fog_d": 0.0004, "ground": Color(0.16, 0.28, 0.12), "shoulder": Color(0.55, 0.53, 0.5), "night": false },
	"highway": { "top": Color(0.25, 0.3, 0.55), "horizon": Color(1.0, 0.6, 0.35), "sun": Color(1.0, 0.7, 0.45), "sun_e": 1.8, "pitch": -14.0,
		"fog": Color(0.85, 0.6, 0.45), "fog_d": 0.0006, "ground": Color(0.42, 0.38, 0.22), "shoulder": Color(0.5, 0.47, 0.4), "night": false },
	"desert": { "top": Color(0.3, 0.5, 0.8), "horizon": Color(0.95, 0.82, 0.6), "sun": Color(1.0, 0.9, 0.75), "sun_e": 1.6, "pitch": -45.0,
		"fog": Color(0.95, 0.82, 0.62), "fog_d": 0.0005, "ground": Color(0.66, 0.5, 0.3), "shoulder": Color(0.72, 0.58, 0.38), "night": false },
	"snow": { "top": Color(0.5, 0.6, 0.72), "horizon": Color(0.85, 0.88, 0.92), "sun": Color(0.9, 0.93, 1.0), "sun_e": 1.0, "pitch": -30.0,
		"fog": Color(0.85, 0.88, 0.93), "fog_d": 0.0012, "ground": Color(0.78, 0.81, 0.86), "shoulder": Color(0.75, 0.78, 0.82), "night": false },
	"coast": { "top": Color(0.15, 0.45, 0.85), "horizon": Color(0.75, 0.88, 0.95), "sun": Color(1.0, 0.95, 0.85), "sun_e": 2.3, "pitch": -50.0,
		"fog": Color(0.75, 0.88, 0.95), "fog_d": 0.0004, "ground": Color(0.86, 0.78, 0.58), "shoulder": Color(0.8, 0.74, 0.58), "night": false },
	"forest": { "top": Color(0.3, 0.5, 0.75), "horizon": Color(0.75, 0.85, 0.75), "sun": Color(1.0, 0.95, 0.8), "sun_e": 1.6, "pitch": -40.0,
		"fog": Color(0.6, 0.72, 0.6), "fog_d": 0.0011, "ground": Color(0.16, 0.3, 0.12), "shoulder": Color(0.35, 0.3, 0.22), "night": false },
	"volcano": { "top": Color(0.12, 0.05, 0.05), "horizon": Color(0.85, 0.3, 0.1), "sun": Color(1.0, 0.55, 0.3), "sun_e": 1.2, "pitch": -18.0,
		"fog": Color(0.35, 0.15, 0.1), "fog_d": 0.0012, "ground": Color(0.09, 0.08, 0.08), "shoulder": Color(0.2, 0.17, 0.16), "night": false },
	"fracture": { "top": Color(0.08, 0.02, 0.16), "horizon": Color(0.55, 0.2, 0.75), "sun": Color(0.75, 0.55, 1.0), "sun_e": 0.8, "pitch": -35.0,
		"fog": Color(0.35, 0.15, 0.5), "fog_d": 0.0010, "ground": Color(0.12, 0.09, 0.16), "shoulder": Color(0.22, 0.16, 0.28), "night": true },
	# Ember Peaks at golden hour (the street championship's Mountain King): warm rock, pines, a long view down
	"mountain": { "top": Color(0.22, 0.32, 0.52), "horizon": Color(0.98, 0.66, 0.42), "sun": Color(1.0, 0.78, 0.55), "sun_e": 1.9, "pitch": -22.0,
		"fog": Color(0.78, 0.62, 0.5), "fog_d": 0.0007, "ground": Color(0.34, 0.29, 0.23), "shoulder": Color(0.4, 0.36, 0.3), "night": false },
	"water": { "top": Color(0.3, 0.3, 0.6), "horizon": Color(1.0, 0.55, 0.4), "sun": Color(1.0, 0.65, 0.45), "sun_e": 1.8, "pitch": -12.0,
		"fog": Color(0.9, 0.6, 0.5), "fog_d": 0.0005, "ground": Color(0.05, 0.25, 0.38), "shoulder": Color(0.05, 0.25, 0.38), "night": false },
}

var track: Track
var env_id := "circuit"
var ground: MeshInstance3D
var sea: MeshInstance3D
var _rng := RandomNumberGenerator.new()
## pieces built (for tests): road chunks, scenery multimeshes, checkpoint arches
var chunks := 0
var scenery := 0
var arches := 0

func build(t: Track) -> void:
	track = t
	env_id = String(t.def.get("env", "circuit"))
	_rng.seed = hash(t.id)
	_environment()
	_samples()
	_ground()
	_road()
	_scenery()
	_grass()
	_checkpoints()
	# the street championship's tracks: what the design's route passes (tunnels, bridges, the pit lane...)
	if t.def.has("features"):
		dress = SeriesDress.new()
		add_child(dress)
		dress.build(self, t)

var dress: Node3D

func e() -> Dictionary:
	return ENVS.get(env_id, ENVS.circuit)

func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _glow(c: Color, energy := 3.0) -> StandardMaterial3D:
	var m := _mat(c, 0.4)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

# --------------------------------------------------------------------------------------------- sky and light
func _environment() -> void:
	var ev := e()
	var sun := DirectionalLight3D.new()
	sun.light_color = ev.sun
	sun.light_energy = float(ev.sun_e)
	sun.shadow_enabled = not bool(ev.night)
	sun.directional_shadow_max_distance = 120.0
	sun.rotation_degrees = Vector3(float(ev.pitch), 35, 0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = ev.top
	psm.sky_horizon_color = ev.horizon
	psm.ground_bottom_color = (ev.ground as Color).darkened(0.4)
	psm.ground_horizon_color = ev.horizon
	if bool(ev.night):
		psm.sun_angle_max = 0.0
	sky.sky_material = psm
	env.sky = sky
	var w: Array = WORLD.get(env_id, [])
	if not w.is_empty() and GroundKit.has_sky(String(w[0])):
		env.sky = GroundKit.sky(String(w[0]), float(w[1]))
		# the photographed sky lights the scene as well: the sun and the ambient come down to match it, the sun's
		# colour moves toward white (a tinted sun on top of a real sky turned the mountain gold and the coast white)
		if not bool(ev.night):
			sun.light_energy = float(ev.sun_e) * 0.6
			sun.light_color = (ev.sun as Color).lerp(Color(1, 0.97, 0.92), 0.5)
			env.ambient_light_energy = 0.55
			env.tonemap_exposure = 0.92
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.4 if bool(ev.night) else 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = ev.fog
	env.fog_density = float(ev.fog_d)
	if bool(ev.night):
		env.glow_enabled = true
		env.glow_intensity = 0.8
		env.glow_bloom = 0.05
	_desktop_look(env, sun)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

## on a computer (the desktop renderer, Forward+) the effects the phone renderer can't draw (owner, Dec 6: "game still
## doesnt look nothing like reference images"): screen-space reflections (the wet night roads mirror the neon and the
## lamps), ambient occlusion and indirect light in the corners, volumetric fog for the haze and light shafts, softer
## longer shadows, a filmic grade. The phone renderer ignores them, so phones are unchanged.
func _desktop_look(env: Environment, sun: DirectionalLight3D) -> void:
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	var night := bool(e().night)
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 3.0
	env.ssr_depth_tolerance = 0.3
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.4
	env.ssil_enabled = true
	env.ssil_radius = 6.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012 if night else 0.006
	env.volumetric_fog_albedo = (e().fog as Color)
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 320.0
	env.fog_enabled = false     # the volumetric fog takes over the haze
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05 if night else 1.0
	env.glow_enabled = true
	env.glow_intensity = 1.0 if night else 0.35
	env.glow_bloom = 0.08 if night else 0.02
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 400.0
	sun.light_volumetric_fog_energy = 1.5

# --------------------------------------------------------------------------------------------- the ground
## a wide plane under the car, moved with it (the lap is 12–86 km across; one plane that big loses depth precision)
func _ground() -> void:
	ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5000, 5000)
	ground.mesh = pm
	var gm: Material = _mat(e().ground, 0.95)
	var look: String = String(WORLD.get(env_id, ["", 1.0, ""])[2])
	if look != "" and GroundKit.has(look):
		gm = GroundKit.material(look)
	if env_id == "water":
		gm = _mat(Color(0.03, 0.16, 0.25), 0.15, 0.1)
	ground.material_override = gm
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	if env_id == "mountain":
		# the mountain's own ground is series_dress.gd's terrain, cut to the road; the plane would sit far below it
		ground.visible = false
	if env_id == "coast":
		# the sea beside the coast road: the land is the shore strip laid along the road (in _road), the plane is water
		gm = _mat(Color(0.03, 0.17, 0.26), 0.15, 0.1)
		ground.material_override = gm
	follow(track.at(0.0))

var _base := INF
func _base_y() -> float:
	if _base == INF:
		for p in track.pts:
			_base = minf(_base, p.y)
	return _base

## the road sampled every SAMPLE metres once: centres and right-hand side vectors (the strips read these)
var _c := PackedVector3Array()
var _s := PackedVector3Array()

func _samples() -> void:
	var n := int(ceil(track.length / SAMPLE)) + 1
	_c.resize(n)
	_s.resize(n)
	for k in n:
		var d := minf(k * SAMPLE, track.length)
		_c[k] = track.at(d)
		_s[k] = _side(d)

func _at_k(d: float) -> int:
	return clampi(int(round(d / SAMPLE)), 0, _c.size() - 1)

func follow(p: Vector3) -> void:
	var y := _base_y() - 0.35 if env_id != "snow" else track.height_at(p) - 0.45
	if env_id == "coast" or env_id == "water":
		y = 0.0 if env_id == "coast" else -0.2
	ground.position = Vector3(snappedf(p.x, 50.0), y, snappedf(p.z, 50.0))

# --------------------------------------------------------------------------------------------- the road
func _road() -> void:
	var w := track.width * 0.5
	var asphalt := _mat(Color(0.1, 0.1, 0.11) if env_id != "desert" else Color(0.62, 0.5, 0.33), 0.9)
	if env_id == "snow":
		asphalt = _mat(Color(0.2, 0.21, 0.23), 0.6)
	if env_id == "fracture":
		asphalt = _mat(Color(0.07, 0.06, 0.09), 0.5)
	var shoulder := _mat(e().shoulder, 0.95)
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.6)
	var kerb_r := _mat(Color(0.8, 0.12, 0.1), 0.6)
	var land: Material = GroundKit.material("beach") if GroundKit.has("beach") else _mat(Color(0.86, 0.78, 0.58), 0.95)
	var pillar := _mat(Color(0.45, 0.45, 0.48), 0.8)
	var base := _base_y()
	kit = road_material()
	owner_road = owner_road_material()
	var d0 := 0.0
	while d0 < track.length:
		var d1 := minf(d0 + CHUNK, track.length)
		var node := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		var mid := track.at((d0 + d1) * 0.5)
		node.position = Vector3(mid.x, 0, mid.z)
		if env_id != "water" and owner_road:
			pass   # the owner's PathRoadBuilder lays the whole lap below
		elif env_id != "water" and kit:
			# one strip, shoulder to shoulder, in the kit's surface (its paint is drawn in the shader)
			_strip(mesh, d0, d1, -w - 3.0, w + 3.0, 0.03, kit, mid, false, 0.0, Callable(), true)
		elif env_id != "water":
			_strip(mesh, d0, d1, -w, w, 0.03, asphalt, mid)
			_strip(mesh, d0, d1, w, w + 3.0, 0.0, shoulder, mid)
			_strip(mesh, d0, d1, -w - 3.0, -w, 0.0, shoulder, mid)
			_strip(mesh, d0, d1, w - 0.6, w - 0.35, 0.05, paint, mid)
			_strip(mesh, d0, d1, -w + 0.35, -w + 0.6, 0.05, paint, mid)
			_strip(mesh, d0, d1, -0.12, 0.12, 0.05, paint, mid, true)
		if env_id != "water":
			if env_id == "circuit" and not owner_road:
				_strip(mesh, d0, d1, w, w + 1.2, 0.06, kerb_r, mid, true)
				_strip(mesh, d0, d1, -w - 1.2, -w, 0.06, kerb_r, mid, true)
			if env_id == "coast":
				# (no land under the ocean bridge)
				var dry := func(d: float) -> bool: return not _over_water(d)
				_strip(mesh, d0, d1, w + 3.0, w + 90.0, -0.05, land, mid, false, -2.5, dry)
				_strip(mesh, d0, d1, -w - 90.0, -w - 3.0, -0.05, land, mid, false, -2.5, dry)
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = DRAW
		node.visibility_range_end_margin = 100.0
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if mesh.get_surface_count() > 0:
			add_child(node)
			chunks += 1
		# the raised highway stands on pillars
		var d := d0
		while d < d1:
			var c := track.at(d)
			if c.y - base > 2.5 and env_id != "snow" and env_id != "mountain" and not _covered(d):
				for s: float in [-1.0, 1.0]:
					var side := _side(d)
					var mi := MeshInstance3D.new()
					var bm := BoxMesh.new()
					bm.size = Vector3(1.2, c.y - base, 1.2)
					mi.mesh = bm
					mi.material_override = pillar
					mi.position = c + side * s * (w - 1.5) - Vector3(0, (c.y - base) * 0.5 + 0.2, 0)
					mi.visibility_range_end = DRAW * 0.6
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(mi)
			d += 60.0
		d0 = d1
	if owner_road:
		_owner_road()
	if env_id == "water":
		_buoys()
	_road_dress()

## the owner's road builder (scripts/world/path_road_builder.gd, Dec 6 17:07 + 17:20, as given) laying the lap: a Path3D
## through the track's centre line, his deck in his road shader (UV.y in metres: tile_length_meters 1), his concrete curbs
## in his building grime shader, his gravel shoulders. Race venues don't collide (the race reads the track), so his
## collision rebuild is off here.
var road_builder: Node3D
func _owner_road() -> void:
	var path: Path3D = preload("res://scripts/world/path_road_builder.gd").new()
	var c := Curve3D.new()
	c.bake_interval = 1.0
	var d := 0.0
	while d < track.length:
		c.add_point(track.at(d) + Vector3(0, 0.03, 0))
		d += SAMPLE
	c.add_point(track.at(track.length if track.open() else 0.0) + Vector3(0, 0.03, 0))
	path.curve = c
	var mi := MeshInstance3D.new()
	mi.name = "OwnerRoad"
	path.add_child(mi)
	add_child(path)
	path.set("target_mesh_instance", mi)
	path.set("road_material", owner_road)
	path.set("curb_material", SeriesDress.grime_material("concrete"))
	path.set("shoulder_material", _gravel())
	path.set("road_width", track.width)
	path.set("step_length", 1.5)
	path.set("tile_length_meters", 1.0)
	path.set("shoulder_width", 3.0)
	path.set("auto_rebuild_collision", false)
	path.call("build_road_mesh")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road_builder = path

func _gravel() -> Material:
	var m := StandardMaterial3D.new()
	var base := "res://textures/pbr/gravel_road"
	if ResourceLoader.exists(base + "_diff.jpg"):
		m.albedo_texture = load(base + "_diff.jpg")
		if ResourceLoader.exists(base + "_nor.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(base + "_nor.jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.4
	else:
		m.albedo_color = e().shoulder
	m.roughness = 0.95
	return m

func _side(d: float) -> Vector3:
	var f := track.dir_at(d)
	return Vector3(f.z, 0, -f.x)

var kit: Material
var owner_road: Material
## tests: -1 the renderer decides; 0 build the phone's look, 1 the computer's
static var force_look := -1
static func desktop() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus" if force_look < 0 else force_look == 1

## the owner's road shader (shaders/road_asphalt_markings.gdshader, Dec 6 17:07) on computers for the daylight tracks: real
## asphalt grain (the Poly Haven asphalt normal), roughness that varies between the matte aggregate and the polished wheel
## tracks, worn markings (his UV.x spans the road, UV.y is metres). Night tracks keep the kit's wet neon road; dirt keeps
## its ruts.
func owner_road_material() -> Material:
	if not desktop() or bool(e().night):
		return null
	if not String(ROAD_STYLE.get(env_id, "")) in ["highway", "circuit", "coast", "mountain"]:
		return null
	var nor := "res://textures/pbr/asphalt_02_nor.jpg"
	if not ResourceLoader.exists(nor):
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/road_asphalt_markings.gdshader")
	m.set_shader_parameter("asphalt_normal_tex", load(nor))
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = fn
	m.set_shader_parameter("wear_noise_tex", nt)
	# his parameters, tuned on the Mac shots: a mid-grey aggregate (0.14 read as black plastic), the grain ~1.5 m along
	# (his UV.x fixes it at two tiles across), a deeper normal
	m.set_shader_parameter("length_tile", 0.17)
	m.set_shader_parameter("noise_scale", 0.5)
	m.set_shader_parameter("asphalt_base_color", Color(0.23, 0.23, 0.24))
	m.set_shader_parameter("worn_track_color", Color(0.17, 0.17, 0.18))
	m.set_shader_parameter("normal_strength", 1.6)
	return m

## the road kit's surface for this track (null for the desert's sand and the water lane): its style by environment, lanes
## to the width (a lane is ~3.6 m), wet at night, a lighter grey on the snow
func road_material() -> Material:
	if not ROAD_STYLE.has(env_id):
		return null
	var style: String = ROAD_STYLE[env_id]
	var hw := track.width * 0.5
	var lanes: int = maxi(1, int(round(hw / 3.6))) if style != "highway" else maxi(2, int(round(track.width / 4.2)))
	var opts := { "half_width": hw, "lanes": lanes, "wet": 0.55 if bool(e().night) else 0.0, "seed": float(hash(track.id) % 97), "night": bool(e().night) }
	if style == "dirt":
		opts.lanes = 1
		opts.half_width = minf(hw, 4.5)   # one rutted track down the middle; the rest of the width is loose verge
		if env_id == "volcano":
			opts.tint = Color(0.45, 0.4, 0.4)
	if env_id == "snow":
		opts.tint = Color(1.35, 1.38, 1.45)
	if env_id == "fracture":
		opts.tint = Color(0.8, 0.7, 1.0)
	return RoadKit.material(style, opts)

## the kit's dressing: reflective studs on the lane lines at night, and green sign gantries over the highways every
## ~1.8 km with the region's destinations
func _road_dress() -> void:
	if kit == null:
		return
	var style: String = ROAD_STYLE[env_id]
	if style == "dirt":
		return
	var night := bool(e().night)
	var hw := track.width * 0.5
	if night or style == "highway":
		var lanes := int((kit as ShaderMaterial).get_shader_parameter("lanes"))
		var offs: Array = [-(hw - 0.4), hw - 0.4]
		if style == "highway":
			for k in range(1, lanes):
				offs.append(-hw + k * track.width / lanes)
		else:
			for k in range(1, lanes):
				offs.append(k * hw / lanes)
				offs.append(-k * hw / lanes)
			offs.append(0.0)
		var groups := {}
		var d := 0.0
		while d < track.length:
			var c := track.at(d)
			var sd := _side(d)
			var f := track.dir_at(d)
			var key := int(d / CHUNK)
			if not groups.has(key):
				groups[key] = [[], []]
			for o: float in offs:
				(groups[key][0] as Array).append(c + sd * o)
				(groups[key][1] as Array).append(f)
			d += 12.0
		for key in groups:
			var mi := RoadKit.studs(groups[key][0], groups[key][1], night)
			add_child(mi)
			studs += 1
	if style == "highway":
		var places := ["NEON CITY", "NEXUS CITY", "AIRPORT", "HARBOR", "EXPRESSWAY 9", "DOWNTOWN", "COAST HWY", "SOLARA"]
		var d := 900.0
		var i := hash(track.id) % places.size()
		while d < track.length - 200.0:
			var f := track.dir_at(d)
			f = Vector3(f.x, 0, f.z).normalized()
			var sd := Vector3(f.z, 0, -f.x)
			var t := Transform3D(Basis(sd, Vector3.UP, f), track.at(d))
			var a: String = places[i % places.size()]
			var b: String = places[(i + 3) % places.size()]
			add_child(RoadKit.gantry(t, track.width, [[a, "%d km" % (2 + (i * 3) % 9)], [b + "  EXIT %d" % (10 + i), "%d km" % (4 + (i * 5) % 12)]], night))
			gantries += 1
			i += 1
			d += 1800.0

var studs := 0
var gantries := 0

## the street championship's stretches (track.gd `feature_ranges`): over water (a bridge, the flood channel), or where
## the road is held up by something of its own (a bridge's piers, a garage's floors) rather than plain pillars
func _over_water(d: float) -> bool:
	return track.in_feature(d, ["bridge"]) and env_id == "coast"

func _covered(d: float) -> bool:
	return track.in_feature(d, ["garage", "bridge", "interchange"])

## the ground's height at a point near the road: the road's own height beside it, rising away from it (the mountain's
## slopes); elsewhere the flat base
func terrain_y(p: Vector3) -> float:
	if env_id != "mountain":
		return _base_y()
	return SeriesDress.terrain_y(track, p)

## a ribbon from `a` to `b` metres across the road (right positive), `dy` above it, between d0 and d1, relative to `org`;
## `dashed` leaves every other 8 m piece out; `drop` lowers the outer edge (a shore falling to the sea)
func _strip(mesh: ArrayMesh, d0: float, d1: float, a: float, b: float, dy: float, mat: Material, org: Vector3, dashed := false, drop := 0.0, keep := Callable(), road_uv := false, unit_hw := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := d0
	var k := int(d0 / SAMPLE)
	var any := false
	while d < d1 - 0.01:
		var dn := minf(d + SAMPLE, d1)
		if (not dashed or k % 2 == 0) and (not keep.is_valid() or keep.call(d)):
			var k0 := _at_k(d)
			# (a sprint's road ends; only a lap's last piece joins its first)
			var k1 := _at_k(dn) if (dn < track.length - 0.01 or track.open()) else 0
			var c0 := _c[k0]
			var c1 := _c[k1] if k1 != 0 else track.at(0.0)
			var s0 := _s[k0]
			var s1 := _s[k1]
			var off := Vector3(org.x, 0, org.z)
			var ya := dy + (drop if absf(a) > absf(b) else 0.0)
			var yb := dy + (drop if absf(b) > absf(a) else 0.0)
			var p00 := c0 + s0 * a + Vector3(0, ya, 0) - off
			var p01 := c0 + s0 * b + Vector3(0, yb, 0) - off
			var p10 := c1 + s1 * a + Vector3(0, ya, 0) - off
			var p11 := c1 + s1 * b + Vector3(0, yb, 0) - off
			st.set_normal(Vector3.UP)
			# the road kit's UV: metres across from the centre line, metres along
			var ua := a if unit_hw <= 0.0 else (a + unit_hw) / (2.0 * unit_hw)
			var ub := b if unit_hw <= 0.0 else (b + unit_hw) / (2.0 * unit_hw)
			var uvs := [Vector2(ua, d), Vector2(ub, d), Vector2(ua, dn), Vector2(ub, d), Vector2(ub, dn), Vector2(ua, dn)]
			var vs := [p00, p01, p10, p01, p11, p10]
			for q in 6:
				var v: Vector3 = vs[q]
				st.set_uv(uvs[q] if road_uv else Vector2(v.x, v.z) * 0.1)
				st.add_vertex(v)
			any = true
		d = dn
		k += 1
	if any:
		if unit_hw > 0.0:
			st.generate_tangents()
		if mat is BaseMaterial3D:
			(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		st.commit(mesh)

## the hover lane: orange buoys both sides every 40 m (one multimesh per 2 km)
func _buoys() -> void:
	var mat := _glow(Color(1.0, 0.5, 0.1), 1.2)
	var sm := SphereMesh.new()
	sm.radius = 0.7
	sm.height = 1.2
	sm.material = mat
	var xf: Array = []
	var d := 0.0
	while d < track.length:
		var c := track.at(d)
		for s: float in [-1.0, 1.0]:
			xf.append(Transform3D(Basis(), c + _side(d) * s * (track.width * 0.5 + 1.0) + Vector3(0, 0.2, 0)))
		d += 40.0
	_multi(sm, xf, 2000.0)

# --------------------------------------------------------------------------------------------- scenery
func _scenery() -> void:
	match env_id:
		"city":
			_scatter(_tower_mesh(), 45.0, 22.0, 70.0, Vector3(14, 28, 14), Vector3(26, 90, 26))
			_scatter(_lamp_mesh(Color(1.0, 0.25, 0.7)), 40.0, track.width * 0.5 + 2.5, track.width * 0.5 + 2.6, Vector3.ONE, Vector3.ONE)
		"highway-night":
			_scatter(_lamp_mesh(Color(0.3, 0.85, 1.0)), 50.0, track.width * 0.5 + 1.5, track.width * 0.5 + 1.6, Vector3.ONE, Vector3.ONE, true)
			_scatter(_tower_mesh(), 140.0, 90.0, 260.0, Vector3(20, 40, 20), Vector3(40, 140, 40))
		"circuit":
			# the Grand Prix runs through Nexus City: the Meshy Nexus buildings (their 7k-triangle LODs in the full
			# models' textures) and the forest's leaf-card trees, where it had grey boxes and green cones (owner's look
			# review, Nov 24); the primitives stay as the fallback when a model is missing
			_scatter(_stand_mesh(), 600.0, track.width * 0.5 + 14.0, track.width * 0.5 + 15.0, Vector3.ONE, Vector3.ONE)
			var built := 0
			var spread: float = {"low": 2.0, "medium": 1.4}.get(Phone.tier(), 1.0)   # phones: fewer blocks (8k triangles each)
			# and nearer: at the full 1.8 km a phone still drew ~1.4M triangles of city (Nov 29 measure)
			var city_reach: float = {"low": 650.0, "medium": 900.0}.get(Phone.tier(), 0.0)
			# the realistic modern city's buildings (Nov 28), their real heights in metres
			for b in [["city-brick-corner", 19.0, 24.0], ["city-limestone-mid", 26.0, 32.0], ["city-glass-shops", 16.0, 20.0], ["city-artdeco", 38.0, 48.0], ["city-hq-glass", 32.0, 42.0], ["city-res-tower", 50.0, 66.0], ["city-hotel-tower", 55.0, 80.0], ["city-glass-tower", 70.0, 95.0]]:
				var m := _model("res://models/buildings/%s" % b[0])
				if m:
					_scatter(m, (520.0 if float(b[2]) > 60.0 else 300.0) * spread, 100.0, 210.0, Vector3.ONE * float(b[1]), Vector3.ONE * float(b[2]), false, true, 400.0, city_reach)
					built += 1
			if built == 0:
				_scatter(_block_mesh(Color(0.75, 0.76, 0.8)), 70.0, 60.0, 160.0, Vector3(16, 14, 16), Vector3(34, 60, 34))
			var trees := 0
			for k in ["broadleaf", "birch", "conifer"]:
				var c := _cards(k)
				if c:
					_scatter(c, 75.0, track.width * 0.5 + 16.0, 60.0, Vector3.ONE * 9.0, Vector3.ONE * 15.0, false, true)
					trees += 1
			if trees == 0:
				_scatter(_tree_mesh(Color(0.22, 0.45, 0.2)), 30.0, track.width * 0.5 + 18.0, 55.0, Vector3(0.8, 0.8, 0.8), Vector3(1.4, 1.6, 1.4))
		"highway":
			_scatter(_lamp_mesh(Color(1.0, 0.8, 0.5)), 60.0, track.width * 0.5 + 1.5, track.width * 0.5 + 1.6, Vector3.ONE, Vector3.ONE, true)
			_trees("broadleaf", 35.0, track.width * 0.5 + 12.0, 120.0, 9.0, 15.0)
			_scatter(_block_mesh(Color(0.7, 0.62, 0.55)), 300.0, 80.0, 300.0, Vector3(20, 10, 20), Vector3(40, 50, 40))
		"desert":
			_scatter(_dune_mesh(), 60.0, 40.0, 260.0, Vector3(30, 6, 18), Vector3(80, 22, 50))
			_scatter(_rock_mesh(Color(0.6, 0.4, 0.28)), 45.0, track.width * 0.5 + 6.0, 90.0, Vector3(1.5, 1.5, 1.5), Vector3(6, 6, 6), false, true)
			_scatter(_rock_mesh(Color(0.6, 0.4, 0.28)), 80.0, track.width * 0.5 + 10.0, 140.0, Vector3(2, 2, 2), Vector3(8, 8, 8), false, true)
			_scatter(_cactus_mesh(), 70.0, track.width * 0.5 + 8.0, 60.0, Vector3(0.8, 0.8, 0.8), Vector3(1.3, 1.5, 1.3))
		"mountain":
			_trees("conifer", 7.0, track.width * 0.5 + 5.0, 120.0, 11.0, 22.0)
			_trees("conifer", 16.0, track.width * 0.5 + 40.0, 260.0, 14.0, 26.0)
			_scatter(_rock_mesh(Color(0.42, 0.36, 0.3)), 45.0, track.width * 0.5 + 6.0, 120.0, Vector3(2, 2, 2), Vector3(7, 7, 7), false, true)
			_scatter(_rock_mesh(Color(0.42, 0.36, 0.3)), 70.0, track.width * 0.5 + 9.0, 160.0, Vector3(1.5, 1.5, 1.5), Vector3(5, 5, 5), false, true)
			# outcrops on the slopes: the scanned mountainside and cliff, house-sized
			for o in (["mountainside", "namaqualand_cliff_01"] if _flora_ok() else []):
				var om := GroundKit.rock(o, 1.0)
				if om:
					_scatter(om, 260.0, 70.0, 320.0, Vector3.ONE * 14.0, Vector3.ONE * 32.0, false, true)
		"snow":
			_trees("conifer", 18.0, track.width * 0.5 + 6.0, 110.0, 9.0, 17.0)
			_scatter(_rock_mesh(Color(0.45, 0.47, 0.52)), 60.0, track.width * 0.5 + 10.0, 140.0, Vector3(2, 2, 2), Vector3(8, 8, 8), false, true)
			_scatter(_dune_mesh(Color(0.95, 0.96, 1.0)), 90.0, track.width * 0.5 + 4.0, 30.0, Vector3(8, 1.5, 4), Vector3(18, 3, 8))
		"coast":
			var palm: Mesh = Flora.glb_mesh("res://models/foliage/palm-a.glb", 1.0) if _flora_ok() else null
			if palm:
				_scatter(palm, 30.0, track.width * 0.5 + 6.0, 40.0, Vector3.ONE * 8.0, Vector3.ONE * 13.0, false, true, 300.0, 600.0)
			else:
				_scatter(_palm_mesh(), 35.0, track.width * 0.5 + 6.0, 40.0, Vector3(0.9, 0.9, 0.9), Vector3(1.2, 1.5, 1.2))
			# rocks in the surf past the land (the owner's coast pictures: dark boulders in the shallows)
			_scatter(_rock_mesh(Color(0.3, 0.3, 0.3)), 50.0, track.width * 0.5 + 92.0, track.width * 0.5 + 130.0, Vector3.ONE * 3.0, Vector3.ONE * 9.0, false, true)
			# the beachfront (the owner's art-deco beachfront and boardwalk pictures): the realistic city's deco, limestone and
			# apartment buildings set back from the road; the pastel blocks only when the models are missing
			var front := 0
			for b in [["city-artdeco", 22.0, 34.0], ["city-limestone-mid", 18.0, 26.0], ["city-res-tower", 30.0, 48.0]]:
				var bm: Mesh = _model("res://models/buildings/%s" % b[0]) if _flora_ok() else null
				if bm:
					_scatter(bm, 260.0, 55.0, 85.0, Vector3.ONE * float(b[1]), Vector3.ONE * float(b[2]), false, true, 400.0, 1200.0)
					front += 1
			if front == 0:
				_scatter(_block_mesh(Color(0.95, 0.85, 0.75)), 140.0, 50.0, 85.0, Vector3(12, 8, 12), Vector3(26, 24, 26))
		"forest":
			# Eldergrove: old broadleaf trees and pines close on both sides, mossy boulders, the odd giant
			_trees("broadleaf", 11.0, track.width * 0.5 + 4.0, 90.0, 12.0, 22.0)
			_trees("conifer", 16.0, track.width * 0.5 + 6.0, 120.0, 14.0, 24.0)
			_scatter(_rock_mesh(Color(0.3, 0.38, 0.25)), 40.0, track.width * 0.5 + 3.0, 60.0, Vector3(1.5, 1.5, 1.5), Vector3(5, 5, 5), false, true)
			_scatter(_tree_mesh(Color(0.12, 0.32, 0.12)), 260.0, 50.0, 200.0, Vector3(4, 5, 4), Vector3(6, 8, 6))
		"volcano":
			# Obsidian Reach: black basalt, lava running in channels beside the road, cones smoking on the skyline
			_scatter(_rock_mesh(Color(0.08, 0.07, 0.07)), 30.0, track.width * 0.5 + 4.0, 100.0, Vector3(3, 2, 3), Vector3(12, 8, 12))
			_scatter(_lava_mesh(), 70.0, track.width * 0.5 + 10.0, 60.0, Vector3(6, 1, 30), Vector3(12, 1, 70))
			_scatter(_cone_mesh(), 900.0, 300.0, 900.0, Vector3(250, 160, 250), Vector3(450, 320, 450))
		"fracture":
			# the Shattered Expanse: crystal shards out of the ground, rock islands floating over the road, glowing rifts
			_scatter(_crystal_mesh(), 22.0, track.width * 0.5 + 3.0, 80.0, Vector3(1, 1, 1), Vector3(2.5, 4.0, 2.5))
			_scatter(_floater_mesh(), 120.0, 20.0, 260.0, Vector3(20, 12, 20), Vector3(60, 30, 60))
			_scatter(_rock_mesh(Color(0.18, 0.14, 0.22)), 45.0, track.width * 0.5 + 5.0, 120.0, Vector3(3, 2, 3), Vector3(10, 8, 10))
		"water":
			_scatter(_dune_mesh(Color(0.35, 0.55, 0.3)), 400.0, 120.0, 600.0, Vector3(80, 18, 60), Vector3(220, 50, 160))
			_scatter(_palm_mesh(), 220.0, 60.0, 140.0, Vector3(1, 1, 1), Vector3(1.4, 1.6, 1.4))

## real grass blades round the car on the grassy lands, on computers (the desktop renderer; owner, Dec 6: "best graphics
## now"; the Mac shots showed bare smooth hills): scripts/vfx/grass_field.gd, kept off the road and the shoulders and off
## the steep rock faces. Phones keep the ground texture alone.
const GRASS := { "mountain": [Color(0.13, 0.16, 0.06), Color(0.56, 0.52, 0.26)], "circuit": [Color(0.1, 0.2, 0.06), Color(0.42, 0.56, 0.24)],
	"forest": [Color(0.08, 0.16, 0.05), Color(0.32, 0.46, 0.18)], "highway": [Color(0.2, 0.2, 0.08), Color(0.66, 0.58, 0.3)] }
var grass: Node
var _grow_cache := {}

func _grass() -> void:
	if not GRASS.has(env_id) or not desktop() or not _flora_ok():
		return
	var g := preload("res://scripts/vfx/grass_field.gd").new()
	add_child(g)
	grass = g
	var col: Array = GRASS[env_id]
	g.setup(_grass_here, func(x: float, z: float) -> float: return terrain_y(Vector3(x, 0.0, z)) if env_id == "mountain" else _base_y() - 0.35, col[0], col[1])

func _grass_here(x: float, z: float) -> bool:
	var k := Vector2i(int(floor(x * 0.5)), int(floor(z * 0.5)))
	if _grow_cache.has(k):
		return _grow_cache[k]
	var p := Vector3(x, 0.0, z)
	var ok := float(track.nearest(p)[1]) > track.width * 0.5 + 2.2
	if ok and env_id == "mountain":
		# not on the rock faces: the slope over a metre each way
		var h := terrain_y(p)
		var sx := absf(terrain_y(p + Vector3(1.0, 0, 0)) - h)
		var sz := absf(terrain_y(p + Vector3(0, 0, 1.0)) - h)
		ok = maxf(sx, sz) < 0.75
	if _grow_cache.size() > 200000:
		_grow_cache.clear()
	_grow_cache[k] = ok
	return ok

## `mesh` every ~`every` metres, both sides, between `near` and `far` from the centre, scaled between lo..hi;
## never on the road (a lap that comes back near itself would put a tower on the other leg)
## `uniform`: one scale on all three axes (a model keeps its proportions; the stretched ones read as boxes)
## `piece`: the multimesh block size (smaller blocks cull closer to what is in view)
## `draw_to`: how far the blocks stay drawn (0: the venue's DRAW)
func _scatter(mesh: Mesh, every: float, near: float, far: float, lo: Vector3, hi: Vector3, regular := false, uniform := false, piece := 2000.0, draw_to := 0.0) -> Array:
	var xf: Array = []
	var ext := mesh.get_aabb().size
	var d := _rng.randf() * every
	while d < track.length:
		var c := track.at(d)
		var side := _side(d)
		for s: float in [-1.0, 1.0]:
			var off := _rng.randf_range(near, far)
			var p := c + side * s * off
			var r := _rng.randf()
			var sc := Vector3(lerpf(lo.x, hi.x, r), lerpf(lo.y, hi.y, _rng.randf()), lerpf(lo.z, hi.z, r))
			if uniform:
				sc = Vector3.ONE * sc.x
			var reach := maxf(ext.x * sc.x, ext.z * sc.z) * 0.5 + track.width * 0.5 + 3.0
			if not regular and track.distance_to_road(p, reach + 1.0) < reach:
				continue
			if regular and track.distance_to_road(p, track.width) < track.width * 0.5 + 0.5:
				continue
			var y := c.y - 0.3 if env_id == "snow" else (c.y if regular else _base_y() - 0.3)
			if env_id == "mountain" and not regular:
				y = terrain_y(p) - 0.3
			if env_id == "coast":
				y = c.y - 0.3
				if off > track.width * 0.5 + 91.0:
					y = -1.2     # out in the surf
			# a lamp's arm (its +z) reaches over the road; anything else turns at random
			var yaw := atan2(-s * side.x, -s * side.z) if regular else _rng.randf() * TAU
			xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(sc), Vector3(p.x, y, p.z)))
		d += every * (1.0 if regular else _rng.randf_range(0.6, 1.4))
	if piece > 0.0:
		_multi(mesh, xf, piece, draw_to)
	return xf

## real trees (owner, Dec 6: the reference pictures' pine forests): the full Meshy tree (models/foliage/<kind>.glb,
## ~10k triangles) near the road out to the phone's tree-detail range, its leaf cards beyond (region_flora tree_lods),
## in 160 m blocks so the switch happens tree-block by tree-block; the cards alone when the full tree is missing
func _trees(kind: String, every: float, near: float, far: float, hmin: float, hmax: float) -> void:
	if not _flora_ok():
		_scatter(_pine_mesh(), every * 1.5, near, far, Vector3.ONE * 0.9, Vector3.ONE * 1.6)
		return
	var lods: Array = Flora.tree_lods(kind, 1.0)
	if lods.is_empty():
		var c := _cards(kind)
		if c:
			_scatter(c, every, near, far, Vector3.ONE * hmin, Vector3.ONE * hmax, false, true)
		return
	var xf := _scatter(lods[0][0], every, near, far, Vector3.ONE * hmin, Vector3.ONE * hmax, false, true, 0.0)
	var range_m: float = float(lods[0][1])
	_multi(lods[0][0], xf, 160.0, range_m, 0.0)
	_multi(lods[1][0], xf, 160.0, float(lods[1][1]), range_m)
	trees_full += xf.size()

var trees_full := 0

## one MultiMeshInstance3D per 2 km of lap, so the far ones aren't drawn
func _multi(mesh: Mesh, xf: Array, piece: float, draw_to := 0.0, draw_from := 0.0) -> void:
	var groups := {}
	for t: Transform3D in xf:
		var k := Vector2i(int(floor(t.origin.x / piece)), int(floor(t.origin.z / piece)))
		if not groups.has(k):
			groups[k] = []
		(groups[k] as Array).append(t)
	for k in groups:
		var list: Array = groups[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var org := Vector3((k.x + 0.5) * piece, 0, (k.y + 0.5) * piece)
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= org
			mm.set_instance_transform(i, t)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = org
		mmi.visibility_range_end = (draw_to if draw_to > 0.0 else DRAW) + piece * 0.7
		if draw_from > 0.0:
			mmi.visibility_range_begin = maxf(0.0, draw_from - piece * 0.7)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		scenery += 1

## the meshes: a few primitives merged per kind (one draw per multimesh)
func _merged(parts: Array) -> Mesh:
	var mesh := ArrayMesh.new()
	for p in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(p[0], 0, p[1])
		st.set_material(p[2])
		st.commit(mesh)
	return mesh

## a Meshy model as one mesh 1 m tall standing on y 0: its `-lod.glb` wearing the full model's textures (a LOD file
## carries none), or the full model when there is no LOD
func _model(base: String) -> Mesh:
	var full := Flora.glb_mesh(base + ".glb", 1.0)
	if full == null:
		return null
	var lod := Flora.glb_mesh(base + "-lod.glb", 1.0, full)
	return lod if lod else full

## a forest tree's leaf cards (8 triangles, the tree's own silhouette), 1 m tall, matte as in the forests
func _cards(kind: String) -> Mesh:
	var c := Flora.glb_mesh("res://models/foliage/%s-cards.glb" % kind, 1.0)
	if c:
		Flora._matte_cards(c)
	return c

func _box_m(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _tower_mesh() -> Mesh:
	var c: Color = [Color(1.0, 0.2, 0.62), Color(0.15, 0.85, 1.0), Color(0.62, 0.3, 1.0)][_rng.randi() % 3]
	return _merged([
		[_box_m(Vector3(1, 1, 1)), Transform3D(Basis(), Vector3(0, 0.5, 0)), _mat(Color(0.08, 0.08, 0.11), 0.4, 0.4)],
		[_box_m(Vector3(1.01, 0.012, 1.01)), Transform3D(Basis(), Vector3(0, 0.3, 0)), _glow(c, 2.5)],
		[_box_m(Vector3(1.01, 0.012, 1.01)), Transform3D(Basis(), Vector3(0, 0.62, 0)), _glow(Color(1.0, 0.85, 0.55), 1.5)],
		[_box_m(Vector3(1.01, 0.012, 1.01)), Transform3D(Basis(), Vector3(0, 0.9, 0)), _glow(c, 2.5)],
	])

func _block_mesh(c: Color) -> Mesh:
	return _merged([
		[_box_m(Vector3(1, 1, 1)), Transform3D(Basis(), Vector3(0, 0.5, 0)), _mat(c, 0.7)],
		[_box_m(Vector3(1.01, 0.04, 1.01)), Transform3D(Basis(), Vector3(0, 0.75, 0)), _mat(Color(0.25, 0.35, 0.45), 0.2, 0.5)],
		[_box_m(Vector3(1.01, 0.04, 1.01)), Transform3D(Basis(), Vector3(0, 0.45, 0)), _mat(Color(0.25, 0.35, 0.45), 0.2, 0.5)],
	])

func _lamp_mesh(c: Color) -> Mesh:
	return _merged([
		[_box_m(Vector3(0.25, 9.0, 0.25)), Transform3D(Basis(), Vector3(0, 4.5, 0)), _mat(Color(0.3, 0.32, 0.35), 0.5, 0.6)],
		[_box_m(Vector3(0.2, 0.2, 2.6)), Transform3D(Basis(), Vector3(0, 9.0, 1.2)), _mat(Color(0.3, 0.32, 0.35), 0.5, 0.6)],
		[_box_m(Vector3(0.5, 0.15, 0.9)), Transform3D(Basis(), Vector3(0, 8.85, 2.3)), _glow(c, 4.0)],
	])

func _stand_mesh() -> Mesh:
	var parts: Array = []
	var seat := [_mat(Color(0.85, 0.15, 0.2), 0.6), _mat(Color(0.15, 0.4, 0.85), 0.6), _mat(Color(0.95, 0.85, 0.2), 0.6)]
	for i in 6:
		parts.append([_box_m(Vector3(60, 0.9, 2.2)), Transform3D(Basis(), Vector3(0, 0.45 + i * 0.9, i * 2.0)), seat[i % 3]])
	parts.append([_box_m(Vector3(62, 0.3, 14)), Transform3D(Basis(), Vector3(0, 8.0, 5.0)), _mat(Color(0.9, 0.9, 0.92), 0.5, 0.3)])
	return _merged(parts)

func _tree_mesh(c: Color) -> Mesh:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 2.4
	cone.height = 6.0
	cone.radial_segments = 7
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.3
	trunk.height = 2.0
	trunk.radial_segments = 5
	return _merged([[trunk, Transform3D(Basis(), Vector3(0, 1.0, 0)), _mat(Color(0.35, 0.25, 0.15))], [cone, Transform3D(Basis(), Vector3(0, 4.5, 0)), _mat(c, 0.9)]])

func _pine_mesh() -> Mesh:
	var parts: Array = []
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.3
	trunk.height = 2.0
	trunk.radial_segments = 5
	parts.append([trunk, Transform3D(Basis(), Vector3(0, 1.0, 0)), _mat(Color(0.3, 0.22, 0.15))])
	for i in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.6 - i * 0.6
		cone.height = 3.6
		cone.radial_segments = 7
		parts.append([cone, Transform3D(Basis(), Vector3(0, 3.0 + i * 1.9, 0)), _mat(Color(0.12, 0.3, 0.2) if i < 2 else Color(0.92, 0.94, 0.98), 0.9)])
	return _merged(parts)

func _palm_mesh() -> Mesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.3
	trunk.height = 9.0
	trunk.radial_segments = 6
	var parts: Array = [[trunk, Transform3D(Basis(Vector3(0, 0, 1), 0.08), Vector3(0.3, 4.5, 0)), _mat(Color(0.5, 0.38, 0.25))]]
	for i in 6:
		var leaf := _box_m(Vector3(0.7, 0.08, 4.0))
		var b := Basis(Vector3.UP, TAU * i / 6.0) * Basis(Vector3.RIGHT, 0.35)
		parts.append([leaf, Transform3D(b, Vector3(0.65, 9.0, 0) + b * Vector3(0, 0, 1.8)), _mat(Color(0.2, 0.55, 0.22), 0.8)])
	return _merged(parts)

func _dune_mesh(c := Color(0.86, 0.7, 0.46)) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.is_hemisphere = true
	sm.radial_segments = 12
	sm.rings = 4
	return _merged([[sm, Transform3D(), _mat(c, 1.0)]])

## the model loader (region_flora.gd) compiles only with the game's autoloads; a bare headless script keeps the primitives
func _flora_ok() -> bool:
	return (Flora as GDScript).can_instantiate()

func _rock_mesh(c: Color) -> Mesh:
	var scans: Array = ROCKS.get(env_id, [])
	if not scans.is_empty() and _flora_ok():
		var m := GroundKit.rock(String(scans[_rng.randi() % scans.size()]), 1.0)
		if m:
			return m
	return _rock_mesh_box(c)

func _rock_mesh_box(c: Color) -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.8
	sm.radial_segments = 6
	sm.rings = 3
	return _merged([[sm, Transform3D(Basis(), Vector3(0, 0.25, 0)), _mat(c, 0.95)]])

## a lava channel: a glowing ribbon in a black crust
func _lava_mesh() -> Mesh:
	return _merged([[_box_m(Vector3(1.0, 0.3, 1.0)), Transform3D(Basis(), Vector3(0, 0.0, 0)), _mat(Color(0.06, 0.05, 0.05), 0.95)],
		[_box_m(Vector3(0.6, 0.32, 0.92)), Transform3D(Basis(), Vector3(0, 0.02, 0)), _glow(Color(1.0, 0.35, 0.05), 4.0)]])

## a volcanic cone with a glowing crater
func _cone_mesh() -> Mesh:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 14
	var crater := CylinderMesh.new()
	crater.top_radius = 0.07
	crater.bottom_radius = 0.07
	crater.height = 0.02
	crater.radial_segments = 10
	return _merged([[cone, Transform3D(Basis(), Vector3(0, 0.5, 0)), _mat(Color(0.1, 0.08, 0.08), 0.95)],
		[crater, Transform3D(Basis(), Vector3(0, 1.0, 0)), _glow(Color(1.0, 0.4, 0.08), 6.0)]])

## a cluster of Fracture crystals: tall glowing prisms leaning out of a dark base
func _crystal_mesh() -> Mesh:
	var parts: Array = []
	var glow := _glow(Color(0.7, 0.3, 1.0), 3.0)
	for i in 4:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.35 - i * 0.05
		c.height = 2.4 - i * 0.4
		c.radial_segments = 6
		var b := Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 0.25 + i * 0.12)
		parts.append([c, Transform3D(b, Vector3(0.2 * cos(i * 1.7), c.height * 0.45, 0.2 * sin(i * 1.7))), glow])
	parts.append([_box_m(Vector3(1.0, 0.3, 1.0)), Transform3D(Basis(), Vector3(0, 0.15, 0)), _mat(Color(0.1, 0.08, 0.12), 0.9)])
	return _merged(parts)

## a rock island hanging in the air (an upside-down cone of rock under a grassy top, crystals on its underside)
func _floater_mesh() -> Mesh:
	var rock := CylinderMesh.new()
	rock.top_radius = 0.5
	rock.bottom_radius = 0.05
	rock.height = 0.8
	rock.radial_segments = 9
	var top := CylinderMesh.new()
	top.top_radius = 0.5
	top.bottom_radius = 0.5
	top.height = 0.06
	top.radial_segments = 9
	var tip := CylinderMesh.new()
	tip.top_radius = 0.06
	tip.bottom_radius = 0.0
	tip.height = 0.3
	tip.radial_segments = 6
	return _merged([[rock, Transform3D(Basis(), Vector3(0, 2.6, 0)), _mat(Color(0.2, 0.16, 0.24), 0.95)],
		[top, Transform3D(Basis(), Vector3(0, 3.03, 0)), _mat(Color(0.25, 0.4, 0.3), 0.9)],
		[tip, Transform3D(Basis(), Vector3(0, 2.1, 0)), _glow(Color(0.7, 0.3, 1.0), 4.0)]])

func _cactus_mesh() -> Mesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.35
	trunk.bottom_radius = 0.4
	trunk.height = 4.0
	trunk.radial_segments = 6
	var arm := CylinderMesh.new()
	arm.top_radius = 0.25
	arm.bottom_radius = 0.25
	arm.height = 1.6
	arm.radial_segments = 6
	var g := _mat(Color(0.3, 0.5, 0.25), 0.9)
	return _merged([[trunk, Transform3D(Basis(), Vector3(0, 2.0, 0)), g], [arm, Transform3D(Basis(), Vector3(0.7, 2.6, 0)), g], [arm, Transform3D(Basis(), Vector3(-0.7, 2.0, 0)), g]])

# --------------------------------------------------------------------------------------------- checkpoints
## the owner's 12 checkpoints as arches over the road (the first is the start line: the start gantry stands there)
func _checkpoints() -> void:
	var c0 := Color(1.0, 0.25, 0.65) if bool(e().night) else Color(1.0, 0.75, 0.15)
	var mat := _glow(c0, 2.0)
	var alongs := track.checkpoint_alongs()
	for i in alongs.size():
		var d: float = alongs[i]
		if d < 30.0 or d > track.length - 30.0:
			continue
		var c := track.at(d)
		var f := track.dir_at(d)
		var g := Node3D.new()
		g.position = c
		g.rotation.y = atan2(f.x, f.z)
		for s: float in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = _box_m(Vector3(0.5, 7.0, 0.5))
			post.material_override = mat
			post.position = Vector3(s * (track.width * 0.5 + 1.0), 3.5, 0)
			g.add_child(post)
		var bar := MeshInstance3D.new()
		bar.mesh = _box_m(Vector3(track.width + 2.5, 1.0, 0.4))
		bar.material_override = mat
		bar.position.y = 7.0
		g.add_child(bar)
		var lbl := Label3D.new()
		var names: Array = track.def.get("checkpoint_names", [])
		lbl.text = ("CHECKPOINT %d" % (i + 1)) + (("\n" + String(names[i]).to_upper()) if i < names.size() else "")
		lbl.font_size = 96
		lbl.pixel_size = 0.012
		lbl.outline_size = 16
		lbl.position = Vector3(0, 8.4, 0)
		lbl.rotation.y = PI
		g.add_child(lbl)
		add_child(g)
		arches += 1
