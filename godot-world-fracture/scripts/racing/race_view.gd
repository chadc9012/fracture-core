extends Control
const CarMud := preload("res://scripts/driving/car_mud.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const ContactShadow := preload("res://scripts/vfx/contact_shadow.gd")
const StaticBatch = preload("res://scripts/static_batch.gd")
const Phone := preload("res://scripts/phone.gd")
## The racing venue (the Dec 4 plan, phase 5): Nexus Speedway as a scene — the track laid along track.gd's centreline (asphalt
## segments, red-and-white kerbs, grass, a wall at the edge), grandstands full of seats on the straights, the pit lane and
## pit wall, a start-light gantry — with the player's car (the garage's build) on the grid against three rivals driven on the
## centreline, a countdown, the laps (track.gd `laps`), live positions and lap times, the best lap saved to drive_records and the prize Nex
## paid into the profile. The chase camera, the stick / WASD and BRAKE come from touch_controls.gd in drive mode.

signal closed

const Track := preload("res://scripts/racing/track.gd")
const Race := preload("res://scripts/racing/race.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const GarageState := preload("res://scripts/garage/garage_state.gd")
const DriveProfile := preload("res://scripts/driving/drive_profile.gd")
const Records := preload("res://scripts/driving/drive_records.gd")
const Catalog := preload("res://scripts/garage/catalog.gd")
const SessionStore := preload("res://scripts/driving/drive_session_store.gd")
const Materials := preload("res://scripts/city/materials.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
const RaceFx := preload("res://scripts/racing/race_fx.gd")
const GarageKit := preload("res://scripts/garage/garage_kit.gd")
const RaceHud := preload("res://scripts/racing/race_hud.gd")
const Flora := preload("res://scripts/region_flora.gd")
const StreetSlice := preload("res://scripts/city/street_slice.gd")
## the city's realistic modern buildings (owner, Nov 28: "i dont like how buildings look" → a realistic modern city):
## [file under models/buildings/, near the road or behind]. Lots near the road take the low and mid-rises, the far ones
## the towers. Each kind is one MultiMesh of its LOD in the full model's textures.
const CITY_NEAR := ["city-brick-corner", "city-limestone-mid", "city-glass-shops", "city-artdeco"]
const CITY_FAR := ["city-glass-tower", "city-res-tower", "city-hq-glass", "city-hotel-tower"]
var _lots := {}      # kind -> [Transform3D]
var rhud: Control   # race_hud.gd: tach, gear, shift light, NOS, position
var fx: Node   # race_fx.gd: the NFSU2 night, the cars' lights and the speed pass (owner, Nov 28)
const FLEET := "res://models/fleet/"
const PROFILE := "user://profile.json"
const RIVAL_FILES := ["muscle-car-lod.glb", "street-racer-lod.glb", "concept-gt.glb"]
const RIVAL_NAMES := ["K. Voss", "Mara Lin", "D. Okafor"]
## the street racers (Neon Night Circuit)
const STREET_NAMES := ["Ghost", "Vex", "Nightjar"]
## the street crews drive the underground tuners (Nov 28)
const STREET_FILES := ["kaiju-gt.glb", "nightfall-gt.glb", "phantom-fastback.glb"]
## the street championship's grid: every street car in the fleet, so a full field isn't three cars over and over
const SERIES_FILES := ["kaiju-gt.glb", "nightfall-gt.glb", "phantom-fastback.glb", "street-racer-lod.glb", "muscle-car-lod.glb", "concept-gt.glb", "tuner.glb"]
## a round of the World Street Championship (street_championship.gd): the finish scores it and shows the standings
var season := false
const Championship := preload("res://scripts/racing/street_championship.gd")
const StreetCareer := preload("res://scripts/racing/street_career.gd")
var season_result := {}

var track_id := "nexus-speedway"
## the lobby's lap pick (0: the track's own); Track Pack tracks offer the board's range
var laps := 0
## the story's distance on a long one-lap course (campaign.gd STORY_RACES): the race ends this many km in; 0 = full laps
var race_km := 0.0
## a race between players (Nov 18, online play; Game Modes → Races): no AI rivals — the players in the track's room
## line up when one of them presses START; alone, you race the track's pace. Off (the story's races): the three AI rivals.
var online := false
var net: Node
var room: RefCounted
var lobby: Control
var remotes := {}            # id -> {entry, node, to, yaw, fresh, file}
var _send_t := 0.0
var _who: Label
const PACE := { "street": 33.0, "venue": 40.0, "pack": 44.0 }
var venue: Node3D
var _cp: Array = []
var vehicle_id := "tuner"
var track: Track
var race: Race
var world: Node3D
var cam: Camera3D
var controls: Control
var player: RefCounted        # street_car.gd
var rivals: Array = []        # [{sc, entry, skill}]
var obstacles: Array[AABB] = []
var countdown := 3.5
var _barks: Control
var cam_yaw := 0.0
var hud: Label
var board: Label
var lights: Array = []
var finish_panel: Control
var _rng := RandomNumberGenerator.new()
var _prize_paid := false
var _hud_extra := ""
## shots and tests: the player's car drives itself like a rival
var autopilot := false

func _ready() -> void:
	_rng.seed = 11
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	Phone.fit_viewport(vp)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	fx = RaceFx.new()
	add_child(fx)
	fx.make_overlay(self)   # over the 3D, under every HUD piece added below
	# you race the car you last drove (drive_session.json), the tuner until then
	var last: String = String(SessionStore.load_data().last_vehicle)
	if last != "" and not Catalog.vehicle(last).is_empty():
		vehicle_id = last
	track = Track.new(track_id)
	if track.pack():
		pass
	elif track.street():
		fx.night(world)
		_build_streets()
	else:
		_environment()
		_build_track()
		_stands()
		_pit()
	_gantry()
	# the venue's static pieces (stands, kerbs, barriers, pit garages: ~2,500 boxes) folded for the phone; before the cars
	StaticBatch.batch(world)
	# a Track Pack lap (12–86 km) is built in culled pieces after the batch, which would fold them into one
	if track.pack():
		venue = PackVenue.new()
		world.add_child(venue)
		venue.build(track)
		_cp = track.checkpoint_alongs()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 2600.0 if track.pack() else 1500.0
	world.add_child(cam)
	cam.current = true
	_grid()
	controls = TouchControls.new()
	add_child(controls)
	controls.set_mode("drive")
	if player:
		controls.set_nitro(float(player.profile.get("nos", 0.0)) > 0.0)
	# a race has no gun and no hull: no crosshair, no hull bar, no weapon read-out
	if controls.crosshair:
		controls.crosshair.visible = false
	for n in [controls.hull_back, controls.hull_fill, controls.weapon_name, controls.ammo]:
		if n:
			n.visible = false
	if controls.touch_ui:
		controls.toast.call_deferred("The car drives itself · steer with your left thumb · hold BRAKE for the corners")
	hud = Label.new()
	hud.position = Vector2(16, 60)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 1)
	add_child(hud)
	rhud = RaceHud.new()
	add_child(rhud)
	board = Label.new()
	# the running order on the left under the position (top right is the profile chip and the map)
	board.position = Vector2(18, 218)
	board.add_theme_font_size_override("font_size", 15)
	board.modulate = Color(1.0, 1.0, 1.0)
	board.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	board.add_theme_constant_override("shadow_offset_x", 1)
	board.add_theme_constant_override("shadow_offset_y", 1)
	add_child(board)
	_build_gps()
	var back := Button.new()
	back.text = "← LEAVE"
	back.position = Vector2(16, 16)
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	_place_camera(1.0)

# --------------------------------------------------------------------------------------------- the venue
func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _box(size: Vector3, pos: Vector3, mat: Material, yaw := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation.y = yaw
	mi.material_override = mat
	(parent if parent else world).add_child(mi)
	return mi

func _environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48, 35, 0)
	world.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.22, 0.42, 0.72)
	psm.sky_horizon_color = Color(0.68, 0.78, 0.88)   # a clear day's horizon: the beige one read as a sandstorm (polish, Nov 21)
	psm.ground_bottom_color = Color(0.2, 0.2, 0.18)
	psm.ground_horizon_color = Color(0.52, 0.56, 0.5)
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.78, 0.86)
	env.fog_density = 0.0004
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

