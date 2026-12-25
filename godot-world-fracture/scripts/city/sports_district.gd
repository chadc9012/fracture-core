extends "res://scripts/city/casino_interior.gd"
## The sports district, three places in one scene (the casino's helpers, figures and crowd are reused):
##  - PULSE ARENA: the home of the Nexus Voltage — a maple court under a centre-hung scoreboard, a full seating bowl with a
##    crowd on its feet, ribbon boards, benches and the scorer's table, and a game in progress.
##  - SUNSET COURTS: floodlit street courts by the water with palms, chain-link, a mural wall, bleachers and pickup games.
##  - SUNSET TENNIS CLUB: a floodlit hard court behind the street courts' mural wall, palms and a chain-link fence, an
##    umpire's chair — and a match to play (tennis_view.gd over tennis_game.gd).
##  - SUNSET BEACH: a sand volleyball court on a wide white beach in the afternoon sun — turquoise shallows, striped
##    umbrellas and loungers, a pastel lifeguard tower, palms and dune grass along a boardwalk — and a 2 v 2 to play
##    (volley_view.gd over volley_game.gd; the owner's pictures 10 and 14).
##  - THE SUNSET SPRINT: a buoy course on the sea off Sunset Beach, raced in the fleet's speedboats against five rivals
##    (boat_race_view.gd over boat_race_game.gd).
##  - CONCRETE TIDE SKATEPARK: a poured-concrete park — two quarter pipes, a funbox with ledges and a rail, a flatbar,
##    a kicker, a bank up to a deck with a handrail — and a session to skate (skate_view.gd over skate_game.gd).
##  - IRON PULSE FITNESS: a gym floor — squat racks, benches and barbells, dumbbell racks, cable towers, treadmills and
##    bikes, kettlebells, heavy bags and a boxing ring, mirrors and screens, people training.
## All original names. NEXT VIEW and the place buttons move between them.

const ARENA := Vector3(0, 0, 0)
const COURTS := Vector3(420, 0, 0)
const GYM := Vector3(-420, 0, 0)
## the Sunset Tennis Club, through the mural wall north of the street courts (Dec 6, the owner's activities list)
const TENNIS := Vector3(420, 0, -75)
## Sunset Beach, out along the shore past the street courts, far enough that the district's night stays out of its day
const BEACH := Vector3(1400, 0, 0)
const Beaches := preload("res://scripts/world/beaches.gd")
## the Concrete Tide skatepark, inland past the beach in the same afternoon (its surface is skate_game.gd's own)
const SKATE := Vector3(2600, 0, 0)
const Skate := preload("res://scripts/sports/skate_game.gd")
const HOME := Color(0.1, 0.85, 1.0)
const AWAY := Color(1.0, 0.45, 0.1)

func _ready() -> void:
	_views = [
		["PULSE ARENA", ARENA + Vector3(0, 7.5, 13.2), ARENA + Vector3(0, 1.2, -1)],
		["PULSE ARENA — COURTSIDE", ARENA + Vector3(-9, 1.3, 9.2), ARENA + Vector3(6, 2.2, -2)],
		["PULSE ARENA — THE BOWL", ARENA + Vector3(15.5, 1.7, 4), ARENA + Vector3(-22, 9, -8)],
		["SUNSET COURTS", COURTS + Vector3(-24, 5.0, 22), COURTS + Vector3(0, 0.5, -2)],
		["SUNSET COURTS — BASELINE", COURTS + Vector3(-17, 1.6, -4), COURTS + Vector3(-2, 2.6, -4)],
		["IRON PULSE — FREE WEIGHTS", GYM + Vector3(-6, 1.7, 1.5), GYM + Vector3(-13, 1.0, -9)],
		["IRON PULSE — CARDIO", GYM + Vector3(5, 1.8, 2.5), GYM + Vector3(12, 0.9, -6)],
		["IRON PULSE — THE RING", GYM + Vector3(4, 2.6, -2), GYM + Vector3(13, 1.2, 7.5)],
		["SUNSET TENNIS CLUB", TENNIS + Vector3(-21, 7.5, 16), TENNIS + Vector3(0, 0.5, 0)],
		["SUNSET TENNIS — BASELINE", TENNIS + Vector3(-16.5, 1.8, 2.5), TENNIS + Vector3(4, 1.2, -1)],
		["SUNSET BEACH", BEACH + Vector3(-18, 6.0, 17), BEACH + Vector3(0, 1.0, -5)],
		["SUNSET BEACH — THE NET", BEACH + Vector3(-4.5, 1.7, -7.0), BEACH + Vector3(3, 1.5, 5)],
		["CONCRETE TIDE SKATEPARK", SKATE + Vector3(-24, 10, 22), SKATE + Vector3(0, 0, 0)],
		["CONCRETE TIDE — THE QUARTER", SKATE + Vector3(7, 2.2, -2), SKATE + Vector3(0, 1.6, -12)],
	]
	_rng.seed = 91
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04)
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
	_environment()
	_arena()
	_courts()
	_gym()
	_tennis_club()
	_beach()
	_skatepark()
	_merge_static()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	cam.far = 2000.0
	world.add_child(cam)
	cam.current = true
	var row := HBoxContainer.new()
	row.position = Vector2(16, 16)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var add := func(text: String, f: Callable) -> void:
		var b := Button.new()
		b.text = text
		b.pressed.connect(f)
		row.add_child(b)
	add.call("← STREET", func(): closed.emit())
	add.call("NEXT VIEW", func(): show_view(_view + 1))
	add.call("ARENA", func(): show_view(0))
	add.call("STREET COURTS", func(): show_view(3))
	add.call("GYM", func(): show_view(5))
	add.call("TENNIS", func(): show_view(TENNIS_VIEW))
	add.call("BEACH", func(): show_view(BEACH_VIEW))
	add.call("SKATEPARK", func(): show_view(SKATE_VIEW))
	add.call("PLAY 3V3", func(): play_hoops())
	add.call("PLAY TENNIS", func(): play_tennis())
	add.call("PLAY VOLLEYBALL", func(): play_volley())
	add.call("WATER RACE", func(): play_boat_race())
	add.call("SKATE", func(): play_skate())
	add.call("TREADMILL", func(): play_workout("treadmill"))
	add.call("BENCH PRESS", func(): play_workout("bench"))
	add.call("HEAVY BAG", func(): play_workout("bag"))
	_buttons = row
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", HOME)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_title.add_theme_constant_override("outline_size", 6)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_title.position = Vector2(20, -56)
	add_child(_title)
	show_view(0)

const TENNIS_VIEW := 8
const BEACH_VIEW := 10
const SKATE_VIEW := 12
func show_view(i: int) -> void:
	_view = posmod(i, _views.size())
	if hoops or tennis or volley or workout or boat or skate:
		return
	if _we:
		# the tennis club shares the street courts' night (the same lot, over the wall); the beach has its own afternoon
		var day := _view >= BEACH_VIEW
		_we.environment = _envs["beach" if day else ("arena" if _view <= 2 else ("courts" if _view <= 4 or _view >= TENNIS_VIEW else "gym"))]
		_moon.visible = not day
		_sun.visible = day
	cam.position = _views[_view][1]
	cam.look_at(_views[_view][2])
	_title.text = "SPORTS DISTRICT · " + String(_views[_view][0])

# --------------------------------------------------------------------------------------------- light and grade
## one environment per place, swapped with the view (one world holds all three): the arena graded like an NBA 2K
## broadcast (black beyond the lights, a dim neutral ambient so the floor carries the picture, clean contrast, a little
## bloom off the rig); the street courts NBA Street's night (deep blue sky, a cool ambient, warm floods in a light haze,
## punchy colour); the gym keeps the district's old look
var _we: WorldEnvironment
var _envs := {}
var _moon: DirectionalLight3D
var _sun: DirectionalLight3D
func _environment() -> void:
	var fp := Data.forward_plus()
	var arena := Environment.new()
	arena.background_mode = Environment.BG_COLOR
	arena.background_color = Color(0.008, 0.01, 0.016)
	arena.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	arena.ambient_light_color = Color(0.5, 0.52, 0.58)
	arena.ambient_light_energy = 0.45
	arena.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	arena.tonemap_mode = Environment.TONE_MAPPER_ACES
	arena.tonemap_exposure = 0.95
	arena.tonemap_white = 6.0
	arena.ssr_enabled = fp
	arena.ssr_max_steps = 96
	arena.ssr_fade_in = 0.1
	arena.ssr_fade_out = 1.5
	arena.ssr_depth_tolerance = 0.3
	arena.ssao_enabled = fp
	arena.ssao_intensity = 1.4
	arena.glow_enabled = true
	arena.glow_intensity = 0.55
	arena.glow_bloom = 0.04
	arena.glow_hdr_threshold = 1.25
	arena.adjustment_enabled = true
	arena.adjustment_contrast = 1.1
	arena.adjustment_saturation = 1.12
	arena.adjustment_brightness = 1.0
	_envs["arena"] = arena
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.01, 0.02, 0.07)
	sky.sky_horizon_color = Color(0.09, 0.08, 0.2)
	sky.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sky.ground_horizon_color = Color(0.1, 0.07, 0.16)
	sky.sun_angle_max = 0.0
	var sk := Sky.new()
	sk.sky_material = sky
	var courts := Environment.new()
	courts.background_mode = Environment.BG_SKY
	courts.sky = sk
	courts.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	courts.ambient_light_color = Color(0.42, 0.5, 0.75)
	courts.ambient_light_energy = 0.7
	courts.tonemap_mode = Environment.TONE_MAPPER_ACES
	courts.tonemap_exposure = 1.15
	courts.ssao_enabled = fp
	courts.glow_enabled = true
	courts.glow_intensity = 0.9
	courts.glow_bloom = 0.1
	courts.glow_hdr_threshold = 1.0
	courts.fog_enabled = true
	courts.fog_light_color = Color(0.35, 0.3, 0.42)
	courts.fog_density = 0.0035
	courts.fog_sky_affect = 0.15
	courts.adjustment_enabled = true
	courts.adjustment_contrast = 1.16
	courts.adjustment_saturation = 1.25
	_envs["courts"] = courts
	var gym := Environment.new()
	var gsky := ProceduralSkyMaterial.new()
	gsky.sky_top_color = Color(0.008, 0.01, 0.035)
	gsky.sky_horizon_color = Color(0.05, 0.03, 0.11)
	var gs := Sky.new()
	gs.sky_material = gsky
	gym.background_mode = Environment.BG_SKY
	gym.sky = gs
	gym.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	gym.ambient_light_color = Color(0.55, 0.42, 0.5)
	gym.ambient_light_energy = 1.25
	gym.tonemap_mode = Environment.TONE_MAPPER_AGX
	gym.tonemap_exposure = 1.2
	gym.ssr_enabled = fp
	gym.ssao_enabled = fp
	gym.glow_enabled = true
	gym.glow_intensity = 1.0
	gym.glow_bloom = 0.15
	gym.glow_hdr_threshold = 0.95
	_envs["gym"] = gym
	_we = WorldEnvironment.new()
	_we.environment = arena
	world.add_child(_we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -140, 0)
	moon.light_energy = 0.2
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	world.add_child(moon)
	_moon = moon
	# the beach's afternoon (the owner's pictures 10 and 14): a deep blue sky paling to a hazy horizon, a warm sun high
	# over the sea's shoulder throwing crisp shadows on the sand, the ambient from the sky so the shade stays blue
	var bsky := ProceduralSkyMaterial.new()
	bsky.sky_top_color = Color(0.16, 0.38, 0.78)
	bsky.sky_horizon_color = Color(0.68, 0.8, 0.9)
	bsky.ground_horizon_color = Color(0.68, 0.78, 0.84)
	bsky.ground_bottom_color = Color(0.3, 0.42, 0.5)
	bsky.sun_angle_max = 25.0
	bsky.sun_curve = 0.12
	var bs := Sky.new()
	bs.sky_material = bsky
	var beach := Environment.new()
	beach.background_mode = Environment.BG_SKY
	beach.sky = bs
	beach.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	beach.ambient_light_energy = 0.6
	beach.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	beach.tonemap_mode = Environment.TONE_MAPPER_ACES
	beach.tonemap_exposure = 0.85
	beach.tonemap_white = 6.0
	beach.ssao_enabled = fp
	beach.ssao_intensity = 1.2
	beach.glow_enabled = true
	beach.glow_intensity = 0.4
	beach.glow_bloom = 0.03
	beach.glow_hdr_threshold = 1.4
	beach.fog_enabled = true
	beach.fog_light_color = Color(0.72, 0.82, 0.9)
	beach.fog_density = 0.0012
	beach.fog_sky_affect = 0.0
	beach.adjustment_enabled = true
	beach.adjustment_contrast = 1.06
	beach.adjustment_saturation = 1.12
	_envs["beach"] = beach
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 155, 0)
	_sun.light_energy = 1.1
	_sun.light_color = Color(1.0, 0.92, 0.78)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	_sun.visible = false
	world.add_child(_sun)

