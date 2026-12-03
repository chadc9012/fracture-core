extends Control
## A condo tower you walk into from the avenue (owner, Dec 2: "more condos in game in nexus and Neon city"):
##   Nexus City — SKYLINE RESIDENCES: a warm oak-and-brass lobby, then a studio on the 18th, a three-room condo on the
##                27th and the penthouse on the 48th, over a dusk skyline
##   Neon City  — NEON HEIGHTS: a black-glass lobby lit cyan and magenta, then a loft on the 21st, a condo on the 33rd
##                and the penthouse on the 55th, over the night city
## Each unit is furnished (residences.gd) and for sale (life.gd HOMES, tower "skyline" / "heights"): the panel at the
## bottom shows its price and rooms, BUY & MOVE IN spends the Nex from your profile, and the home you live in says so.
## The LIFE panel's family page lists them too (a child needs a room of their own).
signal closed

const Residences := preload("res://scripts/city/residences.gd")
const Life := preload("res://scripts/progress/life.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Phone := preload("res://scripts/phone.gd")
const Materials := preload("res://scripts/city/materials.gd")
const Sound := preload("res://scripts/audio/sound.gd")

## "skyline" (Nexus City) or "heights" (Neon City); set before it's added
var tower := "skyline"
var persist := true             # tests: false keeps the profile in memory only
var profile: Dictionary = {}

var cam: Camera3D
var world: Node3D
var _r: Residences
var _views: Array = []          # [name, eye, look, home id or ""]
var _jump := {}                 # home id -> first view index
var _view := 0
var _title: Label
var _info: Label
var _buy: Button
var _nex: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if profile.is_empty():
		profile = Gear.profile_load()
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
	var look := "nexus" if tower == "skyline" else "neon"
	_r = Residences.new(world, look)
	_environment(look)
	_lobby(look)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 if look == "nexus" else 5151
	_r.skyline(Vector3.ZERO, 210.0, 640.0, rng, look == "neon")   # far enough that no tower crowds the glass
	for h in Life.homes_in(tower):
		var o := Vector3(0, float(h.floor) * 3.4, 0)
		_jump[String(h.id)] = _views.size()
		for v in _r.unit(o, String(h.kind), String(h.name).to_upper()):
			_views.append([v[0], v[1], v[2], String(h.id)])
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.05
	cam.far = 2000.0
	world.add_child(cam)
	cam.current = true
	_ui()
	show_view(0)

func tower_name() -> String:
	return "SKYLINE RESIDENCES · NEXUS CITY" if tower == "skyline" else "NEON HEIGHTS · NEON CITY"

func _environment(look: String) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	if look == "nexus":
		ps.sky_top_color = Color(0.16, 0.2, 0.38)
		ps.sky_horizon_color = Color(0.95, 0.55, 0.35)
		ps.ground_horizon_color = Color(0.4, 0.3, 0.3)
	else:
		ps.sky_top_color = Color(0.02, 0.02, 0.06)
		ps.sky_horizon_color = Color(0.25, 0.08, 0.3)
		ps.ground_horizon_color = Color(0.1, 0.05, 0.12)
	ps.ground_bottom_color = Color(0.04, 0.04, 0.05)
	sky.sky_material = ps
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55 if look == "nexus" else 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-12, 70, 0) if look == "nexus" else Vector3(-50, -30, 0)
	sun.light_color = Color(1.0, 0.7, 0.5) if look == "nexus" else Color(0.5, 0.55, 0.9)
	sun.light_energy = 0.9 if look == "nexus" else 0.25
	sun.shadow_enabled = true
	world.add_child(sun)