## mown infield grass: muted, striped by the mower, patchy up close (the flat colour box read as lime plastic)
func _grass() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float stripe = smoothstep(-0.15, 0.15, sin(wp.x * 0.42));
	float patchy = vn(wp * 0.08) * 0.6 + vn(wp * 0.9) * 0.25 + vn(wp * 6.0) * 0.15;
	vec3 c = mix(vec3(0.17, 0.27, 0.1), vec3(0.23, 0.34, 0.13), stripe);
	c = mix(c, vec3(0.3, 0.32, 0.15), smoothstep(0.55, 0.85, patchy) * 0.5) * (0.88 + 0.24 * patchy);
	ALBEDO = c;
	ROUGHNESS = 0.95;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

## asphalt segments along the centreline with kerbs at both edges; grass under everything; a wall past the run-off
func _build_track() -> void:
	var grass := _grass()
	var g := track.bounds(140.0)     # the ground follows the circuit (it was a fixed 400 m square for the old oval)
	_box(Vector3(g.size.x, 0.1, g.size.y), Vector3(g.get_center().x, -0.06, g.get_center().y), grass)
	var asphalt := Materials.pbr("asphalt_02", Color(0.3, 0.3, 0.32), 4.0, 0.85)
	var red := _mat(Color(0.8, 0.12, 0.1), 0.6)
	var white := _mat(Color(0.9, 0.9, 0.88), 0.6)
	var line := _mat(Color(0.95, 0.95, 0.9), 0.5)
	var step := 3.0
	var d := 0.0
	var k := 0
	while d < track.length:
		var c := track.at(d + step * 0.5)
		var f := track.dir_at(d + step * 0.5)
		var yaw := atan2(f.x, f.z)
		var side := Vector3(f.z, 0, -f.x)
		_box(Vector3(track.width + 0.6, 0.08, step + 1.8), c, asphalt, yaw)
		var kerb := red if k % 2 == 0 else white
		_box(Vector3(1.0, 0.1, step + 0.9), c + side * (track.width * 0.5 + 0.4), kerb, yaw)
		_box(Vector3(1.0, 0.1, step + 0.9), c - side * (track.width * 0.5 + 0.4), kerb, yaw)
		# a tyre wall past 9 m of run-off, as an obstacle on both sides
		if k % 3 == 0:
			var w := _mat(Color(0.1, 0.1, 0.11), 0.9)
			for s: float in [-1.0, 1.0]:
				var wp := c + side * s * (track.width * 0.5 + 9.0)
				var fw := Vector3(f.x, 0, f.z) * (step * 1.5 + 0.5)
				var sw := Vector3(side.x, 0, side.z) * 0.6
				var lo := Vector3(minf(minf(wp.x - fw.x - sw.x, wp.x + fw.x - sw.x), minf(wp.x - fw.x + sw.x, wp.x + fw.x + sw.x)), 0, minf(minf(wp.z - fw.z - sw.z, wp.z + fw.z - sw.z), minf(wp.z - fw.z + sw.z, wp.z + fw.z + sw.z)))
				var hi := Vector3(maxf(maxf(wp.x - fw.x - sw.x, wp.x + fw.x - sw.x), maxf(wp.x - fw.x + sw.x, wp.x + fw.x + sw.x)), 1.1, maxf(maxf(wp.z - fw.z - sw.z, wp.z + fw.z - sw.z), maxf(wp.z - fw.z + sw.z, wp.z + fw.z + sw.z)))
				# inside a tight corner the run-off line folds back over the road, and a diagonal wall's box is far wider
				# than the wall: leave out any piece whose box would reach the track (it stopped the field at the hairpin)
				var clear := true
				for q in [lo, hi, Vector3(lo.x, 0, hi.z), Vector3(hi.x, 0, lo.z), (lo + hi) * 0.5, Vector3(lo.x, 0, (lo.z + hi.z) * 0.5), Vector3(hi.x, 0, (lo.z + hi.z) * 0.5), Vector3((lo.x + hi.x) * 0.5, 0, lo.z), Vector3((lo.x + hi.x) * 0.5, 0, hi.z)]:
					if float(track.nearest(Vector3(q.x, 0, q.z))[1]) < track.width * 0.5 + 2.0:
						clear = false
						break
				if not clear:
					continue
				_box(Vector3(1.2, 1.1, step * 3.0 + 1.0), wp + Vector3(0, 0.55, 0), w, yaw)
				obstacles.append(AABB(lo, hi - lo))
		d += step
		k += 1
	# the start line and the lap marker
	var s0 := track.at(float(track.def.start))
	var f0 := track.dir_at(float(track.def.start))
	_box(Vector3(track.width, 0.09, 0.6), s0 + Vector3(0, 0.01, 0), line, atan2(f0.x, f0.z))

## grandstands: tiers of seats in team colours, a roof, on the main straight and the back straight
func _stands() -> void:
	var concrete := _mat(Color(0.55, 0.55, 0.52), 0.9)
	var roof := _mat(Color(0.2, 0.22, 0.26), 0.5, 0.5)
	var seats := [_mat(Color(0.15, 0.5, 0.85), 0.7), _mat(Color(0.85, 0.2, 0.2), 0.7), _mat(Color(0.95, 0.75, 0.2), 0.7)]
	for st in track.def.stands:
		var len: float = float(st.z1) - float(st.z0)
		var zc: float = (float(st.z0) + float(st.z1)) * 0.5
		var x: float = float(st.x)
		var toward := -1.0 if x > 0 else 1.0     # the seats face the track
		for tier in 8:
			var h := 0.8 + tier * 0.8
			var off := tier * 1.6
			_box(Vector3(1.6, h, len), Vector3(x - toward * off, h * 0.5, zc), concrete)
			var row: Material = seats[tier % 3]
			var n := int(len / 1.1)
			for i in n:
				var seat := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.9, 0.5, 0.8)
				seat.mesh = bm
				seat.position = Vector3(x - toward * off + toward * 0.2, h + 0.25, float(st.z0) + 0.55 + i * 1.1)
				seat.material_override = row
				world.add_child(seat)
		_box(Vector3(16.0, 0.3, len + 4.0), Vector3(x - toward * 6.0, 9.4, zc), roof)
		for z: float in [float(st.z0), zc, float(st.z1)]:
			_box(Vector3(0.4, 9.4, 0.4), Vector3(x - toward * 13.0, 4.7, z), concrete)
		# a crowd: coloured heads along the tiers
		var crowd := _mat(Color(0.9, 0.8, 0.7), 0.9)
		for i in 160:
			var tier := _rng.randi() % 8
			var head := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			head.mesh = sm
			head.position = Vector3(x - toward * (tier * 1.6) + toward * 0.2, 0.8 + tier * 0.8 + 0.9, float(st.z0) + _rng.randf() * len)
			head.material_override = crowd
			world.add_child(head)

## the pit lane beside the main straight: its own asphalt, the pit wall, garages behind
func _pit() -> void:
	var p: Dictionary = track.def.pit
	var len: float = float(p.z1) - float(p.z0)
	var zc: float = (float(p.z0) + float(p.z1)) * 0.5
	var x: float = float(p.x)
	_box(Vector3(8.0, 0.08, len), Vector3(x, 0.0, zc), _mat(Color(0.2, 0.2, 0.21), 0.85))
	_box(Vector3(0.5, 1.0, len), Vector3(x - 4.6, 0.5, zc), _mat(Color(0.75, 0.75, 0.72), 0.7))
	var g := _mat(Color(0.3, 0.32, 0.36), 0.6, 0.3)
	for i in 6:
		_box(Vector3(8.0, 4.0, 10.0), Vector3(x + 9.0, 2.0, float(p.z0) + 6.0 + i * 13.0), g)
	obstacles.append(AABB(Vector3(x - 4.85, 0, float(p.z0)), Vector3(0.5, 1.0, len)))

## the start-light gantry over the line
func _gantry() -> void:
	var s0 := track.at(float(track.def.start))
	var f0 := track.dir_at(float(track.def.start))
	var side := Vector3(f0.z, 0, -f0.x)
	var steel := _mat(Color(0.3, 0.32, 0.35), 0.4, 0.7)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.4, 7.0, 0.4), s0 + side * s * (track.width * 0.5 + 1.5) + Vector3(0, 3.5, 0), steel)
	_box(Vector3(track.width + 3.4, 0.4, 0.4), s0 + Vector3(0, 7.0, 0), steel, atan2(f0.x, f0.z))
	for i in 5:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.05, 0.05)
		m.emission_enabled = true
		m.emission = Color(0.8, 0.05, 0.05)
		m.emission_energy_multiplier = 0.0
		mi.material_override = m
		mi.position = s0 + side * ((i - 2) * 1.2) + Vector3(0, 6.5, 0)
		mi.set_meta("dynamic", true)   # the start lights change colour
		world.add_child(mi)
		lights.append(mi)