# --------------------------------------------------------------------------------------------- shared pieces
## a basketball court surface with its lines, centred at `at`; the plane is `size` (the playing area is 28 x 15 in its
## middle). `wood` is the arena's maple as NBA 2K draws it: clear-coated and glossy, the keys and the apron stained in the
## home colour with the grain showing through, crisp lines. Else NBA Street's asphalt: the court paint faded and chipped,
## lines broken, cracks, oil stains and patches (owner, Dec 1: "look like NBA streets and 2k")
func _court(at: Vector3, wood: bool, key: Color, field: Color, size := Vector2(32, 18)) -> void:
	var m := _shader("""
shader_type spatial;
uniform bool wood = true;
uniform vec3 key_col : source_color = vec3(0.0, 0.5, 0.7);
uniform vec3 field : source_color = vec3(0.2, 0.4, 0.3);
uniform vec2 size = vec2(32.0, 18.0);
uniform sampler2D surf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_surf = false;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n(p) * 0.5 + n(p * 2.03) * 0.25 + n(p * 4.1) * 0.125 + n(p * 8.3) * 0.0625; }
float line(float d, float w) { return 1.0 - smoothstep(w * 0.5, w * 0.5 + 0.015, abs(d)); }
void fragment() {
	// court space in metres: x along the length, z across; the playing area is 28 x 15 round the middle
	vec2 p = vec2((UV.x - 0.5) * size.x, (UV.y - 0.5) * size.y);
	vec2 a = abs(p);
	bool inside = a.x < 14.0 && a.y < 7.5;
	float l = 0.0;
	float w = 0.055;
	l = max(l, line(a.x - 14.0, w) * step(a.y, 7.5 + w));
	l = max(l, line(a.y - 7.5, w) * step(a.x, 14.0 + w));
	l = max(l, line(p.x, w) * step(a.y, 7.5));
	l = max(l, line(length(p) - 1.8, w));
	l = max(l, line(length(p) - 0.6, w));
	l = max(l, line(a.y - 2.45, w) * step(14.0 - 5.8, a.x) * step(a.x, 14.0));
	l = max(l, line(a.x - (14.0 - 5.8), w) * step(a.y, 2.45));
	l = max(l, line(length(vec2(a.x - (14.0 - 5.8), p.y)) - 1.8, w) * step(a.x, 14.0 - 5.8));
	vec2 hoop = vec2(14.0 - 1.575, 0.0);
	float arc = line(length(vec2(a.x - hoop.x, p.y)) - 6.75, w) * step(a.x, hoop.x + 0.01) * step(a.y, 6.6);
	float corner = line(a.y - 6.6, w) * step(hoop.x, a.x) * step(a.x, 14.0);
	l = max(l, max(arc, corner));
	// the restricted-area arc under each rim
	l = max(l, line(length(vec2(a.x - hoop.x, p.y)) - 1.25, w) * step(a.x, hoop.x));
	float in_key = step(a.x, 14.0) * step(14.0 - 5.8, a.x) * step(a.y, 2.45);
	float in_centre = step(length(p), 1.8);
	vec3 base;
	if (wood) {
		vec3 tex = has_surf ? texture(surf, p * 0.42).rgb : vec3(0.55, 0.4, 0.25);
		float lum = dot(tex, vec3(0.333));
		// honey maple: the boards' own tone, warmed, a little board-to-board variation
		float board = h(vec2(floor(p.y / 0.057), floor((p.x + h(vec2(floor(p.y / 0.057), 2.0)) * 4.0) / 2.2)));
		base = tex * vec3(1.32, 1.08, 0.78) * (0.92 + 0.16 * board);
		// the keys, the centre circle and the apron stained in the team colour: the grain still shows
		vec3 stain = key_col * (0.55 + 0.9 * lum);
		base = mix(base, stain, max(in_key, in_centre * 0.85) * 0.82);
		if (!inside) base = mix(base * 0.7, key_col * (0.3 + 0.5 * lum), 0.78);
		base = mix(base, vec3(0.98, 0.98, 0.97), l);
		ALBEDO = base;
		// the clear coat: a mirror-ish gloss, a touch rougher where the boards' grain is deep
		ROUGHNESS = mix(0.09, 0.2, 1.0 - lum) * (1.0 - 0.4 * l);
		SPECULAR = 0.6;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.04;
		if (has_surf) { NORMAL_MAP = texture(surf_n, p * 0.42).xyz; NORMAL_MAP_DEPTH = 0.35; }
	} else {
		vec3 tex = has_surf ? texture(surf, p * 0.3).rgb : vec3(0.35);
		float lum = dot(tex, vec3(0.333));
		vec3 bare = tex * vec3(0.95, 0.95, 1.0) * 0.85;
		// wear: where feet go most (the keys, under the rims, the middle) the paint is gone to the asphalt
		float traffic = max(in_key * 0.7, exp(-length(vec2(a.x - 12.0, p.y)) * 0.25) * 0.9) + exp(-length(p) * 0.35) * 0.3;
		float wear = smoothstep(0.35, 0.75, fbm(p * 0.9) + traffic * 0.45);
		vec3 paint = field * (0.55 + 0.7 * lum);
		vec3 keyp = key_col * (0.5 + 0.8 * lum);
		base = inside ? mix(paint, keyp, in_key) : bare;
		base = mix(base, bare, wear * 0.85);
		// sun-bleached: the paint's colour washed toward grey in big soft patches
		base = mix(base, vec3(dot(base, vec3(0.33))) * 1.1, smoothstep(0.45, 0.8, fbm(p * 0.25 + 7.0)) * 0.45);
		// cracks: thin dark seams along a coarse noise's contours, and a tar-sealed one or two
		float cn = fbm(p * 0.32 + 13.0);
		float crack = 1.0 - smoothstep(0.0015, 0.006, abs(cn - 0.5));
		crack *= step(0.6, n(p * 0.5 + 3.3));
		base = mix(base, vec3(0.03), crack * 0.9);
		// oil and gum stains, dark blotches
		float stain = smoothstep(0.8, 0.9, n(p * 3.1 + 21.0)) * smoothstep(0.5, 0.7, n(p * 0.4 + 5.0)) * 0.6;
		base *= 1.0 - stain * 0.55;
		// the lines: chipped and broken where worn
		float chip = (0.55 + 0.45 * step(0.3, n(p * 2.2))) * (1.0 - wear * 0.6) * step(0.12, n(p * 9.0));
		base = mix(base, vec3(0.92, 0.92, 0.88) * (0.8 + 0.2 * lum), l * chip);
		ALBEDO = base;
		ROUGHNESS = 0.82 + 0.15 * wear - 0.3 * stain;
		SPECULAR = 0.35;
		if (has_surf) { NORMAL_MAP = texture(surf_n, p * 0.3).xyz; NORMAL_MAP_DEPTH = 1.1; }
	}
}
""", {"wood": wood, "key_col": key, "field": field, "size": size})
	var set := "wood_floor" if wood else "asphalt_02"
	if Materials.has(set):
		m.set_shader_parameter("surf", load("res://textures/pbr/%s_diff.jpg" % set))
		m.set_shader_parameter("surf_n", load("res://textures/pbr/%s_nor.jpg" % set))
		m.set_shader_parameter("has_surf", true)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	fl.mesh = pm
	fl.material_override = m
	fl.position = at + Vector3(0, 0.01, 0)
	world.add_child(fl)

## a hoop at the end of the court (`dir` +1 east, -1 west): pole or stanchion, backboard, rim and net
func _hoop(at: Vector3, dir: float, arena: bool) -> void:
	var base_x := at.x + dir * (14.0 + (1.2 if arena else 0.6))
	var board_x := at.x + dir * (14.0 - 1.2)
	var pad := flat(Color(0.08, 0.08, 0.1), 0.6)
	if arena:
		_box(Vector3(1.6, 1.0, 2.0), Vector3(base_x + dir * 0.6, at.y + 0.5, at.z), pad)
		_box(Vector3(0.3, 3.0, 0.4), Vector3(base_x, at.y + 2.0, at.z), pad)
		var arm := _box(Vector3(2.6, 0.25, 0.25), Vector3((base_x + board_x) * 0.5, at.y + 3.55, at.z), flat(Color(0.75, 0.76, 0.8), 0.3, 0.8))
		arm.rotation.z = dir * 0.08
	else:
		_cyl(0.09, 3.4, Vector3(base_x, at.y + 1.7, at.z), flat(Color(0.25, 0.3, 0.32), 0.4, 0.8))
		_box(Vector3(absf(base_x - board_x), 0.1, 0.1), Vector3((base_x + board_x) * 0.5, at.y + 3.3, at.z), flat(Color(0.25, 0.3, 0.32), 0.4, 0.8))
	# backboard: glass with a white frame and target square
	var g := glass(Color(0.85, 0.92, 1.0, 0.25)) if arena else flat(Color(0.92, 0.92, 0.9), 0.6)
	_box(Vector3(0.04, 1.05, 1.8), Vector3(board_x, at.y + 3.4, at.z), g)
	var frame := flat(Color(0.95, 0.95, 0.95), 0.4)
	for dz: float in [-0.9, 0.9]:
		_box(Vector3(0.06, 1.05, 0.05), Vector3(board_x, at.y + 3.4, at.z + dz), frame)
	for dy: float in [-0.52, 0.52]:
		_box(Vector3(0.06, 0.05, 1.8), Vector3(board_x, at.y + 3.4 + dy, at.z), frame)
	_box(Vector3(0.05, 0.45, 0.04), Vector3(board_x - dir * 0.01, at.y + 3.27, at.z - 0.29), frame)
	_box(Vector3(0.05, 0.45, 0.04), Vector3(board_x - dir * 0.01, at.y + 3.27, at.z + 0.29), frame)
	_box(Vector3(0.05, 0.04, 0.6), Vector3(board_x - dir * 0.01, at.y + 3.48, at.z), frame)
	# rim at 3.05 m and a net
	var rim := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.215
	t.outer_radius = 0.235
	t.rings = 24
	rim.mesh = t
	rim.position = Vector3(board_x - dir * 0.38, at.y + 3.05, at.z)
	rim.material_override = flat(Color(1.0, 0.35, 0.05), 0.3, 0.6)
	world.add_child(rim)
	var net := flat(Color(0.95, 0.95, 0.95, 0.55), 0.8)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := _cyl(0.22, 0.42, rim.position + Vector3(0, -0.21, 0), net, null, 0.13, 12)
	(n.mesh as CylinderMesh).cap_top = false
	(n.mesh as CylinderMesh).cap_bottom = false

## Meshy models for the people on the courts and in the front rows (owner, Dec 1: "start with meshy" — the look pass's last
## scene). The players are rigged (idle / walk / run); the fans are static seated poses, ~1.2k triangles, for the multimesh
const MESHY_HOME := "res://models/characters/arena-player-home.glb"
const MESHY_AWAY := "res://models/characters/arena-player-away.glb"
const MESHY_FANS := ["res://models/characters/arena-fan-cheer.glb", "res://models/characters/arena-fan-woman.glb", "res://models/characters/arena-fan-older.glb"]
## the bowl's front rows that seat Meshy fans (the rows behind keep the light figures: ~6,000 seats in all)
const MESHY_FAN_ROWS := 3
## players jogging their loops: [node, centre, radius, angle, speed (rad/s), squash z]
var _ballers: Array = []
## every Meshy player standing or running on a court (hidden on the court a game is played on)
var _court_people: Array = []
const HoopsView := preload("res://scripts/sports/hoops_view.gd")
## the 3v3 game in play (hoops_view.gd), or null
var hoops: Node
var _buttons: Control

## a pickup game on the court the camera is at: Pulse Arena's floor, or Sunset Courts' north court
func play_hoops(seed := 0) -> void:
	if hoops or tennis or volley or workout or boat or skate:
		return
	var at := ARENA if _view <= 2 else (COURTS + Vector3(0, 0, -10) if _view <= 4 else ARENA)
	if _view > 4:
		show_view(0)
	for n: Node3D in _court_people:
		if is_instance_valid(n) and n.position.distance_to(at) < 18.0:
			n.visible = false
	hoops = HoopsView.new()
	add_child(hoops)
	hoops.start(world, cam, at, self, seed)
	hoops.closed.connect(end_hoops)
	_buttons.visible = false
	_title.visible = false

