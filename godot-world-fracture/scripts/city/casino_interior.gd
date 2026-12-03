extends Control
const Phone := preload("res://scripts/phone.gd")
## The Neon City Grand Casino (owner, Nov 9: Neon City's alone, 380 m, the second-tallest building): the tower on the Neon City hub, three places stacked in one scene.
##  - THE FLOOR: a gold-and-crimson gaming hall under coffered chandeliers — banks of slot machines with live screens,
##    blackjack, roulette and craps tables, a round centre bar with a lit bottle wall, the cashier cage and the elevators.
##  - THE PENTHOUSE: the prestige residence on the 60th floor — a glass-walled living room over the night city, a grand
##    piano, a kitchen island and a bedroom, the private crafting studio, a lit weapon wall and the equipment vault, and a
##    terrace with an infinity pool.
##  - THE GOLDEN LOTUS SPA (owner, Dec 2): level 35 — an indoor pool and a hot tub under gold coffers, a cedar sauna,
##    a steam room, three treatment rooms, a relaxation lounge at the glass; SPA DAY buys you a session (a buff in the
##    missions, merchants.gd "pampered")
##  - THE RESIDENCES (owner, Dec 2): residence 41-A and the sky penthouse on 52 (residences.gd, life.gd HOMES tower
##    "casino"), for sale with the Grand penthouse — the panel at the bottom right buys or moves you in
##  - THE SKYDECK: the rooftop concert venue — a truss stage with an LED wall, speaker stacks, sweeping beams, a band and a
##    crowd that moves to the beat, the skyline all round.
## All original names. Views step through NEXT VIEW; the level buttons ride the elevator.
signal closed

const Materials := preload("res://scripts/city/materials.gd")
const FLOOR_Y := 0.0
const PENT_Y := 240.0
const ROOF_Y := 262.0
const SPA_Y := 118.0
const SPA_COST := 400
const Residences := preload("res://scripts/city/residences.gd")
const Life := preload("res://scripts/progress/life.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const GOLD := Color(0.95, 0.72, 0.32)
const CRIMSON := Color(0.55, 0.05, 0.09)
const VIOLET := Color(0.62, 0.22, 1.0)
## the skydeck boards (Nov 22, docs/reference/nfs-night/skydeck-board-1/2): the round bar mid-deck, fire-pit lounges round it
const SKY_BAR := Vector3(0, 0, 15.0)
const SKY_LOUNGES := [Vector3(-9.5, 0, 9.0), Vector3(9.5, 0, 9.0), Vector3(-7.5, 0, 25.0), Vector3(7.5, 0, 25.0)]

var cam: Camera3D
var world: Node3D
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _wheels: Array[Node3D] = []
var _beams: Array[Node3D] = []
var _lasers: Array[Node3D] = []
var _crowd: MultiMeshInstance3D
var _crowd_base: Array[Transform3D] = []
var _crowd_phase := PackedFloat32Array()
## [name, from, to]
var _views := [
	["THE FLOOR", Vector3(0, 2.4, 36), Vector3(0, 4.6, -10)],
	["THE FLOOR — SLOTS", Vector3(-13, 1.75, 6.5), Vector3(-30, 1.3, 5.0)],
	["THE FLOOR — TABLES", Vector3(7, 2.3, 12), Vector3(15, 0.9, 3)],
	["THE FLOOR — BAR", Vector3(-8, 1.8, 6), Vector3(0, 1.8, -6)],
	["PENTHOUSE", Vector3(12, PENT_Y + 1.7, 3), Vector3(-10, PENT_Y + 1.0, -6)],
	["PENTHOUSE — STUDIO & VAULT", Vector3(-3, PENT_Y + 1.7, 1.5), Vector3(-8, PENT_Y + 1.3, 9.4)],
	["PENTHOUSE — TERRACE", Vector3(-12, PENT_Y + 2.4, -12), Vector3(6, PENT_Y - 0.5, -28)],
	["SKYDECK — CROWD", Vector3(4, ROOF_Y + 2.4, 6), Vector3(-1, ROOF_Y + 4.6, -14)],
	["SKYDECK — STAGE", Vector3(14, ROOF_Y + 6.0, -2), Vector3(-4, ROOF_Y + 3.0, -14)],
	["THE FLOOR — GRAND STAIR", Vector3(19, 1.9, -13), Vector3(25, 3.6, -29)],
	["SKYDECK — AERIAL", Vector3(0, ROOF_Y + 40, 74), Vector3(0, ROOF_Y - 4, 4)],
]
var _view := 0
var _title: Label

func _ready() -> void:
	_rng.seed = 77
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
	_skyline()
	_floor()
	_penthouse()
	_skydeck()
	_spa()
	_residences()
	_merge_static()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	cam.far = 2500.0
	world.add_child(cam)
	cam.current = true
	# buttons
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
	add.call("FLOOR", func(): show_view(0))
	add.call("PENTHOUSE", func(): show_view(4))
	add.call("SKYDECK", func(): show_view(7))
	add.call("SPA", func(): show_view(_spa_at))
	add.call("RESIDENCES", func(): show_view(_res_at))
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", GOLD)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_title.add_theme_constant_override("outline_size", 6)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_title.position = Vector2(20, -56)
	add_child(_title)
	_sale_panel()
	show_view(0)

func show_view(i: int) -> void:
	_view = posmod(i, _views.size())
	cam.position = _views[_view][1]
	cam.look_at(_views[_view][2])
	_title.text = "NEON CITY GRAND CASINO · " + String(_views[_view][0])
	_refresh_sale()

# --------------------------------------------------------------------------------------------- buying a home, a spa day
var profile: Dictionary = {}
var persist := true            # tests: false keeps the profile in memory
var _spa_at := 0
var _res_at := 0
var _sale: PanelContainer
var _sale_info: Label
var _sale_btn: Button
var _sale_nex: Label

## the home a view shows ("penthouse" for the Grand penthouse's views; "" elsewhere), or "spa"
func view_home() -> String:
	var v: Array = _views[_view]
	if v.size() > 3:
		return String(v[3])
	return "penthouse" if String(v[0]).begins_with("PENTHOUSE") else ""

func _sale_panel() -> void:
	if profile.is_empty():
		profile = Gear.profile_load()
	_sale = PanelContainer.new()
	_sale.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_sale.position = Vector2(-470, -150)
	_sale.custom_minimum_size = Vector2(450, 0)
	add_child(_sale)
	var v := VBoxContainer.new()
	_sale.add_child(v)
	_sale_nex = Label.new()
	_sale_nex.add_theme_font_size_override("font_size", 15)
	v.add_child(_sale_nex)
	_sale_info = Label.new()
	_sale_info.add_theme_font_size_override("font_size", 17)
	_sale_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sale_info)
	_sale_btn = Button.new()
	_sale_btn.custom_minimum_size = Vector2(0, 44)
	_sale_btn.pressed.connect(_sale_pressed)
	v.add_child(_sale_btn)

func _refresh_sale(msg := "") -> void:
	if _sale == null:
		return
	var hid := view_home()
	_sale.visible = hid != ""
	if hid == "":
		return
	_sale_nex.text = "%d Nex in your wallet" % int(profile.get("nex", 0))
	if hid == "spa":
		var buffs := Merchants.active(profile, int(Time.get_unix_time_from_system()))
		_sale_info.text = (msg + "\n" if msg != "" else "") + "THE GOLDEN LOTUS SPA · a day of sauna, steam, the pool and a massage: +25 health and a lighter step in the missions for 90 minutes%s" % ((" · now: " + ", ".join(PackedStringArray(buffs.labels))) if not (buffs.labels as Array).is_empty() else "")
		_sale_btn.text = "SPA DAY · %d Nex" % SPA_COST
		_sale_btn.disabled = int(profile.get("nex", 0)) < SPA_COST
		return
	var h := Life.home(hid)
	_sale_info.text = (msg + "\n" if msg != "" else "") + "%s · %s\n%d room%s · %d Nex" % [String(h.name), String(h.place), int(h.rooms), "" if int(h.rooms) == 1 else "s", int(h.cost)]
	if Life.home_now(profile) == hid:
		_sale_btn.text = "YOUR HOME"
		_sale_btn.disabled = true
	elif Life.owns_home(profile, hid):
		_sale_btn.text = "MOVE IN"
		_sale_btn.disabled = false
	else:
		_sale_btn.text = "BUY & MOVE IN · %d Nex" % int(h.cost)
		_sale_btn.disabled = int(profile.get("nex", 0)) < int(h.cost)

func _sale_pressed() -> void:
	var hid := view_home()
	var msg := ""
	if hid == "spa":
		if int(profile.get("nex", 0)) < SPA_COST:
			msg = "Needs %d Nex" % SPA_COST
		else:
			profile.nex = int(profile.nex) - SPA_COST
			Merchants.give(profile, "pampered", 90, int(Time.get_unix_time_from_system()))
			msg = "Relaxed, steamed and kneaded. You feel ten years younger."
	elif hid != "":
		var r := Life.move(profile, hid)
		msg = String(r.msg)
	if persist:
		Gear.profile_save(profile)
	_refresh_sale(msg)

func _process(delta: float) -> void:
	_t += delta
	for w in _wheels:
		w.rotation.y += delta * 1.6
	for k in _beams.size():
		var b := _beams[k]
		b.rotation.z = sin(_t * 0.9 + k * 0.8) * 0.55
		b.rotation.x = -0.25 + cos(_t * 0.7 + k) * 0.25
	for k4 in _lasers.size():
		var lz := _lasers[k4]
		lz.rotation.y = sin(_t * 0.6 + k4 * 0.4) * 0.35
	if _crowd:
		for k in _crowd_base.size():
			var xf := _crowd_base[k]
			xf.origin.y += absf(sin(_t * 4.2 + _crowd_phase[k])) * 0.16
			_crowd.multimesh.set_instance_transform(k, xf)

# --------------------------------------------------------------------------------------------- helpers
const MeshMerge = preload("res://scripts/mesh_merge.gd")
## the room is built from hundreds of boxes and cylinders: fold the static ones into one mesh per material
func _merge_static() -> void:
	MeshMerge.merge_children(world)
	for w in _wheels:
		MeshMerge.merge_children(w)

## one material per look, shared: identical boxes then merge into one mesh (see _merge_static) and batch on a phone
static var _flats := {}
static func flat(c: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var key := "%s|%.3f|%.3f|%.3f" % [c, rough, metal, emit]
	if _flats.has(key):
		return _flats[key]
	var m := StandardMaterial3D.new()
	_flats[key] = m
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

static func glass(tint := Color(0.6, 0.75, 0.85, 0.12)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.03
	m.metallic = 0.5
	return m

func _shader(code: String, params := {}) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation.y = yaw
	mi.material_override = mat
	(parent if parent else world).add_child(mi)
	return mi

func _cyl(r: float, h: float, pos: Vector3, mat: Material, parent: Node3D = null, r_top := -1.0, sides := 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r if r_top < 0.0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	mi.mesh = c
	mi.position = pos
	mi.material_override = mat
	(parent if parent else world).add_child(mi)
	return mi

func _ball(r: float, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	mi.mesh = s
	mi.position = pos
	mi.material_override = mat
	(parent if parent else world).add_child(mi)
	return mi

func _label(text: String, pos: Vector3, yaw: float, c: Color, size := 96, px := 0.008, parent: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = c * 2.4
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	(parent if parent else world).add_child(l)
	return l

func _light(pos: Vector3, c: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = c
	o.light_energy = energy
	o.omni_range = rng
	o.shadow_enabled = shadow
	world.add_child(o)
	return o

## a simple person in one mesh: surface 0 clothes, surface 1 skin, surface 2 hair. pose 0 standing, 1 both arms up,
## 2 one arm up, 3 seated-ish (arms forward). About 1.75 m tall, feet at y 0, facing +Z.
## lo: the crowd version, a quarter of the triangles (fans are seen by the hundred from across an arena)
static var _figures := {}
static func figure(pose: int, female := false, lo := false) -> ArrayMesh:
	var key := pose * 2 + (1 if female else 0) + (100 if lo else 0)
	var seg := func(n: int) -> int: return maxi(4, n / 2) if lo else n
	if _figures.has(key):
		return _figures[key]
	var surf := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	for st: SurfaceTool in surf:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(idx: int, pm: PrimitiveMesh, xf: Transform3D) -> void:
		(surf[idx] as SurfaceTool).append_from(pm, 0, xf)
	var limb := func(r: float, a: Vector3, b: Vector3) -> Array:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = a.distance_to(b) + r * 2.0
		c.radial_segments = seg.call(8)
		c.rings = (1 if lo else 2)
		var d := (b - a).normalized()
		var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		return [c, Transform3D(Basis(x, d, x.cross(d)), (a + b) * 0.5)]
	var hip_w := 0.11 if female else 0.1
	var sh_w := 0.17 if female else 0.21
	for sx: float in ([] if lo else [-1.0, 1.0]):   # a seated fan's legs are behind the row in front
		var l: Array = limb.call(0.07, Vector3(sx * hip_w, 0.88, 0), Vector3(sx * hip_w * 0.9, 0.07, 0.02))
		put.call(0, l[0], l[1])
		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.1, 0.07, 0.24)
		put.call(0, shoe, Transform3D(Basis(), Vector3(sx * hip_w * 0.9, 0.035, 0.05)))
	var torso := CapsuleMesh.new()
	torso.radius = 0.17 if not female else 0.15
	torso.height = 0.72
	torso.radial_segments = seg.call(10)
	torso.rings = (1 if lo else 3)
	put.call(0, torso, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.62)), Vector3(0, 1.17, 0)))
	if female:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.16
		skirt.bottom_radius = 0.24
		skirt.height = 0.42
		skirt.radial_segments = seg.call(12)
		put.call(0, skirt, Transform3D(Basis(), Vector3(0, 0.78, 0)))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.045
	neck.bottom_radius = 0.05
	neck.height = 0.1
	neck.radial_segments = seg.call(8)
	put.call(1, neck, Transform3D(Basis(), Vector3(0, 1.53, 0)))
	var head := SphereMesh.new()
	head.radius = 0.105
	head.height = 0.25
	head.radial_segments = seg.call(12)
	head.rings = (4 if lo else 8)
	put.call(1, head, Transform3D(Basis(), Vector3(0, 1.66, 0.01)))
	var hair := SphereMesh.new()
	hair.radius = 0.113
	hair.height = 0.2 if not female else 0.3
	hair.radial_segments = seg.call(12)
	hair.rings = (3 if lo else 6)
	put.call(2, hair, Transform3D(Basis(), Vector3(0, 1.7 if not female else 1.67, -0.015)))
	for sx2: float in [-1.0, 1.0]:
		var sh := Vector3(sx2 * sh_w, 1.42, 0)
		var hand: Vector3
		match pose:
			1: hand = sh + Vector3(sx2 * 0.12, 0.62, 0.05)
			2: hand = sh + (Vector3(sx2 * 0.1, 0.62, 0.08) if sx2 > 0 else Vector3(sx2 * 0.04, -0.58, 0.02))
			3: hand = sh + Vector3(sx2 * 0.02, -0.25, 0.45)
			_: hand = sh + Vector3(sx2 * 0.05, -0.6, 0.03)
		var elbow := sh.lerp(hand, 0.5) + Vector3(sx2 * 0.05, 0, -0.03)
		var up: Array = limb.call(0.055, sh, elbow)
		put.call(0, up[0], up[1])
		var fore: Array = limb.call(0.045, elbow, hand)
		put.call(0, fore[0], fore[1])
		if lo:
			continue
		var palm := SphereMesh.new()
		palm.radius = 0.045
		palm.height = 0.1
		palm.radial_segments = seg.call(6)
		palm.rings = (1 if lo else 4)
		put.call(1, palm, Transform3D(Basis(), hand))
	var m := ArrayMesh.new()
	for st2: SurfaceTool in surf:
		st2.generate_normals()
		st2.commit(m)
	_figures[key] = m
	return m

const SKINS := [Color(0.85, 0.65, 0.5), Color(0.6, 0.4, 0.28), Color(0.38, 0.24, 0.16), Color(0.95, 0.78, 0.65), Color(0.72, 0.52, 0.36)]
const HAIRS := [Color(0.05, 0.04, 0.03), Color(0.25, 0.15, 0.08), Color(0.55, 0.4, 0.2), Color(0.75, 0.72, 0.68)]

## one dressed person (separate materials per part)
func _person(at: Vector3, yaw: float, pose: int, outfit: Color, r: RandomNumberGenerator) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = figure(pose, r.randf() < 0.5)
	mi.set_surface_override_material(0, flat(outfit, 0.55, 0.05))
	mi.set_surface_override_material(1, flat(SKINS[r.randi() % SKINS.size()], 0.6))
	mi.set_surface_override_material(2, flat(HAIRS[r.randi() % HAIRS.size()], 0.5))
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * r.randf_range(0.94, 1.06)
	world.add_child(mi)
	return mi

# --------------------------------------------------------------------------------------------- light and sky
func _environment() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.008, 0.01, 0.035)
	sky.sky_horizon_color = Color(0.05, 0.03, 0.11)
	sky.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sky.ground_horizon_color = Color(0.08, 0.04, 0.12)
	sky.sun_angle_max = 0.0
	var s := Sky.new()
	s.sky_material = sky
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.42, 0.5)
	env.ambient_light_energy = 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.ssr_enabled = Data.forward_plus()
	env.ssao_enabled = Data.forward_plus()
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.08, 0.22)
	env.fog_density = 0.0006
	env.fog_sky_affect = 0.1   # the purple haze painted the whole sky; the boards have a deep navy night
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -140, 0)
	moon.light_energy = 0.25
	moon.light_color = Color(0.6, 0.7, 1.0)
	world.add_child(moon)