# --------------------------------------------------------------------------------------------- the street circuit
## Neon City at night: a wet black sky, violet fog, the city's glow (the owner's Neon City target frame)
func _night() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.6, 1.0)
	moon.light_energy = 0.35
	moon.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(moon)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.25, 0.45)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.12, 0.4)
	env.fog_density = 0.006
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

func _glow(c: Color, energy := 3.0) -> StandardMaterial3D:
	var m := _mat(c, 0.4)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

## the circuit through the blocks: wet asphalt, lane paint, pavements, concrete barriers both sides (the obstacles),
## towers on every free lot with lit windows and neon signs, street lights; whatever is off the road is pavement
func _build_streets() -> void:
	const NEON := [Color(1.0, 0.18, 0.62), Color(0.15, 0.85, 1.0), Color(0.62, 0.3, 1.0), Color(1.0, 0.62, 0.15), Color(0.25, 1.0, 0.55)]
	var pave := Materials.pbr("brushed_concrete", Color(0.32, 0.31, 0.34), 3.0, 0.7)
	var g := track.bounds(120.0)
	_box(Vector3(g.size.x, 0.1, g.size.y), Vector3(g.get_center().x, -0.06, g.get_center().y), pave)
	var asphalt := RaceFx.wet(Materials.pbr("asphalt_02", Color(0.42, 0.42, 0.46), 4.0, 0.35))
	var paint := _mat(Color(0.9, 0.9, 0.85), 0.5)
	var barrier := Materials.pbr("concrete_floor", Color(0.7, 0.7, 0.68), 1.0, 0.8)
	var stripe := [_mat(Color(0.85, 0.12, 0.1), 0.6), _mat(Color(0.92, 0.92, 0.9), 0.6)]
	var step := 3.0
	var d := 0.0
	var k := 0
	while d < track.length:
		var c := track.at(d + step * 0.5)
		var f := track.dir_at(d + step * 0.5)
		var yaw := atan2(f.x, f.z)
		var side := Vector3(f.z, 0, -f.x)
		_box(Vector3(track.width + 1.0, 0.08, step + 1.8), c, asphalt, yaw)
		if k % 3 == 0:
			_box(Vector3(0.18, 0.09, 2.2), c, paint, yaw)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.15, 0.09, step + 0.4), c + side * s * (track.width * 0.5 - 0.6), paint, yaw)
			# the barrier: a jersey wall, striped where the corners are
			var bp := c + side * s * (track.width * 0.5 + 0.9)
			var curved: bool = track.curvature_ahead(c, 6.0) > 0.25
			_box(Vector3(0.6, 0.9, step + 0.6), bp + Vector3(0, 0.45, 0), stripe[k % 2] if curved else barrier, yaw)
			# a street light every 8 samples, leaning over the road
			if k % 8 == 4:
				var lp := c + side * s * (track.width * 0.5 + 2.4)
				_box(Vector3(0.18, 7.0, 0.18), lp + Vector3(0, 3.5, 0), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.8))
				_box(Vector3(2.2, 0.12, 0.35), lp + Vector3(0, 7.0, 0) - side * s * 1.0, _mat(Color(0.2, 0.2, 0.22), 0.4, 0.8), yaw + PI * 0.5)
				_box(Vector3(1.2, 0.06, 0.3), lp + Vector3(0, 6.92, 0) - side * s * 1.4, _glow(Color(1.0, 0.82, 0.55), 4.0), yaw + PI * 0.5)
				if k % 24 == 4:
					var l := OmniLight3D.new()
					l.light_color = Color(1.0, 0.8, 0.55)
					l.light_energy = 1.6
					l.omni_range = 18.0
					l.position = lp + Vector3(0, 6.5, 0) - side * s * 1.4
					world.add_child(l)
		d += step
		k += 1
	# the towers: on a 16 m grid, wherever a lot is clear of the road by 5 m
	var facade_mats := [Materials.pbr("painted_plaster_wall", Color(0.25, 0.25, 0.3), 3.0), Materials.pbr("brick_4", Color(0.45, 0.4, 0.42), 3.0), Materials.pbr("metal_plate", Color(0.3, 0.32, 0.38), 3.0, 0.5, 0.6)]
	var win := _glow(Color(1.0, 0.85, 0.6), 1.6)
	var win_cool := _glow(Color(0.6, 0.85, 1.0), 1.6)
	var signs := 0
	var gb := track.bounds(60.0)
	for gx in range(int(gb.position.x), int(gb.end.x), 16):
		for gz in range(int(gb.position.y), int(gb.end.y), 16):
			var p := Vector3(gx, 0, gz)
			var half := 6.5
			var clear := track.width * 0.5 + 5.0
			var ok := true
			for q in [p, p + Vector3(half, 0, half), p + Vector3(-half, 0, half), p + Vector3(half, 0, -half), p + Vector3(-half, 0, -half)]:
				if float(track.nearest(q)[1]) < clear:
					ok = false
					break
			if not ok:
				continue
			var near := float(track.nearest(p)[1])
			var h := _rng.randf_range(14.0, 34.0) if near < 40.0 else _rng.randf_range(30.0, 70.0)
			# a real building on the lot, facing the road (a plain box only if the models are missing)
			var kinds: Array = CITY_NEAR if near < 40.0 else CITY_FAR
			var kind: String = kinds[_rng.randi() % kinds.size()]
			var toward_r: Vector3 = track.at(float(track.nearest(p)[0])) - p
			# every lot takes a model (Nov 29: "remove any of the old buildings"); the 120 m cells drawn within 420 m keep
			# a lap's thousand lots from all drawing at once
			if _lot(kind, p, atan2(toward_r.x, toward_r.z)):
				continue   # the model has its own windows (lit at night by the facade shader)
			else:
				_box(Vector3(13, h, 13), p + Vector3(0, h * 0.5, 0), facade_mats[_rng.randi() % 3])
			if near > 45.0:
				continue
			# lit windows on the face toward the road, a neon sign on some
			var toward: Vector3 = track.at(float(track.nearest(p)[0])) - p
			var face := Vector3(signf(toward.x), 0, 0) if absf(toward.x) > absf(toward.z) else Vector3(0, 0, signf(toward.z))
			var across := Vector3(face.z, 0, face.x)
			for fl in int(h / 3.4):
				for col in 3:
					if _rng.randf() < 0.55:
						_box(Vector3(2.2, 1.3, 2.2) * (Vector3.ONE - Vector3(absf(face.x), 0, absf(face.z))) + Vector3(absf(face.x), 0, absf(face.z)) * 0.08, p + face * 6.52 + across * (-4.0 + col * 4.0) + Vector3(0, 2.4 + fl * 3.4, 0), win if (fl + col) % 4 else win_cool)
			if signs < 48 and _rng.randf() < 0.6:
				signs += 1
				var nc: Color = NEON[_rng.randi() % NEON.size()]
				var sp := p + face * 6.75 + Vector3(0, _rng.randf_range(5.0, minf(h - 3.0, 14.0)), 0)
				var sg := _box(Vector3(6.0, 1.6, 6.0) * (Vector3.ONE - Vector3(absf(face.x), 0, absf(face.z))) + Vector3(absf(face.x), 0, absf(face.z)) * 0.2, sp, _glow(nc, 3.5))
				sg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if signs % 4 == 0:
					var l := OmniLight3D.new()
					l.light_color = nc
					l.light_energy = 2.0
					l.omni_range = 16.0
					l.position = sp + face * 2.0
					world.add_child(l)
	_place_lots()
	# the start line and a banner over it
	var s0 := track.at(float(track.def.start))
	var f0 := track.dir_at(float(track.def.start))
	var check := [_mat(Color(0.95, 0.95, 0.95), 0.5), _mat(Color(0.05, 0.05, 0.05), 0.5)]
	var side0 := Vector3(f0.z, 0, -f0.x)
	for i in 12:
		for j in 2:
			_box(Vector3(track.width / 12.0, 0.09, 0.5), s0 + side0 * (-track.width * 0.5 + (i + 0.5) * track.width / 12.0) + f0 * (j * 0.5) + Vector3(0, 0.01, 0), check[(i + j) % 2], atan2(f0.x, f0.z))
	var banner := Label3D.new()
	banner.text = "NEON NIGHT CIRCUIT"
	banner.font_size = 150
	banner.pixel_size = 0.012
	banner.modulate = Color(1.0, 0.35, 0.75)
	banner.shaded = false
	banner.position = s0 + Vector3(0, 8.4, 0)
	banner.rotation.y = atan2(f0.x, f0.z) + PI
	world.add_child(banner)