func end_hoops() -> void:
	if hoops == null:
		return
	hoops.stop()
	hoops.queue_free()
	hoops = null
	for n: Node3D in _court_people:
		if is_instance_valid(n):
			n.visible = true
	_buttons.visible = true
	_title.visible = true
	show_view(_view)

# --------------------------------------------------------------------------------------------- tennis
const TennisView := preload("res://scripts/sports/tennis_view.gd")
## the match in play (tennis_view.gd), or null
var tennis: Node

func play_tennis(seed := 0) -> void:
	if tennis or hoops or volley or workout or boat or skate:
		return
	show_view(TENNIS_VIEW)
	tennis = TennisView.new()
	add_child(tennis)
	tennis.start(world, cam, TENNIS, self, seed)
	tennis.closed.connect(end_tennis)
	_buttons.visible = false
	_title.visible = false

func end_tennis() -> void:
	if tennis == null:
		return
	tennis.stop()
	tennis.queue_free()
	tennis = null
	_buttons.visible = true
	_title.visible = true
	show_view(TENNIS_VIEW)

# --------------------------------------------------------------------------------------------- the gym's workouts
const WorkoutView := preload("res://scripts/sports/workout_view.gd")
const GYM_VIEW := 5
## the workout in progress (workout_view.gd), or null
var workout: Node

## train at Iron Pulse: "treadmill" (stamina), "bench" or "bag" (strength) — operator_skills.gd keeps what it builds
func play_workout(kind: String, seed := 0) -> void:
	if workout or volley or hoops or tennis or boat or skate:
		return
	show_view(GYM_VIEW)
	workout = WorkoutView.new()
	add_child(workout)
	workout.start(world, cam, GYM, kind, self, seed)
	workout.closed.connect(end_workout)
	_buttons.visible = false
	_title.visible = false

func end_workout() -> void:
	if workout == null:
		return
	workout.stop()
	workout.queue_free()
	workout = null
	_buttons.visible = true
	_title.visible = true
	show_view(GYM_VIEW)

# --------------------------------------------------------------------------------------------- beach volleyball
const VolleyView := preload("res://scripts/sports/volley_view.gd")
## the match in play (volley_view.gd), or null
var volley: Node

func play_volley(seed := 0) -> void:
	if volley or hoops or tennis or workout or boat or skate:
		return
	show_view(BEACH_VIEW)
	volley = VolleyView.new()
	add_child(volley)
	volley.start(world, cam, BEACH, self, seed)
	volley.closed.connect(end_volley)
	_buttons.visible = false
	_title.visible = false

func end_volley() -> void:
	if volley == null:
		return
	volley.stop()
	volley.queue_free()
	volley = null
	_buttons.visible = true
	_title.visible = true
	show_view(BEACH_VIEW)

# --------------------------------------------------------------------------------------------- water racing
const BoatRaceView := preload("res://scripts/sports/boat_race_view.gd")
## the race on the water off Sunset Beach (boat_race_view.gd), or null
var boat: Node

func play_boat_race(seed := 0) -> void:
	if boat or skate or volley or hoops or tennis or workout:
		return
	show_view(BEACH_VIEW)
	boat = BoatRaceView.new()
	add_child(boat)
	boat.start(world, cam, BEACH, self, seed)
	boat.closed.connect(end_boat_race)
	_buttons.visible = false
	_title.visible = false

func end_boat_race() -> void:
	if boat == null:
		return
	boat.stop()
	boat.queue_free()
	boat = null
	_buttons.visible = true
	_title.visible = true
	show_view(BEACH_VIEW)

# --------------------------------------------------------------------------------------------- skating
const SkateView := preload("res://scripts/sports/skate_view.gd")
## the session in progress (skate_view.gd), or null
var skate: Node

func play_skate(seed := 0) -> void:
	if skate or boat or volley or hoops or tennis or workout:
		return
	show_view(SKATE_VIEW)
	skate = SkateView.new()
	add_child(skate)
	skate.start(world, cam, SKATE, self, seed)
	skate.closed.connect(end_skate)
	_buttons.visible = false
	_title.visible = false

func end_skate() -> void:
	if skate == null:
		return
	skate.stop()
	skate.queue_free()
	skate = null
	_buttons.visible = true
	_title.visible = true
	show_view(SKATE_VIEW)