## the night city round the tower: towers of lit windows and a few neon crowns, far out so the penthouse and the
## skydeck look out over it
func _skyline() -> void:
	var win := _shader("""
shader_type spatial;
render_mode unshaded;
uniform vec3 base : source_color = vec3(0.02, 0.025, 0.035);
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * vec2(18.0, 60.0));
	vec2 f = fract(UV * vec2(18.0, 60.0));
	float lit = step(0.62, h(cell)) * step(0.15, f.x) * step(f.x, 0.85) * step(0.2, f.y) * step(f.y, 0.8);
	vec3 warm = mix(vec3(1.0, 0.75, 0.4), vec3(0.6, 0.85, 1.0), step(0.7, h(cell + 3.1)));
	ALBEDO = base + warm * lit * (0.8 + 0.8 * h(cell + 7.7));
}
""")
	# the board's city all round the tower: one MultiMesh of lit towers and one of neon crowns / edge strips
	# (two draws for the whole skyline; it used to be ~190 boxes)
	var crowns := [Color(1.0, 0.3, 0.75), Color(0.3, 0.85, 1.0), Color(1.0, 0.75, 0.3), Color(0.62, 0.3, 1.0), Color(0.62, 0.3, 1.0)]
	var towers: Array[Transform3D] = []
	var neons: Array = []
	for i in 300:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(110.0, 900.0)
		if absf(sin(a) * d - 260.0) < 70.0 and cos(a) > 0.0:
			continue   # the river runs east-west south of the tower
		# far towers rise past the deck so the city rings the horizon, all below the casino (380 m, second tallest)
		var hgt := _rng.randf_range(40.0, 210.0) if d < 400.0 else _rng.randf_range(120.0, 350.0)
		var w := _rng.randf_range(16.0, 42.0)
		var yaw := _rng.randf() * PI
		var pos := Vector3(cos(a) * d, hgt * 0.5 - 20.0, sin(a) * d)
		var b2 := Basis(Vector3.UP, yaw)
		towers.append(Transform3D(b2.scaled(Vector3(w, hgt, w)), pos))
		if _rng.randf() < 0.45:
			var col: Color = crowns[i % crowns.size()]
			neons.append([Transform3D(b2.scaled(Vector3(w * 1.03, 1.4, w * 1.03)), pos + Vector3(0, hgt * 0.5, 0)), col])
			if _rng.randf() < 0.5:   # a light strip down each corner, as on the board's towers
				for c2 in 4:
					var off := b2 * Vector3((c2 % 2) * 2 - 1, 0, (c2 / 2) * 2 - 1) * (w * 0.5)
					neons.append([Transform3D(Basis().scaled(Vector3(0.6, hgt, 0.6)), pos + off), col])
	var cube := BoxMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = towers.size()
	for i2 in towers.size():
		mm.set_instance_transform(i2, towers[i2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = win
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	var nmat := _shader("""
shader_type spatial;
render_mode unshaded;
void fragment() { ALBEDO = COLOR.rgb * 3.0; }
""")
	var nm := MultiMesh.new()
	nm.transform_format = MultiMesh.TRANSFORM_3D
	nm.use_colors = true
	nm.mesh = cube
	nm.instance_count = neons.size()
	for i3 in neons.size():
		nm.set_instance_transform(i3, neons[i3][0])
		nm.set_instance_color(i3, neons[i3][1])
	var nmi := MultiMeshInstance3D.new()
	nmi.multimesh = nm
	nmi.material_override = nmat
	nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(nmi)
	# the river with the city's reflection and a bridge lit in violet
	var river := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(1800, 120)
	river.mesh = rp
	river.position = Vector3(0, -19.5, 260)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.02, 0.025, 0.06)
	wm.roughness = 0.04
	wm.metallic = 0.6
	river.material_override = wm
	world.add_child(river)
	for bx: float in [-260.0, 180.0]:
		_box(Vector3(10, 2.0, 140), Vector3(bx, -12.0, 260), flat(Color(0.08, 0.07, 0.1), 0.6))
		_box(Vector3(10.4, 0.4, 140), Vector3(bx, -10.8, 260), flat(VIOLET, 0.3, 0.0, 6.0))
		for tz: float in [225.0, 295.0]:
			_box(Vector3(2.5, 40, 2.5), Vector3(bx, 6.0, tz), flat(Color(0.12, 0.1, 0.16), 0.5))
			_box(Vector3(2.7, 1.0, 2.7), Vector3(bx, 26.0, tz), flat(VIOLET, 0.3, 0.0, 6.0))
	# the street grid far below: lines of light
	var road := flat(Color(1.0, 0.7, 0.35), 1.0, 0.0, 2.5)
	for k in range(-6, 7):
		_box(Vector3(1.2, 0.2, 1300), Vector3(k * 95.0, -20.0, 0), road)
		_box(Vector3(1300, 0.2, 1.2), Vector3(0, -20.0, k * 95.0), road)

# --------------------------------------------------------------------------------------------- the floor
func _floor() -> void:
	# The owner's boards (Nov 15, docs/reference/nfs-night ref-5 / ref-7): a black-marble hall inlaid with gold, the crown
	# medallion on the floor, a tiered crystal chandelier over the round bar inside rings of purple neon, black columns
	# banded in gold with violet light, a mezzanine with glass rails, gold-and-violet slot banks and purple felt.
	var y := FLOOR_Y
	var L := 80.0
	var W := 70.0
	var H := 12.0
	var floor_mat := _shader("""
shader_type spatial;
uniform vec2 size = vec2(70.0, 80.0);
uniform vec2 medal = vec2(0.0, 17.0);
uniform vec3 gold : source_color = vec3(0.95, 0.68, 0.28);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float line(float d, float w) { return smoothstep(w, w * 0.4, abs(d)); }
void fragment() {
	vec2 p = (UV - 0.5) * size;                       // metres on the floor
	// black marble with fine white veins
	float v = n(p * 0.35) * 0.5 + n(p * 0.9) * 0.3 + n(p * 2.3) * 0.2;
	float vein = line(sin((p.x * 0.7 + p.y * 0.45 + v * 5.0) * 1.3), 0.05) * smoothstep(0.35, 0.7, n(p * 0.5 + 9.0));
	vec3 c = vec3(0.018, 0.016, 0.02) + vec3(0.55, 0.53, 0.58) * vein * 0.55;
	// big grey-marble diamonds between the gold lines, as on the board
	vec2 q = p / 6.0;
	float dd = abs(fract(q.x + q.y) - 0.5) + abs(fract(q.x - q.y) - 0.5);
	float in_d = step(0.5, dd);
	c = mix(c, vec3(0.42, 0.4, 0.43) + vec3(0.5) * vein * 0.5, in_d * 0.85);
	float inlay = line(fract(q.x + q.y) - 0.5, 0.012) + line(fract(q.x - q.y) - 0.5, 0.012);
	// the crown medallion: rings, an eight-point star and a dark violet disc
	vec2 m = p - medal;
	float r = length(m);
	float a = atan(m.y, m.x);
	float star = abs(cos(a * 4.0));
	float star_edge = line(r - mix(3.2, 6.0, pow(star, 6.0)), 0.06) * step(r, 6.1);
	float rings = line(r - 6.6, 0.07) + line(r - 7.1, 0.05) + line(r - 3.0, 0.05) + line(r - 2.6, 0.03);
	float spokes = line(sin(a * 8.0) * r, 0.05) * step(3.0, r) * step(r, 6.6) * 0.6;
	c = mix(c, vec3(0.03, 0.012, 0.05), step(r, 7.1) * 0.6);
	float g = clamp(inlay * (1.0 - step(r, 7.4)) + star_edge + rings + spokes, 0.0, 1.0);
	ALBEDO = mix(c, gold, g);
	METALLIC = g * 0.9;
	ROUGHNESS = mix(0.07, 0.25, g);
	SPECULAR = 0.6;
	EMISSION = gold * g * 0.12;
}
""", { "size": Vector2(W, L) })
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, L)
	fl.mesh = pm
	fl.material_override = floor_mat
	fl.position = Vector3(0, y, 0)
	world.add_child(fl)
	var wall := flat(Color(0.035, 0.025, 0.05), 0.35, 0.2)
	var gold := flat(GOLD, 0.22, 1.0)
	var gold_lit := flat(GOLD, 0.25, 1.0, 1.4)
	var violet := flat(VIOLET, 0.4, 0.0, 5.0)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.6, H, L), Vector3(sx * W * 0.5, y + H * 0.5, 0), wall)
		# tall gold-framed panels with violet light strips, as on the board's walls
		for k in 9:
			var z := -L * 0.5 + 6.0 + k * 8.5
			_box(Vector3(0.3, H - 1.0, 0.25), Vector3(sx * (W * 0.5 - 0.4), y + H * 0.5, z - 2.0), gold)
			_box(Vector3(0.3, H - 1.0, 0.25), Vector3(sx * (W * 0.5 - 0.4), y + H * 0.5, z + 2.0), gold)
			_box(Vector3(0.12, H - 2.0, 0.08), Vector3(sx * (W * 0.5 - 0.45), y + H * 0.5, z), violet)
	_box(Vector3(W, H, 0.6), Vector3(0, y + H * 0.5, -L * 0.5), wall)
	_box(Vector3(W, H, 0.6), Vector3(0, y + H * 0.5, L * 0.5), wall)
	# gold cornice and a violet cove all round, under a black gloss ceiling
	_box(Vector3(W, 0.4, L), Vector3(0, y + H, 0), flat(Color(0.03, 0.02, 0.04), 0.15, 0.3))
	for sx2: float in [-1.0, 1.0]:
		_box(Vector3(0.4, 0.35, L), Vector3(sx2 * (W * 0.5 - 0.5), y + H - 0.4, 0), gold_lit)
		_box(Vector3(0.1, 0.1, L), Vector3(sx2 * (W * 0.5 - 0.9), y + H - 0.7, 0), violet)
	# gold coffers and rows of warm downlights in the black ceiling (one multimesh for the lights)
	for i in range(-3, 4):
		_box(Vector3(0.35, 0.3, L), Vector3(i * 10.0, y + H - 0.35, 0), gold)
	for j in range(-4, 5):
		_box(Vector3(W, 0.3, 0.35), Vector3(0, y + H - 0.35, j * 9.0), gold)
	var dl := CylinderMesh.new()
	dl.top_radius = 0.18
	dl.bottom_radius = 0.18
	dl.height = 0.04
	dl.radial_segments = 10
	var dxf: Array[Transform3D] = []
	for i2 in range(-3, 3):
		for j2 in range(-4, 4):
			var cpos := Vector3(i2 * 10.0 + 5.0, y + H - 0.22, j2 * 9.0 + 4.5)
			if Vector2(cpos.x, cpos.z + 2.0).length() < 11.0:
				continue   # the chandelier's well
			for k2 in 4:
				dxf.append(Transform3D(Basis(), cpos + Vector3((k2 % 2) * 3.0 - 1.5, 0, (k2 / 2) * 3.0 - 1.5)))
	var dmm := MultiMesh.new()
	dmm.transform_format = MultiMesh.TRANSFORM_3D
	dmm.mesh = dl
	dmm.instance_count = dxf.size()
	for i3 in dxf.size():
		dmm.set_instance_transform(i3, dxf[i3])
	var dmi := MultiMeshInstance3D.new()
	dmi.multimesh = dmm
	dmi.material_override = flat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 6.0)
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(dmi)
	# the mezzanine along both walls: slab, glass rail, gold top rail, violet glow under the edge
	var mz := 5.2
	for sx3: float in [-1.0, 1.0]:
		var x := sx3 * (W * 0.5 - 3.3)
		_box(Vector3(6.0, 0.45, L - 2.0), Vector3(x, y + mz, 0), flat(Color(0.05, 0.035, 0.06), 0.25, 0.3))
		_box(Vector3(0.06, 1.05, L - 2.0), Vector3(x - sx3 * 3.0, y + mz + 0.75, 0), glass(Color(0.8, 0.7, 1.0, 0.14)))
		_box(Vector3(0.12, 0.07, L - 2.0), Vector3(x - sx3 * 3.0, y + mz + 1.3, 0), gold)
		_box(Vector3(0.1, 0.1, L - 2.0), Vector3(x - sx3 * 3.0, y + mz - 0.28, 0), violet)
		_box(Vector3(0.14, 0.14, L - 2.0), Vector3(x - sx3 * 3.0, y + mz + 0.23, 0), gold)
	# the board's upper tier: a narrower balcony over each mezzanine, lounge windows glowing behind
	var up := 8.9
	for sx5: float in [-1.0, 1.0]:
		var x5 := sx5 * (W * 0.5 - 1.9)
		_box(Vector3(3.2, 0.35, L - 2.0), Vector3(x5, y + up, 0), flat(Color(0.05, 0.035, 0.06), 0.25, 0.3))
		_box(Vector3(0.05, 0.95, L - 2.0), Vector3(x5 - sx5 * 1.6, y + up + 0.65, 0), glass(Color(0.8, 0.7, 1.0, 0.14)))
		_box(Vector3(0.1, 0.06, L - 2.0), Vector3(x5 - sx5 * 1.6, y + up + 1.15, 0), gold)
		_box(Vector3(0.1, 0.1, L - 2.0), Vector3(x5 - sx5 * 1.6, y + up - 0.22, 0), violet)
		for k6 in 9:
			var z6 := -L * 0.5 + 6.0 + k6 * 8.5
			_box(Vector3(0.06, 1.6, 5.0), Vector3(sx5 * (W * 0.5 - 0.62), y + up + 1.1, z6), flat(Color(1.0, 0.72, 0.42), 0.3, 0.0, 1.6))
			_box(Vector3(0.06, 1.6, 5.0), Vector3(sx5 * (W * 0.5 - 0.62), y + mz + 1.3, z6), flat(Color(0.95, 0.6, 0.95), 0.3, 0.0, 1.2))
	_people(y + mz + 0.23, Rect2(29.5, -36, 4.0, 70), 12, 41)
	_people(y + mz + 0.23, Rect2(-33.5, -36, 4.0, 70), 12, 43)
	_grand_stair(Vector3(24.0, y, -27.0), 5.0, mz + 0.23)
	# the board's screen over the stair: ROOFTOP CONCERT VENUE
	_box(Vector3(10.0, 2.6, 0.2), Vector3(22.0, y + 8.6, -L * 0.5 + 0.8), flat(Color(0.35, 0.12, 0.75), 0.3, 0.0, 2.2))
	_box(Vector3(10.3, 2.9, 0.15), Vector3(22.0, y + 8.6, -L * 0.5 + 0.7), gold)
	_label("ROOFTOP  CONCERT  VENUE   >", Vector3(22.0, y + 8.6, -L * 0.5 + 0.92), 0.0, Color(1, 1, 1), 64, 0.011)
	# columns: black marble, gold bands, a violet strip on each face
	for cz: float in [-24.0, -8.0, 8.0, 24.0]:
		for cx: float in [-14.0, 14.0]:
			_column(Vector3(cx, y, cz), H)
	# the great chandelier over the round bar, inside rings of violet neon in a round ceiling well
	var c := Vector3(0, y + H, -2)
	for k in 3:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 8.0 + k * 1.6
		tm.outer_radius = tm.inner_radius + 0.14
		tm.rings = 64
		ring.mesh = tm
		ring.position = c + Vector3(0, -0.25 - k * 0.12, 0)
		ring.material_override = flat(VIOLET if k != 1 else GOLD, 0.3, 0.0 if k != 1 else 1.0, 6.0 if k != 1 else 2.0)
		world.add_child(ring)
	_grand_chandelier(c + Vector3(0, -0.4, 0))
	# smaller gold chandeliers down the side aisles
	for i: float in [-22.0, 22.0]:
		for j in range(-3, 4, 2):
			_chandelier(Vector3(i, y + H - 0.8, j * 9.0))
	# light: warm gold pools, violet from the walls and the ceiling ring
	for p2: Vector3 in [Vector3(-18, y + 6, 14), Vector3(18, y + 6, 14), Vector3(-18, y + 6, -14), Vector3(18, y + 6, -14), Vector3(0, y + 7, 17)]:
		_light(p2, Color(1.0, 0.78, 0.55), 3.4, 24.0)
	for p3: Vector3 in [Vector3(-30, y + 4, 0), Vector3(30, y + 4, 0), Vector3(0, y + 10, -2)]:
		_light(p3, VIOLET, 2.0, 26.0)
	# slots: banks either side of the left aisle
	for bank in 4:
		var z0 := -26.0 + bank * 13.0
		for side: float in [-1.0, 1.0]:
			for k in 6:
				_slot(Vector3(-30.0 + k * 2.0 + 3.0, y, z0 + side * 1.3), PI if side < 0 else 0.0, bank * 6 + k + (0 if side < 0 else 50))
		# the bank's jackpot on a sign board at the bank's aisle end, facing the walkway: the four boards share one plane,
		# so from the entrance they line up edge to edge instead of covering each other (bug sweep, Nov 9)
		var jp: String = "JACKPOT  $ %s" % ["2,481,900", "731,250", "1,090,400", "466,820"][bank]
		var sx := -15.4
		var sh := y + 4.0
		_box(Vector3(0.16, 1.1, 6.4), Vector3(sx, sh, z0), flat(Color(0.04, 0.02, 0.06), 0.4))
		_box(Vector3(0.2, 0.08, 6.6), Vector3(sx, sh + 0.58, z0), gold)
		_box(Vector3(0.2, 0.08, 6.6), Vector3(sx, sh - 0.58, z0), gold)
		_box(Vector3(0.08, sh - y - 0.6, 0.08), Vector3(sx, y + (sh - y - 0.6) * 0.5, z0 - 3.0), gold)
		_box(Vector3(0.08, sh - y - 0.6, 0.08), Vector3(sx, y + (sh - y - 0.6) * 0.5, z0 + 3.0), gold)
		_label(jp, Vector3(sx + 0.1, sh, z0), PI * 0.5, Color(1.0, 0.78, 0.35), 80, 0.01)
		_label(jp, Vector3(sx - 0.1, sh, z0), -PI * 0.5, Color(1.0, 0.78, 0.35), 80, 0.01)
		_crown(Vector3(sx, sh + 1.0, z0), 0.45, gold_lit)
		_box(Vector3(12.4, 0.1, 0.1), Vector3(-21.0, y + 2.75, z0), violet)
		_light(Vector3(-21.0, y + 3.6, z0), Color(0.85, 0.55, 1.0), 2.2, 9.0)
	# tables on the right
	for k in 3:
		_blackjack(Vector3(10.0 + k * 7.5, y, 18.0))
	for k in 2:
		_roulette(Vector3(12.0 + k * 10.0, y, 4.0))
	_craps(Vector3(17.0, y, -10.0))
	# the centre bar
	_bar(Vector3(0, y, -2))
	# the crown medallion's name, set in the floor
	var nm := _label("NEON CITY  GRAND CASINO", Vector3(0, y + 0.02, 17.0 + 4.4), 0.0, GOLD * 0.5, 110, 0.012)
	nm.rotation.x = -PI / 2
	_crown(Vector3(0, y + 0.03, 17.0 - 0.6), 1.2, gold_lit, true)
	# cashier cage and elevators at the back
	_box(Vector3(14, 3.2, 1.2), Vector3(-20, y + 1.6, -L * 0.5 + 1.2), flat(Color(0.05, 0.03, 0.06), 0.3, 0.5))
	for k in 7:
		_box(Vector3(0.06, 2.0, 0.06), Vector3(-26.5 + k * 2.0, y + 2.8, -L * 0.5 + 1.9), gold)
	_box(Vector3(14, 0.1, 0.1), Vector3(-20, y + 0.05, -L * 0.5 + 1.85), violet)
	_label("CASHIER", Vector3(-20, y + 4.2, -L * 0.5 + 1.95), 0.0, GOLD, 90, 0.009)
	for k in 3:
		var x2 := 10.0 + k * 4.0
		_box(Vector3(2.4, 3.4, 0.2), Vector3(x2, y + 1.7, -L * 0.5 + 0.5), flat(GOLD, 0.12, 1.0))
		_box(Vector3(0.04, 3.4, 0.22), Vector3(x2, y + 1.7, -L * 0.5 + 0.52), flat(Color(0.1, 0.07, 0.03), 0.4, 0.5))
		_box(Vector3(2.8, 0.12, 0.25), Vector3(x2, y + 3.55, -L * 0.5 + 0.55), violet)
	_label("PENTHOUSES  &  ROOFTOP CONCERT VENUE", Vector3(14, y + 4.4, -L * 0.5 + 0.7), 0.0, Color(0.95, 0.85, 0.65), 70, 0.009)
	# the name over the hall, under a crown
	_crown(Vector3(0, y + 9.6, -L * 0.5 + 0.9), 1.1, gold_lit)
	_label("NEON CITY", Vector3(0, y + 8.2, -L * 0.5 + 0.7), 0.0, GOLD, 120, 0.012)
	_label("GRAND CASINO", Vector3(0, y + 6.9, -L * 0.5 + 0.7), 0.0, GOLD, 200, 0.017)
	_box(Vector3(22, 0.12, 0.1), Vector3(0, y + 5.8, -L * 0.5 + 0.7), violet)
	# a reflection of the room for the polished floor (once; no screen-space reflections on the phone)
	var probe := ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(W, H, L)
	probe.position = Vector3(0, y + H * 0.5, 0)
	probe.origin_offset = Vector3(0, -H * 0.5 + 2.0, 0)
	probe.box_projection = true
	probe.interior = true
	probe.intensity = 0.9
	# the compatibility renderer (web) draws the probe as smears; the phone and PC renderers use it
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		world.add_child(probe)
	# guests
	_people(y, Rect2(-32, -36, 64, 70), 70, 11)