## a building model on a 13 m lot: scaled to fit the lot, its height whatever its proportions make it (`_lot_h`)
var _lot_h := 0.0
static var _city_mesh := {}
func _city(kind: String) -> Mesh:
	if _city_mesh.has(kind):
		return _city_mesh[kind]
	var base := "res://models/buildings/%s" % kind
	var full := Flora.glb_mesh(base + ".glb", 1.0)
	var m: Mesh = null
	if full:
		m = Flora.glb_mesh(base + "-lod.glb", 1.0, full)
		if m == null:
			m = full
	if m:
		# Neon City races run at night: the street's night facade (walls darker, the model's own glass lit room by room)
		var lit := (m as ArrayMesh).duplicate() as ArrayMesh
		for si in lit.get_surface_count():
			var src := lit.surface_get_material(si) as StandardMaterial3D
			if src and src.albedo_texture:
				lit.surface_set_material(si, StreetSlice._night_facade_material(src))
		m = lit
	_city_mesh[kind] = m
	return m

func _lot(kind: String, p: Vector3, yaw: float) -> bool:
	var m := _city(kind)
	if m == null:
		return false
	var a := m.get_aabb()
	var s := 13.0 / maxf(maxf(a.size.x, a.size.z), 0.01)
	_lot_h = a.size.y * s
	if not _lots.has(kind):
		_lots[kind] = []
	(_lots[kind] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
	return true

## one MultiMesh per kind; the night lights the windows (street_slice's facade shader would be per material: here the
## city glows from its signs and lamps, the buildings' own texture carries the windows)
func _place_lots() -> void:
	const CELL := 120.0
	for kind in _lots:
		# in 120 m cells, each drawn only within 420 m, so only the blocks round the car cost anything
		var cells := {}
		for t: Transform3D in _lots[kind]:
			var key := Vector2i(floori(t.origin.x / CELL), floori(t.origin.z / CELL))
			if not cells.has(key):
				cells[key] = []
			(cells[key] as Array).append(t)
		for key in cells:
			var list: Array = cells[key]
			var org := Vector3((key.x + 0.5) * CELL, 0, (key.y + 0.5) * CELL)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _city(kind)
			mm.instance_count = list.size()
			for i in list.size():
				var t: Transform3D = list[i]
				t.origin -= org
				mm.set_instance_transform(i, t)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = org
			mmi.visibility_range_end = 340.0 if Phone.tier() == "high" else 260.0   # every lot a model: 3.0M triangles at 420 m
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.set_meta("dynamic", true)   # StaticBatch leaves it be
			world.add_child(mmi)

# --------------------------------------------------------------------------------------------- the cars
func _spawn_car(file: String, at: Transform3D, vehicle: String) -> RefCounted:
	var node: Node3D
	# a fleet file by name, or a full path (the showroom's cars and bikes live under models/fleet/showroom/: by their
	# bare name they were not found, and you raced an invisible car)
	var path := file if file.begins_with("res://") else FLEET + file
	if ResourceLoader.exists(path):
		node = (load(path) as PackedScene).instantiate() as Node3D
	else:
		push_warning("race: no model for %s (%s)" % [vehicle, path])
		node = Node3D.new()
	if vehicle != "" and file == String(Catalog.vehicle(vehicle).get("model", "")):
		# your car races as you built it in the garage: paint, finish, body kit, wheels, underglow, decals
		world.add_child(node)
		var gs := GarageState.load_or_fresh()
		GarageKit.apply(node, gs.installed(vehicle), String(Catalog.vehicle(vehicle).get("paint", "#808080")), gs.tune(vehicle))
		world.remove_child(node)
	StreetCar.face_forward(node)
	StaticBatch.compact(node)
	ContactShadow.car(node)
	world.add_child(node)
	node.transform = at
	var perf := { "max_speed": 34.0, "acceleration": 11.0, "steering": 1.1, "braking": 16.0 }
	if vehicle != "":
		var state := GarageState.load_or_fresh()
		var pp: Dictionary = DriveProfile.performance(state, vehicle)
		if not pp.is_empty():
			perf = pp
	if bool(track.def.get("hover", false)):
		perf = perf.duplicate()
		perf.hover = true      # the water lap: every car rides on its fans
	var sc := StreetCar.new(node, vehicle, perf)
	sc.bounds = track.bounds(80.0)
	if track.pack():
		var tr := track
		sc.ground_at = func(x: float, z: float) -> float: return tr.height_at(Vector3(x, 0, z))
	sc.obstacles = obstacles
	sc.skip = obstacles.size()
	obstacles.append(AABB(Vector3(0, -1000, 0), Vector3(0.1, 0.1, 0.1)))   # cars meet in _contacts, not the wall list
	sc.set_meta("box_index", sc.skip)
	return sc

func _grid() -> void:
	race = Race.new(track, laps if laps > 0 else int(track.def.laps))
	if race_km > 0.0 and race.laps_to_go == 1 and race_km * 1000.0 < track.length * 0.88 and not track.open():
		race.finish_frac = clampf(race_km * 1000.0 / track.length, 0.15, 0.88)
	var v := Catalog.vehicle(vehicle_id)
	var file := String(v.get("model", FLEET + "tuner.glb")) if not v.is_empty() else "tuner.glb"
	if online:
		# the players' grid is set at the start (_go); until then you wait on the line in slot 0
		player = _spawn_car(file, track.grid(0), vehicle_id)
		var me := race.add("You", true)
		me["node"] = player.node
		cam_yaw = player.yaw()
		_mount_rider()
		countdown = INF
		_lobby()
		return
	# rivals take the front rows, you start last — in your class: bikes against bikes (riders on them), off-roaders
	# against off-roaders on the rally, the mountain and the volcano
	var files := _rival_files()
	var names: Array = track.def.get("rivals", STREET_NAMES if track.street() else RIVAL_NAMES)
	var n_rivals := rival_count()
	# a championship grid is the season's fastest drivers who fit it (the end of the list), slowest at the front
	if track.def.has("series"):
		names = names.slice(names.size() - n_rivals)
	var skill: Array = track.def.get("skill", [0.86, 0.96])
	for i in n_rivals:
		var sc := _spawn_car(files[i % files.size()], track.grid(i), "")
		# a rival is seen from behind and ahead, never in your lap: its 80-100k board model steps down to its import
		# LODs as soon as a parked car does (car_detail.gd), not at full detail across the whole grid
		for mi: MeshInstance3D in sc.node.find_children("*", "MeshInstance3D", true, false):
			mi.lod_bias = RIVAL_LOD_BIAS
		var e := race.add(String(names[i % names.size()]))
		e["node"] = sc.node
		var sk: float = 0.86 + i * 0.05 if n_rivals == 3 and not track.def.has("series") else lerpf(float(skill[0]), float(skill[1]), float(i) / maxf(n_rivals - 1, 1))
		rivals.append({ "sc": sc, "entry": e, "skill": sk })
		if race_class() == "bike":
			_mount_rider(sc, _rival_look(i))
	player = _spawn_car(file, track.grid(n_rivals), vehicle_id)
	var me2 := race.add("You", true)
	me2["node"] = player.node
	cam_yaw = player.yaw()
	_mount_rider()
	_mud()
	_dress_cars()

## how many rivals line up: three, or a championship track's own field (its design's grid, less you), held to what the
## device draws well (each rival is a full car model): 11 on a computer, 7 on a mid phone, 5 on a low one
func rival_count() -> int:
	if not track.def.has("field"):
		return 3
	var cap: int = {"low": 5, "medium": 7}.get(Phone.tier(), 11)
	return clampi(int(track.def.field) - 1, 3, cap)

## the cars' lamps, clear coat, underglow and tail streaks (race_fx.gd); rivals glow in neon on a street race, you in
## your garage underglow (cyan when none is fitted)
func _dress_cars() -> void:
	var street := track.street()
	for i in rivals.size():
		fx.dress(world, rivals[i].sc, false, fx.neon(i) if street else Color(0, 0, 0, 0), String(rivals[i].entry.name))
	var mine := Color(0, 0, 0, 0)
	if street:
		mine = Color(0.19, 0.89, 1.0)
		var gs := GarageState.load_or_fresh()
		var glow := String(gs.installed(vehicle_id).get("underglow", ""))
		var it: Dictionary = Catalog.item(glow) if glow != "" else {}
		if not it.is_empty() and it.has("look"):
			mine = Color(String(it.look.get("color", "#30e3ff")))
	fx.dress(world, player, true, mine)

# --------------------------------------------------------------------------------------------- race classes
## the owner's racing direction (Nov 1): cars, motorcycles and off-road. The class is the vehicle you bring:
##   bike     the rivals are on bikes too, every one with a rider (the showroom's Shadow R1, Tempest 900, Ravager)
##   offroad  off-road rivals (the ATV, the Raider, the buggy) — and the rally, the mountain and the volcano run
##            off-road whatever you bring, with mud across the road (_mud)
##   street   the usual grid
const BIKE_RIVALS := ["showroom/shadow-r1.glb", "showroom/tempest-900.glb", "showroom/ravager-chopper.glb"]
const OFFROAD_RIVALS := ["showroom/sandstalker-atv.glb", "showroom/wasteland-raider.glb", "raider-buggy.glb"]
func race_class() -> String:
	var cls := String(Catalog.vehicle(vehicle_id).get("cls", ""))
	if cls == "bike":
		return "bike"
	if cls == "offroad" or bool(track.def.get("offroad", false)):
		return "offroad"
	return "street"

const RIVAL_LOD_BIAS := 0.3
## the water lap's grid: the Skirmisher hovercraft (Meshy, Nov 29), the real thing the lap was drawn for
const HOVER_RIVALS := ["craft/skirmisher-hovercraft.glb", "craft/skirmisher-hovercraft.glb", "craft/skirmisher-hovercraft.glb"]
func _rival_files() -> Array:
	if bool(track.def.get("hover", false)) and race_class() == "street" and ResourceLoader.exists(FLEET + HOVER_RIVALS[0]):
		return HOVER_RIVALS
	match race_class():
		"bike":
			return BIKE_RIVALS
		"offroad":
			return OFFROAD_RIVALS
	if track.street():
		return STREET_FILES
	if track.def.has("series"):
		return SERIES_FILES
	return RIVAL_FILES

## a rival rider's look: a civilian frame and face, seeded by the slot so the same rider turns up at the same track
func _rival_look(i: int) -> Dictionary:
	var civ: Node = load("res://scripts/city/civilians.gd").new()
	civ._rng.seed = hash(track_id) + i * 7919
	var look: Dictionary = civ.random_look()
	civ.free()
	return look

## on a bike you ride in the open (street_slice does the same on the avenue): the operator astride it in a helmet,
## work_idle.gd "ride", moved with the bike every frame (_step_riders); the rivals' riders the same
var rider: Node3D
var riders: Array = []   # [{ "rider": Node3D, "sc": StreetCar }]
func _mount_rider(sc: RefCounted = null, look: Dictionary = {}) -> void:
	var on: RefCounted = sc if sc else player
	if on == null:
		return
	if sc == null and String(Catalog.vehicle(vehicle_id).get("cls", "")) != "bike":
		return
	var Player: GDScript = load("res://scripts/player/operator_player.gd")
	var r: Node3D = Player.new()
	r.set_meta("dynamic", true)
	world.add_child(r)
	if sc:
		r.set("civilian", true)
	r.build(look)
	if r.rig:
		var wear: Array = Array(r.rig.look.get("wear", []))
		if "helmet" not in wear:
			wear.append("helmet")
			r.rig.look.wear = wear
			r.rig._wear()
	r.set("idle_clip", "ride")
	riders.append({ "rider": r, "sc": on })
	if sc == null:
		rider = r
	_step_riders()

func _step_riders() -> void:
	for it in riders:
		var r: Node3D = it.rider
		var on: RefCounted = it.sc
		var bb: AABB = on.box()
		var c: Node3D = on.node
		r.position = c.position + Vector3(0, bb.size.y * 0.48 - 0.72, 0) - on.forward() * 0.12
		r.set("heading", c.rotation.y + PI)
		if r.rig:
			r.rig.rotation.y = float(r.get("heading"))
		r.call("_animate", 0.0, false)

# --------------------------------------------------------------------------------------------- mud
## mudding (owner, Nov 1): on the off-road runs, wallows of mud lie across the road every so often — dark, wet,
## slick: a car in one loses its pace to a slither (MUD_CRAWL of top speed), throws up a brown spray, and comes out
## caked (the hull tinted by Facility.paint_camo's damage tint, which the garage washes off)
const MUD_EVERY := 140.0
const MUD_CRAWL := 0.45
var mud: Array = []      # [{ "p": Vector3, "r": float, "along": float }]
var _mud_spray := {}     # StreetCar -> CPUParticles3D
func _mud() -> void:
	if race_class() != "offroad" or bool(track.def.get("hover", false)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track_id + ":mud")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.orientation = PlaneMesh.FACE_Y
	mm.mesh = quad
	var d := MUD_EVERY * 0.6
	while d < track.length - 40.0:
		var a := track.at(d)
		var b := track.at(d + 2.0)
		var along := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var right := Vector3(-along.z, 0, along.x)
		var off := (rng.randf() - 0.5) * track.width * 0.5
		var r := 4.5 + rng.randf() * 4.0
		mud.append({ "p": a + right * off, "r": r, "along": d })
		d += MUD_EVERY * (0.7 + rng.randf() * 0.6)
	mm.instance_count = mud.size() * 3
	for i in mud.size():
		for k in 3:
			var m: Dictionary = mud[i]
			var pr: float = float(m.r) * (1.0 - k * 0.22)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(pr * 2.0 * (1.0 + 0.35 * k), 1, pr * 1.4)), Vector3(m.p.x, m.p.y + 0.03 + k * 0.004, m.p.z) + Vector3((rng.randf() - 0.5) * 2.0, 0, (rng.randf() - 0.5) * 2.0))
			mm.set_instance_transform(i * 3 + k, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.14, 0.09, 0.9)   # the wallow
	mat.roughness = 0.25
	mat.metallic = 0.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