## the Concrete Tide skatepark: the riding surface is skate_game.gd's own height field turned into a mesh (so the
## quarter pipes, the funbox, the kicker and the bank are exactly what the skater rides), steel coping on the quarter
## pipes' lips, angle-iron on the funbox's ledges, round rails on posts, the quarter pipes' block sides and back walls
## painted up, a chain-link fence round it, a lawn with palms beyond, benches and light poles, and the park's name
func _skatepark() -> void:
	var o := SKATE
	var sg := Skate.new(0)
	# the lawn and the pad the park is poured on
	_box(Vector3(260, 0.2, 200), o + Vector3(0, -0.12, 0), flat(Color(0.32, 0.5, 0.22), 0.95))
	_box(Vector3(48, 0.1, 36), o + Vector3(0, -0.06, 0), Materials.pbr("concrete_pavement", Color(0.8, 0.79, 0.76), 4.0) if Materials.has("concrete_pavement") else flat(Color(0.7, 0.7, 0.68), 0.9))
	# the riding surface: a height field over the park at 0.2 m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -20.0
	var y0 := -14.6
	var step := 0.2
	var nx := int(40.0 / step) + 1
	var ny := int(29.2 / step) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * ny)
	for j in ny:
		for i in nx:
			hs[j * nx + i] = sg.height(Vector2(x0 + i * step, y0 + j * step))
	for j in ny - 1:
		for i in nx - 1:
			var q := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			for k in [0, 1, 2, 0, 2, 3]:
				var c: Vector2i = q[k]
				var px := x0 + c.x * step
				var py := y0 + c.y * step
				st.set_uv(Vector2(px, py) * 0.3)
				st.add_vertex(o + Vector3(px, hs[c.y * nx + c.x] + 0.002, py))
	st.generate_normals()
	var park := MeshInstance3D.new()
	park.mesh = st.commit()
	park.material_override = Materials.pbr("brushed_concrete", Color(0.86, 0.85, 0.82), 3.0) if Materials.has("brushed_concrete") else flat(Color(0.75, 0.74, 0.72), 0.85)
	world.add_child(park)
	var steel := flat(Color(0.7, 0.72, 0.75), 0.3, 0.9)
	var paint := [Color(0.95, 0.3, 0.45), Color(0.15, 0.75, 0.85), Color(1.0, 0.78, 0.15), Color(0.45, 0.85, 0.35)]
	# the quarter pipes: coping along the lip, block sides at the ends of the curve, a painted back wall
	for qi in Skate.QPS.size():
		var q: Dictionary = Skate.QPS[qi]
		var r: float = q.r
		var lip_y: float = float(q.y0) + float(q.dir) * r
		var len_x: float = float(q.x1) - float(q.x0)
		var cop := _cyl(0.045, len_x, o + Vector3(0, r + 0.02, lip_y), steel, null, -1.0, 12)
		cop.rotation.z = PI * 0.5
		var back_y: float = float(q.dir) * 14.7
		var wall := _box(Vector3(len_x + 0.6, r + 0.4, 0.3), o + Vector3(0, (r + 0.4) * 0.5, back_y), flat(Color(0.82, 0.81, 0.78), 0.9))
		wall.name = "QuarterBack"
		for sx in [-1.0, 1.0]:
			var sxp: float = (float(q.x1) + 0.15) if sx > 0.0 else (float(q.x0) - 0.15)
			_box(Vector3(0.3, r, absf(back_y - float(q.y0))), o + Vector3(sxp, r * 0.5, (back_y + float(q.y0)) * 0.5), flat(Color(0.78, 0.77, 0.74), 0.9))
		# a mural on the back wall's outer face: bold blocks of colour and the park's name
		for m in 5:
			var pc: Color = paint[(m + qi) % paint.size()]
			_box(Vector3(len_x / 5.0 - 0.3, r * 0.7, 0.02), o + Vector3(float(q.x0) + (m + 0.5) * len_x / 5.0, r * 0.55, back_y + float(q.dir) * 0.17), flat(pc, 0.8))
		_label("CONCRETE TIDE", o + Vector3(0, r * 0.6, back_y + float(q.dir) * 0.19), 0.0 if q.dir > 0 else PI, Color(1, 1, 1), 180, 0.01)
	# the ledges' angle iron and the rails on their posts
	for rl in Skate.RAILS:
		var a: Vector3 = rl[0]
		var b: Vector3 = rl[1]
		var wa := o + Vector3(a.x, a.z, a.y)
		var wb := o + Vector3(b.x, b.z, b.y)
		var mid := (wa + wb) * 0.5
		var d := wb - wa
		if String(rl[2]) == "ledge":
			var e := _box(Vector3(d.length(), 0.05, 0.05), mid + Vector3(0, -0.02, 0), steel)
			e.rotation.y = -atan2(d.z, d.x)
			continue
		var bar := _cyl(0.025, d.length(), mid, steel, null, -1.0, 10)
		bar.look_at_from_position(mid, wb, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		bar.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		for t in [0.06, 0.94]:
			var pp := wa.lerp(wb, t)
			var ground_h := sg.height(Vector2(pp.x - o.x, pp.z - o.z))
			_cyl(0.03, pp.y - ground_h, Vector3(pp.x, (pp.y + ground_h) * 0.5 + o.y, pp.z), steel, null, -1.0, 8)
	# the chain-link fence round the park, its posts, a gate gap on the south side
	var mesh := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 g = abs(fract(UV * vec2(120.0, 30.0) + vec2(UV.y * 30.0, 0.0)) - 0.5);
	if (min(g.x, g.y) > 0.1) discard;
	ALBEDO = vec3(0.55, 0.57, 0.6);
	METALLIC = 0.8;
	ROUGHNESS = 0.45;
}
""")
	for side in [[Vector3(0, 1.5, -16.5), 44.0, 0.0], [Vector3(-22, 1.5, 0), 33.0, PI * 0.5], [Vector3(22, 1.5, 0), 33.0, PI * 0.5], [Vector3(-12.5, 1.5, 16.5), 19.0, 0.0], [Vector3(12.5, 1.5, 16.5), 19.0, 0.0]]:
		var f := _box(Vector3(side[1], 3.0, 0.02), o + side[0], mesh, null, side[2])
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# benches and light poles along the outside, palms on the lawn
	var wood := flat(Color(0.5, 0.33, 0.2), 0.8)
	for bx in [-14.0, -6.0, 6.0, 14.0]:
		_box(Vector3(2.0, 0.08, 0.45), o + Vector3(bx, 0.45, 18.2), wood)
		_box(Vector3(1.8, 0.4, 0.1), o + Vector3(bx, 0.25, 18.2), steel)
	for lp in [Vector3(-23, 0, -17), Vector3(23, 0, -17), Vector3(-23, 0, 17), Vector3(23, 0, 17)]:
		_cyl(0.12, 9.0, o + lp + Vector3(0, 4.5, 0), steel, null, -1.0, 10)
		_box(Vector3(1.2, 0.3, 0.6), o + lp + Vector3(0, 9.1, 0), flat(Color(0.9, 0.9, 0.85), 0.4, 0.0, 1.0))
	for k in 14:
		var ang := TAU * k / 14.0
		_palm(o + Vector3(cos(ang) * 46.0, 0.0, sin(ang) * 38.0), 7.0 + (k % 3) * 1.5)
	_label("CONCRETE TIDE SKATEPARK", o + Vector3(0, 3.6, 16.6), PI, Color(1.0, 0.85, 0.25), 140, 0.01)

## Sunset Beach (the owner's pictures 10 and 14): a wide white beach falling to clear turquoise water, a regulation sand
## court (16 x 8, blue boundary straps, the net at 2.43 m on padded posts with its antennae and guy ropes, the ref's
## stand), rows of striped umbrellas and loungers toward the water, a pastel lifeguard tower, a boardwalk behind with
## palms, dune grass, a snack shack and a little bleacher, and the beach's own name on a board
func _beach() -> void:
	var o := BEACH
	# the owner's shoreline terrain shader (Dec 6) on the beach, keyed to the sea's level (his note: keep them identical).
	# The beach rises 1.6 m from the waterline to the court, so his wet band (1.35 m) is the strip at the water, the
	# court and the rows above it dry
	var water_y := o.y - 1.6
	var shore: ShaderMaterial = preload("res://scripts/world/coast_water.gd").sand_material(water_y)
	# the dry beach (the sea toward +z) to z = 8, then the slope down through the wet band into the water and under it
	_box(Vector3(600, 1.0, 77), o + Vector3(0, -0.5, -30.5), shore)
	var fall := atan2(6.4, 70.0)
	var slope := _box(Vector3(600, 1.0, 70.3), o + Vector3(0, -3.2 - 0.5 * cos(fall), 43.0 - 0.5 * sin(fall)), shore)
	slope.rotation.x = fall
	_box(Vector3(600, 1.0, 400), o + Vector3(0, -6.9, 278), shore)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 900)
	pm.subdivide_width = 192          # (his note: enough subdivision for the swell to roll onto the beach smoothly)
	pm.subdivide_depth = 128
	sea.mesh = pm
	sea.position = o + Vector3(0, -1.6, 25 + 450)
	# the owner's ocean & shoreline foam shader (Dec 6), his colours
	var wm: ShaderMaterial = preload("res://scripts/world/coast_water.gd").material()
	sea.material_override = wm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sea)
	preload("res://scripts/vfx/planar_reflection.gd").water(sea)   # true reflections on a graphics card (owner, Dec 25)
	# the court: the sand raked smooth inside, blue straps on the lines (anchored at the corners), the centre under the net
	_box(Vector3(22, 0.02, 14), o + Vector3(0, 0.005, 0), Materials.pbr("coast_sand_02", Color(1.0, 0.98, 0.93), 6.0))
	var strap := flat(Color(0.08, 0.32, 0.8), 0.6)
	var hl := 8.0
	var hw := 4.0
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.012, hw * 2.0 + 0.05), o + Vector3(sx * hl, 0.03, 0), strap)
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(hl * 2.0 + 0.05, 0.012, 0.05), o + Vector3(0, 0.03, sz * hw), strap)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.14, 0.02, 0.14), o + Vector3(sx * hl, 0.035, sz * hw), flat(Color(0.9, 0.9, 0.9), 0.5))
	# the net: a metre of black mesh hung under the white tape at 2.43, a band at the bottom, padded posts a metre
	# outside the sidelines, the red-and-white antennae over each sideline, guy ropes out to the sand
	var mesh := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 g = abs(fract(UV * vec2(85.0, 10.0)) - 0.5);
	if (min(g.x, g.y) > 0.08) discard;
	ALBEDO = vec3(0.04, 0.04, 0.05);
	ROUGHNESS = 0.9;
}
""")
	var post_z := hw + 1.0
	var net := _box(Vector3(0.02, 0.92, post_z * 2.0), o + Vector3(0, 2.43 - 0.5, 0), mesh)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var white := flat(Color(0.96, 0.96, 0.94), 0.55)
	_box(Vector3(0.04, 0.07, post_z * 2.0), o + Vector3(0, 2.43 - 0.035, 0), white)
	_box(Vector3(0.03, 0.05, post_z * 2.0), o + Vector3(0, 1.45, 0), white)
	var pad := flat(Color(0.08, 0.3, 0.75), 0.7)
	var steel := flat(Color(0.82, 0.84, 0.86), 0.35, 0.8)
	var red := flat(Color(0.88, 0.12, 0.1), 0.5)
	for sz: float in [-1.0, 1.0]:
		_cyl(0.05, 2.7, o + Vector3(0, 1.35, sz * post_z), steel, null, -1.0, 10)
		_cyl(0.13, 1.9, o + Vector3(0, 0.95, sz * post_z), pad, null, -1.0, 12)
		for k in 9:
			_cyl(0.006, 0.2, o + Vector3(0, 2.0 + k * 0.2 + 0.1, sz * hw), red if k % 2 == 0 else white, null, -1.0, 5)
		# the guy rope: from the post's top out to a stake in the sand along the net's line
		var a := o + Vector3(0, 2.65, sz * post_z)
		var b := o + Vector3(0, 0.05, sz * (post_z + 2.4))
		var rope := _cyl(0.008, a.distance_to(b), (a + b) * 0.5, white, null, -1.0, 4)
		rope.rotation.x = -sz * atan2(2.4, 2.6)
		_cyl(0.03, 0.25, b + Vector3(0, 0.08, 0), steel, null, -1.0, 6)
	# the referee's stand at the net, on the boardwalk side
	var alu := flat(Color(0.88, 0.89, 0.9), 0.4, 0.6)
	for lx: float in [-0.3, 0.3]:
		for lz: float in [-0.3, 0.3]:
			_cyl(0.025, 1.9, o + Vector3(lx, 0.95, -(post_z + 1.0) + lz), alu, null, -1.0, 6)
	_box(Vector3(0.8, 0.07, 0.8), o + Vector3(0, 1.9, -(post_z + 1.0)), alu)
	_box(Vector3(0.8, 0.5, 0.05), o + Vector3(0, 2.2, -(post_z + 1.38)), pad)
	# a bleacher on the boardwalk side, a cooler and towels by the court
	var plank := Materials.pbr("wood_floor_deck", Color(0.95, 0.9, 0.82), 2.0)
	for k in 4:
		_box(Vector3(10, 0.08, 0.5), o + Vector3(-6.5, 0.35 + k * 0.4, -9.5 - k * 0.55), plank)
		_box(Vector3(10, 0.35 + k * 0.4, 0.06), o + Vector3(-6.5, (0.35 + k * 0.4) * 0.5, -9.27 - k * 0.55), alu)
	_box(Vector3(0.7, 0.45, 0.45), o + Vector3(10.5, 0.23, -5.5), flat(Color(0.9, 0.2, 0.15), 0.5))
	_box(Vector3(0.72, 0.06, 0.47), o + Vector3(10.5, 0.48, -5.5), white)
	for t: Array in [[Vector3(-4.0, 0.02, 7.2), Color(0.95, 0.4, 0.55)], [Vector3(3.0, 0.02, 7.6), Color(0.2, 0.75, 0.8)]]:
		_box(Vector3(0.9, 0.012, 1.8), o + t[0], flat(t[1], 0.9), null, 0.3)
	# the boardwalk behind: weathered deck planks on posts, a rail, palms along it in a line, dune grass in the sand
	var walk_z := -24.0
	_box(Vector3(220, 0.18, 5.0), o + Vector3(0, 0.45, walk_z), plank)
	for k in 45:
		_cyl(0.12, 0.6, o + Vector3(-108.0 + k * 4.9, 0.1, walk_z + 2.4), plank, null, -1.0, 6)
	_box(Vector3(220, 0.08, 0.1), o + Vector3(0, 1.45, walk_z + 2.45), plank)
	for k in 45:
		_box(Vector3(0.1, 1.0, 0.1), o + Vector3(-108.0 + k * 4.9, 1.0, walk_z + 2.45), plank)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for k in 17:
		_palm(o + Vector3(-64.0 + k * 8.0 + r.randf_range(-1.2, 1.2), 0, walk_z + 4.2 + r.randf_range(-0.4, 0.6)), r.randf_range(8.0, 12.0))
	var grass := flat(Color(0.56, 0.6, 0.3), 0.9)
	var straw := flat(Color(0.74, 0.68, 0.42), 0.9)
	for k in 70:
		var gx := r.randf_range(-90.0, 90.0)
		if absf(gx) < 16.0 and r.randf() < 0.7:
			continue
		var gz := walk_z + r.randf_range(3.0, 7.5)
		for b2 in 5:
			var blade := _cyl(0.05, r.randf_range(0.5, 0.95), o + Vector3(gx + r.randf_range(-0.35, 0.35), 0.3, gz + r.randf_range(-0.35, 0.35)), grass if b2 % 2 == 0 else straw, null, 0.0, 4)
			blade.rotation = Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
	# the snack shack on the boardwalk: a pastel hut with a striped awning and a counter, its name on the fascia
	var shack := o + Vector3(14, 0.55, walk_z - 4.5)
	_box(Vector3(7, 3.2, 4), shack + Vector3(0, 1.6, 0), flat(Color(0.74, 0.95, 0.84), 0.8))
	_box(Vector3(7.4, 0.25, 4.4), shack + Vector3(0, 3.3, 0), white)
	_box(Vector3(5, 1.4, 0.05), shack + Vector3(0, 1.9, 2.02), flat(Color(0.12, 0.1, 0.1), 0.6))
	_box(Vector3(5.2, 0.12, 0.6), shack + Vector3(0, 1.15, 2.25), white)
	for k in 7:
		var aw := _box(Vector3(1.0, 0.06, 1.6), shack + Vector3(-3.0 + k * 1.0, 2.9, 2.6), flat(Color(1.0, 0.55, 0.6) if k % 2 == 0 else Color(0.97, 0.96, 0.92), 0.8))
		aw.rotation.x = 0.35
	_label("SUNSET SHACK", shack + Vector3(0, 3.3, 2.23), 0.0, Color(0.1, 0.45, 0.55), 110, 0.0075)
	# the beach's lifeguard tower toward the water, facing the sea
	var tower := MeshInstance3D.new()
	tower.mesh = Beaches.tower_mesh(Color(1.0, 0.78, 0.8), Color(0.3, 0.78, 0.82))
	tower.material_override = Beaches._mat()
	tower.position = o + Vector3(26, 0, 4)
	world.add_child(tower)
	# umbrellas and loungers: rows between the court and the water, either side of a clear lane to the court
	var ucols := [[Color(0.95, 0.35, 0.3), Color(0.98, 0.97, 0.92)], [Color(0.2, 0.55, 0.9), Color(0.98, 0.97, 0.92)],
		[Color(0.98, 0.8, 0.25), Color(0.2, 0.6, 0.6)], [Color(0.3, 0.8, 0.6), Color(0.98, 0.97, 0.92)]]
	var pads := [Color(0.2, 0.55, 0.85), Color(0.95, 0.5, 0.35), Color(0.97, 0.95, 0.9), Color(0.3, 0.75, 0.7)]
	var umesh: Array = []
	for c: Array in ucols:
		umesh.append(Beaches.umbrella_mesh(c[0], c[1]))
	var lmesh: Array = []
	for c: Color in pads:
		lmesh.append(Beaches.lounger_mesh(c))
	var mat := Beaches._mat()
	for row in 2:
		for k in 16:
			var ux := -60.0 + k * 8.0 + (4.0 if row == 1 else 0.0)
			if absf(ux) < 14.0:
				continue
			var uz := 1.0 + row * 6.0 + r.randf_range(-0.6, 0.6)
			var u := MeshInstance3D.new()
			u.mesh = umesh[(k + row) % umesh.size()]
			u.material_override = mat
			u.position = o + Vector3(ux, 0, uz)
			u.rotation = Vector3(r.randf_range(-0.08, 0.08), r.randf() * TAU, r.randf_range(-0.08, 0.08))
			world.add_child(u)
			for side2: float in [-0.8, 0.8]:
				var l := MeshInstance3D.new()
				l.mesh = lmesh[(k + int(side2 > 0.0)) % lmesh.size()]
				l.material_override = mat
				l.position = o + Vector3(ux + side2, 0, uz - 0.4)
				l.rotation.y = PI + r.randf_range(-0.15, 0.15)        # the backs to the boardwalk, facing the sea
				world.add_child(l)
	# the name on a board past the rivals' end, facing down the court to the broadcast camera
	var sign_at := o + Vector3(14.5, 0, 0)
	for pz: float in [-2.6, 2.6]:
		_cyl(0.08, 3.0, sign_at + Vector3(0, 1.5, pz), plank, null, -1.0, 8)
	_box(Vector3(0.12, 1.1, 6.0), sign_at + Vector3(0, 2.6, 0), flat(Color(0.08, 0.36, 0.42), 0.8))
	_box(Vector3(0.16, 0.12, 6.1), sign_at + Vector3(0, 2.0, 0), flat(Color(1.0, 0.55, 0.6), 0.6))
	_label("SUNSET BEACH VOLLEY", sign_at + Vector3(-0.07, 2.62, 0), -PI * 0.5, Color(1.0, 0.97, 0.9), 110, 0.0068)
	# behind the boardwalk, the beachfront: a paved promenade and a row of art-deco hotels in the pastels (picture 14) —
	# stepped parapets, white eyebrow bands over dark window strips, porthole accents and a tall name fin on each
	_box(Vector3(220, 0.2, 10), o + Vector3(0, 0.1, -36), Materials.pbr("interlocking_concrete_pavers", Color(0.95, 0.9, 0.85), 3.0))
	var pastels := [Color(1.0, 0.78, 0.8), Color(0.74, 0.95, 0.84), Color(1.0, 0.95, 0.7), Color(0.76, 0.88, 1.0), Color(1.0, 0.84, 0.7), Color(0.86, 0.8, 1.0)]
	var names := ["THE CORALINE", "MARLOWE", "SEABREEZE", "PALMETTO", "AZURA", "LUNA MAR", "THE TIDEWAY", "HALCYON"]
	var glass := flat(Color(0.12, 0.2, 0.26), 0.15, 0.4)
	var hx := -66.0
	var hi := 0
	while hx < 70.0:
		var w := r.randf_range(14.0, 19.0)
		var h := r.randf_range(12.0, 20.0)
		var c: Color = pastels[hi % pastels.size()]
		var base := o + Vector3(hx + w * 0.5, 0, -50)
		_box(Vector3(w, h, 16), base + Vector3(0, h * 0.5, 0), flat(c, 0.85))
		_box(Vector3(w * 0.5, 2.4, 14), base + Vector3(0, h + 1.2, 0), flat(c, 0.85))          # the stepped crown
		_box(Vector3(w * 0.22, 1.4, 12), base + Vector3(0, h + 3.1, 0), flat(c.lightened(0.2), 0.85))
		var floors := int((h - 3.0) / 3.2)
		for f in floors:
			var y := 3.6 + f * 3.2
			_box(Vector3(w - 2.0, 1.3, 0.1), base + Vector3(0, y, 8.02), glass)
			_box(Vector3(w - 1.4, 0.18, 0.7), base + Vector3(0, y + 0.85, 8.3), white)              # the eyebrows
		_box(Vector3(w, 3.0, 0.1), base + Vector3(0, 1.5, 8.05), glass)                          # the lobby glass
		_box(Vector3(w + 0.3, 0.3, 2.0), base + Vector3(0, 3.1, 8.9), white)                     # the canopy
		# the name fin, standing off the facade's corner, its letters down it
		var fin_x := (w * 0.5 - 1.2) * (1.0 if hi % 2 == 0 else -1.0)
		_box(Vector3(0.35, h * 0.6, 1.6), base + Vector3(fin_x, h * 0.55, 8.9), white)
		var nm: String = names[hi % names.size()]
		var letters := ""
		for ch in nm.replace(" ", ""):
			letters += ch + "\n"
		var lab := _label(letters.strip_edges(), base + Vector3(fin_x, h * 0.55, 9.72), 0.0, Color(0.1, 0.55, 0.62) if hi % 2 == 0 else Color(0.95, 0.35, 0.45), 90, 0.009)
		lab.line_spacing = -18.0
		hi += 1
		hx += w + r.randf_range(1.5, 4.0)