## the board's grand stair: a half turn of marble steps from the floor up to the mezzanine at the back right,
## gold-capped glass balustrades on both edges, a violet line under every nosing
func _grand_stair(c: Vector3, r: float, rise: float) -> void:
	var steps := 26
	var tread := flat(Color(0.9, 0.88, 0.9), 0.12, 0.1)
	var riser := flat(Color(0.05, 0.035, 0.06), 0.2, 0.3)
	var nosing := flat(VIOLET, 0.4, 0.0, 4.5)
	var gold := flat(GOLD, 0.22, 1.0)
	var glass_m := glass(Color(0.85, 0.75, 1.0, 0.16))
	var w := 3.0
	for i in steps:
		var a := PI + PI * (i + 0.5) / steps        # from the floor side (-x) round the back (-z) to the mezzanine (+x)
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rise * (i + 1) / steps
		var yaw := -a                                # tread runs radially
		var depth := PI * r / steps + 0.08
		_box(Vector3(w, 0.06, depth), Vector3(p.x, c.y + h - 0.03, p.z), tread, null, yaw + PI * 0.5)
		_box(Vector3(w, h, depth), Vector3(p.x, c.y + h * 0.5 - 0.03, p.z), riser, null, yaw + PI * 0.5)
		var tang := Vector3(-sin(a), 0, cos(a))
		_box(Vector3(w, 0.04, 0.04), Vector3(p.x, c.y + h - 0.08, p.z) - tang * depth * 0.5, nosing, null, yaw + PI * 0.5)
		for edge: float in [-1.0, 1.0]:
			var e := c + Vector3(cos(a), 0, sin(a)) * (r + edge * w * 0.5)
			_box(Vector3(0.04, 1.0, depth), Vector3(e.x, c.y + h + 0.5, e.z), glass_m, null, yaw + PI * 0.5)
			_box(Vector3(0.09, 0.07, depth + 0.02), Vector3(e.x, c.y + h + 1.02, e.z), gold, null, yaw + PI * 0.5)
			if i % 3 == 0:
				_box(Vector3(0.07, 1.05, 0.07), Vector3(e.x, c.y + h + 0.52, e.z), gold)
	# warm light down the flight and violet from under it
	_light(c + Vector3(0, 4.5, -r), Color(1.0, 0.8, 0.58), 3.0, 12.0)
	_light(c + Vector3(-r * 0.7, 2.0, -r * 0.7), Color(1.0, 0.8, 0.58), 2.2, 8.0)
	_light(c + Vector3(r * 0.7, 3.5, -r * 0.7), VIOLET, 2.0, 9.0)
	# a landing pad and the crowned sign at its foot, as on the board
	var foot := c + Vector3(-r, 0, 0)
	_box(Vector3(3.4, 0.08, 2.0), foot + Vector3(0, 0.04, 1.2), tread)
	_crown(foot + Vector3(-2.4, 2.9, 1.2), 0.5, flat(GOLD, 0.25, 1.0, 1.4))
	_box(Vector3(0.2, 2.4, 1.4), foot + Vector3(-2.4, 1.2, 1.2), flat(Color(0.03, 0.02, 0.04), 0.15, 0.3))
	_label("PENTHOUSES  &\nROOFTOP VENUE", foot + Vector3(-2.28, 1.6, 1.2), PI * 0.5, GOLD, 60, 0.008)

## a black marble column with gold bands at the foot, waist and head and a violet light strip on each face
func _column(at: Vector3, h: float) -> void:
	var stone := flat(Color(0.03, 0.025, 0.035), 0.12, 0.2)
	_box(Vector3(1.6, h, 1.6), at + Vector3(0, h * 0.5, 0), stone)
	for yy: float in [0.3, h * 0.45, h - 0.5]:
		_box(Vector3(1.75, 0.35, 1.75), at + Vector3(0, yy, 0), flat(GOLD, 0.22, 1.0))
	for k in 4:
		var d := Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, 0, 0.81)
		_box(Vector3(0.12, h - 1.4, 0.03), at + Vector3(0, h * 0.5, 0) + d, flat(VIOLET, 0.4, 0.0, 4.5), null, k * PI * 0.5)

## the board's crown: a band with five points tipped by jewels; `flat_on_floor` lays it in the floor
func _crown(at: Vector3, s: float, mat: Material, flat_on_floor := false) -> void:
	var n := Node3D.new()
	n.position = at
	n.scale = Vector3.ONE * s
	if flat_on_floor:
		n.rotation.x = -PI / 2
		n.scale = Vector3(s, s, s * 0.04)
	world.add_child(n)
	_box(Vector3(1.6, 0.32, 0.12), Vector3(0, 0, 0), mat, n)
	for k in 5:
		var x := -0.7 + k * 0.35
		var hgt := 0.55 if k == 2 else (0.42 if k % 2 == 1 else 0.48)
		var spike := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.16
		cm.height = hgt
		cm.radial_segments = 4
		spike.mesh = cm
		spike.position = Vector3(x, 0.16 + hgt * 0.5, 0)
		spike.material_override = mat
		n.add_child(spike)
		_ball(0.07, Vector3(x, 0.16 + hgt + 0.04, 0), flat(Color(1.0, 0.9, 0.7), 0.1, 0.0, 6.0), n)

## the board's centrepiece: tiers of crystal strands hanging in gold rings, one MultiMesh for all the strands
func _grand_chandelier(top: Vector3, sc := 1.0) -> void:
	var strand := CylinderMesh.new()
	strand.top_radius = 0.025 * maxf(sc, 0.5)
	strand.bottom_radius = 0.025 * maxf(sc, 0.5)
	strand.height = 1.0
	strand.radial_segments = 4
	strand.rings = 1
	var xfs: Array[Transform3D] = []
	var tiers := 6
	for t in tiers:
		var r := (5.6 - t * 0.85) * sc
		var ytop := top.y - (0.4 + t * 0.75) * sc
		var len := (1.5 + t * 0.15) * sc
		var n := int(r * 12.0 / maxf(sc, 0.5))
		for k in n:
			var a := TAU * k / n + t * 0.13
			var l2 := len * (0.85 + 0.3 * absf(sin(k * 1.7)))
			xfs.append(Transform3D(Basis().scaled(Vector3(1, l2, 1)), Vector3(top.x + cos(a) * r, ytop - l2 * 0.5, top.z + sin(a) * r)))
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06
		tm.outer_radius = r + 0.06
		tm.rings = 48
		ring.mesh = tm
		ring.position = Vector3(top.x, ytop, top.z)
		ring.material_override = flat(GOLD, 0.2, 1.0, 1.0)
		world.add_child(ring)
		# drops at the strand ends
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = strand
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = flat(Color(1.0, 0.9, 0.72), 0.05, 0.0, 4.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mmi)
	# the glowing heart and the drop at the bottom
	_ball(0.7 * sc, Vector3(top.x, top.y - (tiers * 0.75 + 0.6) * sc, top.z), flat(Color(1.0, 0.88, 0.62), 0.05, 0.0, 6.0))
	_cyl(0.05, 1.2 * sc, Vector3(top.x, top.y - 0.3 * sc, top.z), flat(GOLD, 0.2, 1.0))
	_light(Vector3(top.x, top.y - 3.5 * sc, top.z), Color(1.0, 0.82, 0.55), 3.0 * maxf(sc, 0.5), 18.0 * maxf(sc, 0.4))