## the caking (scripts/driving/car_mud.gd): mud that builds low on the body and up the doors, clumped and splattered,
## over the car's own paint — it was a flat multiply tint over the whole hull, which the phone's renderer drew as a hard
## dark wash. One per car, made when it first gets dirty.
var _mud_of := {}     # StreetCar -> CarMud
func _mud_for(sc) -> RefCounted:
	if not _mud_of.has(sc):
		_mud_of[sc] = CarMud.new(sc.node)
	return _mud_of[sc]

## in the mud: the slither, the spray, the caking — for every car on the grid
func _step_mud(dt: float) -> void:
	if mud.is_empty():
		return
	var cars: Array = [player]
	for r in rivals:
		cars.append(r.sc)
	for sc in cars:
		var p: Vector3 = sc.node.position
		var inside := false
		for m in mud:
			if Vector2(p.x - m.p.x, p.z - m.p.z).length() < float(m.r):
				inside = true
				break
		var spray: CPUParticles3D = _mud_spray.get(sc)
		if inside:
			var crawl: float = float(sc.profile.max_speed) * MUD_CRAWL
			if absf(sc.speed) > crawl:
				sc.speed = move_toward(sc.speed, signf(sc.speed) * crawl, (6.0 + absf(sc.speed) * 1.2) * dt)
			if spray == null:
				spray = CPUParticles3D.new()
				spray.amount = 40
				spray.lifetime = 0.9
				spray.mesh = QuadMesh.new()
				(spray.mesh as QuadMesh).size = Vector2(0.35, 0.35)
				spray.direction = Vector3(0, 1, 0)
				spray.spread = 55.0
				spray.initial_velocity_min = 3.0
				spray.initial_velocity_max = 7.0
				spray.gravity = Vector3(0, -12, 0)
				spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				spray.emission_box_extents = Vector3(1.0, 0.1, 1.6)
				spray.color = Color(0.25, 0.17, 0.1)
				var pm := StandardMaterial3D.new()
				pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				pm.vertex_color_use_as_albedo = true
				spray.mesh.surface_set_material(0, pm)
				spray.position = Vector3(0, 0.2, 0)
				sc.node.add_child(spray)
				_mud_spray[sc] = spray
			spray.emitting = absf(sc.speed) > 2.0
			# a wallow cakes it fast, the faster you hit it the more
			var mm = _mud_for(sc)
			mm.soil(dt, 0.25 + absf(sc.speed) * 0.03)
			sc.node.set_meta("mud", int(mm.amount * 100.0))
		else:
			if spray:
				spray.emitting = false
			# the dirt of the off-road run itself, a little all the way round
			if absf(sc.speed) > 3.0:
				var mm2 = _mud_for(sc)
				mm2.soil(dt, 0.006)
				sc.node.set_meta("mud", int(mm2.amount * 100.0))