## the Sunset Tennis Club: a hard court (blue inside the doubles lines, green run-off), every line of a real court in
## white, the net on its posts with the tape and the centre strap, a chain-link fence, floodlights, palms along the
## water side, the players' benches and the umpire's chair, and the club's name over the fence
func _tennis_club() -> void:
	var o := TENNIS
	var line := flat(Color(0.96, 0.96, 0.94), 0.6)
	_box(Vector3(46, 0.4, 32), o + Vector3(0, -0.2, 0), Materials.pbr("asphalt_02", Color(0.8, 0.8, 0.82), 4.0))
	_box(Vector3(36.6, 0.04, 18.3), o + Vector3(0, 0.02, 0), flat(Color(0.16, 0.4, 0.3), 0.75))
	_box(Vector3(23.77, 0.04, 10.97), o + Vector3(0, 0.03, 0), flat(Color(0.12, 0.28, 0.55), 0.75))
	var lw := 0.05
	var hl := 11.885
	var dw := 5.485
	var sw := 4.115
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(lw, 0.01, dw * 2.0), o + Vector3(sx * hl, 0.055, 0), line)          # baselines
		_box(Vector3(lw, 0.01, sw * 2.0), o + Vector3(sx * 6.40, 0.055, 0), line)        # service lines
		_box(Vector3(0.1, 0.01, lw), o + Vector3(sx * (hl - 0.05), 0.055, 0), line)      # centre marks
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(hl * 2.0, 0.01, lw), o + Vector3(0, 0.055, sz * dw), line)          # doubles sidelines
		_box(Vector3(hl * 2.0, 0.01, lw), o + Vector3(0, 0.055, sz * sw), line)          # singles sidelines
	_box(Vector3(12.8, 0.01, lw), o + Vector3(0, 0.055, 0), line)                         # the centre service line
	# the net: dark mesh to the tape, white tape and centre strap, posts outside the doubles lines
	var mesh := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 g = abs(fract(UV * vec2(420.0, 22.0)) - 0.5);
	if (min(g.x, g.y) > 0.12) discard;
	ALBEDO = vec3(0.05, 0.05, 0.06);
	ROUGHNESS = 0.9;
}
""")
	var post_z := dw + 0.914
	var net := _box(Vector3(0.02, 0.88, post_z * 2.0), o + Vector3(0, 0.47, 0), mesh)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0.05, 0.06, post_z * 2.0), o + Vector3(0, 0.914, 0), line)
	_box(Vector3(0.05, 0.9, 0.05), o + Vector3(0, 0.46, 0), line)
	var post := flat(Color(0.12, 0.3, 0.2), 0.4, 0.6)
	for sz: float in [-1.0, 1.0]:
		_cyl(0.04, 1.07, o + Vector3(0, 0.535, sz * post_z), post, null, -1.0, 10)
	# the chain-link fence (the street courts' weave) round the run-off
	var link := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 p = UV * vec2(260.0, 40.0);
	vec2 d = abs(fract(vec2(p.x + p.y, p.x - p.y) * 0.5) - 0.5);
	float wire = 1.0 - smoothstep(0.03, 0.08, min(d.x, d.y));
	if (wire < 0.5) discard;
	ALBEDO = vec3(0.16, 0.3, 0.22);
	METALLIC = 0.6;
	ROUGHNESS = 0.45;
}
""")
	var fpost := flat(Color(0.14, 0.28, 0.2), 0.4, 0.7)
	for side in 4:
		var along_x := side < 2
		var sgn := 1.0 if side % 2 == 0 else -1.0
		var length := 40.0 if along_x else 24.0
		var pos := o + (Vector3(0, 1.8, sgn * 12.0) if along_x else Vector3(sgn * 20.0, 1.8, 0))
		var f := _box(Vector3(length, 3.6, 0.02) if along_x else Vector3(0.02, 3.6, length), pos, link)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in int(length / 3.0) + 1:
			var t := -length * 0.5 + k * 3.0
			_cyl(0.04, 3.7, pos + (Vector3(t, 0, 0) if along_x else Vector3(0, 0, t)), fpost, null, -1.0, 6)
	# floodlights at the four corners, aimed in, and a soft wash so the court reads on a phone
	var head := flat(Color(1.0, 0.97, 0.9), 0.3, 0.0, 7.0)
	for px: float in [-16.0, 16.0]:
		for pz: float in [-11.0, 11.0]:
			_cyl(0.1, 10, o + Vector3(px, 5.0, pz), fpost, null, 0.07, 8)
			_box(Vector3(1.6, 0.5, 0.4), o + Vector3(px, 10, pz - signf(pz) * 0.3), head)
			var sp := SpotLight3D.new()
			sp.position = o + Vector3(px, 9.8, pz)
			sp.look_at_from_position(sp.position, o + Vector3(px * 0.35, 0, pz * 0.2))
			sp.light_energy = 16.0
			sp.spot_range = 30.0
			sp.spot_angle = 55.0
			sp.light_color = Color(1.0, 0.96, 0.88)
			sp.shadow_enabled = px < 0.0 and pz < 0.0
			world.add_child(sp)
	for x2: float in [-7.0, 7.0]:
		_light(o + Vector3(x2, 8.0, 0), Color(1.0, 0.95, 0.86), 2.8, 18.0)
	# the umpire's chair at the net, the players' benches either side of it, palms on the water side
	var white := flat(Color(0.92, 0.93, 0.9), 0.5)
	var dark := flat(Color(0.2, 0.22, 0.24), 0.6)
	var cz := -(post_z + 1.2)
	for lx: float in [-0.35, 0.35]:
		for lz: float in [-0.35, 0.35]:
			_cyl(0.03, 2.0, o + Vector3(lx, 1.0, cz + lz), white, null, -1.0, 6)
	_box(Vector3(0.9, 0.08, 0.9), o + Vector3(0, 2.0, cz), white)
	_box(Vector3(0.9, 0.6, 0.06), o + Vector3(0, 2.33, cz - 0.42), white)
	for bx: float in [-2.2, 2.2]:
		_box(Vector3(1.8, 0.08, 0.5), o + Vector3(bx, 0.45, cz - 0.4), dark)
		_box(Vector3(1.8, 0.45, 0.06), o + Vector3(bx, 0.7, cz - 0.62), dark)
	var r := RandomNumberGenerator.new()
	r.seed = 61
	for k in 5:
		_palm(o + Vector3(-16.0 + k * 8.0, 0, 14.5), r.randf_range(7.0, 10.0))
	# the club's name on a board on the far fence, lit from below
	_box(Vector3(9.0, 1.3, 0.12), o + Vector3(0, 2.6, -12.08), flat(Color(0.06, 0.22, 0.15), 0.6))
	_box(Vector3(9.2, 0.08, 0.16), o + Vector3(0, 1.92, -12.06), flat(Color(0.86, 0.95, 0.2), 0.4, 0.0, 2.5))
	_label("SUNSET TENNIS CLUB", o + Vector3(0, 2.6, -11.98), 0.0, Color(0.95, 0.98, 0.9), 120, 0.0085)

## the district's palms are the city's scanned coconut palm (models/city/palm.glb, as on Ocean Drive) — a curved ringed
## trunk and a full drooping crown — not the casino's box fronds; each one leans a little its own way. The box palm
## stays as the fallback when the model isn't there.
static var _palm_src: Mesh
static var _palm_box := AABB()
func _palm(base: Vector3, h: float) -> void:
	if _palm_src == null and ResourceLoader.exists("res://models/city/palm.glb"):
		var sc := (load("res://models/city/palm.glb") as PackedScene).instantiate()
		var mis := sc.find_children("*", "MeshInstance3D", true, false)
		if not mis.is_empty():
			_palm_src = (mis[0] as MeshInstance3D).mesh
			_palm_box = _palm_src.get_aabb()
		sc.free()
	if _palm_src == null:
		super._palm(base, h)
		return
	var k := h / maxf(_palm_box.size.y, 0.01)
	var r := _palm_rng
	var lean := Basis(Vector3.BACK, deg_to_rad(r.randf_range(-6.0, 6.0))) * Basis(Vector3.RIGHT, deg_to_rad(r.randf_range(-6.0, 6.0)))
	var b := lean * Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * k)
	var mi := MeshInstance3D.new()
	mi.mesh = _palm_src
	mi.transform = Transform3D(b, base + b * Vector3(-(_palm_box.position.x + _palm_box.size.x * 0.5), -_palm_box.position.y, -(_palm_box.position.z + _palm_box.size.z * 0.5)) - Vector3(0, 0.1, 0))
	world.add_child(mi)
var _palm_rng := RandomNumberGenerator.new()

static func _meshy_ok(paths: Array) -> bool:
	for p: String in paths:
		if not ResourceLoader.exists(p):
			return false
	return true

## a rigged Meshy player: looping clips, one of them playing from a random point so the team is not in step
func _meshy_player(path: String, at: Vector3, yaw: float, clip: String, r: RandomNumberGenerator) -> Node3D:
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = at
	n.rotation.y = yaw
	world.add_child(n)
	_court_people.append(n)
	var aps := n.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap: AnimationPlayer = aps[0]
		for nm in ap.get_animation_list():
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
		if ap.has_animation(clip):
			ap.play(clip)
			ap.seek(r.randf() * ap.current_animation_length, true)
			ap.speed_scale = r.randf_range(0.9, 1.1)
	return n

## players on a court: two teams in the given colours, spread over the half-court in play, plus a ball
func _players(at: Vector3, a: Color, b: Color, seed: int, n := 5) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	if _meshy_ok([MESHY_HOME, MESHY_AWAY]):
		# the Meshy players: most run loops round the half-court in play, the rest stand set (one at the line)
		for k in n * 2:
			var team := k % 2
			var path := MESHY_HOME if team == 0 else MESHY_AWAY
			var c := at + Vector3(r.randf_range(-11.0, -2.0), 0, r.randf_range(-5.0, 5.0))
			if k < n * 2 - 3:
				var rad := r.randf_range(1.5, 3.2)
				var ang := r.randf() * TAU
				var node := _meshy_player(path, c, 0.0, "run", r)
				_ballers.append([node, c, rad, ang, r.randf_range(0.9, 1.4) * (1.0 if r.randf() < 0.5 else -1.0), r.randf_range(0.5, 0.9)])
			else:
				var face := (at + Vector3(-12.4, 0, 0) - c).normalized()
				_meshy_player(path, c, atan2(face.x, face.z), "idle", r)
		_step_ballers(0.0)
		_ball(0.12, at + Vector3(-10.5, 2.4, 0.6), flat(Color(0.85, 0.38, 0.12), 0.7))
		return
	for k in n * 2:
		var team := k % 2
		var p := at + Vector3(r.randf_range(-12.5, 2.0), 0, r.randf_range(-6.5, 6.5))
		var face := (at + Vector3(-12.4, 0, 0) - p).normalized()
		var mi := _person(p, atan2(face.x, face.z) + (PI if team == 1 else 0.0), [0, 2, 1, 0, 3][k % 5], a if team == 0 else b, r)
		mi.scale = Vector3.ONE * r.randf_range(1.05, 1.16)   # players run tall
	_ball(0.12, at + Vector3(-10.5, 2.4, 0.6), flat(Color(0.85, 0.38, 0.12), 0.7))