func _chandelier(at: Vector3) -> void:
	var gold := flat(GOLD, 0.2, 1.0)
	var crystal := flat(Color(1.0, 0.92, 0.78), 0.1, 0.0, 7.0)
	_cyl(0.03, 0.8, at + Vector3(0, 0.4, 0), gold)
	for ring in 3:
		var r := 0.6 + ring * 0.45
		var yy := at.y - ring * 0.35
		var tor := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = r - 0.03
		t.outer_radius = r + 0.03
		tor.mesh = t
		tor.material_override = gold
		tor.position = Vector3(at.x, yy, at.z)
		world.add_child(tor)
		var n := 8 + ring * 4
		for k in n:
			var a := TAU * k / n
			_ball(0.07, Vector3(at.x + cos(a) * r, yy - 0.12, at.z + sin(a) * r), crystal)

## a Meshy model (docs/reference/MESHY_UPGRADE.md batch 5) standing at `at`, its longest side `fit` metres; null when
## the file isn't there (the built piece stays)
func _meshy(file: String, at: Vector3, yaw: float, fit: float) -> Node3D:
	var path := file if file.begins_with("res://") else "res://models/city/" + file
	if not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	var bb := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		# the whole chain up to the model's root (fleet GLBs nest their meshes under scaled nodes)
		var xf := mi.transform
		var up := mi.get_parent()
		while up != n and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var a: AABB = xf * mi.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	var s := fit / maxf(maxf(bb.size.x, bb.size.z), 0.01)
	n.scale = Vector3.ONE * s
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	n.position = Vector3(-bb.get_center().x * s, -bb.position.y * s, -bb.get_center().z * s)
	holder.add_child(n)
	world.add_child(holder)
	return holder

var _screen_mat: ShaderMaterial
func _slot(at: Vector3, yaw: float, seed: int) -> void:
	if _meshy("slot-machine.glb", at, yaw - PI * 0.5, 1.3):   # the model's screen faces +x
		# the board's lit toppers: a glowing crown box over every machine (the model's own screen reads dark)
		_box(Vector3(1.0, 0.32, 0.5), at + Vector3(0, 2.05, 0), flat([VIOLET, Color(0.35, 0.65, 1.0), GOLD][seed % 3], 0.3, 0.0, 5.0), null, yaw)
		_box(Vector3(1.04, 0.06, 0.54), at + Vector3(0, 1.87, 0), flat(GOLD, 0.2, 1.0), null, yaw)
		_cyl(0.28, 0.08, at + Basis(Vector3.UP, yaw) * Vector3(0, 0.75, 0.85), flat(Color(0.04, 0.03, 0.05), 0.35, 0.1))
		_cyl(0.05, 0.72, at + Basis(Vector3.UP, yaw) * Vector3(0, 0.36, 0.85), flat(GOLD, 0.2, 1.0))
		return
	if not _screen_mat:
		_screen_mat = _shader("""
shader_type spatial;
render_mode unshaded;
uniform float seed = 0.0;
float h(float x) { return fract(sin(x * 91.7 + seed) * 43758.5453); }
void fragment() {
	// three reels of symbols scrolling, with a bright frame
	float reel = floor(UV.x * 3.0);
	float sp = 0.6 + h(reel) * 1.2;
	float v = UV.y * 3.0 + TIME * sp + reel * 1.7 + seed * 0.37;
	float sym = floor(v);
	vec2 f = vec2(fract(UV.x * 3.0), fract(v)) - 0.5;
	vec3 cols[4] = vec3[](vec3(1.0, 0.2, 0.3), vec3(1.0, 0.8, 0.2), vec3(0.3, 0.9, 1.0), vec3(0.4, 1.0, 0.4));
	vec3 c = cols[int(mod(sym + reel, 4.0))];
	float shape = smoothstep(0.32, 0.26, length(f));
	vec3 bg = vec3(0.05, 0.02, 0.12) + vec3(0.25, 0.05, 0.3) * UV.y;
	float frame = step(0.94, abs(fract(UV.x * 3.0) - 0.5) * 2.0);
	ALBEDO = mix(bg, c * 2.2, shape) + vec3(1.0, 0.8, 0.4) * frame;
}
""")
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	world.add_child(holder)
	var hue: Color = [Color(0.22, 0.05, 0.38), Color(0.05, 0.06, 0.25), Color(0.08, 0.05, 0.1)][seed % 3]
	_box(Vector3(1.4, 1.1, 0.8), Vector3(0, 0.55, 0), flat(hue, 0.35, 0.5), holder)
	_box(Vector3(1.4, 1.3, 0.55), Vector3(0, 1.75, -0.12), flat(hue.darkened(0.3), 0.35, 0.5), holder)
	_box(Vector3(1.2, 0.08, 0.45), Vector3(0, 1.13, 0.12), flat(GOLD, 0.2, 1.0), holder)
	# each machine's reels run on their own (its own seed)
	var scr := _box(Vector3(1.1, 0.9, 0.02), Vector3(0, 1.75, 0.16), _screen_mat, holder)
	scr.material_override = _screen_mat.duplicate()
	(scr.material_override as ShaderMaterial).set_shader_parameter("seed", float(seed) * 3.7)
	_box(Vector3(1.4, 0.25, 0.6), Vector3(0, 2.55, -0.1), flat([VIOLET, Color(0.3, 0.6, 1.0), GOLD][seed % 3], 0.3, 0.0, 4.0), holder)
	# stool
	_cyl(0.28, 0.08, Vector3(0, 0.75, 0.85), flat(Color(0.04, 0.03, 0.05), 0.35, 0.1), holder)
	_cyl(0.05, 0.72, Vector3(0, 0.36, 0.85), flat(GOLD, 0.2, 1.0), holder)

func _felt() -> Material:
	return Materials.surface("velour_velvet", Color(0.22, 0.05, 0.36), 0.4)

func _blackjack(at: Vector3) -> void:
	var t := _cyl(1.6, 0.12, at + Vector3(0, 0.9, 0), _felt(), null, -1.0, 32)
	t.scale = Vector3(1.0, 1.0, 0.65)
	var rim := _cyl(1.7, 0.1, at + Vector3(0, 0.86, 0), Materials.pbr("wood_floor", Color(0.55, 0.3, 0.18), 0.8, 0.5), null, -1.0, 32)
	rim.scale = Vector3(1.0, 1.0, 0.68)
	_cyl(0.25, 0.85, at + Vector3(0, 0.42, 0), flat(Color(0.1, 0.06, 0.03), 0.5))
	# cards, chips, the dealer's shoe and lamp
	for k in 5:
		var a := PI * 0.15 + k * PI * 0.175
		var p := at + Vector3(cos(a) * 1.0, 0.97, sin(a) * 0.62)
		_box(Vector3(0.09, 0.005, 0.13), p, flat(Color(0.95, 0.95, 0.92), 0.5)).rotation.y = a
		for c in 3:
			_cyl(0.035, 0.012, p + Vector3(0.15, 0.006 + c * 0.013, 0.05), flat([Color(0.9, 0.1, 0.1), Color(0.1, 0.2, 0.9), Color(0.1, 0.1, 0.1)][(k + c) % 3], 0.4), null, -1.0, 12)
	_box(Vector3(0.25, 0.12, 0.15), at + Vector3(0.6, 1.0, -0.42), flat(Color(0.1, 0.1, 0.12), 0.4, 0.5))
	_cyl(0.3, 0.2, at + Vector3(0, 3.2, 0), flat(Color(0.1, 0.3, 0.15), 0.3, 0.6), null, 0.1)
	_light(at + Vector3(0, 2.6, 0), Color(1.0, 0.9, 0.7), 1.4, 4.5)
	for k in 5:
		var a2 := PI * 0.15 + k * PI * 0.175
		_cyl(0.22, 0.08, at + Vector3(cos(a2) * 1.95, 0.72, sin(a2) * 1.3), flat(Color(0.04, 0.03, 0.05), 0.35, 0.1))

func _roulette(at: Vector3) -> void:
	if _meshy("roulette.glb", at + Vector3(0.6, 0, 0), 0.0, 4.6):
		_light(at + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.65), 1.2, 5.0)
		return
	_box(Vector3(4.4, 0.12, 1.8), at + Vector3(0.6, 0.9, 0), _felt())
	_box(Vector3(4.6, 0.85, 2.0), at + Vector3(0.6, 0.42, 0), Materials.pbr("wood_floor", Color(0.45, 0.25, 0.14), 0.8, 0.5))
	# the layout: red and black numbers
	for r in 3:
		for c in 12:
			_box(Vector3(0.22, 0.004, 0.36), at + Vector3(0.05 + c * 0.24, 0.965, -0.45 + r * 0.42), flat(Color(0.7, 0.05, 0.05) if (r + c) % 2 == 0 else Color(0.04, 0.04, 0.04), 0.7))
	var wheel := Node3D.new()
	wheel.position = at + Vector3(-1.2, 0.98, 0)
	world.add_child(wheel)
	_cyl(0.62, 0.1, Vector3.ZERO, flat(Color(0.25, 0.12, 0.05), 0.3, 0.4), wheel, -1.0, 37)
	for k in 37:
		var a := TAU * k / 37.0
		_box(Vector3(0.1, 0.02, 0.2), Vector3(cos(a) * 0.45, 0.06, sin(a) * 0.45), flat(Color(0.05, 0.4, 0.1) if k == 0 else (Color(0.7, 0.05, 0.05) if k % 2 else Color(0.04, 0.04, 0.04)), 0.4), wheel).rotation.y = -a
	_cyl(0.18, 0.18, Vector3(0, 0.12, 0), flat(GOLD, 0.2, 1.0), wheel, 0.05)
	_wheels.append(wheel)
	_light(at + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.65), 1.2, 5.0)

func _craps(at: Vector3) -> void:
	_box(Vector3(6.0, 0.9, 2.6), at + Vector3(0, 0.45, 0), Materials.pbr("wood_floor", Color(0.45, 0.25, 0.14), 0.8, 0.5))
	_box(Vector3(5.6, 0.04, 2.2), at + Vector3(0, 0.82, 0), _felt())
	_box(Vector3(6.0, 0.25, 0.15), at + Vector3(0, 1.0, 1.25), flat(Color(0.3, 0.15, 0.06), 0.3, 0.3))
	_box(Vector3(6.0, 0.25, 0.15), at + Vector3(0, 1.0, -1.25), flat(Color(0.3, 0.15, 0.06), 0.3, 0.3))
	_label("PASS LINE", at + Vector3(0, 0.85, 0.6), 0.0, Color(0.9, 0.9, 0.8), 40, 0.01).rotation.x = -PI / 2
	_box(Vector3(0.08, 0.08, 0.08), at + Vector3(0.5, 0.88, 0), flat(Color(0.9, 0.1, 0.1), 0.2))
	_box(Vector3(0.08, 0.08, 0.08), at + Vector3(0.7, 0.88, 0.15), flat(Color(0.9, 0.1, 0.1), 0.2))

func _bar(at: Vector3) -> void:
	var r := 6.0
	var tor := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - 0.6
	t.outer_radius = r + 0.6
	t.rings = 48
	tor.mesh = t
	tor.scale = Vector3(1, 1.6, 1)
	tor.position = at + Vector3(0, 1.1, 0)
	tor.material_override = flat(Color(0.05, 0.03, 0.07), 0.15, 0.4)   # black lacquer (board)
	world.add_child(tor)
	# the board's violet glow round the bar's foot and under the counter lip
	for gy: float in [0.05, 1.06]:
		var glow := MeshInstance3D.new()
		var gt := TorusMesh.new()
		gt.inner_radius = r + 0.62
		gt.outer_radius = r + 0.72
		gt.rings = 64
		glow.mesh = gt
		glow.position = at + Vector3(0, gy, 0)
		glow.material_override = flat(VIOLET, 0.4, 0.0, 5.0)
		world.add_child(glow)
	_cyl(r + 0.7, 0.08, at + Vector3(0, 1.15, 0), Materials.pbr("marble_01", Color(1.1, 1.08, 1.05), 1.2, 0.3), null, -1.0, 48)  # stone top
	_cyl(r - 0.65, 0.1, at + Vector3(0, 1.16, 0), flat(Color(0.06, 0.03, 0.02), 0.5), null, -1.0, 48)
	_cyl(r + 0.62, 0.06, at + Vector3(0, 0.25, 0), flat(GOLD, 0.2, 1.0), null, -1.0, 48)
	# the bottle tower in the middle
	_cyl(1.8, 4.5, at + Vector3(0, 2.25, 0), flat(Color(0.1, 0.05, 0.03), 0.4, 0.2), null, -1.0, 24)
	var bottle_cols := [Color(0.9, 0.55, 0.15), Color(0.3, 0.8, 0.4), Color(0.9, 0.2, 0.3), Color(0.5, 0.7, 1.0), Color(0.95, 0.9, 0.6)]
	for shelf in 4:
		_cyl(1.95, 0.05, at + Vector3(0, 1.4 + shelf * 0.8, 0), flat(GOLD, 0.2, 1.0, 1.5), null, -1.0, 24)
		for k in 18:
			var a := TAU * k / 18.0 + shelf * 0.3
			_cyl(0.06, 0.32, at + Vector3(cos(a) * 1.85, 1.6 + shelf * 0.8, sin(a) * 1.85), flat(bottle_cols[(k + shelf) % 5], 0.1, 0.0, 2.2), null, 0.035, 8)
	var crown := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = 1.9
	ct.outer_radius = 2.15
	crown.mesh = ct
	crown.position = at + Vector3(0, 4.6, 0)
	crown.material_override = flat(GOLD, 0.2, 1.0, 1.2)
	world.add_child(crown)
	_label("THE GILDED ROUND", at + Vector3(0, 4.85, 1.86), 0.0, GOLD, 48, 0.008)
	for k in 14:
		var a2 := TAU * k / 14.0
		_cyl(0.24, 0.08, at + Vector3(cos(a2) * (r + 1.2), 0.85, sin(a2) * (r + 1.2)), flat(Color(0.04, 0.03, 0.05), 0.35, 0.1))
		_cyl(0.05, 0.8, at + Vector3(cos(a2) * (r + 1.2), 0.42, sin(a2) * (r + 1.2)), flat(GOLD, 0.2, 1.0))
	_light(at + Vector3(0, 4.0, 0), Color(1.0, 0.7, 0.4), 2.5, 12.0)