## the GPS (owner, Nov 18): the track ahead and the rivals on it, under the standings board
var gps: Control
func _build_gps() -> void:
	gps = preload("res://scripts/nav/gps.gd").new()
	gps.cam = cam
	gps.target = player.node if player else null
	if player:
		player.node.set_meta("gps_no_heading", true)
	gps.offset = Vector2(-gps.DIAM - 14.0, 170.0)
	gps.ranges = [150.0, 350.0, 900.0]
	gps.land_bg = true
	gps.area = String(track.def.get("name", track_id)).to_upper()
	var last := Vector3.INF
	var first := Vector3.INF
	for p in track.pts:
		if first == Vector3.INF:
			first = p
		if last != Vector3.INF and last.distance_to(p) < 12.0:
			continue
		if last != Vector3.INF:
			gps.lines.append({ "a": Vector2(last.x, last.z), "b": Vector2(p.x, p.z), "w": track.width, "color": Color(0.5, 0.55, 0.62, 0.95) })
		last = p
	if not track.street() and not track.pack() and last != Vector3.INF and first != Vector3.INF:
		gps.lines.append({ "a": Vector2(last.x, last.z), "b": Vector2(first.x, first.z), "w": track.width, "color": Color(0.5, 0.55, 0.62, 0.95) })
	for r in rivals:
		gps.marks.append({ "node": r.sc.node, "p": Vector2.ZERO, "color": Color(1.0, 0.45, 0.35), "pin": true })
	add_child(gps)

# --------------------------------------------------------------------------------------------- players (online)
func _room_name() -> String:
	return "circuit:%s:%d:%d" % [track_id, race.laps_to_go, int(race_km)]

func _lobby() -> void:
	var Online := load("res://scripts/net/online.gd")
	if net == null and Online.live():
		net = Online.shared(get_tree())
	if net:
		room = net.room(_room_name())
		if room:
			room.track({ "name": net.display, "car": String(player.node.scene_file_path) })
			room.message.connect(_on_net)
			room.left.connect(_remote_gone)
	lobby = PanelContainer.new()
	lobby.set_anchors_preset(Control.PRESET_CENTER)
	lobby.position = Vector2(-190, -120)
	lobby.custom_minimum_size = Vector2(380, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	lobby.add_child(v)
	var t := Label.new()
	_who = t
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 18)
	v.add_child(t)
	var go := Button.new()
	go.text = "START RACE"
	go.custom_minimum_size = Vector2(0, 52)
	go.pressed.connect(start_online)
	v.add_child(go)
	var back := Button.new()
	back.text = "LEAVE"
	back.custom_minimum_size = Vector2(0, 44)
	back.pressed.connect(func(): closed.emit())
	v.add_child(back)
	add_child.call_deferred(lobby)
	_lobby_text()

func _lobby_text() -> void:
	if lobby == null:
		return
	var names: Array = ["You"]
	if room:
		for k in room.members:
			names.append(String(room.members[k].get("name", "Player")))
	var status: String = net.status(room) if net else "OFFLINE"
	_who.text = "%s\n%d lap%s · %s\n%s\n%s" % [String(track.def.name).to_upper(), race.laps_to_go, "" if race.laps_to_go == 1 else "s", status,
		" · ".join(names), "Players here race together when anyone presses START." if names.size() > 1 else "Nobody else on the line yet — start alone to race the track's pace."]

## START: everyone on the line goes, in the order they're listed (your id first if you pressed it)
func start_online() -> void:
	var roster: Array = [net.id if net else "me"]
	if room:
		var others: Array = room.members.keys()
		others.sort()
		roster.append_array(others)
		room.send("go", { "roster": roster })
	_go(roster)

func _go(roster: Array) -> void:
	if lobby:
		lobby.queue_free()
		lobby = null
	var me_id: String = net.id if net else "me"
	for i in roster.size():
		var id := String(roster[i])
		if id == me_id:
			player.node.transform = track.grid(i)
			player.speed = 0.0
			cam_yaw = player.yaw()
			continue
		_remote(id).node.transform = track.grid(i)
	countdown = 3.5

func _remote(id: String) -> Dictionary:
	if remotes.has(id):
		return remotes[id]
	var meta: Dictionary = room.members.get(id, {}) if room else {}
	var file := String(meta.get("car", ""))
	var path := file if file.begins_with("res://") and ResourceLoader.exists(file) else FLEET + "street-racer-lod.glb"
	var node := (load(path) as PackedScene).instantiate() as Node3D
	StreetCar.face_forward(node)
	ContactShadow.car(node)
	node.set_meta("dynamic", true)
	world.add_child(node)
	var e := race.add(String(meta.get("name", "Player")))
	e["node"] = node
	e["remote"] = id
	var tag := Label3D.new()
	tag.text = String(meta.get("name", "Player"))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0022
	tag.font_size = 22
	tag.outline_size = 6
	tag.position.y = 2.2
	tag.modulate = Color(0.55, 1.0, 0.75)
	node.add_child(tag)
	remotes[id] = { "entry": e, "node": node, "to": Vector3.ZERO, "yaw": 0.0, "fresh": true }
	return remotes[id]

func _remote_gone(id: String) -> void:
	var r: Dictionary = remotes.get(id, {})
	if r.is_empty():
		return
	if float(r.entry.finished_at) < 0.0:
		r.entry.name = String(r.entry.name) + " (left)"
		r.entry.laps = -1
	(r.node as Node3D).visible = false
	_lobby_text()

func _on_net(event: String, d: Dictionary, from: String) -> void:
	match event:
		"go":
			if lobby != null and countdown == INF:
				_go(d.get("roster", []))
		"pos":
			if countdown == INF:
				_lobby_text()
				return
			var r := _remote(from)
			var p: Array = d.get("p", [0, 0, 0])
			r.to = Vector3(float(p[0]), float(p[1]), float(p[2]))
			r.yaw = float(d.get("y", 0.0))
		"fin":
			var r2 := _remote(from)
			if float(r2.entry.finished_at) < 0.0:
				r2.entry.finished_at = float(d.get("t", race.time))
				r2.entry.laps = race.laps_to_go
				race.results.append(r2.entry)

func _step_remotes(dt: float) -> void:
	if room == null:
		return
	_send_t -= dt
	if _send_t <= 0.0 and net.online():
		_send_t = 0.1
		var n: Node3D = player.node
		room.send("pos", { "p": [snappedf(n.position.x, 0.01), snappedf(n.position.y, 0.01), snappedf(n.position.z, 0.01)], "y": snappedf(n.rotation.y, 0.001) })
	for id in remotes:
		var r: Dictionary = remotes[id]
		var node: Node3D = r.node
		if bool(r.fresh) or node.position.distance_to(r.to) > 30.0:
			if r.to != Vector3.ZERO:
				node.position = r.to
				r.fresh = false
		else:
			node.position = node.position.lerp(r.to, minf(1.0, dt * 10.0))
			node.rotation.y = lerp_angle(node.rotation.y, float(r.yaw), minf(1.0, dt * 10.0))

## alone on the line: the track's pace sets your place (inside it, +6%, +12%)
func _pace_place() -> int:
	var kind := "pack" if track.pack() else ("street" if track.street() else "venue")
	var dist: float = track.span() * (race.laps_to_go if race.finish_frac >= 1.0 else race.finish_frac)
	var par: float = dist / float(PACE[kind])
	var me: Dictionary = race.player()
	var p := 1
	for k in [1.0, 1.06, 1.12]:
		if float(me.finished_at) > par * k:
			p += 1
	return p

func pace_time() -> float:
	var kind := "pack" if track.pack() else ("street" if track.street() else "venue")
	return track.span() * (race.laps_to_go if race.finish_frac >= 1.0 else race.finish_frac) / float(PACE[kind])

var _engine_on := false
var _lit_was := 0