## rows of seated fans: one multimesh per block, cheering in _process (the casino's crowd)
func _seat_fans(points: Array[Vector3], yaw_to: Vector3, cols: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = figure(1, false, true)
	mm.instance_count = points.size()
	var r := RandomNumberGenerator.new()
	r.seed = points.size()
	var start := _crowd_base.size()
	for k in points.size():
		var p := points[k]
		var d := yaw_to - p
		var xf := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3.ONE * r.randf_range(0.9, 1.02)), p + Vector3(0, -0.45, 0))
		mm.set_instance_transform(k, xf)
		var c: Color = cols[r.randi() % cols.size()]
		mm.set_instance_color(k, c)
		_crowd_base.append(xf)
		_crowd_phase.append(r.randf() * TAU)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	mmi.material_override = m
	world.add_child(mmi)
	_fan_blocks.append([mmi, start])

## the front rows: the three Meshy fans, one multimesh each, shuffled along the rows; they bob with the rest
func _seat_meshy_fans(points: Array[Vector3], yaw_to: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var pick: Array = []
	for k in points.size():
		pick.append(r.randi() % MESHY_FANS.size())
	for v in MESHY_FANS.size():
		var src: Node3D = (load(MESHY_FANS[v]) as PackedScene).instantiate()
		var mis := src.find_children("*", "MeshInstance3D", true, false)
		if mis.is_empty():
			src.free()
			continue
		var mi: MeshInstance3D = mis[0]
		# the mesh's own placement inside the GLB (scale, offset), baked under each seat's transform
		var inner := Transform3D.IDENTITY
		var walk: Node = mi
		while walk != null and walk != src:
			inner = (walk as Node3D).transform * inner
			walk = walk.get_parent()
		var mesh: Mesh = mi.mesh
		src.free()
		var mine: Array[Vector3] = []
		for k in points.size():
			if pick[k] == v:
				mine.append(points[k])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = mine.size()
		var start := _crowd_base.size()
		for k in mine.size():
			var p := mine[k]
			var d := yaw_to - p
			var xf := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3.ONE * r.randf_range(0.95, 1.04)), p + Vector3(0, -0.45, 0)) * inner
			mm.set_instance_transform(k, xf)
			_crowd_base.append(xf)
			_crowd_phase.append(r.randf() * TAU)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mmi)
		_fan_blocks.append([mmi, start])

## the casino's _process animates one crowd; here every block bobs
var _fan_blocks: Array = []
## each running player on its loop (an ellipse), facing the way it runs; run clip speed ~ ground speed
func _step_ballers(delta: float) -> void:
	for b: Array in _ballers:
		var node: Node3D = b[0]
		if not is_instance_valid(node):
			continue
		b[3] = float(b[3]) + float(b[4]) * delta
		var a: float = b[3]
		var rad: float = b[2]
		var sq: float = b[5]
		var c: Vector3 = b[1]
		node.position = c + Vector3(cos(a) * rad, 0, sin(a) * rad * sq)
		# the tangent of the ellipse, in the direction of travel
		var s := signf(float(b[4]))
		var tan := Vector3(-sin(a) * rad, 0, cos(a) * rad * sq) * s
		if tan.length() > 0.001:
			node.rotation.y = atan2(tan.x, tan.z)

func _process(delta: float) -> void:
	_t += delta
	_step_ballers(delta)
	for b: Array in _fan_blocks:
		var mmi: MultiMeshInstance3D = b[0]
		var start: int = b[1]
		for k in mmi.multimesh.instance_count:
			var xf := _crowd_base[start + k]
			xf.origin.y += absf(sin(_t * 3.6 + _crowd_phase[start + k])) * 0.12
			mmi.multimesh.set_instance_transform(k, xf)
	for w in _wheels:
		w.rotation.y += delta * 0.3

# --------------------------------------------------------------------------------------------- the arena
func _arena() -> void:
	var o := ARENA
	# the floor to the stands' foot: the court, then the apron stained in the home colour (NBA 2K's look)
	_court(o, true, Color(0.02, 0.26, 0.42), Color(0.2, 0.2, 0.2), Vector2(44, 28))
	_hoop(o, 1.0, true)
	_hoop(o, -1.0, true)
	_label("VOLTAGE", o + Vector3(0, 0.03, 0), 0.0, HOME, 160, 0.012).rotation.x = -PI / 2
	# the bowl: rows rising on all four sides (a rounded rectangle), 22 rows, lower and upper decks
	var seat_cols := [HOME, HOME, Color(0.06, 0.06, 0.08), Color(0.9, 0.9, 0.92), HOME.darkened(0.4), AWAY, Color(0.5, 0.05, 0.08), Color(0.15, 0.25, 0.5)]
	var riser: Material = Materials.pbr("brushed_concrete", Color(0.3, 0.31, 0.34), 3.0)
	var seat := flat(Color(0.05, 0.25, 0.45), 0.5)
	var fans: Array[Vector3] = []
	var meshy_fans: Array[Vector3] = []
	var use_meshy := _meshy_ok(MESHY_FANS)
	for row in 22:
		var deck_gap := 2.0 if row >= 12 else 0.0
		var hx := 19.0 + row * 0.85 + deck_gap
		var hz := 12.0 + row * 0.85 + deck_gap
		var yy := o.y + 0.5 + row * 0.55 + (1.6 if row >= 12 else 0.0)
		for side in 4:
			var along_x := side < 2
			var sgn := 1.0 if side % 2 == 0 else -1.0
			var length := (hx * 2.0) if along_x else (hz * 2.0)
			var pos := Vector3(0, yy, sgn * hz) if along_x else Vector3(sgn * hx, yy, 0)
			var size := Vector3(length, 0.55, 0.85) if along_x else Vector3(0.85, 0.55, length)
			_box(size, o + pos - Vector3(0, 0.275, 0), riser)
			_box(size * Vector3(1, 0.18, 0.55) if along_x else size * Vector3(0.55, 0.18, 1), o + pos + Vector3(0, 0.08, 0), seat)
			# fans: most seats full
			var count := int(length / 0.62)
			for k in count:
				if _rng.randf() < 0.12:
					continue
				var t := (k + 0.5) / count - 0.5
				var fp := o + (Vector3(t * length, yy, sgn * hz) if along_x else Vector3(sgn * hx, yy, t * length))
				if use_meshy and row < MESHY_FAN_ROWS:
					meshy_fans.append(fp)
				else:
					fans.append(fp)
	if not meshy_fans.is_empty():
		_seat_meshy_fans(meshy_fans, o + Vector3(0, 1, 0))
	# split into blocks so each multimesh stays a sensible size
	var block: Array[Vector3] = []
	for k in fans.size():
		block.append(fans[k])
		if block.size() >= 900 or k == fans.size() - 1:
			_seat_fans(block, o + Vector3(0, 1, 0), seat_cols)
			block = []
	# ribbon boards round the front of each deck
	var ribbon := _shader("""
shader_type spatial;
render_mode unshaded;
void fragment() {
	float x = UV.x * 60.0 - TIME * 3.0;
	float band = step(0.5, fract(x * 0.25));
	vec3 a = vec3(0.1, 0.85, 1.0), b = vec3(1.0, 0.45, 0.1);
	float chev = step(0.5, fract(x + abs(UV.y - 0.5) * 2.0));
	ALBEDO = mix(a, b, band) * (0.6 + 0.6 * chev) * 1.6;
}
""")
	for deck: float in [0.0, 12.0]:
		var hx2 := 19.0 + deck * 0.85 + (2.0 if deck > 0.0 else 0.0) - 0.5
		var hz2 := 12.0 + deck * 0.85 + (2.0 if deck > 0.0 else 0.0) - 0.5
		var yy2 := o.y + 0.4 + deck * 0.55 + (1.6 if deck > 0.0 else 0.0)
		_box(Vector3(hx2 * 2.0, 0.7, 0.05), o + Vector3(0, yy2, hz2), ribbon)
		_box(Vector3(hx2 * 2.0, 0.7, 0.05), o + Vector3(0, yy2, -hz2), ribbon)
		_box(Vector3(0.05, 0.7, hz2 * 2.0), o + Vector3(hx2, yy2, 0), ribbon)
		_box(Vector3(0.05, 0.7, hz2 * 2.0), o + Vector3(-hx2, yy2, 0), ribbon)
	# roof: a dark bowl with a ring of lights
	_box(Vector3(90, 1, 70), o + Vector3(0, 28, 0), flat(Color(0.03, 0.03, 0.04), 0.8))
	for k in 24:
		var a := TAU * k / 24.0
		_ball(0.4, o + Vector3(cos(a) * 24.0, 25.0, sin(a) * 16.0), flat(Color(1.0, 0.96, 0.9), 0.3, 0.0, 8.0))
	# the centre-hung scoreboard
	var screen := _shader("""
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 px = floor(UV * vec2(120.0, 60.0)) / vec2(120.0, 60.0);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.0);
	vec3 top = mix(vec3(0.02, 0.2, 0.35), vec3(0.05, 0.45, 0.7), px.y);
	vec3 c = top * (0.7 + 0.3 * pulse);
	float dots = step(0.2, fract(UV.x * 120.0)) * step(0.2, fract(UV.y * 60.0));
	ALBEDO = c * dots * 1.6;
}
""")
	var sb := Node3D.new()
	sb.position = o + Vector3(0, 16, 0)
	world.add_child(sb)
	_box(Vector3(9, 5, 6), Vector3.ZERO, flat(Color(0.04, 0.04, 0.05), 0.5), sb)
	for side2 in 4:
		var yaw := side2 * PI / 2
		var long_side := side2 % 2 == 0
		var dist := 3.03 if long_side else 4.53
		var face := Vector3(sin(yaw), 0, cos(yaw)) * dist
		var s := _box(Vector3(8.6 if long_side else 5.6, 4.4, 0.04), face, screen, sb)
		s.rotation.y = yaw
		_label("VOLTAGE  88", face * 1.002 + Vector3(0, 1.1, 0), yaw, HOME, 120, 0.012, sb)
		_label("TIDE  84", face * 1.002 + Vector3(0, -0.1, 0), yaw, AWAY, 120, 0.012, sb)
		_label("Q4  2:31", face * 1.002 + Vector3(0, -1.3, 0), yaw, Color(1.0, 0.9, 0.5), 90, 0.012, sb)
	_box(Vector3(9.4, 0.5, 6.4), Vector3(0, -2.8, 0), ribbon, sb)
	# it hangs in the key light's path: no shadow wedge across centre court
	for c in sb.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wheels.append(sb)
	# benches, the scorer's table, court-side seats
	_box(Vector3(9, 0.9, 0.8), o + Vector3(0, 0.45, 8.6), flat(Color(0.05, 0.05, 0.06), 0.4))
	_box(Vector3(9, 0.5, 0.05), o + Vector3(0, 0.6, 8.18), ribbon)
	for sx: float in [-1.0, 1.0]:
		for k in 8:
			_box(Vector3(0.5, 0.45, 0.5), o + Vector3(sx * (6.5 + k * 0.6), 0.23, 8.9), flat(HOME if sx < 0 else AWAY, 0.5))
	# light, the broadcast way (NBA 2K): the floor flooded bright and even by banks of downlights from the catwalk, one
	# shadowing key so the players stand on their shadows, and the stands left to fall off darker behind them
	for k in 5:
		for z: float in [-5.0, 5.0]:
			var dl := SpotLight3D.new()
			dl.position = o + Vector3(-14.0 + k * 7.0, 22.0, z)
			dl.rotation_degrees = Vector3(-90, 0, 0)
			dl.light_color = Color(1.0, 0.98, 0.94)
			dl.light_energy = 9.0
			dl.spot_range = 32.0
			dl.spot_angle = 34.0
			dl.spot_attenuation = 0.9
			world.add_child(dl)
	var key := SpotLight3D.new()
	key.position = o + Vector3(0, 26.0, 6.0)
	key.look_at_from_position(key.position, o + Vector3(0, 0, 0.5))
	key.light_color = Color(1.0, 0.97, 0.92)
	key.light_energy = 6.0
	key.spot_range = 40.0
	key.spot_angle = 42.0
	key.shadow_enabled = true
	key.shadow_blur = 2.0
	world.add_child(key)
	# the stands: a low cool wash, so the crowd reads but sits below the floor
	for zz: float in [-20.0, 20.0]:
		_light(o + Vector3(0, 12, zz), Color(0.55, 0.7, 1.0), 2.2, 22.0)
	for xx: float in [-27.0, 27.0]:
		_light(o + Vector3(xx, 12, 0), Color(0.55, 0.7, 1.0), 1.6, 20.0)
	# the floor's reflections: a box-projected probe over the bowl (the scoreboard, the rig and the stands in the clear
	# coat on every renderer; Forward+ adds the players with screen-space reflections)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(60, 30, 46)
	probe.position = o + Vector3(0, 13, 0)
	probe.origin_offset = Vector3(0, -11.5, 0)
	probe.box_projection = true
	probe.interior = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	probe.max_distance = 80.0
	world.add_child(probe)
	_players(o, Color(0.95, 0.95, 0.97), AWAY, 3)
	var ref_r := RandomNumberGenerator.new()
	ref_r.seed = 4
	_person(o + Vector3(-5.0, 0, -7.0), 0.5, 0, Color(0.15, 0.15, 0.15), ref_r)
	_label("PULSE ARENA · HOME OF THE NEXUS VOLTAGE", o + Vector3(0, 24, -40), 0.0, HOME, 160, 0.03)