## standing figures in evening colours, scattered in `area` (xz); a capsule body and a head
func _people(y: float, area: Rect2, n: int, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var outfits := [Color(0.05, 0.05, 0.06), Color(0.5, 0.04, 0.08), Color(0.9, 0.85, 0.75), Color(0.1, 0.15, 0.35), Color(0.6, 0.45, 0.1), Color(0.25, 0.25, 0.28)]
	var skins := [Color(0.85, 0.65, 0.5), Color(0.6, 0.4, 0.28), Color(0.38, 0.24, 0.16), Color(0.95, 0.78, 0.65)]
	for k in n:
		var p := Vector3(area.position.x + r.randf() * area.size.x, y, area.position.y + r.randf() * area.size.y)
		# keep the bar and the tables clear
		if Vector2(p.x, p.z + 2.0).length() < 8.5 or (p.x > 6.0 and p.z > -14.0 and p.z < 22.0 and r.randf() < 0.7) or (p.x < -18.0 and r.randf() < 0.6):
			continue
		# and never in front of a camera view
		if _views.any(func(v: Array) -> bool: return (v[1] as Vector3).distance_to(p + Vector3(0, 1.6, 0)) < 3.5):
			continue
		_person(p, r.randf() * TAU, 0 if r.randf() < 0.85 else 2, outfits[r.randi() % outfits.size()], r)

# --------------------------------------------------------------------------------------------- the penthouse
func _penthouse() -> void:
	var y := PENT_Y
	var marble := _shader("""
shader_type spatial;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 3.0;
	float v = n(p * 2.0) * 0.5 + n(p * 5.0) * 0.3 + n(p * 11.0) * 0.2;
	float vein = smoothstep(0.06, 0.0, abs(sin((p.x + p.y * 0.6 + v * 2.4) * 1.6))) * (0.4 + 0.6 * n(p * 3.0));
	vec2 tile = fract(UV * 12.0);
	float joint = step(0.985, max(tile.x, tile.y));
	ALBEDO = mix(vec3(0.9, 0.88, 0.84), vec3(0.6, 0.56, 0.5), vein * 0.45) * (0.96 + 0.04 * v) * (1.0 - joint * 0.25);
	ROUGHNESS = 0.16;
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
""")
	# the slab: 28 x 18 living space at z -9..9, the terrace beyond z -9 to -30
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 20)
	fl.mesh = pm
	fl.material_override = Materials.pbr("marble_01", Color(0.8, 0.8, 0.86), 2.4, 0.25) if Materials.has("marble_01") else marble
	fl.position = Vector3(0, y, 0)
	world.add_child(fl)
	_box(Vector3(30, 0.4, 20), Vector3(0, y + 4.4, 0), flat(Color(0.12, 0.11, 0.1), 0.6))                  # ceiling
	_box(Vector3(30, 3, 22), Vector3(0, y - 1.6, -1), Materials.pbr("brushed_concrete", Color(0.5, 0.5, 0.52), 3.0))                   # the slab edge
	# glass walls to the terrace (north) and the city (west), solid walls east and south
	_box(Vector3(30, 4.4, 0.06), Vector3(0, y + 2.2, -10), glass())
	_box(Vector3(0.06, 4.4, 20), Vector3(-15, y + 2.2, 0), glass())
	for k in 7:
		_box(Vector3(0.1, 4.4, 0.1), Vector3(-15 + k * 5.0, y + 2.2, -10), flat(Color(0.1, 0.1, 0.1), 0.3, 0.8))
		_box(Vector3(0.1, 4.4, 0.1), Vector3(-15, y + 2.2, -10 + k * 3.33), flat(Color(0.1, 0.1, 0.1), 0.3, 0.8))
	_box(Vector3(0.3, 4.4, 20), Vector3(15, y + 2.2, 0), flat(Color(0.03, 0.025, 0.035), 0.1, 0.2))
	_box(Vector3(30, 4.4, 0.3), Vector3(0, y + 2.2, 10), flat(Color(0.03, 0.025, 0.035), 0.1, 0.2))
	for k5 in 7:
		_box(Vector3(0.06, 4.4, 0.06), Vector3(-12 + k5 * 4.0, y + 2.2, 9.83), flat(GOLD, 0.2, 1.0, 0.8))
		_box(Vector3(0.06, 4.4, 0.06), Vector3(14.83, y + 2.2, -8 + k5 * 2.7), flat(GOLD, 0.2, 1.0, 0.8))
	# violet light lines along the floor and ceiling edges, a crown on the wall, a chandelier over the lounge (board)
	for ey: float in [0.04, 4.15]:
		_box(Vector3(30, 0.06, 0.08), Vector3(0, y + ey, 9.8), flat(VIOLET, 0.4, 0.0, 5.0))
		_box(Vector3(0.08, 0.06, 20), Vector3(14.8, y + ey, 0), flat(VIOLET, 0.4, 0.0, 5.0))
	_crown(Vector3(-6, y + 3.0, 9.8), 0.7, flat(GOLD, 0.25, 1.0, 1.4))
	_grand_chandelier(Vector3(-6, y + 4.2, -2.6), 0.32)
	# cove lights in the ceiling
	for k in 4:
		_box(Vector3(26, 0.05, 0.12), Vector3(0, y + 4.18, -7.5 + k * 5.0), flat(Color(1.0, 0.85, 0.65), 1.0, 0.0, 3.5))
	_light(Vector3(-4, y + 3.6, -2), Color(1.0, 0.82, 0.62), 2.0, 14.0, true)
	_light(Vector3(8, y + 3.6, 5), Color(1.0, 0.82, 0.62), 1.6, 12.0)
	# living room: a sunken lounge round a fire table, rug, sofas
	_box(Vector3(9, 0.02, 7), Vector3(-6, y + 0.01, -3), Materials.surface("velour_velvet", Color(0.35, 0.3, 0.26), 0.6))
	var sofa: Material = Materials.surface("fabric_pattern_07", Color(0.82, 0.78, 0.72), 0.5)
	_box(Vector3(6.5, 0.45, 1.1), Vector3(-6, y + 0.23, 0.2), sofa)
	_box(Vector3(6.5, 0.7, 0.3), Vector3(-6, y + 0.6, 0.65), sofa)
	_box(Vector3(1.1, 0.45, 4.0), Vector3(-9.8, y + 0.23, -2.2), sofa)
	_box(Vector3(0.3, 0.7, 4.0), Vector3(-10.25, y + 0.6, -2.2), sofa)
	for k in 4:
		_box(Vector3(0.55, 0.4, 0.15), Vector3(-8.2 + k * 1.4, y + 0.65, 0.42), flat([Color(0.55, 0.08, 0.1), GOLD, Color(0.1, 0.12, 0.2), Color(0.55, 0.08, 0.1)][k], 0.9))
	_box(Vector3(2.6, 0.35, 1.3), Vector3(-6, y + 0.18, -2.6), flat(Color(0.08, 0.08, 0.09), 0.2, 0.5))
	_box(Vector3(2.2, 0.06, 0.5), Vector3(-6, y + 0.39, -2.6), flat(Color(1.0, 0.5, 0.15), 1.0, 0.0, 6.0))   # fire line
	_light(Vector3(-6, y + 0.8, -2.6), Color(1.0, 0.55, 0.25), 1.2, 5.0)
	# a grand piano by the glass
	var piano := Node3D.new()
	piano.position = Vector3(-11.5, y, -7.0)
	piano.rotation.y = 0.6
	world.add_child(piano)
	var black := flat(Color(0.02, 0.02, 0.025), 0.08, 0.2)
	var body := _box(Vector3(1.5, 0.35, 2.0), Vector3(0, 0.85, 0), black, piano)
	body.scale = Vector3(1, 1, 1)
	_box(Vector3(1.5, 0.04, 1.8), Vector3(0.1, 1.45, -0.1), black, piano).rotation.x = -0.6
	_box(Vector3(1.3, 0.08, 0.25), Vector3(0, 0.9, 1.1), flat(Color(0.95, 0.95, 0.92), 0.3), piano)
	for lx: float in [-0.6, 0.6]:
		_cyl(0.05, 0.7, Vector3(lx, 0.35, 0.7), black, piano)
	_cyl(0.05, 0.7, Vector3(0, 0.35, -0.8), black, piano)
	# the kitchen island and bar stools, a wine wall
	_box(Vector3(5, 0.95, 1.4), Vector3(7, y + 0.48, -5.5), Materials.pbr("marble_01", Color(1.15, 1.13, 1.1), 1.0, 0.3))
	_box(Vector3(5.1, 0.05, 1.5), Vector3(7, y + 0.98, -5.5), flat(Color(0.1, 0.1, 0.1), 0.05, 0.3))
	for k in 4:
		_cyl(0.22, 0.06, Vector3(5.3 + k * 1.1, y + 0.75, -4.4), flat(GOLD, 0.25, 0.9))
		_cyl(0.03, 0.74, Vector3(5.3 + k * 1.1, y + 0.37, -4.4), flat(GOLD, 0.25, 0.9))
	for k in 3:
		_ball(0.18, Vector3(5.6 + k * 1.4, y + 2.6, -5.5), flat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 5.0))
	_box(Vector3(0.4, 3.2, 5.0), Vector3(14.6, y + 1.6, -6.5), flat(Color(0.15, 0.1, 0.08), 0.5))
	for r in 6:
		for c in 8:
			_cyl(0.04, 0.28, Vector3(14.35, y + 0.4 + r * 0.5, -8.7 + c * 0.6), flat([Color(0.35, 0.04, 0.06), Color(0.85, 0.75, 0.4)][(r + c) % 2], 0.1, 0.0, 0.6), null, 0.03, 8).rotation.z = PI / 2
	# the bedroom behind a half wall at the south-east
	_box(Vector3(0.2, 2.2, 6.0), Vector3(3.0, y + 1.1, 6.6), flat(Color(0.2, 0.17, 0.14), 0.6))
	_box(Vector3(3.2, 0.5, 3.6), Vector3(9.0, y + 0.25, 7.6), flat(Color(0.2, 0.15, 0.12), 0.6))
	_box(Vector3(3.1, 0.25, 3.4), Vector3(9.0, y + 0.62, 7.5), flat(Color(0.92, 0.9, 0.87), 0.95))
	_box(Vector3(3.4, 1.3, 0.2), Vector3(9.0, y + 0.9, 9.6), flat(Color(0.4, 0.06, 0.1), 0.9))
	# the private crafting studio, the weapon wall and the equipment vault along the south wall (west end)
	_studio(Vector3(-9.0, y, 7.2))
	# the terrace and its infinity pool
	_terrace(y)
	_label("GRAND PENTHOUSE · LEVEL 60", Vector3(-3, y + 3.5, 9.8), PI, GOLD, 50, 0.006)
	# art, plants, pendants
	var art_cols := [Color(0.7, 0.2, 0.25), Color(0.2, 0.45, 0.7), Color(0.85, 0.65, 0.3)]
	for k in 3:
		_box(Vector3(0.06, 1.6, 2.2), Vector3(14.8, y + 2.0, 1.0 + k * 2.8), flat(Color(0.08, 0.07, 0.06), 0.4))
		_box(Vector3(0.04, 1.4, 2.0), Vector3(14.75, y + 2.0, 1.0 + k * 2.8), flat(art_cols[k], 0.7, 0.0, 0.4))
		_light(Vector3(14.0, y + 3.6, 1.0 + k * 2.8), Color(1.0, 0.9, 0.75), 0.6, 3.0)
	for p: Vector3 in [Vector3(-13.8, y, 8.8), Vector3(-13.8, y, -8.6), Vector3(2.0, y, -8.6), Vector3(13.8, y, 0.0)]:
		_cyl(0.35, 0.7, p + Vector3(0, 0.35, 0), flat(Color(0.1, 0.1, 0.1), 0.3, 0.3))
		for k in 7:
			var a := TAU * k / 7.0
			var lf := _box(Vector3(0.18, 0.02, 1.1), p + Vector3(cos(a) * 0.35, 1.2, sin(a) * 0.35), flat(Color(0.12, 0.32, 0.12), 0.8))
			lf.rotation = Vector3(0.9, -a + PI / 2, 0)
	for k in 3:
		_cyl(0.01, 1.4, Vector3(-6 + (k - 1) * 1.2, y + 3.5, -2.6), flat(Color(0.1, 0.1, 0.1), 0.3, 0.8))
		_ball(0.2, Vector3(-6 + (k - 1) * 1.2, y + 2.75, -2.6), flat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 5.0))
	# a few guests
	var gr := RandomNumberGenerator.new()
	gr.seed = 9
	_person(Vector3(6.2, y, -3.9), PI, 0, Color(0.06, 0.06, 0.07), gr)
	_person(Vector3(7.4, y, -3.8), PI + 0.4, 0, Color(0.5, 0.05, 0.1), gr)
	_person(Vector3(-11.0, y, -5.8), 2.2, 3, Color(0.85, 0.82, 0.75), gr)

func _studio(at: Vector3) -> void:
	var steel := flat(Color(0.25, 0.26, 0.28), 0.35, 0.8)
	# workbench with a lit hood and a holo-blueprint
	_box(Vector3(3.6, 0.9, 1.0), at + Vector3(-1.8, 0.45, 1.6), steel)
	_box(Vector3(3.6, 0.06, 1.05), at + Vector3(-1.8, 0.93, 1.6), flat(Color(0.12, 0.12, 0.13), 0.5, 0.5))
	_box(Vector3(3.4, 0.08, 0.8), at + Vector3(-1.8, 2.4, 1.6), flat(Color(0.9, 0.95, 1.0), 0.4, 0.0, 4.0))
	var holo := flat(Color(0.3, 0.9, 1.0), 0.2, 0.0, 3.0)
	holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.albedo_color.a = 0.35
	_box(Vector3(1.4, 0.8, 0.02), at + Vector3(-1.8, 1.55, 1.3), holo).rotation.x = -0.3
	_label("FORGE · BLUEPRINT 07", at + Vector3(-1.8, 2.05, 1.29), PI, Color(0.4, 0.9, 1.0), 40, 0.006)
	for k in 5:
		_box(Vector3(0.05, 0.5, 0.05), at + Vector3(-3.4 + k * 0.25, 1.7, 2.05), steel)          # tool rail
	# the weapon wall: lit niches
	_box(Vector3(4.2, 2.8, 0.4), at + Vector3(2.4, 1.4, 2.4), flat(Color(0.06, 0.06, 0.07), 0.4, 0.4))
	for r in 3:
		for c in 3:
			var p := at + Vector3(1.0 + c * 1.4, 0.6 + r * 0.85, 2.15)
			_box(Vector3(1.2, 0.05, 0.3), p + Vector3(0, -0.25, 0), flat(Color(1.0, 0.8, 0.5), 0.5, 0.0, 3.0))
			# a rifle silhouette: stock, receiver, barrel, magazine
			var g := Node3D.new()
			g.position = p
			world.add_child(g)
			var gun := flat([Color(0.08, 0.08, 0.09), Color(0.3, 0.25, 0.18), Color(0.35, 0.38, 0.4)][(r + c) % 3], 0.35, 0.7)
			_box(Vector3(0.6, 0.09, 0.05), Vector3(0, 0, 0), gun, g)
			_box(Vector3(0.3, 0.035, 0.035), Vector3(0.45, 0.02, 0), gun, g)
			_box(Vector3(0.18, 0.12, 0.05), Vector3(-0.34, -0.03, 0), gun, g)
			_box(Vector3(0.05, 0.13, 0.04), Vector3(0.05, -0.1, 0), gun, g)
			if (r + c) % 4 == 0:
				_box(Vector3(0.12, 0.012, 0.012), Vector3(0.2, 0.06, 0.03), flat(Color(0.3, 0.9, 1.0), 0.2, 0.0, 4.0), g)
	_label("ARMORY", at + Vector3(2.4, 2.65, 2.18), PI, GOLD, 50, 0.008)
	# the vault: a round steel door set in the east end of the wall
	var door := _cyl(1.0, 0.25, at + Vector3(6.2, 1.25, 2.4), flat(Color(0.45, 0.46, 0.48), 0.25, 0.95), null, -1.0, 40)
	door.rotation.x = PI / 2
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.65
	ring.mesh = t
	ring.rotation.x = PI / 2
	ring.position = at + Vector3(6.2, 1.25, 2.25)
	ring.material_override = flat(Color(0.7, 0.7, 0.72), 0.2, 1.0)
	world.add_child(ring)
	for k in 6:
		var a := TAU * k / 6.0
		_box(Vector3(0.08, 0.5, 0.08), at + Vector3(6.2 + cos(a) * 0.3, 1.25 + sin(a) * 0.3, 2.15), flat(Color(0.7, 0.7, 0.72), 0.2, 1.0)).rotation.z = a
	_label("EQUIPMENT VAULT", at + Vector3(6.2, 2.5, 2.18), PI, Color(0.6, 0.9, 1.0), 44, 0.007)
	_light(at + Vector3(2.0, 2.2, 1.0), Color(0.85, 0.92, 1.0), 1.2, 6.0)