## the lobby on the ground floor: the reception desk, a lounge, the elevators, a model of the tower and the mailboxes
func _lobby(look: String) -> void:
	var r := _r
	var o := Vector3.ZERO
	var w := 22.0
	var d := 16.0
	var h := 7.0
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	fl.mesh = pm
	fl.material_override = Materials.pbr("marble_tiles", Color(1.0, 0.97, 0.92), 5.0, 0.3) if look == "nexus" and Materials.has("marble_tiles") else r.floor_mat(6.0)
	world.add_child(fl)
	r.box(Vector3(w, 0.3, d), o + Vector3(0, h + 0.15, 0), r.flat(r.s.wall, 0.8))
	r.box(Vector3(0.3, h, d), o + Vector3(w * 0.5, h * 0.5, 0), r.flat(r.s.wall, 0.8))
	r.box(Vector3(0.3, h, d), o + Vector3(-w * 0.5, h * 0.5, 0), r.flat(r.s.wall, 0.8))
	r.box(Vector3(w, h, 0.3), o + Vector3(0, h * 0.5, d * 0.5), r.flat(r.s.wall.darkened(0.1), 0.8))
	r.box(Vector3(w, h, 0.06), o + Vector3(0, h * 0.5, -d * 0.5), r.glass())
	for k in 9:
		r.box(Vector3(0.1, h, 0.14), o + Vector3(-w * 0.5 + k * w / 8.0, h * 0.5, -d * 0.5), r.flat(r.s.trim, 0.3, 0.8))
	# the tower's name over the elevators, the elevators with their brass/neon frames
	r.label(tower_name().split(" · ")[0], o + Vector3(0, 5.6, d * 0.5 - 0.2), PI, r.s.accent, 110, 0.012)
	for k in 3:
		var ex := -4.0 + k * 4.0
		r.box(Vector3(1.8, 2.8, 0.1), o + Vector3(ex, 1.4, d * 0.5 - 0.2), r.flat(r.s.metal, 0.25, 0.9))
		r.box(Vector3(0.02, 2.8, 0.12), o + Vector3(ex, 1.4, d * 0.5 - 0.22), r.flat(Color(0.05, 0.05, 0.05), 0.4))
		r.box(Vector3(2.2, 0.08, 0.14), o + Vector3(ex, 2.95, d * 0.5 - 0.22), r.flat(r.s.accent, 0.4, 0.0, 4.0))
	# the reception desk and the lounge
	r.box(Vector3(5.0, 1.1, 1.2), o + Vector3(6.0, 0.55, 2.0), r.flat(r.s.wood, 0.35))
	r.box(Vector3(5.2, 0.06, 1.4), o + Vector3(6.0, 1.13, 2.0), r.flat(r.s.metal, 0.25, 0.9))
	r.box(Vector3(5.0, 0.05, 0.05), o + Vector3(6.0, 0.08, 1.38), r.flat(r.s.accent, 0.4, 0.0, 4.0))
	r.rug(o + Vector3(-5.5, 0, -2.5), Vector2(6.0, 4.5))
	r.sofa(o + Vector3(-5.5, 0, -0.6), 3.6, 0.0)
	r.sofa(o + Vector3(-5.5, 0, -4.4), 3.6, PI)
	r.table(o + Vector3(-5.5, 0, -2.5), Vector3(1.6, 0.4, 0.9), r.flat(r.s.wood, 0.3), r.flat(r.s.metal, 0.3, 0.8))
	# a model of the tower on a plinth, under a glass case
	r.box(Vector3(1.4, 1.0, 1.4), o + Vector3(1.0, 0.5, -3.5), r.flat(r.s.wood, 0.4))
	r.box(Vector3(0.5, 2.2, 0.5), o + Vector3(1.0, 2.1, -3.5), r.flat(Color(0.5, 0.6, 0.7), 0.1, 0.6, 0.3))
	r.box(Vector3(1.3, 2.6, 1.3), o + Vector3(1.0, 2.3, -3.5), r.glass())
	r.label("UNITS FOR SALE", o + Vector3(1.0, 3.9, -3.5), 0.0, r.s.accent, 40, 0.006)
	# mailboxes on the side wall
	for row in 5:
		for col in 8:
			r.box(Vector3(0.05, 0.3, 0.4), o + Vector3(-w * 0.5 + 0.2, 1.0 + row * 0.34, -3.0 + col * 0.44), r.flat(r.s.metal.darkened(0.2), 0.3, 0.8))
	for p: Vector3 in [Vector3(-10.2, 0, 7.0), Vector3(10.2, 0, -7.0), Vector3(-10.2, 0, -7.0)]:
		r.plant(o + p, 2.0)
	if look == "neon":
		r.strip(o + Vector3(-w * 0.5, 0.03, -d * 0.5 + 0.3), o + Vector3(w * 0.5, 0.03, -d * 0.5 + 0.3), r.s.accent2, 6.0)
		r.strip(o + Vector3(-w * 0.5, h - 0.1, 0), o + Vector3(w * 0.5, h - 0.1, 0), r.s.accent, 6.0)
	for k in 3:
		r.ball(0.3, o + Vector3(-6.0 + k * 6.0, h - 1.2, 0), r.flat(r.s.accent, 0.3, 0.0, 4.0))
		r.light(o + Vector3(-6.0 + k * 6.0, h - 1.5, 0), r.s.accent, 1.4, 12.0, k == 1)
	_views.append(["THE LOBBY", o + Vector3(8.5, 1.8, -6.5), o + Vector3(-4.0, 1.6, 5.0), ""])
	_views.append(["THE LOBBY · LOUNGE", o + Vector3(2.0, 1.7, 5.5), o + Vector3(-7.0, 0.8, -4.0), ""])