# --------------------------------------------------------------------------------------------- the street courts
func _courts() -> void:
	var o := COURTS
	# the lot: two courts side by side on a slab by the water
	_box(Vector3(80, 0.4, 60), o + Vector3(0, -0.2, 0), Materials.pbr("asphalt_02", Color(0.8, 0.8, 0.82), 4.0))
	_court(o + Vector3(0, 0, -10), false, Color(0.75, 0.2, 0.18), Color(0.12, 0.3, 0.5))
	_court(o + Vector3(0, 0, 10), false, Color(0.95, 0.65, 0.15), Color(0.15, 0.38, 0.25))
	for z: float in [-10.0, 10.0]:
		_hoop(o + Vector3(0, 0, z), 1.0, false)
		_hoop(o + Vector3(0, 0, z), -1.0, false)
	# water beyond the south fence
	var sea := _shader("""
shader_type spatial;
void fragment() {
	float w = sin(UV.x * 300.0 + TIME) * cos(UV.y * 260.0 - TIME * 0.8);
	ALBEDO = vec3(0.01, 0.04, 0.07);
	ROUGHNESS = 0.05;
	METALLIC = 0.2;
	NORMAL_MAP = vec3(0.5 + 0.06 * w, 0.5 + 0.06 * sin(UV.y * 400.0 + TIME), 1.0);
}
""")
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 600)
	water.mesh = pm
	water.material_override = sea
	water.position = o + Vector3(0, -1.2, 330)
	world.add_child(water)
	# chain-link fence round the lot
	var link := _shader("""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 p = UV * vec2(260.0, 40.0);
	vec2 d = abs(fract(vec2(p.x + p.y, p.x - p.y) * 0.5) - 0.5);
	float wire = 1.0 - smoothstep(0.03, 0.08, min(d.x, d.y));
	if (wire < 0.5) discard;
	ALBEDO = vec3(0.55, 0.58, 0.6);
	METALLIC = 0.8;
	ROUGHNESS = 0.4;
}
""")
	var post := flat(Color(0.4, 0.42, 0.44), 0.4, 0.8)
	for side in 4:
		var along_x := side < 2
		var sgn := 1.0 if side % 2 == 0 else -1.0
		var length := 70.0 if along_x else 50.0
		var pos := o + (Vector3(0, 2.0, sgn * 25.0) if along_x else Vector3(sgn * 35.0, 2.0, 0))
		var f := _box(Vector3(length, 4.0, 0.02) if along_x else Vector3(0.02, 4.0, length), pos, link)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in int(length / 3.0) + 1:
			var t := -length * 0.5 + k * 3.0
			_cyl(0.04, 4.1, pos + (Vector3(t, 0, 0) if along_x else Vector3(0, 0, t)), post, null, -1.0, 6)
	# NBA Street's wall: red brick with big graffiti pieces — bubble shapes in two or three colours with a black outline, a
	# white highlight and drips running down — and tags over the bare brick between them
	var mural := _shader("""
shader_type spatial;
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool along_z = false;
uniform float seed = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 m = vec2(along_z ? wp.z : wp.x, wp.y);   // metres along and up the wall (world space: a box's UVs are an atlas)
	vec3 br = texture(brick, m * 0.5).rgb;
	// the pieces: one every ~9 m, each a blob of letters (stretched noise above a threshold) inside an ellipse
	float cell = floor(m.x / 9.0);
	vec2 c = vec2((cell + 0.5) * 9.0 + (h(vec2(cell, 1.0)) - 0.5) * 2.0, 2.4);
	vec2 q = (m - c) / vec2(4.0, 1.7);
	float env = 1.0 - smoothstep(0.75, 1.0, length(q));
	float letters = n(vec2(m.x * 0.9, m.y * 0.55) + cell * 7.0) + 0.35 * n(m * 2.2 + cell);
	float fill = step(0.62, letters * env + env * 0.25);
	float edge = step(0.55, letters * env + env * 0.25) - fill;           // the outline band round the fill
	vec3 ca = vec3(1.0, 0.25, 0.5), cb = vec3(0.1, 0.8, 1.0), cc = vec3(1.0, 0.78, 0.1), cd = vec3(0.5, 0.95, 0.3);
	float pick = h(vec2(cell, 3.0));
	vec3 col1 = pick < 0.25 ? ca : (pick < 0.5 ? cb : (pick < 0.75 ? cc : cd));
	vec3 col2 = pick < 0.5 ? cc : ca;
	vec3 piece = mix(col1, col2, smoothstep(0.2, 0.8, (m.y - c.y + 1.2) / 2.4 + 0.2 * n(m * 3.0)));
	float hi = step(0.9, n(m * 5.0 + 4.0)) * fill;                        // white sparkle highlights
	// drips under the fill: thin streaks a random length down
	float col_x = floor(m.x * 14.0);
	float drip = step(0.86, h(vec2(col_x, cell))) * step(m.y, c.y) * step(c.y - 0.4 - h(vec2(col_x, 9.0)) * 1.6, m.y)
		* step(0.4, n(vec2(m.x * 0.9, (c.y - 0.3) * 0.55) + cell * 7.0) * 1.0);
	// tags: thin scrawls low on the bare brick
	float tag = (1.0 - smoothstep(0.0, 0.035, abs(n(vec2(m.x * 3.0, m.y * 6.0) + 50.0) - 0.5))) * step(m.y, 1.4) * step(0.5, n(m * 0.6 + 9.0));
	vec3 albedo = br;
	albedo = mix(albedo, vec3(0.02), max(edge, tag * 0.85));
	albedo = mix(albedo, piece * (0.85 + 0.25 * dot(br, vec3(0.33))), fill);
	albedo = mix(albedo, col1 * 0.8, drip * (1.0 - fill));
	albedo = mix(albedo, vec3(0.97), hi * 0.8);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.9, 0.55, fill);
	NORMAL_MAP = texture(brick_n, m * 0.5).xyz;
	NORMAL_MAP_DEPTH = mix(1.2, 0.5, fill);
}
""")
	if Materials.has("red_brick_03"):
		mural.set_shader_parameter("brick", load("res://textures/pbr/red_brick_03_diff.jpg"))
		mural.set_shader_parameter("brick_n", load("res://textures/pbr/red_brick_03_nor.jpg"))
	_box(Vector3(60, 5, 0.6), o + Vector3(0, 2.5, -27.5), mural)
	# a second wall behind the west baseline, the pieces in another order
	var mural2: ShaderMaterial = mural.duplicate()
	mural2.set_shader_parameter("along_z", true)
	mural2.set_shader_parameter("seed", 3.7)
	_box(Vector3(0.6, 5, 40), o + Vector3(-36.5, 2.5, 0), mural2).rotation.y = 0.0
	_label("SUNSET COURTS", o + Vector3(0, 6.0, -27.1), 0.0, Color(1.0, 0.6, 0.3), 220, 0.022)
	# floodlights: tall poles with heads, real lights
	var head := flat(Color(1.0, 0.97, 0.9), 0.3, 0.0, 7.0)
	for px: float in [-24.0, 0.0, 24.0]:
		for pz: float in [-23.0, 23.0]:
			_cyl(0.12, 11, o + Vector3(px, 5.5, pz), post, null, 0.08, 8)
			_box(Vector3(2.0, 0.6, 0.4), o + Vector3(px, 11, pz - signf(pz) * 0.3), head)
			var sp := SpotLight3D.new()
			sp.position = o + Vector3(px, 10.8, pz)
			sp.look_at_from_position(sp.position, o + Vector3(px * 0.5, 0, pz * 0.25))
			sp.light_energy = 18.0
			sp.spot_range = 34.0
			sp.spot_angle = 55.0
			sp.light_color = Color(1.0, 0.95, 0.85)
			sp.shadow_enabled = px == 0.0
			world.add_child(sp)
	# the floods' spill: an even wash over both courts (spots alone fall short on phones)
	for z2: float in [-10.0, 10.0]:
		for x2: float in [-8.0, 8.0]:
			_light(o + Vector3(x2, 9.0, z2), Color(1.0, 0.95, 0.85), 3.2, 20.0)
	# bleachers on the east side
	for row in 5:
		_box(Vector3(1.0, 0.1, 22.0), o + Vector3(30.0 + row * 0.9, 0.5 + row * 0.5, 0), flat(Color(0.55, 0.57, 0.6), 0.4, 0.7))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var outfits := [Color(0.95, 0.95, 0.95), Color(0.06, 0.06, 0.07), Color(0.8, 0.1, 0.15), Color(0.1, 0.3, 0.7), Color(0.95, 0.7, 0.1)]
	for k in 14:
		var row2 := r.randi() % 5
		_person(o + Vector3(30.0 + row2 * 0.9, 0.55 + row2 * 0.5 - 0.45, r.randf_range(-10, 10)), -PI / 2, 3 if r.randf() < 0.6 else 1, outfits[r.randi() % outfits.size()], r)
	# palms along the water and benches
	for k in 6:
		_palm(o + Vector3(-30.0 + k * 12.0, 0, 28.5), r.randf_range(7.0, 10.0))
	for k in 4:
		_box(Vector3(2.4, 0.45, 0.6), o + Vector3(-20.0 + k * 12.0, 0.23, 23.5), flat(Color(0.35, 0.22, 0.12), 0.8))
	# pickup games on both courts
	_players(o + Vector3(0, 0, -10), Color(0.95, 0.95, 0.95), Color(0.08, 0.08, 0.1), 21)
	_players(o + Vector3(0, 0, 10), Color(0.85, 0.15, 0.2), Color(0.15, 0.4, 0.85), 22, 3)