func _terrace(y: float) -> void:
	var deck: Material = Materials.pbr("brown_planks_03", Color(1.0, 0.85, 0.7), 2.0)
	_box(Vector3(30, 0.1, 22), Vector3(0, y - 0.05, -21), deck)
	_box(Vector3(30, 3, 22), Vector3(0, y - 1.6, -21), flat(Color(0.08, 0.08, 0.09), 0.6))
	# glass balustrade
	_box(Vector3(30, 1.1, 0.04), Vector3(0, y + 0.55, -32), glass())
	_box(Vector3(0.04, 1.1, 22), Vector3(-15, y + 0.55, -21), glass())
	_box(Vector3(0.04, 1.1, 22), Vector3(15, y + 0.55, -21), glass())
	# the infinity pool: its far edge spills over the city
	var water := _shader("""
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.0, 0.28, 0.42);
uniform vec3 glow : source_color = vec3(0.2, 0.8, 1.0);
void vertex() { VERTEX.y += sin(VERTEX.x * 1.7 + TIME * 1.3) * 0.015 + cos(VERTEX.z * 2.1 + TIME) * 0.015; }
void fragment() {
	float w = sin(UV.x * 40.0 + TIME * 1.4) * cos(UV.y * 36.0 - TIME) * 0.5 + 0.5;
	ALBEDO = deep;
	EMISSION = glow * (0.25 + 0.35 * w);
	ROUGHNESS = 0.02;
	METALLIC = 0.1;
	NORMAL_MAP = vec3(0.5 + 0.08 * sin(UV.x * 60.0 + TIME * 2.0), 0.5 + 0.08 * cos(UV.y * 55.0 + TIME * 1.7), 1.0);
}
""")
	_box(Vector3(16.4, 0.6, 7.4), Vector3(3, y - 0.3, -25.3), flat(Color(0.9, 0.9, 0.88), 0.2))
	var pool := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 7)
	pm.subdivide_width = 40
	pm.subdivide_depth = 20
	pool.mesh = pm
	pool.material_override = water
	pool.position = Vector3(3, y + 0.02, -25.3)
	world.add_child(pool)
	_box(Vector3(16.4, 0.04, 0.3), Vector3(3, y - 0.02, -29.0), flat(Color(0.3, 0.9, 1.0), 0.2, 0.0, 3.0))
	_light(Vector3(3, y + 0.6, -25.3), Color(0.3, 0.85, 1.0), 1.5, 10.0)
	# loungers, umbrellas, planters with palms
	for k in 5:
		var x := -12.0 + k * 2.2
		_box(Vector3(0.8, 0.3, 2.0), Vector3(x, y + 0.15, -19.5), flat(Color(0.95, 0.94, 0.9), 0.9))
		var back := _box(Vector3(0.8, 0.08, 0.8), Vector3(x, y + 0.5, -18.6), flat(Color(0.95, 0.94, 0.9), 0.9))
		back.rotation.x = -0.9
	for x2: float in [-13.0, 13.0]:
		_box(Vector3(1.4, 0.9, 1.4), Vector3(x2, y + 0.45, -30.5), flat(Color(0.2, 0.2, 0.2), 0.5))
		_palm(Vector3(x2, y + 0.9, -30.5), 5.0)
	_cyl(0.05, 2.4, Vector3(-9, y + 1.2, -21.5), flat(Color(0.9, 0.9, 0.88), 0.4))
	_cyl(1.6, 0.4, Vector3(-9, y + 2.4, -21.5), flat(Color(0.95, 0.9, 0.82), 0.9), null, 0.05)
	for k in 6:
		_ball(0.12, Vector3(-14 + k * 5.6, y + 1.2, -31.9), flat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 6.0))
	var bulb := flat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 8.0)
	for row in 3:
		for k in 28:
			var x := -14.0 + k
			_ball(0.06, Vector3(x, y + 3.2 - 0.35 * sin(float(k % 7) / 7.0 * PI), -14.0 - row * 6.0), bulb)
	_light(Vector3(-8, y + 2.8, -16), Color(1.0, 0.78, 0.5), 1.6, 14.0)
	_light(Vector3(8, y + 2.8, -20), Color(1.0, 0.78, 0.5), 1.4, 14.0)

func _palm(base: Vector3, h: float) -> void:
	var trunk := flat(Color(0.35, 0.26, 0.17), 0.9)
	for k in 6:
		var t := k / 6.0
		_cyl(0.16 - t * 0.06, h / 6.0 + 0.05, base + Vector3(sin(t * 1.4) * 0.4, h * (t + 1.0 / 12.0), 0), trunk, null, -1.0, 8)
	var top := base + Vector3(sin(1.4) * 0.4, h, 0)
	var leaf := flat(Color(0.12, 0.35, 0.12), 0.8)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 9:
		var a := TAU * k / 9.0
		var f := _box(Vector3(0.5, 0.02, 2.4), top + Vector3(cos(a) * 1.0, -0.35, sin(a) * 1.0), leaf)
		f.rotation = Vector3(0.45, -a + PI / 2, 0)

# --------------------------------------------------------------------------------------------- the spa
## THE GOLDEN LOTUS SPA, level 35 (owner, Dec 2): 36 x 28 m under gold coffers, glass to the city on the north
func _spa() -> void:
	var y := SPA_Y
	var w := 36.0
	var d := 28.0
	var marble: Material = Materials.pbr("marble_01", Color(0.95, 0.93, 0.9), 3.0, 0.25) if Materials.has("marble_01") else flat(Color(0.9, 0.88, 0.84), 0.2)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	fl.mesh = pm
	fl.material_override = marble
	fl.position = Vector3(0, y, 0)
	world.add_child(fl)
	_box(Vector3(w + 0.6, 0.6, d + 0.6), Vector3(0, y - 0.31, 0), flat(Color(0.1, 0.1, 0.11), 0.8))
	var wall := flat(Color(0.12, 0.1, 0.09), 0.7)
	_box(Vector3(w, 0.4, d), Vector3(0, y + 5.7, 0), flat(Color(0.06, 0.05, 0.05), 0.6))
	_box(Vector3(0.3, 5.5, d), Vector3(w * 0.5, y + 2.75, 0), wall)
	_box(Vector3(0.3, 5.5, d), Vector3(-w * 0.5, y + 2.75, 0), wall)
	_box(Vector3(w, 5.5, 0.3), Vector3(0, y + 2.75, d * 0.5), wall)
	_box(Vector3(w, 5.5, 0.06), Vector3(0, y + 2.75, -d * 0.5), glass())
	for k in 13:
		_box(Vector3(0.1, 5.5, 0.14), Vector3(-w * 0.5 + k * w / 12.0, y + 2.75, -d * 0.5), flat(GOLD, 0.25, 1.0, 0.5))
	# gold coffers in the ceiling, each with a warm light panel
	for cx in 6:
		for cz in 4:
			var at := Vector3(-15.0 + cx * 6.0, y + 5.45, -10.5 + cz * 7.0)
			_box(Vector3(5.6, 0.08, 0.12), at + Vector3(0, 0, -3.3), flat(GOLD, 0.25, 1.0, 0.6))
			_box(Vector3(0.12, 0.08, 6.6), at + Vector3(-2.8, 0, 0), flat(GOLD, 0.25, 1.0, 0.6))
			_box(Vector3(3.0, 0.03, 3.0), at + Vector3(0, 0.02, 0), flat(Color(1.0, 0.86, 0.66), 1.0, 0.0, 1.8))
	_label("THE GOLDEN LOTUS SPA", Vector3(0, y + 4.3, d * 0.5 - 0.2), PI, GOLD, 90, 0.011)
	# the indoor pool: steps in, columns round it, lit water
	var water := _shader("""
shader_type spatial;
uniform vec3 deep : source_color = vec3(0.0, 0.3, 0.42);
uniform vec3 glow : source_color = vec3(0.25, 0.85, 1.0);
void fragment() {
	float w = sin(UV.x * 34.0 + TIME * 1.2) * cos(UV.y * 22.0 - TIME * 0.9) * 0.5 + 0.5;
	ALBEDO = deep;
	EMISSION = glow * (0.3 + 0.35 * w);
	ROUGHNESS = 0.02;
	METALLIC = 0.1;
}
""")
	_box(Vector3(15.0, 0.25, 7.0), Vector3(-5.0, y + 0.12, -4.0), flat(Color(0.9, 0.88, 0.84), 0.3))
	var pool := MeshInstance3D.new()
	var pp := PlaneMesh.new()
	pp.size = Vector2(14.0, 6.0)
	pool.mesh = pp
	pool.material_override = water
	pool.position = Vector3(-5.0, y + 0.26, -4.0)
	world.add_child(pool)
	_box(Vector3(14.2, 0.04, 0.12), Vector3(-5.0, y + 0.27, -7.05), flat(Color(0.3, 0.9, 1.0), 0.2, 0.0, 3.0))
	_light(Vector3(-5.0, y + 1.0, -4.0), Color(0.3, 0.85, 1.0), 1.4, 12.0)
	for k in 5:
		for zz: float in [-8.2, 0.2]:
			_cyl(0.32, 5.4, Vector3(-12.5 + k * 3.75, y + 2.7, zz), flat(Color(0.92, 0.89, 0.84), 0.35))
			_cyl(0.42, 0.25, Vector3(-12.5 + k * 3.75, y + 5.3, zz), flat(GOLD, 0.25, 1.0, 0.5))
	# the round hot tub by the glass
	_cyl(2.2, 0.7, Vector3(9.0, y + 0.35, -8.0), flat(Color(0.9, 0.88, 0.84), 0.3), null, -1.0, 32)
	var tub := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 2.0
	tc.bottom_radius = 2.0
	tc.height = 0.04
	tc.radial_segments = 32
	tub.mesh = tc
	tub.material_override = water
	tub.position = Vector3(9.0, y + 0.69, -8.0)
	world.add_child(tub)
	_light(Vector3(9.0, y + 1.2, -8.0), Color(0.3, 0.85, 1.0), 1.0, 6.0)
	# the cedar sauna: a cabin with a glass front, tiered benches and a stove glowing orange
	var cedar: Material = Materials.pbr("brown_planks_03", Color(1.15, 0.85, 0.6), 2.0, 0.8) if Materials.has("brown_planks_03") else flat(Color(0.6, 0.4, 0.25), 0.7)
	var sx := 12.5
	var sz := 7.5
	_box(Vector3(5.0, 3.0, 0.15), Vector3(sx, y + 1.5, sz + 2.5), cedar)
	_box(Vector3(0.15, 3.0, 5.0), Vector3(sx + 2.5, y + 1.5, sz), cedar)
	_box(Vector3(0.15, 3.0, 5.0), Vector3(sx - 2.5, y + 1.5, sz), cedar)
	_box(Vector3(5.0, 0.15, 5.0), Vector3(sx, y + 3.0, sz), cedar)
	_box(Vector3(5.0, 3.0, 0.05), Vector3(sx, y + 1.5, sz - 2.5), glass(Color(0.9, 0.6, 0.3, 0.18)))
	for t in 2:
		_box(Vector3(4.6, 0.12, 1.0), Vector3(sx, y + 0.5 + t * 0.55, sz + 1.6 - t * 0.0 - 0.9 * (1 - t)), cedar)
	_box(Vector3(0.8, 0.8, 0.8), Vector3(sx - 1.6, y + 0.4, sz - 1.4), flat(Color(0.12, 0.12, 0.12), 0.5, 0.6))
	_box(Vector3(0.7, 0.18, 0.7), Vector3(sx - 1.6, y + 0.88, sz - 1.4), flat(Color(1.0, 0.45, 0.12), 1.0, 0.0, 4.0))
	_light(Vector3(sx, y + 2.2, sz), Color(1.0, 0.6, 0.3), 1.5, 5.0)
	_label("SAUNA", Vector3(sx, y + 2.6, sz - 2.56), PI, GOLD, 48, 0.006)
	# the steam room beside it: frosted glass, a mosaic bench, mist
	var sx2 := 6.5
	_box(Vector3(5.0, 3.0, 0.05), Vector3(sx2, y + 1.5, sz - 2.5), glass(Color(0.85, 0.9, 0.95, 0.45)))
	_box(Vector3(0.15, 3.0, 5.0), Vector3(sx2 - 2.5, y + 1.5, sz), flat(Color(0.3, 0.45, 0.5), 0.4))
	_box(Vector3(5.0, 3.0, 0.15), Vector3(sx2, y + 1.5, sz + 2.5), flat(Color(0.3, 0.45, 0.5), 0.4))
	_box(Vector3(5.0, 0.15, 5.0), Vector3(sx2, y + 3.0, sz), flat(Color(0.3, 0.45, 0.5), 0.4))
	_box(Vector3(4.6, 0.5, 0.9), Vector3(sx2, y + 0.25, sz + 1.9), flat(Color(0.2, 0.5, 0.6), 0.3))
	var mist := flat(Color(0.92, 0.95, 1.0), 1.0, 0.0, 0.4)
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.albedo_color.a = 0.25
	for k in 4:
		_box(Vector3(4.6, 0.6, 4.6), Vector3(sx2, y + 0.6 + k * 0.6, sz), mist)
	_label("STEAM", Vector3(sx2, y + 2.6, sz - 2.56), PI, GOLD, 48, 0.006)
	# three treatment rooms along the west wall: partitions, massage tables with towels, candles, a curtain
	for k in 3:
		var rz := -9.0 + k * 6.5
		_box(Vector3(6.0, 3.2, 0.12), Vector3(-15.0, y + 1.6, rz - 3.0), wall)
		var table := Vector3(-15.0, y, rz)
		_box(Vector3(2.0, 0.7, 0.75), table + Vector3(0, 0.35, 0), flat(Color(0.25, 0.17, 0.12), 0.5))
		_box(Vector3(2.0, 0.12, 0.8), table + Vector3(0, 0.76, 0), flat(Color(0.95, 0.93, 0.88), 0.9))
		_box(Vector3(0.6, 0.06, 0.82), table + Vector3(0.4, 0.84, 0), flat(GOLD.lightened(0.3), 0.9))
		for c in 3:
			_cyl(0.04, 0.12, Vector3(-17.4, y + 1.0, rz - 0.6 + c * 0.6), flat(Color(1.0, 0.8, 0.5), 0.5, 0.0, 4.0))
		_box(Vector3(0.05, 3.0, 2.8), Vector3(-12.0, y + 1.5, rz + 1.4), flat(Color(0.75, 0.62, 0.45), 0.95))   # curtain
		_light(Vector3(-15.0, y + 2.4, rz), Color(1.0, 0.75, 0.5), 0.7, 4.5)
	_box(Vector3(6.0, 3.2, 0.12), Vector3(-15.0, y + 1.6, 10.5), wall)
	_label("TREATMENT ROOMS", Vector3(-12.1, y + 3.4, 0.0), -PI * 0.5, GOLD, 48, 0.006)
	# the relaxation lounge at the glass: loungers with folded towels, plants, a tea table
	for k in 6:
		var lx := 1.5 + k * 1.6
		_box(Vector3(0.8, 0.3, 2.0), Vector3(lx, y + 0.15, -11.8), flat(Color(0.95, 0.94, 0.9), 0.9))
		_box(Vector3(0.8, 0.5, 0.1), Vector3(lx, y + 0.5, -10.9), flat(Color(0.95, 0.94, 0.9), 0.9)).rotation.x = 0.6
		_box(Vector3(0.4, 0.12, 0.3), Vector3(lx, y + 0.36, -12.4), flat(GOLD.lightened(0.35), 0.9))
	_box(Vector3(2.4, 0.75, 0.8), Vector3(-12.0, y + 0.38, -12.5), flat(Color(0.25, 0.17, 0.12), 0.4))
	for k in 4:
		_cyl(0.06, 0.1, Vector3(-12.8 + k * 0.5, y + 0.8, -12.5), flat(Color(0.95, 0.95, 0.92), 0.3))
	for p: Vector3 in [Vector3(-17, y, -13), Vector3(17, y, -13), Vector3(17, y, 13), Vector3(0, y, 13), Vector3(-6, y, 3.5)]:
		_cyl(0.35, 0.7, p + Vector3(0, 0.35, 0), flat(Color(0.1, 0.1, 0.1), 0.3, 0.3))
		_palm(p + Vector3(0, 0.7, 0), 2.6)
	# the reception desk by the elevators
	_box(Vector3(6.0, 1.1, 1.2), Vector3(0.0, y + 0.55, 10.5), flat(Color(0.06, 0.05, 0.05), 0.2, 0.3))
	_box(Vector3(6.2, 0.06, 1.4), Vector3(0.0, y + 1.13, 10.5), flat(GOLD, 0.25, 1.0, 0.6))
	_crown(Vector3(0.0, y + 2.6, 13.8), 0.6, flat(GOLD, 0.25, 1.0, 1.4))
	# people in white robes: guests by the pool and the lounge, an attendant at the desk
	var r := RandomNumberGenerator.new()
	r.seed = 3535
	var robe := Color(0.95, 0.94, 0.9)
	_person(Vector3(0.0, y, 11.6), PI, 0, Color(0.08, 0.08, 0.1), r)
	for p: Vector3 in [Vector3(-9.0, y, -0.5), Vector3(3.5, y, -6.0), Vector3(-1.0, y, -0.8), Vector3(13.0, y, -4.0)]:
		_person(p, r.randf() * TAU, 0, robe, r)
	_light(Vector3(-5.0, y + 4.8, 4.0), Color(1.0, 0.85, 0.65), 1.6, 18.0, true)
	_light(Vector3(10.0, y + 4.8, 0.0), Color(1.0, 0.85, 0.65), 1.2, 14.0)
	_spa_at = _views.size()
	_views.append(["THE GOLDEN LOTUS SPA · POOL", Vector3(15.5, y + 2.3, -1.5), Vector3(-10.0, y + 0.3, -5.0), "spa"])
	_views.append(["THE GOLDEN LOTUS SPA · SAUNA & STEAM", Vector3(2.0, y + 1.7, 0.5), Vector3(11.0, y + 1.2, 8.0), "spa"])
	_views.append(["THE GOLDEN LOTUS SPA · TREATMENT ROOMS", Vector3(-10.5, y + 1.7, 9.0), Vector3(-15.5, y + 0.8, -5.0), "spa"])
	_views.append(["THE GOLDEN LOTUS SPA · LOUNGE", Vector3(-4.0, y + 1.7, -9.5), Vector3(14.0, y + 0.4, -12.5), "spa"])