func _ui() -> void:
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
	add.call("LOBBY", func(): show_view(0))
	for h in Life.homes_in(tower):
		var hid := String(h.id)
		add.call({ "studio": "LOFT" if tower == "heights" else "STUDIO", "condo": "CONDO", "penthouse": "PENTHOUSE" }.get(String(h.kind), "UNIT"), func(): show_view(int(_jump[hid])))
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", _r.s.accent)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_title.add_theme_constant_override("outline_size", 6)
	_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_title.position = Vector2(20, -56)
	add_child(_title)
	# the sale panel, bottom right
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-470, -150)
	panel.custom_minimum_size = Vector2(450, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	_nex = Label.new()
	_nex.add_theme_font_size_override("font_size", 15)
	v.add_child(_nex)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 17)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_info)
	_buy = Button.new()
	_buy.custom_minimum_size = Vector2(0, 44)
	_buy.pressed.connect(_buy_pressed)
	v.add_child(_buy)

func show_view(i: int) -> void:
	_view = posmod(i, _views.size())
	var vw: Array = _views[_view]
	cam.position = vw[1]
	cam.look_at(vw[2])
	_title.text = "%s · %s" % [tower_name(), String(vw[0])]
	_refresh()

func current_home() -> String:
	return String(_views[_view][3])

func _refresh() -> void:
	_nex.text = "%s Nex in your wallet" % _thousands(int(profile.get("nex", 0)))
	var hid := current_home()
	if hid == "":
		var homes := Life.homes_in(tower)
		_info.text = "%d homes for sale here, from %s Nex. Ride up to see them." % [homes.size(), _thousands(int(homes.map(func(x): return int(x.cost)).min()))]
		_buy.visible = false
		return
	var h := Life.home(hid)
	_info.text = "%s · %s\n%d room%s · %s Nex" % [String(h.name), String(h.place), int(h.rooms), "" if int(h.rooms) == 1 else "s", _thousands(int(h.cost))]
	_buy.visible = true
	if Life.home_now(profile) == hid:
		_buy.text = "YOUR HOME"
		_buy.disabled = true
	elif Life.owns_home(profile, hid):
		_buy.text = "MOVE IN"
		_buy.disabled = false
	else:
		_buy.text = "BUY & MOVE IN · %s Nex" % _thousands(int(h.cost))
		_buy.disabled = int(profile.get("nex", 0)) < int(h.cost)

func _buy_pressed() -> void:
	var hid := current_home()
	if hid == "":
		return
	var r := Life.move(profile, hid)
	if bool(r.ok):
		if persist:
			Gear.profile_save(profile)
		Sound.sfx("confirm", -4.0)
	_refresh()
	_info.text = String(r.msg) + "\n" + _info.text

static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