# --------------------------------------------------------------------------------------------- the gym
func _gym() -> void:
	var o := GYM
	var Wd := 36.0
	var Ln := 26.0
	var rubber := _shader("""
shader_type spatial;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV * 900.0;
	float fleck = step(0.93, h(floor(p)));
	vec2 tile = fract(UV * vec2(36.0, 26.0));
	float seam = step(0.985, max(tile.x, tile.y));
	ALBEDO = vec3(0.06, 0.062, 0.066) + vec3(0.3, 0.31, 0.33) * fleck * 0.12 - seam * 0.02;
	ROUGHNESS = 0.9;
}
""")
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(Wd, Ln)
	fl.mesh = pm
	fl.material_override = Materials.pbr("rubber_tiles", Color(0.9, 0.9, 0.95), 1.0) if Materials.has("rubber_tiles") else rubber
	fl.position = o
	world.add_child(fl)
	var wall: Material = Materials.pbr("brushed_concrete", Color(0.55, 0.56, 0.6), 3.0)
	_box(Vector3(Wd, 6, 0.3), o + Vector3(0, 3, -Ln * 0.5), wall)
	_box(Vector3(Wd, 6, 0.3), o + Vector3(0, 3, Ln * 0.5), wall)
	_box(Vector3(0.3, 6, Ln), o + Vector3(Wd * 0.5, 3, 0), wall)
	_box(Vector3(0.3, 6, Ln), o + Vector3(-Wd * 0.5, 3, 0), wall)
	_box(Vector3(Wd, 0.3, Ln), o + Vector3(0, 6, 0), flat(Color(0.08, 0.08, 0.09), 0.8))
	# exposed ceiling: ducts and linear lights
	for k in 5:
		_box(Vector3(Wd - 1, 0.08, 0.2), o + Vector3(0, 5.6, -10 + k * 5.0), flat(Color(0.95, 0.97, 1.0), 0.3, 0.0, 5.0))
	_cyl(0.5, Wd - 1, o + Vector3(0, 5.2, -12), flat(Color(0.5, 0.52, 0.55), 0.4, 0.9)).rotation.z = PI / 2
	# mirror wall on the north and a green neon line
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.85, 0.88, 0.9)
	mirror.metallic = 1.0
	mirror.roughness = 0.02
	preload("res://scripts/vfx/planar_reflection.gd").mirror(world, o + Vector3(0, 1.6, -Ln * 0.5 + 0.2), Vector3(Wd - 2, 2.6, 0.05), Vector3(0, 0, 1), 14.0)   # a real mirror wall (owner, Dec 25)
	_box(Vector3(Wd - 2, 0.08, 0.06), o + Vector3(0, 3.05, -Ln * 0.5 + 0.22), flat(Color(0.3, 1.0, 0.5), 0.3, 0.0, 5.0))
	_label("IRON PULSE FITNESS", o + Vector3(0, 4.3, -Ln * 0.5 + 0.2), 0.0, Color(0.3, 1.0, 0.5), 160, 0.016)
	_label("NO EXCUSES · 24 / 7", o + Vector3(Wd * 0.5 - 0.2, 4.2, 0), -PI / 2, Color(1.0, 1.0, 1.0), 110, 0.012)
	for k in 4:
		_light(o + Vector3(-12 + k * 8, 5.0, 0), Color(0.95, 0.97, 1.0), 3.0, 16.0)
	var steel := flat(Color(0.18, 0.19, 0.2), 0.35, 0.85)
	var chrome := flat(Color(0.8, 0.82, 0.85), 0.15, 1.0)
	var black: Material = Materials.surface("leather_red_02", Color(0.045, 0.045, 0.05), 0.4, 0.8)
	var green := flat(Color(0.2, 0.8, 0.4), 0.5)
	# squat racks along the mirror
	for k in 4:
		var x := -15.0 + k * 4.5
		var z := -Ln * 0.5 + 2.6
		for dx: float in [-0.6, 0.6]:
			for dz: float in [-0.6, 0.6]:
				_box(Vector3(0.08, 2.4, 0.08), o + Vector3(x + dx, 1.2, z + dz), steel)
		_box(Vector3(1.3, 0.08, 0.08), o + Vector3(x, 2.4, z - 0.6), steel)
		_box(Vector3(1.3, 0.08, 0.08), o + Vector3(x, 2.4, z + 0.6), steel)
		_box(Vector3(1.4, 0.02, 1.4), o + Vector3(x, 0.01, z), flat(Color(0.25, 0.18, 0.12), 0.8))   # platform
		_barbell(o + Vector3(x, 1.45, z + 0.62), k)
	# flat benches with barbells
	for k in 3:
		var bx := -12.0 + k * 5.0
		var bz := -2.5
		_box(Vector3(0.3, 0.08, 1.2), o + Vector3(bx, 0.45, bz), black)
		_box(Vector3(0.08, 0.45, 0.08), o + Vector3(bx, 0.22, bz - 0.5), steel)
		_box(Vector3(0.08, 0.45, 0.08), o + Vector3(bx, 0.22, bz + 0.5), steel)
		for dx2: float in [-0.55, 0.55]:
			_box(Vector3(0.06, 1.1, 0.06), o + Vector3(bx + dx2, 0.55, bz - 0.55), steel)
		_barbell(o + Vector3(bx, 1.08, bz - 0.55), k + 2, true)
	# dumbbell rack: three tiers, pairs from light to heavy
	var rack_x := -Wd * 0.5 + 1.0
	for tier in 3:
		_box(Vector3(0.7, 0.06, 12.0), o + Vector3(rack_x, 0.35 + tier * 0.35, 2.0), steel)
	for tier in 3:
		for k in 10:
			var w := 0.08 + (tier * 10 + k) * 0.004
			var dz := -3.5 + k * 1.15
			for pair in 2:
				var at := o + Vector3(rack_x - 0.15 + pair * 0.3, 0.45 + tier * 0.35, 2.0 + dz)
				_cyl(0.015, 0.22, at, chrome, null, -1.0, 8).rotation.z = 0.0
				var bell := _cyl(w * 0.5, 0.06, at + Vector3(0, 0, -0.12), black, null, -1.0, 8)
				bell.rotation.x = PI / 2
				var bell2 := _cyl(w * 0.5, 0.06, at + Vector3(0, 0, 0.12), black, null, -1.0, 8)
				bell2.rotation.x = PI / 2
	# kettlebells on the floor
	for k in 8:
		var kp := o + Vector3(rack_x + 1.4, 0.13, -4.0 + k * 0.5)
		_ball(0.1 + k * 0.006, kp, [black, green, flat(Color(0.9, 0.2, 0.2), 0.5)][k % 3])
		var handle := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.05
		t.outer_radius = 0.07
		handle.mesh = t
		handle.rotation.x = PI / 2
		handle.position = kp + Vector3(0, 0.12, 0)
		handle.material_override = black
		world.add_child(handle)
	# a cable crossover
	var cx := -2.0
	var cz := -Ln * 0.5 + 6.0
	for sx: float in [-1.6, 1.6]:
		_box(Vector3(0.25, 2.6, 0.4), o + Vector3(cx + sx, 1.3, cz), steel)
		_box(Vector3(0.18, 0.9, 0.3), o + Vector3(cx + sx, 0.6, cz - 0.05), black)   # weight stack
		_cyl(0.006, 1.6, o + Vector3(cx + sx * 0.8, 1.6, cz), chrome).rotation.z = sx * 0.4
	_box(Vector3(3.5, 0.15, 0.4), o + Vector3(cx, 2.6, cz), steel)
	# cardio: rows of treadmills and bikes facing screens on the east wall
	for k in 5:
		var tz := -9.0 + k * 2.2
		var tx := 9.5
		_box(Vector3(1.9, 0.22, 0.8), o + Vector3(tx, 0.11, tz), black)
		_box(Vector3(1.6, 0.02, 0.5), o + Vector3(tx, 0.23, tz), flat(Color(0.1, 0.1, 0.1), 0.95))
		for dz2: float in [-0.38, 0.38]:
			var arm := _box(Vector3(0.06, 1.2, 0.06), o + Vector3(tx + 0.8, 0.7, tz + dz2), steel)
			arm.rotation.z = -0.15
		_box(Vector3(0.3, 0.35, 0.8), o + Vector3(tx + 0.95, 1.3, tz), black)
		_box(Vector3(0.02, 0.22, 0.5), o + Vector3(tx + 0.79, 1.35, tz), flat(Color(0.3, 0.7, 1.0), 0.3, 0.0, 3.0))
		# a bike beside each
		var bxp := o + Vector3(14.0, 0, tz)
		_box(Vector3(1.1, 0.08, 0.4), bxp + Vector3(0, 0.05, 0), black)
		_cyl(0.28, 0.06, bxp + Vector3(0.35, 0.4, 0), steel).rotation.x = PI / 2
		_box(Vector3(0.06, 0.9, 0.06), bxp + Vector3(-0.2, 0.5, 0), steel)
		_box(Vector3(0.3, 0.06, 0.2), bxp + Vector3(-0.25, 0.98, 0), black)
		_box(Vector3(0.06, 1.0, 0.06), bxp + Vector3(0.4, 0.55, 0), steel)
		_box(Vector3(0.1, 0.06, 0.45), bxp + Vector3(0.42, 1.08, 0), black)
	for k in 3:
		_box(Vector3(0.08, 1.2, 2.0), o + Vector3(Wd * 0.5 - 0.2, 2.6, -8.0 + k * 4.0), flat(Color(0.2, 0.5, 0.9), 0.3, 0.0, 2.2))
	# the boxing corner: a ring and heavy bags
	var ring_at := o + Vector3(12.0, 0, 7.0)     # (Dec 25: off the treadmill row it stood on)
	_box(Vector3(6, 0.9, 6), ring_at + Vector3(0, 0.45, 0), flat(Color(0.12, 0.12, 0.14), 0.6))
	_box(Vector3(5.8, 0.05, 5.8), ring_at + Vector3(0, 0.92, 0), Materials.surface("velour_velvet", Color(0.2, 0.35, 0.75), 0.5))
	var rope_cols := [flat(Color(0.9, 0.1, 0.15), 0.5), flat(Color(0.95, 0.95, 0.95), 0.5), flat(Color(0.1, 0.3, 0.9), 0.5)]
	for cx2: float in [-2.8, 2.8]:
		for cz2: float in [-2.8, 2.8]:
			_cyl(0.07, 1.5, ring_at + Vector3(cx2, 1.65, cz2), steel)
	for lvl in 3:
		var yy := 1.3 + lvl * 0.35
		var mat: Material = rope_cols[lvl]
		_box(Vector3(5.6, 0.04, 0.04), ring_at + Vector3(0, yy, -2.8), mat)
		_box(Vector3(5.6, 0.04, 0.04), ring_at + Vector3(0, yy, 2.8), mat)
		_box(Vector3(0.04, 0.04, 5.6), ring_at + Vector3(-2.8, yy, 0), mat)
		_box(Vector3(0.04, 0.04, 5.6), ring_at + Vector3(2.8, yy, 0), mat)
	for k in 4:
		var bag_at := o + Vector3(4.0 + k * 2.0, 0, -11.5)
		_cyl(0.01, 3.0, bag_at + Vector3(0, 3.4, 0), chrome)     # (Dec 25: hung at punching height, not over heads)
		var bag := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.22
		cap.height = 1.2
		bag.mesh = cap
		bag.position = bag_at + Vector3(0, 1.3, 0)
		bag.material_override = flat([Color(0.6, 0.05, 0.08), Color(0.05, 0.05, 0.06)][k % 2], 0.45, 0.1)
		world.add_child(bag)
	# people training
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var kit := [Color(0.06, 0.06, 0.07), Color(0.2, 0.8, 0.4), Color(0.85, 0.85, 0.87), Color(0.15, 0.3, 0.7), Color(0.75, 0.1, 0.15)]
	_person(o + Vector3(-15.0 + 4.5, 0, -Ln * 0.5 + 3.2), PI, 1, kit[0], r)       # squatting under the bar
	_person(o + Vector3(-6.0, 0, -Ln * 0.5 + 3.4), PI, 1, kit[1], r)
	_person(o + Vector3(rack_x + 1.0, 0, 0.5), PI / 2, 0, kit[2], r)
	_person(o + Vector3(rack_x + 1.1, 0, 4.0), PI / 2 + 0.5, 3, kit[3], r)
	for k in [0, 1, 3]:     # (the fifth treadmill is the player's: workout_view.gd)
		_person(o + Vector3(9.4, 0.23, -9.0 + k * 2.2), PI / 2, 0, kit[(k + 1) % kit.size()], r)
	_person(ring_at + Vector3(-0.9, 0.92, 0.2), PI / 2, 3, kit[4], r)
	_person(ring_at + Vector3(0.9, 0.92, -0.2), -PI / 2, 3, kit[0], r)
	_person(o + Vector3(6.0, 0, -10.8), 0.0, 3, kit[2], r)

func _barbell(at: Vector3, seed: int, flat_bench := false) -> void:
	var chrome := flat(Color(0.8, 0.82, 0.85), 0.15, 1.0)
	var bar := _cyl(0.014, 2.2, at, chrome, null, -1.0, 8)
	bar.rotation.z = PI / 2
	var plate_cols := [Color(0.75, 0.1, 0.12), Color(0.1, 0.3, 0.8), Color(0.95, 0.75, 0.1), Color(0.1, 0.6, 0.3), Color(0.05, 0.05, 0.06)]
	var n := 1 + seed % 3 if not flat_bench else 1
	for sx: float in [-1.0, 1.0]:
		for k in n:
			var p := _cyl(0.225 - k * 0.04, 0.05, at + Vector3(sx * (0.72 + k * 0.055), 0, 0), flat(plate_cols[(seed + k) % plate_cols.size()], 0.5), null, -1.0, 20)
			p.rotation.z = PI / 2