# --------------------------------------------------------------------------------------------- the residences
## residence 41-A and the sky penthouse on 52 (life.gd HOMES tower "casino"), built by residences.gd in the casino's look
func _residences() -> void:
	var rb := Residences.new(world, "casino")
	_res_at = _views.size()
	for h in Life.homes_in("casino"):
		if String(h.get("kind", "")) == "grand":
			continue     # the Grand penthouse is the PENTHOUSE level (views 4-6)
		var o := Vector3(0, float(h.floor) * 3.4, 0)
		for v in rb.unit(o, String(h.kind), String(h.name).to_upper()):
			_views.append([v[0].replace("PENTHOUSE ·", "SKY PENTHOUSE ·").replace("CONDO ·", "RESIDENCE ·"), v[1], v[2], String(h.id)])

# --------------------------------------------------------------------------------------------- the skydeck
func _skydeck() -> void:
	var y := ROOF_Y
	_box(Vector3(60, 1.0, 64), Vector3(0, y - 0.5, 0), flat(Color(0.05, 0.04, 0.07), 0.1, 0.3))   # polished dark stone (board)
	for k in 16:
		_box(Vector3(60, 0.02, 0.06), Vector3(0, y + 0.005, -32 + k * 4.0), flat(GOLD, 0.25, 1.0, 0.4))
	# glass edge with a cyan glow line
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 1.2, 64), Vector3(sx * 30, y + 0.6, 0), glass())
		_box(Vector3(0.12, 0.06, 64), Vector3(sx * 30, y + 0.03, 0), flat(VIOLET, 0.3, 0.0, 5.0))
	_box(Vector3(60, 1.2, 0.05), Vector3(0, y + 0.6, 32), glass())
	_box(Vector3(60, 0.06, 0.12), Vector3(0, y + 0.03, 32), flat(VIOLET, 0.3, 0.0, 5.0))
	_box(Vector3(60.2, 0.08, 0.14), Vector3(0, y + 1.22, 32), flat(GOLD, 0.2, 1.0))
	# the board's lit dance floor before the stage: a violet / cyan grid in dark glass
	_box(Vector3(24, 0.04, 16), Vector3(0, y + 0.02, -2.0), flat(Color(0.03, 0.02, 0.05), 0.08, 0.3))
	for gx in range(-6, 7):
		_box(Vector3(0.06, 0.05, 16), Vector3(gx * 2.0, y + 0.03, -2.0), flat(VIOLET if gx % 2 == 0 else Color(0.3, 0.7, 1.0), 0.4, 0.0, 3.5))
	for gz in range(-4, 5):
		_box(Vector3(24, 0.05, 0.06), Vector3(0, y + 0.03, -2.0 + gz * 2.0), flat(VIOLET if gz % 2 == 0 else Color(0.3, 0.7, 1.0), 0.4, 0.0, 3.5))
	# palms in gold planters along the rails
	for pz3: float in [-6.0, 6.0, 18.0, 28.0]:
		for sx4: float in [-1.0, 1.0]:
			_cyl(0.8, 1.0, Vector3(sx4 * 27.5, y + 0.5, pz3), flat(GOLD, 0.25, 1.0))
			_meshy("palm.glb", Vector3(sx4 * 27.5, y + 1.0, pz3), 0.0, 4.0)
	# the board's cabanas down both sides: gold frames, cream drapes, a lounge and a fire table, warm light inside
	var drape := glass(Color(1.0, 0.94, 0.85, 0.55))
	for cz: float in [-8.0, 1.0]:
		for sx6: float in [-1.0, 1.0]:
			var cx := sx6 * 23.5
			for px3: float in [-1.6, 1.6]:
				for pz4: float in [-1.6, 1.6]:
					_box(Vector3(0.12, 2.8, 0.12), Vector3(cx + px3, y + 1.4, cz + pz4), flat(GOLD, 0.25, 1.0))
			_box(Vector3(3.5, 0.18, 3.5), Vector3(cx, y + 2.85, cz), flat(Color(0.95, 0.92, 0.86), 0.6))
			_box(Vector3(0.04, 2.6, 3.2), Vector3(cx + sx6 * 1.6, y + 1.45, cz), drape)
			_box(Vector3(3.2, 2.6, 0.04), Vector3(cx, y + 1.45, cz - 1.6), drape)
			_box(Vector3(2.6, 0.45, 1.0), Vector3(cx + sx6 * 0.6, y + 0.25, cz), flat(Color(0.92, 0.88, 0.8), 0.7), null, PI * 0.5)
			_box(Vector3(0.9, 0.35, 0.9), Vector3(cx - sx6 * 0.6, y + 0.18, cz + 0.4), flat(Color(0.05, 0.04, 0.06), 0.2, 0.3))
			_box(Vector3(0.6, 0.12, 0.3), Vector3(cx - sx6 * 0.6, y + 0.42, cz + 0.4), flat(Color(1.0, 0.55, 0.15), 0.3, 0.0, 8.0))
			_light(Vector3(cx, y + 2.3, cz), Color(1.0, 0.72, 0.42), 1.6, 6.0)
	# smoke jets either side of the stage front, pulsing in the stage colours
	var smoke := _shader("""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float phase = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float t = TIME * 0.9 + phase;
	float burst = smoothstep(0.0, 0.15, fract(t * 0.25)) * (1.0 - smoothstep(0.35, 0.9, fract(t * 0.25)));
	float body = n(vec2(UV.x * 6.0, UV.y * 4.0 - t * 2.5)) * 0.7 + n(vec2(UV.x * 13.0, UV.y * 9.0 - t * 3.5)) * 0.3;
	float edge = sin(UV.x * 3.14159);
	float a = body * edge * smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.05, UV.y) * burst;
	ALBEDO = mix(vec3(0.9, 0.85, 1.0), vec3(0.75, 0.4, 1.0), UV.y) * a * 0.8;
}
""")
	# four by the stage front, four at the deck's corners (boards)
	var jets := [Vector3(-11.5, 1.6, -11.4), Vector3(-8.5, 1.6, -11.4), Vector3(8.5, 1.6, -11.4), Vector3(11.5, 1.6, -11.4),
		Vector3(-28.5, 0.0, 30.5), Vector3(28.5, 0.0, 30.5), Vector3(-28.5, 0.0, -30.5), Vector3(28.5, 0.0, -30.5)]
	for k7 in jets.size():
		var jp: Vector3 = jets[k7]
		var jx := jp.x
		var jet := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.6
		cm.bottom_radius = 0.25
		cm.height = 7.0
		cm.cap_top = false
		cm.cap_bottom = false
		jet.mesh = cm
		jet.position = Vector3(jx, y + jp.y + 3.5, jp.z)
		var sm := smoke.duplicate() as ShaderMaterial
		sm.set_shader_parameter("phase", k7 * 1.3)
		jet.material_override = sm
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(jet)
		_box(Vector3(0.6, 0.4, 0.6), Vector3(jx, y + jp.y + 0.2, jp.z), flat(Color(0.1, 0.1, 0.12), 0.4, 0.8))
	# the stage at the north end
	var sz := -18.0
	_box(Vector3(26, 1.6, 12), Vector3(0, y + 0.8, sz), Materials.pbr("metal_plate", Color(0.32, 0.32, 0.34), 1.2, 0.6, 0.8))
	_box(Vector3(26, 0.06, 0.2), Vector3(0, y + 1.6, sz + 6.0), flat(Color(1.0, 0.25, 0.55), 0.3, 0.0, 5.0))
	# truss: four towers and a roof grid
	var truss := flat(Color(0.65, 0.66, 0.7), 0.3, 0.9)
	for px: float in [-13.0, 13.0]:
		for pz: float in [-6.0, 6.0]:
			_truss_tower(Vector3(px, y + 1.6, sz + pz), 12.0, truss)
	for pz2: float in [-6.0, 6.0]:
		_box(Vector3(26.6, 0.5, 0.5), Vector3(0, y + 13.6, sz + pz2), truss)
	for px2: float in [-13.0, 0.0, 13.0]:
		_box(Vector3(0.5, 0.5, 12.6), Vector3(px2, y + 13.6, sz), truss)
	# the LED wall
	var led := _shader("""
shader_type spatial;
render_mode unshaded;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 px = floor(UV * vec2(160.0, 70.0));
	vec2 uv = px / vec2(160.0, 70.0);
	// a pulsing equaliser over a slow colour sweep, with the venue's name
	float bar = floor(uv.x * 32.0);
	float lvl = 0.25 + 0.6 * abs(sin(TIME * (2.0 + h(vec2(bar, 1.0)) * 3.0) + bar));
	float eq = step(1.0 - uv.y, lvl) * step(0.15, fract(uv.x * 32.0));
	vec3 sweep = 0.5 + 0.5 * cos(6.2831 * (uv.x * 0.6 + TIME * 0.12 + vec3(0.0, 0.33, 0.67)));
	vec3 c = sweep * 0.18 + mix(vec3(1.0, 0.2, 0.6), vec3(0.2, 0.9, 1.0), uv.y) * eq * 1.6;
	float dot_mask = step(0.18, fract(UV.x * 160.0)) * step(0.18, fract(UV.y * 70.0));
	ALBEDO = c * dot_mask * 1.8;
}
""")
	_box(Vector3(22, 9, 0.3), Vector3(0, y + 6.4, sz - 5.6), led)
	_label("SKYDECK LIVE", Vector3(0, y + 12.4, sz - 5.3), 0.0, Color(1.0, 0.85, 0.5), 160, 0.018)
	# speaker stacks and line arrays
	var spk := flat(Color(0.04, 0.04, 0.045), 0.6, 0.2)
	for sx2: float in [-1.0, 1.0]:
		for k in 3:
			_box(Vector3(2.2, 1.3, 1.6), Vector3(sx2 * 15.8, y + 0.65 + k * 1.35, sz + 4.5), spk)
			_cyl(0.45, 0.05, Vector3(sx2 * 15.8, y + 0.65 + k * 1.35, sz + 5.31), flat(Color(0.15, 0.15, 0.16), 0.4, 0.4)).rotation.x = PI / 2
		for k2 in 7:
			var a := _box(Vector3(1.6, 0.5, 1.0), Vector3(sx2 * 11.5, y + 12.8 - k2 * 0.55, sz + 6.5), spk)
			a.rotation.x = 0.05 * k2
	# the band: drum riser, a keys rig, guitar and vocals
	_box(Vector3(5, 0.6, 3.5), Vector3(0, y + 1.9, sz - 3.0), flat(Color(0.08, 0.08, 0.09), 0.4))
	for dx: float in [-0.8, 0.0, 0.8]:
		_cyl(0.32, 0.4, Vector3(dx, y + 2.6, sz - 2.6), flat(Color(0.7, 0.1, 0.15), 0.3, 0.5)).rotation.x = 0.0
	_ball(0.5, Vector3(0, y + 2.8, sz - 3.4), flat(Color(0.9, 0.9, 0.92), 0.4))
	_box(Vector3(2.0, 0.1, 0.7), Vector3(-6, y + 2.5, sz - 1.0), flat(Color(0.05, 0.05, 0.05), 0.3))
	_performer(Vector3(0, y + 1.6, sz + 3.5), Color(0.9, 0.85, 0.8), true)
	_performer(Vector3(-4.5, y + 1.6, sz + 1.5), Color(0.1, 0.1, 0.12), false)
	_performer(Vector3(4.5, y + 1.6, sz + 1.5), Color(0.55, 0.05, 0.1), false)
	_performer(Vector3(0, y + 2.2, sz - 2.0), Color(0.15, 0.15, 0.17), false)
	_performer(Vector3(-6, y + 1.6, sz - 0.3), Color(0.2, 0.25, 0.4), false)
	# the board's gold crown over the truss and the laser fans into the sky
	_crown(Vector3(0, y + 15.2, sz), 4.0, flat(GOLD, 0.25, 1.0, 1.6))
	var laser_cols := [VIOLET, Color(0.3, 0.75, 1.0), Color(1.0, 0.3, 0.8)]
	for side: float in [-1.0, 1.0]:
		for k3 in 9:
			var lp := Node3D.new()
			lp.position = Vector3(side * 13.0, y + 14.0, sz + 6.0)
			lp.rotation.z = side * (0.15 + k3 * 0.09)
			lp.rotation.x = 0.25 - k3 * 0.03
			world.add_child(lp)
			var ray := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(0.08, 160.0, 0.08)
			ray.mesh = rm
			ray.position = Vector3(0, 80.0, 0)
			var lm := StandardMaterial3D.new()
			var lc: Color = laser_cols[k3 % 3]
			lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lm.albedo_color = lc * 2.5
			lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ray.material_override = lm
			ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lp.add_child(ray)
			_lasers.append(lp)
	# sweeping beams: emissive cones hung from the roof truss
	var beam_cols := [Color(1.0, 0.2, 0.6), Color(0.2, 0.9, 1.0), Color(1.0, 0.8, 0.3), Color(0.6, 0.3, 1.0)]
	for k in 8:
		var pivot := Node3D.new()
		pivot.position = Vector3(-12.0 + k * 3.4, y + 13.2, sz + 5.8)
		world.add_child(pivot)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.15
		cm.bottom_radius = 2.2
		cm.height = 26.0
		cm.radial_segments = 16
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		cone.position = Vector3(0, -13.0, 0)
		var bm := StandardMaterial3D.new()
		var bc: Color = beam_cols[k % beam_cols.size()]
		bm.albedo_color = Color(bc.r, bc.g, bc.b, 0.09)
		bm.emission_enabled = true
		bm.emission = bc
		bm.emission_energy_multiplier = 1.4
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.no_depth_test = false
		cone.material_override = bm
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(cone)
		_ball(0.3, Vector3.ZERO, flat(bc, 0.3, 0.0, 6.0), pivot)
		_beams.append(pivot)
	# stage wash and audience lights
	_light(Vector3(0, y + 8, sz + 8), Color(1.0, 0.4, 0.7), 3.0, 22.0)
	_light(Vector3(-8, y + 6, sz + 2), Color(0.3, 0.8, 1.0), 2.0, 14.0)
	_light(Vector3(8, y + 6, sz + 2), Color(1.0, 0.7, 0.3), 2.0, 14.0)
	_light(Vector3(0, y + 5, 10), Color(0.6, 0.4, 1.0), 1.2, 26.0)
	_skydeck_board(y)
	_crowd_build(y, sz)