func _exit_tree() -> void:
	Sound.loop_stop("race_engine")

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if venue and player:
		venue.follow(player.node.position)
	# the race had no sound at all: the engine idles on the grid and climbs with the speed, the lights beep
	if not _engine_on:
		_engine_on = true
		Sound.loop("race_engine", "engine", -10.0, 0.6)
	Sound.loop_set("race_engine", 0.6 + clampf(absf(player.speed) / maxf(float(player.profile.max_speed), 1.0), 0.0, 1.0) * 1.3, -10.0 + clampf(absf(player.speed) / 30.0, 0.0, 1.0) * 5.0)
	if online:
		_step_remotes(dt)
	if countdown == INF:
		hud.text = "WAITING ON THE LINE"
		_place_camera(dt)
		return
	if countdown > 0.0:
		countdown -= dt
		var lit := clampi(int(ceil((3.5 - countdown) / 0.7)), 0, 5)
		if lit != _lit_was:
			_lit_was = lit
			if lit > 0:
				Sound.sfx("click", -4.0, 0.0)
		for i in lights.size():
			(lights[i].material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if i < lit else 0.0
		if countdown <= 0.0:
			for l in lights:
				(l.material_override as StandardMaterial3D).emission = Color(0.1, 0.9, 0.2)
				(l.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0
			race.start()
			rhud.show_banner("GO")
			# the owner's campaign draft: a rival's needle on the street, NOVA on the line (VEHICLES_005 / 004)
			if _barks == null:
				_barks = preload("res://scripts/cinema/barks.gd").new()
				add_child(_barks)
			_barks.say("VEHICLES_005" if track.street() else "VEHICLES_004")
		hud.text = "GET READY" if countdown > 0.5 else "GO"
		hud.visible = false
		rhud.show_banner(str(clampi(int(ceil(countdown)), 1, 3)) if countdown > 0.0 else "GO")
		_place_camera(dt)
		return
	# the player's car
	var throttle: float = controls.move.y
	var steer: float = -controls.move.x
	if controls.touch_ui and not controls.scripted:
		# phone racing (owner's phone test, Nov 9: "racing sucks"): the car drives itself forward, the left thumb only
		# steers (pull the stick down to reverse), BRAKE slows for the corners, and a light steering assist holds the
		# racing line when the thumb is off the stick
		throttle = controls.move.y if controls.move.y < -0.45 else 1.0
		steer = -controls.move.x
		if absf(steer) < 0.12:
			var ahead: Vector3 = track.ahead(player.node.position, 16.0)
			var to2: Vector3 = ahead - player.node.position
			var err2 := wrapf(atan2(-to2.x, -to2.z) - player.node.rotation.y, -PI, PI)
			steer = clampf(err2 * 1.2, -0.4, 0.4)
	if not controls.touch_ui and not controls.scripted:
		throttle = (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0)
		steer = (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0)
	if autopilot:
		var aim: Vector3 = track.ahead(player.node.position, 14.0)
		var to: Vector3 = aim - player.node.position
		var err := wrapf(atan2(-to.x, -to.z) - player.node.rotation.y, -PI, PI)
		steer = clampf(err * 2.5, -1.0, 1.0)
		var pc: float = maxf(track.curvature_ahead(player.node.position, 26.0), track.curvature_ahead(player.node.position, 44.0) if track.tight() else 0.0)
		throttle = clampf((float(player.profile.max_speed) * (1.0 - (0.68 if track.tight() else 0.55) * pc) - player.speed) / 4.0, -1.0, 1.0)
	if race.finished or race.player().finished_at >= 0.0:
		throttle = 0.0
	_step_car(player, dt, throttle, steer, controls.brake(), controls.nitro())
	if player.nos_tank <= 0.02:
		controls.nitro_off()
	player.nitro_fx()
	player.drive_fx(dt)
	_step_riders()
	_step_mud(dt)
	# the rivals: aim at a point ahead on the centreline, ease off for the corners, skill sets the pace
	var ri := 0
	for r in rivals:
		var sc: RefCounted = r.sc
		var n: Node3D = sc.node
		var aim: Vector3 = track.ahead(n.position, 14.0)
		# each rival keeps its own lane (a fifth of the road's width off the centreline either side), and eases off
		# and steers wide of a car just ahead in it, so the grid does not converge into one rubbing pack
		var further: Vector3 = track.ahead(n.position, 24.0)
		var along := Vector3(further.x - aim.x, 0, further.z - aim.z).normalized()
		var right := Vector3(-along.z, 0, along.x)
		# each rival keeps its grid column's side of the road (track.gd `grid`: even slots one side, odd the other), the
		# rows alternating an inner and an outer line, so a big field gets away without cutting across each other
		var col := -1.0 if ri % 2 == 0 else 1.0
		var lane: float = col * track.width * (0.12 + 0.14 * float((ri / 2) % 2))
		var blocked := 0.0
		for other in [player] + rivals.map(func(q): return q.sc):
			if other == sc:
				continue
			var d: Vector3 = other.node.position - n.position
			var fwd: float = d.dot(sc.forward())
			var side: float = d.dot(right)
			if fwd > 0.0 and fwd < 9.0 and absf(side) < 2.6:
				blocked = maxf(blocked, 1.0 - fwd / 9.0)
				lane += (-3.0 if side > 0.0 else 3.0) * (1.0 - fwd / 9.0)
		aim += right * clampf(lane, -track.width * 0.5 + 1.5, track.width * 0.5 - 1.5)
		ri += 1
		var to := aim - n.position
		var want_yaw := atan2(-to.x, -to.z)
		var err := wrapf(want_yaw - n.rotation.y, -PI, PI)
		var curve: float = maxf(track.curvature_ahead(n.position, 26.0), track.curvature_ahead(n.position, 44.0) if track.tight() else 0.0)
		var top: float = float(sc.profile.max_speed) * float(r.skill) * (1.0 - (0.68 if track.tight() else 0.55) * curve)
		var thr := clampf((top - sc.speed) / 4.0, -1.0, 1.0)
		if blocked > 0.0 and sc.speed > 6.0:
			thr = minf(thr, 0.6 - blocked * 0.8)
		var e: Dictionary = r.entry
		if e.finished_at >= 0.0:
			thr = -0.2
		_step_car(sc, dt, thr, clampf(err * 2.5, -1.0, 1.0), 0.0)
	# the race
	var positions: Array = race.entries.map(func(e): return (e.node as Node3D).position)
	var was_done: bool = float(race.player().finished_at) >= 0.0
	race.tick(dt, positions)
	var me: Dictionary = race.player()
	if room and not was_done and float(me.finished_at) >= 0.0:
		room.send("fin", { "t": snappedf(float(me.finished_at), 0.01) })
	var place := race.position_of(me)
	hud.visible = false
	hud.text = "P%d / %d   LAP %d / %d   %s\n%d km/h%s" % [place, race.entries.size(), mini(me.laps + 1, race.laps_to_go), race.laps_to_go, _fmt(race.time - me.lap_start), int(absf(player.speed) * 3.6), ("   best " + _fmt(me.best_lap)) if me.best_lap > 0.0 else ""]
	if track.pack():
		# the owner's checkpoints passed this lap, and the distance left in the race
		var d_now: float = float(me.frac) * track.span() if me.armed or float(me.frac) < 0.5 or track.open() else 0.0
		var cp := 0
		for a in _cp:
			if float(a) - float(track.def.start) <= d_now + 1.0:
				cp += 1
		var left: float = maxf(0.0, (race.laps_to_go - int(me.laps)) * track.length - d_now)
		if race.finish_frac < 1.0:
			left = maxf(0.0, race.finish_frac * track.span() - d_now)
		hud.text += "   CP %d / %d   %.1f km to go" % [cp, _cp.size(), left / 1000.0]
		_hud_extra = "CP %d/%d · %.1f KM TO GO" % [cp, _cp.size(), left / 1000.0]
		# the championship's tracks name what's next on the route (the design's checkpoints)
		var cp_names: Array = track.def.get("checkpoint_names", [])
		if not cp_names.is_empty():
			_hud_extra += " · " + (("NEXT: " + String(cp_names[cp]).to_upper()) if cp < cp_names.size() else "FINISH")
	rhud.set_data({ "speed": player.speed, "top": float(player.profile.get("max_speed", 30.0)), "throttle": throttle,
		"nos": player.nos_tank, "has_nos": float(player.profile.get("nos", 0.0)) > 0.0, "boosting": player.boosting,
		"place": place, "cars": race.entries.size(), "lap": mini(me.laps + 1, race.laps_to_go), "laps": race.laps_to_go,
		"event": String(track.def.get("name", "")), "t_go": maxf(0.0, race.time), "lap_time": _fmt(race.time - me.lap_start), "best": _fmt(me.best_lap) if me.best_lap > 0.0 else "", "extra": _hud_extra }, dt)
	var lines: Array = []
	var i := 1
	for e in race.order():
		lines.append("%d  %s%s" % [i, e.name, ("  ✓" if e.finished_at >= 0.0 else "")])
		i += 1
	board.text = "\n".join(lines)
	if me.finished_at >= 0.0 and not _prize_paid:
		_finish()
	_contacts(dt)
	_place_camera(dt)

## grass slows a car, and the tyre walls stop it (the obstacle list); on a street circuit the barriers are the track's edge:
## a car that reaches one is held on the road and scrubs speed along it
func _step_car(sc: RefCounted, dt: float, throttle: float, steer: float, brake: float, boost := false) -> void:
	sc.step(dt, throttle, steer, brake, boost)
	if track.street():
		var n: Array = track.nearest(sc.node.position)
		var lim := track.width * 0.5 + 0.2
		if float(n[1]) > lim:
			var q := track.at(float(n[0]))
			var out := Vector3(sc.node.position.x - q.x, 0, sc.node.position.z - q.z).normalized()
			sc.node.position = Vector3(q.x + out.x * lim, sc.node.position.y, q.z + out.z * lim)
			sc.speed *= pow(0.3, dt)
		return
	if track.off_track(sc.node.position):
		# grass: no grip past a crawl (the rally and the mountain are rougher roads: off them is slower, not a stop)
		var crawl: float = float(sc.profile.max_speed) * (0.6 if bool(track.def.get("offroad", false)) else 0.35)
		if absf(sc.speed) > crawl:
			sc.speed = move_toward(sc.speed, signf(sc.speed) * crawl, (4.0 + absf(sc.speed) * 0.9) * dt)

## car on car is a shove, not a wall: the cars were each other's obstacle boxes, and the grid piled up on the first
## straight of a narrow street (everyone converging on the centreline at walking pace, each hit killing 60 % of the
## speed, the three of them stopped dead on one another). Now each car is three discs (nose, middle, tail) pushed
## apart from every other car's, both move, the faster one keeps most of its speed and takes a nudge of yaw.
const CAR_DISC := 1.15
func _contacts(dt: float) -> void:
	var cars: Array = [player]
	for r in rivals:
		cars.append(r.sc)
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var a: RefCounted = cars[i]
			var b: RefCounted = cars[j]
			var pa: Vector3 = a.node.position
			var pb: Vector3 = b.node.position
			if Vector2(pa.x - pb.x, pa.z - pb.z).length() > 9.0:
				continue
			var fa: Vector3 = a.forward()
			var fb: Vector3 = b.forward()
			var hit := false
			for ka: float in [-1.0, 0.0, 1.0]:
				var ca: Vector3 = pa + fa * ka * StreetCar.HALF_LENGTH
				for kb: float in [-1.0, 0.0, 1.0]:
					var cb: Vector3 = pb + fb * kb * StreetCar.HALF_LENGTH
					var d := Vector2(ca.x - cb.x, ca.z - cb.z)
					var dist := d.length()
					if dist >= CAR_DISC * 2.0:
						continue
					var push := (CAR_DISC * 2.0 - dist) * 0.5
					var n := d / dist if dist > 0.001 else Vector2(1, 0)
					a.node.position += Vector3(n.x, 0, n.y) * push
					b.node.position -= Vector3(n.x, 0, n.y) * push
					pa = a.node.position
					pb = b.node.position
					hit = true
			if hit:
				# the closing speed decides the cost: a car running into another at more than a jog loses nearly half the
				# closing speed (never thrown into reverse) and shoves the other on a little; two cars rubbing along
				# side by side at the same pace, or nosing off the grid together, only get pushed apart
				var ab := Vector3(pb.x - pa.x, 0, pb.z - pa.z).normalized()
				var rel: float = (fa * a.speed - fb * b.speed).dot(ab)   # > 0: a closing on b
				var closing: RefCounted = a if rel > 0.0 else b
				var other: RefCounted = b if rel > 0.0 else a
				var r := absf(rel)
				if r > 2.0:
					closing.speed = maxf(closing.speed - r * 0.45, minf(closing.speed, 0.0))
					if other.speed >= 0.0:
						other.speed += r * 0.15
					a.hits += 1   # a bump counts as a hit (crash damage, the HUD); rubbing does not
					b.hits += 1

func _place_camera(dt: float) -> void:
	var n: Node3D = player.node
	var look: Vector2 = controls.take_look() if controls else Vector2.ZERO
	cam_yaw -= look.x * 0.0045
	cam_yaw = lerp_angle(cam_yaw, n.rotation.y, minf(1.0, 2.5 * dt) if look.x == 0.0 else 0.0)
	var pivot := n.position + Vector3(0, 1.4, 0)
	var back := Vector3(sin(cam_yaw), 0.28, cos(cam_yaw)).normalized()
	var want := pivot + back * 8.5
	var k := 1.0 if dt >= 1.0 else 1.0 - exp(-10.0 * dt)
	cam.position = cam.position.lerp(want, k)
	cam.look_at(pivot + Vector3(0, 0.6, 0))
	# an upright phone keeps the width of the road in view rather than the sky
	var vs := get_viewport_rect().size
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vs.y > vs.x else Camera3D.KEEP_HEIGHT
	cam.fov = 78.0 if vs.y > vs.x else 62.0
	if fx and player:
		fx.step(minf(dt, 0.05), cam, player)

static func _fmt(t: float) -> String:
	if t <= 0.0:
		return "--:--.-"
	return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]

## the chequered flag: the best lap to drive_records, the prize into the profile
func _finish() -> void:
	_prize_paid = true
	var me: Dictionary = race.player()
	var rec := Records.new()
	rec.load_records()
	var prev: float = float(rec.best.get(vehicle_id, 0.0))
	if me.best_lap > 0.0 and (prev <= 0.0 or me.best_lap < prev):
		rec.best[vehicle_id] = me.best_lap
	rec.laps[vehicle_id] = int(rec.laps.get(vehicle_id, 0)) + me.laps
	rec.save_records()
	var solo := online and race.entries.size() == 1
	var place_won: int = _pace_place() if solo else race.position_of(me)
	var table: Array = track.def.prize
	var prize: int = int(table[mini(place_won - 1, table.size() - 1)]) if solo else race.prize()
	var profile := { "xp": 0, "nex": 0, "level": 1 }
	var f := FileAccess.open(PROFILE, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			profile.merge(d, true)
	var res := Progression.grant(profile, "race", prize, 150, "Race")
	for l in res.lines:
		controls.toast(String(l))
	var season_lines := ""
	if season and not online:
		var champ := Championship.load_or_fresh()
		var career := StreetCareer.load_or_fresh()
		season_result = champ.record(track_id, race.order().map(func(e): return String(e.name)), career)
		if season_result.scored:
			champ.save()
			career.save()
			var rows: Array = champ.standings()
			season_lines = "\nROUND %d · +%d PTS · CHAMPIONSHIP P%d" % [season_result.round, season_result.points, champ.position_of(Championship.PLAYER)]
			for i in mini(5, rows.size()):
				season_lines += "\n%d. %s  %d" % [i + 1, rows[i][0], rows[i][1]]
			if season_result.rep.has("rep"):
				season_lines += "\n+%d street rep%s" % [int(season_result.rep.rep), ("  · " + String(season_result.rep.tier_up)) if String(season_result.rep.get("tier_up", "")) != "" else ""]
			if season_result.done:
				if int(season_result.bonus) > 0:
					Progression.grant(profile, "race", int(season_result.bonus), 500, "World Street Championship")
				season_lines += "\n%s · %s%s" % ["SEASON OVER", "YOU ARE " + Championship.TITLE.to_upper() if season_result.title != "" else String(season_result.champion) + " TAKES THE TITLE", ("  +%d Nex" % int(season_result.bonus)) if int(season_result.bonus) > 0 else ""]
			else:
				season_lines += "\nNEXT: ROUND %d · %s" % [season_result.round + 1, String(Track.def_of(champ.next_round()).get("name", ""))]
		else:
			season_lines = "\nPRACTICE · this round is already scored"
	(load("res://scripts/progress/safe_save.gd") as GDScript).write(PROFILE, JSON.stringify(profile))   # crash-safe (progress/safe_save.gd)
	finish_panel = PanelContainer.new()
	finish_panel.set_anchors_preset(Control.PRESET_CENTER)
	finish_panel.position = Vector2(-170, -90)
	var v := VBoxContainer.new()
	finish_panel.add_child(v)
	var t := Label.new()
	t.text = "P%d · %s\n%s\n+%d Nex   +150 XP" % [place_won, String(track.def.name), ("%s · the track's pace %s" % [_fmt(float(me.finished_at)), _fmt(pace_time())]) if solo else ("time " + _fmt(float(me.finished_at)) if track.open() else "best lap " + _fmt(me.best_lap)), prize] + season_lines
	t.add_theme_font_size_override("font_size", 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var b := Button.new()
	b.text = "LEAVE THE TRACK"
	b.custom_minimum_size = Vector2(300, 48)
	b.pressed.connect(func(): closed.emit())
	v.add_child(b)
	add_child(finish_panel)