func _truss_tower(base: Vector3, h: float, mat: Material) -> void:
	for cx: float in [-0.25, 0.25]:
		for cz: float in [-0.25, 0.25]:
			_cyl(0.04, h, base + Vector3(cx, h * 0.5, cz), mat, null, -1.0, 6)
	for k in int(h / 0.6):
		var b := _box(Vector3(0.5, 0.03, 0.03), base + Vector3(0, 0.3 + k * 0.6, 0.25), mat)
		b.rotation.z = 0.8 if k % 2 == 0 else -0.8
		var b2 := _box(Vector3(0.03, 0.03, 0.5), base + Vector3(0.25, 0.3 + k * 0.6, 0), mat)
		b2.rotation.x = 0.8 if k % 2 == 0 else -0.8

func _performer(at: Vector3, outfit: Color, mic: bool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(at.x * 10.0 + at.z)
	_person(at, 0.0, 2 if mic else 3, outfit, r)
	if mic:
		_cyl(0.02, 1.5, at + Vector3(0, 0.75, 0.5), flat(Color(0.7, 0.7, 0.72), 0.2, 1.0))
		_ball(0.05, at + Vector3(0, 1.55, 0.45), flat(Color(0.2, 0.2, 0.2), 0.3, 0.8))
		_light(at + Vector3(0, 4.0, 2.5), Color(1.0, 0.95, 0.9), 3.0, 7.0)

## the audience: one multimesh of figures, each bobbing to its own beat in _process
## the skydeck boards: the round bar in the middle, fire-pit lounges round it, the pool to the west, the helipad over
## the VIP entrance to the east, smoke at the corners, and the tower under the deck with the crowned GRAND CASINO
## SKYDECK sign and violet falls down its front corners
func _skydeck_board(y: float) -> void:
	_bar(Vector3(SKY_BAR.x, y, SKY_BAR.z))
	var sofa := flat(Color(0.82, 0.8, 0.76), 0.7)
	var stone := flat(Color(0.05, 0.04, 0.06), 0.2, 0.3)
	for lg: Vector3 in SKY_LOUNGES:
		var c := Vector3(lg.x, y, lg.z)
		# a horseshoe of sofa round a fire table, open toward the bar
		var face := atan2(SKY_BAR.x - c.x, SKY_BAR.z - c.z)
		for k in 7:
			var a := face + PI * 0.35 + k * (PI * 1.3 / 6.0)
			_box(Vector3(1.3, 0.45, 0.8), c + Vector3(sin(a), 0, cos(a)) * 2.3 + Vector3(0, 0.23, 0), sofa, null, a)
			_box(Vector3(1.3, 0.55, 0.22), c + Vector3(sin(a), 0, cos(a)) * 2.7 + Vector3(0, 0.55, 0), sofa, null, a)
		_cyl(0.95, 0.42, c + Vector3(0, 0.21, 0), stone)
		_cyl(0.98, 0.04, c + Vector3(0, 0.43, 0), flat(GOLD, 0.25, 1.0))
		_cyl(0.6, 0.12, c + Vector3(0, 0.5, 0), flat(Color(1.0, 0.5, 0.12), 0.3, 0.0, 9.0))
		_light(c + Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.3), 1.6, 5.0)
	# the pool: glowing cyan water in a gold-edged basin, loungers along it
	var px := -20.5
	var pz := 21.5
	var water := _shader("""
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 p = UV * vec2(12.0, 14.0);
	float w = sin(p.x * 2.1 + TIME * 1.3) * sin(p.y * 1.7 - TIME * 1.1) + sin((p.x + p.y) * 1.3 + TIME);
	float caustic = smoothstep(0.9, 1.6, w);
	ALBEDO = mix(vec3(0.05, 0.45, 0.75), vec3(0.4, 0.95, 1.0), caustic) * 1.4;
}
""")
	_box(Vector3(13.0, 0.5, 15.0), Vector3(px, y + 0.25, pz), flat(Color(0.06, 0.05, 0.08), 0.2, 0.3))
	var pool := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12.0, 14.0)
	pool.mesh = pm
	pool.material_override = water
	pool.position = Vector3(px, y + 0.52, pz)
	world.add_child(pool)
	for sz2: float in [-1.0, 1.0]:
		_box(Vector3(13.2, 0.08, 0.3), Vector3(px, y + 0.54, pz + sz2 * 7.1), flat(GOLD, 0.25, 1.0))
		_box(Vector3(0.3, 0.08, 15.2), Vector3(px + sz2 * 6.6, y + 0.54, pz), flat(GOLD, 0.25, 1.0))
	_box(Vector3(13.4, 0.06, 0.12), Vector3(px, y + 0.03, pz - 7.6), flat(VIOLET, 0.3, 0.0, 5.0))
	_light(Vector3(px, y + 2.0, pz), Color(0.3, 0.85, 1.0), 2.4, 12.0)
	for k2 in 5:
		_box(Vector3(0.75, 0.3, 2.0), Vector3(px + 7.6, y + 0.15, pz - 6.0 + k2 * 3.0), sofa)
	# the helipad over the VIP entrance: a raised round pad, the H and the gold ring, a Rift helicopter on it
	var hx := 20.5
	var hz := 21.5
	_cyl(7.0, 3.0, Vector3(hx, y + 1.5, hz), flat(Color(0.05, 0.04, 0.06), 0.25, 0.4), null, -1.0, 40)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 6.6
	tm.outer_radius = 6.85
	tm.rings = 48
	ring.mesh = tm
	ring.position = Vector3(hx, y + 3.02, hz)
	ring.material_override = flat(Color(1.0, 0.78, 0.2), 0.3, 0.0, 3.0)
	world.add_child(ring)
	var band := MeshInstance3D.new()
	var bt := TorusMesh.new()
	bt.inner_radius = 6.95
	bt.outer_radius = 7.05
	bt.rings = 48
	band.mesh = bt
	band.position = Vector3(hx, y + 2.6, hz)
	band.material_override = flat(VIOLET, 0.3, 0.0, 5.0)
	world.add_child(band)
	var hmat := flat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 1.5)
	_box(Vector3(0.6, 0.03, 4.0), Vector3(hx - 1.3, y + 3.02, hz), hmat)
	_box(Vector3(0.6, 0.03, 4.0), Vector3(hx + 1.3, y + 3.02, hz), hmat)
	_box(Vector3(2.0, 0.03, 0.6), Vector3(hx, y + 3.02, hz), hmat)
	_meshy("res://models/fleet/rift-helicopter.glb", Vector3(hx, y + 3.05, hz + 0.5), deg_to_rad(35.0), 11.0)
	# the VIP door in the pad's west face: gold frame, crown, red carpet between stanchions
	var vx := hx - 7.05
	_box(Vector3(0.2, 2.8, 3.2), Vector3(vx, y + 1.4, hz), flat(Color(0.03, 0.02, 0.04), 0.15, 0.3))
	_box(Vector3(0.22, 0.15, 3.5), Vector3(vx, y + 2.85, hz), flat(GOLD, 0.25, 1.0, 1.2))
	for sd: float in [-1.0, 1.0]:
		_box(Vector3(0.22, 2.9, 0.15), Vector3(vx, y + 1.45, hz + sd * 1.68), flat(GOLD, 0.25, 1.0, 1.2))
	_label("VIP", Vector3(vx - 0.12, y + 2.2, hz), -PI * 0.5, Color(1.0, 0.82, 0.45), 120, 0.01)
	_crown(Vector3(vx - 0.1, y + 3.2, hz), 0.35, flat(GOLD, 0.25, 1.0, 1.4))
	_box(Vector3(5.5, 0.03, 1.8), Vector3(vx - 2.9, y + 0.02, hz), flat(Color(0.55, 0.03, 0.06), 0.8))
	for k3 in 4:
		for sd2: float in [-1.0, 1.0]:
			var sp := Vector3(vx - 0.9 - k3 * 1.6, y, hz + sd2 * 1.25)
			_cyl(0.05, 1.0, sp + Vector3(0, 0.5, 0), flat(GOLD, 0.25, 1.0))
			_ball(0.08, sp + Vector3(0, 1.02, 0), flat(GOLD, 0.25, 1.0))
		if k3 < 3:
			for sd3: float in [-1.0, 1.0]:
				_box(Vector3(1.6, 0.05, 0.05), Vector3(vx - 1.7 - k3 * 1.6, y + 0.85, hz + sd3 * 1.25), flat(Color(0.6, 0.04, 0.08), 0.6))
	# the tower under the deck: dark glass floors with lit rooms, gold fins, a violet band at the deck edge
	var tower := _shader("""
shader_type spatial;
render_mode unshaded;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * vec2(30.0, 14.0));
	vec2 f = fract(UV * vec2(30.0, 14.0));
	float lit = step(0.5, h(cell)) * step(0.1, f.x) * step(f.x, 0.9) * step(0.2, f.y) * step(f.y, 0.85);
	ALBEDO = vec3(0.02, 0.018, 0.03) + vec3(1.0, 0.72, 0.42) * lit * (0.5 + 0.6 * h(cell + 2.0));
}
""")
	# only the top 13 m: the penthouse (240 m) sits below and looks out through its own glass
	_box(Vector3(60.0, 13.0, 64.0), Vector3(0, y - 7.5, 0), tower)
	_box(Vector3(60.6, 0.5, 64.6), Vector3(0, y - 1.3, 0), flat(VIOLET, 0.3, 0.0, 5.0))
	for k4 in 13:
		_box(Vector3(0.5, 13.0, 0.5), Vector3(-30.0 + k4 * 5.0, y - 7.5, 32.3), flat(GOLD, 0.25, 1.0, 0.5))
	# the crowned sign on the front, as on the board
	_box(Vector3(26.0, 11.5, 0.3), Vector3(0, y - 7.8, 32.4), flat(Color(0.02, 0.015, 0.03), 0.2, 0.3))
	_crown(Vector3(0, y - 3.9, 32.65), 1.9, flat(GOLD, 0.25, 1.0, 1.8))
	_label("GRAND", Vector3(0, y - 6.2, 32.62), 0.0, Color(1.0, 0.8, 0.42), 200, 0.014)
	_label("CASINO", Vector3(0, y - 8.9, 32.62), 0.0, Color(1.0, 0.8, 0.42), 300, 0.017)
	_label("S K Y D E C K", Vector3(0, y - 11.6, 32.62), 0.0, Color(1.0, 0.95, 0.9), 120, 0.012)
	# violet falls down the front corners and smoke at the deck's four corners
	var falls := _shader("""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float streak = h(vec2(floor(UV.x * 40.0), 0.0));
	float flow = fract(UV.y * 3.0 + TIME * (0.6 + streak * 0.5) + streak * 7.0);
	float a = (0.35 + 0.65 * smoothstep(0.3, 1.0, flow)) * smoothstep(1.0, 0.85, UV.y) * (0.6 + 0.4 * streak);
	ALBEDO = mix(vec3(0.75, 0.35, 1.0), vec3(1.0, 0.85, 1.0), flow * 0.5) * a * 1.6;
}
""")
	for fx: float in [-26.0, 26.0]:
		var fall := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5.0, 12.5)
		fall.mesh = qm
		fall.position = Vector3(fx, y - 7.8, 32.7)
		fall.material_override = falls
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(fall)

func _crowd_build(y: float, sz: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = figure(1, false, true)
	var pts: Array[Vector3] = []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	while pts.size() < 440:
		var p := Vector3(r.randf_range(-24, 24), y, r.randf_range(sz + 8.5, 22.0))
		if Vector2(p.x, p.z - SKY_BAR.z).length() < 8.0:
			continue  # the round bar
		if absf(p.x) > 12.5 and p.z > 12.0:
			continue  # the pool (west) and the helipad / VIP (east)
		if absf(p.x) > 20.5 and p.z < 5.0:
			continue  # the cabanas
		var in_lounge := false
		for lg: Vector3 in SKY_LOUNGES:
			if Vector2(p.x - lg.x, p.z - lg.z).length() < 3.4:
				in_lounge = true
		if in_lounge:
			continue
		# denser near the stage
		if r.randf() > 1.15 - (p.z - (sz + 8.5)) / 40.0:
			pts.append(p)
	mm.instance_count = pts.size()
	var cols := [Color(0.06, 0.06, 0.07), Color(0.5, 0.5, 0.52), Color(0.4, 0.05, 0.08), Color(0.08, 0.12, 0.3), Color(0.1, 0.3, 0.2), Color(0.45, 0.35, 0.1), Color(0.25, 0.08, 0.3)]
	_crowd_phase.resize(pts.size())
	for k in pts.size():
		var xf := Transform3D(Basis(Vector3.UP, PI + r.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * r.randf_range(0.92, 1.06)), pts[k])
		_crowd_base.append(xf)
		_crowd_phase[k] = r.randf() * TAU
		mm.set_instance_transform(k, xf)
		mm.set_instance_color(k, cols[r.randi() % cols.size()])
	_crowd = MultiMeshInstance3D.new()
	_crowd.multimesh = mm
	_crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	_crowd.material_override = m
	world.add_child(_crowd)
	# raised hands and phone lights scattered through it
	var phone := flat(Color(0.9, 0.95, 1.0), 0.2, 0.0, 6.0)
	for k in 60:
		var p2: Vector3 = pts[r.randi() % pts.size()]
		_box(Vector3(0.06, 0.1, 0.01), p2 + Vector3(0.2, 2.1, -0.05), phone)
