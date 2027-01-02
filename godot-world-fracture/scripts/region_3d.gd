extends Control
const Sound := preload("res://scripts/audio/sound.gd")
const Phone := preload("res://scripts/phone.gd")
const Flora := preload("res://scripts/region_flora.gd")
const Weather := preload("res://scripts/region_weather.gd")
const WeatherRules := preload("res://scripts/world/weather.gd")
const TerrainBake := preload("res://scripts/world/terrain_bake.gd")
const Chunks := preload("res://scripts/world/terrain_chunks.gd")
const T3DGround := preload("res://scripts/world/t3d_ground.gd")
const Craters := preload("res://scripts/world/craters.gd")        # Voxel Tools explosion craters on computers (Jan 1)   # Terrain3D ground under ULTRA on computers (Jan 1)
const CoastWater := preload("res://scripts/world/coast_water.gd")
const Barks := preload("res://scripts/cinema/barks.gd")
## A region in 3D (owner's map packs: "3D City" and "Street View"), built from the same data as its map: the ground from the
## exported height grid, coloured by land cover; the sea; every building extruded to its height with floors and windows; the
## roads, bridges, rails and paved ground; domes, arenas and hazard rings; forests and crystal fields; the Storm Islands in the
## sky; place names. Each region gets its own sky and light after the owner's target frames: gritty daylight in the wilds with
## the giant cracked planet overhead, Nexus and Neon City at night with wet streets and lit windows, Ember Peaks under ash,
## Thalassia under the sea.
##
##  - 3D CITY: an orbit camera. Drag to turn, pinch / wheel / buttons to zoom, the arrows to move, double-tap the ground to go there.
##  - STREET VIEW: stand at a place at eye height. Drag to look round, hold ▲ / ▼ to walk, JUMP TO another place.

signal closed
## a door of a place you can walk into (kind: "cinema", "theatre", "palace", "mall", "arcade"): main.gd opens its interior
signal enter_venue(kind: String)

enum Mode { CITY, STREET, PLAY }

const EYE := 1.7
const TREE_CAP := 9000
# Adjustable city-detail switches for testing on slower hardware.
const CITY_ROOF_ACCESSORIES := true
const CITY_ROAD_MARKINGS := true
const CITY_FACADE_FINS := true
const CITY_MAX_FACADE_FIN_BUILDINGS := 120
const CITY_MAX_ROOF_DETAIL_BUILDINGS := 300
const CITY_MAX_ROAD_PAINT_SEGMENTS := 18000
const WALL := {
	"apartment": "#a49c90", "house": "#9a7462", "store": "#b9bfc4", "mall": "#c9d0d6", "school": "#b09a78", "entertainment": "#8a6d86",
	"office": "#7d8a96", "civic": "#bdb4a2", "industrial": "#857d72", "transport": "#97a0a8", "garage": "#74777c", "dome": "#a8d6e2",
}
const ROAD := {
	"highway": "#34373b", "main": "#3b3e42", "street": "#3e4146", "track": "#7a5f40", "runway": "#2c2e31", "taxiway": "#3a3c40",
	"bridge": "#5a5e63", "boardwalk": "#8a6a45", "rail": "#4a4d52", "trail": "#6e5536", "skybridge": "#5d5873",
}

var map_id := ""
var m: Dictionary = {}
## the season the regions are shown in (owner's Planetary World Overview board: spring, summer, autumn, winter across all
## regions); -1 follows the real calendar. Kept across regions; the header's button steps it.
static var season := -1
const SEASONS := ["SPRING", "SUMMER", "AUTUMN", "WINTER"]
## the lands that stay as they are all year: the tropics, the deserts, the fire, the ice, the deep
## (Jan 2 13:48: Eldergrove and Veridan join — their key art is high summer, and on the calendar's winter they rendered a
## greyed meadow under bare brown oaks, nothing like the boards)
const NO_WINTER := ["eldergrove", "veridan", "horizon-gate", "aurora-gate", "azure-isles", "shattered-reefs", "solara", "wastelands", "ember", "crystal-badlands", "thalassia", "frostveil", "frostspire", "neon-city", "nexus"]
const SNOW_LANDS := ["frostspire", "frostveil"]
const EVERGREEN := ["eldergrove", "veridan", "horizon-gate", "aurora-gate", "azure-isles", "shattered-reefs", "solara", "wastelands", "ember", "crystal-badlands", "thalassia", "frostveil", "frostspire"]
var _season_btn: Button
var _ground_mat: ShaderMaterial
var _chunks: Node3D   # the chunked ground (terrain_chunks.gd), when the grid allows
var _t3d: Node3D      # the Terrain3D ground (t3d_ground.gd) in its place under ULTRA
var _craters: Node3D  # explosion craters (craters.gd), computers with Voxel Tools
var _base_pal := PackedVector3Array()
var _tree_mats: Array[ShaderMaterial] = []
var _weather: Node3D
var _barks: Control   # the region's ambient voices, in Street View (the owner's campaign draft, AMB_*)
var mode: Mode = Mode.CITY
var _ox := 0.0
var _oz := 0.0
var _span := 1000.0
var _water := -2.5
var _hn := 2
## the beaches (scripts/world/beaches.gd): the sand mask over the height grid, 0 none … 1 sand
const Beaches := preload("res://scripts/world/beaches.gd")
const Switcher := preload("res://scripts/world/destination_switcher.gd")     # the owner's biome presets (Dec 5)
const Promenade := preload("res://scripts/world/coastal_promenade_layout.gd")   # the owner's promenade layout (Dec 5)
var promenade: Dictionary = {}
var shore := PackedFloat32Array()
var shore_n := 0
var shore_dist := PackedFloat32Array()   # metres to the water per height cell (Beaches.shape), for the promenades
var shore_tex: Texture2D
var beach_things: Dictionary = {}     # what Beaches.dress put on the sand, by kind
var _heights := PackedFloat32Array()
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _env: Environment
var _title: Label
var _head: Control
var _zoom_buttons: Control
var _mode_btn: Button
var _jump: OptionButton
## Thalassia's doors you can walk in by ([{kind, label, pos, r}], thalassia_venues.gd) and the ENTER button shown at one
var venue_doors: Array = []
var _enter_btn: Button
var _enter_kind := ""
var _pad_city: Control
var _pad_street: Control
var _style: Dictionary = {}
# orbit
var _target := Vector3.ZERO
var _yaw := 0.6
var _pitch := 38.0
var _dist := 220.0
# street
var _eye := Vector3.ZERO
var root_spots: Array[Vector3] = []   # the trunks given root flares (Flora.roots)
var sea_caves: Array[Vector3] = []    # the coast maps' underwater cave mouths (Flora.rocks)
var corrupt_spots: Array[Vector3] = []   # trees turned by the fracture (Flora.corrupted)
var _look_yaw := 0.0
var _look_pitch := 0.0
var _walk := 0.0
var _move := Vector2.ZERO
var _touches := {}
var _pinch_d := 0.0
var _moved := 0.0
var _last_tap := 0

func _ready() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", Data.box(Data.BG, Data.RULE, 0))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	head.add_child(hb)
	_head = head
	var back := Data.button("← MAP")
	back.pressed.connect(func(): closed.emit())
	hb.add_child(back)
	_title = Data.label("", 18)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_title)
	_season_btn = Data.button(SEASONS[current_season()])
	_season_btn.pressed.connect(func():
		season = (current_season() + 1) % 4
		_apply_season())
	hb.add_child(_season_btn)
	_mode_btn = Data.button("STREET VIEW", true)
	_mode_btn.pressed.connect(func(): set_mode(Mode.STREET if mode == Mode.CITY else Mode.CITY))
	hb.add_child(_mode_btn)
	col.add_child(head)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.gui_input.connect(_input_3d)
	col.add_child(svc)
	_vp = SubViewport.new()
	Phone.fit_viewport(_vp)
	_vp.own_world_3d = true
	svc.add_child(_vp)
	# the controls over the view
	_pad_city = _pad([["◀", Vector2(-1, 0)], ["▲", Vector2(0, -1)], ["▼", Vector2(0, 1)], ["▶", Vector2(1, 0)]], true)
	svc.add_child(_pad_city)
	_pad_street = _pad([["▲", Vector2(0, -1)], ["▼", Vector2(0, 1)]], false)
	svc.add_child(_pad_street)
	# the GPS in Street View (owner, Nov 18); a mission or Skyways over the region (PLAY) puts up its own
	_gps = preload("res://scripts/nav/gps.gd").new()
	_gps.region = self
	_gps.ranges = [80.0, 180.0, 400.0]
	_gps.offset = Vector2(-_gps.DIAM - 72.0, 70.0)
	_gps.visible = false
	add_child(_gps)
	var zb := VBoxContainer.new()
	zb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zb.position = Vector2(-62, 12)
	for z in [["+", 0.7], ["−", 1.4]]:
		var b := Data.button(z[0])
		b.custom_minimum_size = Vector2(48, 48)
		b.pressed.connect(func(): _zoom(z[1]))
		zb.add_child(b)
	svc.add_child(zb)
	_zoom_buttons = zb
	_jump = OptionButton.new()
	_jump.position = Vector2(10, 10)
	_jump.add_theme_font_size_override("font_size", 14)
	_jump.item_selected.connect(_on_jump)
	svc.add_child(_jump)
	_enter_btn = Data.button("ENTER")
	_enter_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_enter_btn.offset_left = -130.0
	_enter_btn.offset_right = 130.0
	_enter_btn.offset_top = -150.0
	_enter_btn.offset_bottom = -90.0
	_enter_btn.visible = false
	_enter_btn.pressed.connect(func(): enter_venue.emit(_enter_kind))
	svc.add_child(_enter_btn)

## a hold-to-move pad: four arrows to slide the 3D City, two to walk in Street View
func _pad(keys: Array, four: bool) -> Control:
	var g := GridContainer.new()
	g.columns = 3 if four else 1
	g.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	g.position = Vector2(14, -170 if four else -120)
	var cells: Array = [null, keys[1], null, keys[0], null, keys[3], null, keys[2], null] if four else keys
	for k in cells:
		if k == null:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(52, 52)
			g.add_child(sp)
			continue
		var b := Data.button(k[0])
		b.custom_minimum_size = Vector2(52, 52)
		var dir: Vector2 = k[1]
		b.button_down.connect(func(): _move = dir)
		b.button_up.connect(func(): _move = Vector2.ZERO)
		g.add_child(b)
	return g

# ---------------- civic roofs and mountain rock ----------------

## Low civic buildings (Riverdale's Town Hall, clock towers) were flat-topped boxes under the office window grid and read as
## office blocks. Give them a stone cornice and a pitched slate roof along their long side; a clock tower gets a spire and
## a clock face on each side.
func _build_civic_roofs() -> void:
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var slate := Color("#4a4f57")
	var stone := Color("#d8cfbb")
	var clocks: Array[Transform3D] = []
	for bd in m.buildings:
		if _is_modeled(bd):
			continue
		if String(bd[5]) != "civic" or _bh(bd) > 25.0:
			continue
		var p := _loc(bd[0], bd[1])
		var hx: float = bd[2]
		var hz: float = bd[3]
		var yaw: float = bd[4]
		var top := _h(p.x, p.y) + _bh(bd)
		var c := cos(yaw)
		var sn := sin(yaw)
		var w := func(lx: float, lz: float, y: float) -> Vector3:
			return Vector3(p.x + lx * c + lz * sn, y, p.y - lx * sn + lz * c)
		var name := String(bd[7]) if bd.size() > 7 else ""
		var tower := name.containsn("clock") or (hx < 3.5 and hz < 3.5 and _bh(bd) > 9.0)
		var o := 0.35 # the cornice's overhang
		var add := func(a: Vector3, b: Vector3, cc: Vector3, col: Color) -> void:
			var n := (b - a).cross(cc - a).normalized()
			if n.y < -0.01:
				n = -n
			for v in [a, b, cc]:
				roofs.set_normal(n)
				roofs.set_color(col)
				roofs.add_vertex(v)
		# cornice slab
		var k0 = [w.call(-hx - o, -hz - o, top), w.call(hx + o, -hz - o, top), w.call(hx + o, hz + o, top), w.call(-hx - o, hz + o, top)]
		var k1 = [w.call(-hx - o, -hz - o, top + 0.5), w.call(hx + o, -hz - o, top + 0.5), w.call(hx + o, hz + o, top + 0.5), w.call(-hx - o, hz + o, top + 0.5)]
		for f in 4:
			add.call(k0[f], k0[(f + 1) % 4], k1[(f + 1) % 4], stone)
			add.call(k0[f], k1[(f + 1) % 4], k1[f], stone)
		var base := top + 0.5
		if tower:
			var apex: Vector3 = w.call(0, 0, base + maxf(hx, hz) * 2.6)
			for f in 4:
				add.call(k1[f], k1[(f + 1) % 4], apex, slate)
			for f in 4:
				var ang := yaw + f * PI / 2.0
				var out := Vector3(sin(ang), 0, cos(ang))
				clocks.append(Transform3D(Basis.looking_at(out, Vector3.UP).scaled(Vector3(hx * 0.7, hx * 0.7, 0.08)),
					Vector3(p.x, top - 1.6, p.y) + out * (maxf(hx, hz) + 0.06)))
		else:
			# a gable roof along the long side
			var along_x := hx >= hz
			var rise := minf(hx, hz) * 0.55
			var r0: Vector3
			var r1: Vector3
			if along_x:
				r0 = w.call(-hx - o, 0, base + rise)
				r1 = w.call(hx + o, 0, base + rise)
				add.call(k1[0], k1[1], r1, slate)
				add.call(k1[0], r1, r0, slate)
				add.call(k1[2], k1[3], r0, slate)
				add.call(k1[2], r0, r1, slate)
				add.call(k1[1], k1[2], r1, stone) # gable ends
				add.call(k1[3], k1[0], r0, stone)
			else:
				r0 = w.call(0, -hz - o, base + rise)
				r1 = w.call(0, hz + o, base + rise)
				add.call(k1[1], k1[2], r1, slate)
				add.call(k1[1], r1, r0, slate)
				add.call(k1[3], k1[0], r0, slate)
				add.call(k1[3], r0, r1, slate)
				add.call(k1[0], k1[1], r0, stone)
				add.call(k1[2], k1[3], r1, stone)
		any = true
	if not any:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = roofs.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	_world.add_child(mi)
	if not clocks.is_empty():
		var face := CylinderMesh.new()
		face.top_radius = 1.0
		face.bottom_radius = 1.0
		face.height = 1.0
		face.radial_segments = 20
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color("#f2ead0")
		fm.emission_enabled = true
		fm.emission = Color("#fff3c4")
		fm.emission_energy_multiplier = 0.4 + _style.night
		# cylinders stand on Y; lay each face flat against its wall
		var lay := Basis(Vector3.RIGHT, PI / 2.0)
		var xf: Array[Transform3D] = []
		for t in clocks:
			xf.append(Transform3D(t.basis * lay, t.origin))
		_multimesh(face, xf, fm, 600.0, false)

## Snow and lava mountains read as one smooth cone: scatter rock outcrops where the ground is steep and high
func _build_slope_rock() -> void:
	if map_id not in ["frostspire", "ember", "crystal-badlands", "wastelands", "frostveil", "horizon-gate", "skyhaven", "aurora-gate"]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id) + 7
	var rocks: Array[Transform3D] = []
	var step := _span / 160.0
	var lo := INF
	var hi := -INF
	for v in _heights:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	for j in 160:
		for i in 160:
			var lx := -_span / 2.0 + (i + rng.randf()) * step
			var lz := -_span / 2.0 + (j + rng.randf()) * step
			var y := _h(lx, lz)
			if y < _water + 1.0:
				continue
			var gx := _h(lx + 2.0, lz) - _h(lx - 2.0, lz)
			var gz := _h(lx, lz + 2.0) - _h(lx, lz - 2.0)
			var slope := sqrt(gx * gx + gz * gz) / 4.0 # rise over run
			var high := (y - lo) / maxf(1.0, hi - lo)
			# outcrops, not a coat: the snow (or ash, or sand) stays the slope's colour and the rock breaks it up
			if slope < 0.8 or rng.randf() > 0.06 + high * 0.1:
				continue
			var s := rng.randf_range(1.2, 3.0) * (1.0 + slope * 0.3)
			# rocks may cluster into an outcrop, but never through a tree
			if not _space_free(lx, lz, s * 0.9):
				continue
			rocks.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled(Vector3(s * 1.4, s * 0.8, s)), Vector3(lx, y - s * 0.25, lz)))
	if rocks.is_empty():
		return
	var col: Color = {"frostspire": Color("#6d737d"), "frostveil": Color("#3a3e46"), "ember": Color("#2a2420"), "crystal-badlands": Color("#6b4e5e"), "wastelands": Color("#7a5a3e"), "horizon-gate": Color("#8a5236"), "skyhaven": Color("#6c665e"), "aurora-gate": Color("#4a4e58")}.get(map_id, Color("#555555"))
	# the Meshy granite boulder in the mountain's colour (it was a six-sided sphere in one flat colour; Dec 5 environment
	# guide): the scan is 2.2 m tall, the outcrops were spheres 2 m across, so the same transforms fit it
	var mesh: Mesh = Flora.glb_mesh("res://models/foliage/boulder.glb", 1.6)
	if mesh == null:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 6
		sm.rings = 3
		mesh = sm
	_multimesh(mesh, rocks, Flora.boulder_material(col), 700.0, false)

# ---------------- building the region ----------------

const RUIN_RADIUS := 45.0
var _ruins: Array = []

## Buildings at a ruins site (Verdant's Ancient Ruins, the Swamps' Drowned Ruins, ...) come through the export as ordinary
## offices and houses; drawn as such they read as a business park in the woods. Take them out of the city passes (windows,
## rooftops, fins, entrances) and keep them for _build_ruins.
func _split_ruins() -> void:
	_ruins = []
	var sites: Array[Vector2] = []
	for p in m.get("pois", []):
		if String(p.get("cat", "")) == "ruins":
			sites.append(Vector2(p.x, p.z))
	if sites.is_empty():
		return
	var keep: Array = []
	for bd in m.get("buildings", []):
		var at := Vector2(bd[0], bd[1])
		var ruin := false
		for c in sites:
			if at.distance_to(c) <= RUIN_RADIUS:
				ruin = true
				break
		if ruin:
			_ruins.append(bd)
		else:
			keep.append(bd)
	if _ruins.is_empty():
		return
	m = m.duplicate()
	m.buildings = keep

## each ruin: its footprint's walls broken into jagged stretches of moss-stained stone, no roof, toppled columns and rubble
func _build_ruins() -> void:
	if _ruins.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color("#9a9483")
	var moss := Color("#5d7a42")
	var rubble: Array[Transform3D] = []
	var columns: Array[Transform3D] = []
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
		var n := (b - a).cross(d - a).normalized()
		for tri in [[a, b, c, ca, ca, cb], [a, c, d, ca, cb, cb]]:
			st.set_normal(n)
			st.set_color(tri[3])
			st.add_vertex(tri[0])
			st.set_color(tri[4])
			st.add_vertex(tri[1])
			st.set_color(tri[5])
			st.add_vertex(tri[2])
	for bd in _ruins:
		var p := _loc(bd[0], bd[1])
		var hx: float = minf(float(bd[2]), 9.0)
		var hz: float = minf(float(bd[3]), 9.0)
		var yaw: float = bd[4]
		var full := clampf(_bh(bd) * 0.3, 3.0, 8.0) # what's left standing: a storey or two at most
		var c := cos(yaw)
		var sn := sin(yaw)
		var corners: Array[Vector2] = []
		for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(Vector2(p.x + uv.x * hx * c + uv.y * hz * sn, p.y - uv.x * hx * sn + uv.y * hz * c))
		const THICK := 0.7
		for f in 4:
			var a: Vector2 = corners[f]
			var b: Vector2 = corners[(f + 1) % 4]
			var along := a.distance_to(b)
			var dir := (b - a) / along
			var inward := Vector2(-dir.y, dir.x)
			var pieces := maxi(2, int(along / 2.2))
			for i in pieces:
				if rng.randf() < 0.22:
					continue # a gap where the wall has fallen
				var u0 := a + dir * (along * i / pieces)
				var u1 := a + dir * (along * (i + 1) / pieces)
				var g0 := _h(u0.x, u0.y) - 0.4
				var g1 := _h(u1.x, u1.y) - 0.4
				# each stretch keeps a flat top at its own height: stepped like masonry that lost its upper courses
				var left := full * rng.randf_range(0.2, 1.0)
				var h0 := maxf(g0, g1) + left
				var h1 := h0
				var i0 := u0 + inward * THICK
				var i1 := u1 + inward * THICK
				var top_col := stone.lerp(moss, rng.randf_range(0.15, 0.4))
				quad.call(Vector3(u0.x, g0, u0.y), Vector3(u1.x, g1, u1.y), Vector3(u1.x, h1, u1.y), Vector3(u0.x, h0, u0.y), stone.darkened(0.15), top_col)
				quad.call(Vector3(i1.x, g1, i1.y), Vector3(i0.x, g0, i0.y), Vector3(i0.x, h0, i0.y), Vector3(i1.x, h1, i1.y), stone.darkened(0.25), top_col)
				quad.call(Vector3(u0.x, h0, u0.y), Vector3(u1.x, h1, u1.y), Vector3(i1.x, h1, i1.y), Vector3(i0.x, h0, i0.y), moss, moss)
		# fallen stone round the walls, and a column or two lying in the grass
		for r in 10:
			var q := p + Vector2(rng.randf_range(-1.4, 1.4) * hx, rng.randf_range(-1.4, 1.4) * hz)
			var sz := rng.randf_range(0.4, 1.3)
			rubble.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(sz * 1.3, sz * 0.8, sz)), Vector3(q.x, _h(q.x, q.y) + sz * 0.2, q.y)))
		for col in 2:
			var q2 := p + Vector2(rng.randf_range(-1.6, 1.6) * hx, rng.randf_range(-1.6, 1.6) * hz)
			var standing := rng.randf() < 0.4
			var ch := rng.randf_range(3.0, 6.0)
			var basis := Basis(Vector3.UP, rng.randf() * TAU) if standing else Basis.from_euler(Vector3(PI / 2.0, rng.randf() * TAU, 0))
			var y := _h(q2.x, q2.y) + (ch / 2.0 if standing else 0.45)
			columns.append(Transform3D(basis.scaled(Vector3(1, ch, 1)), Vector3(q2.x, y, q2.y)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	_world.add_child(mi)
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = stone.darkened(0.25) # loose stone sits in the wall's shadow and the grass
	stone_mat.roughness = 0.95
	var rm := SphereMesh.new()
	rm.radius = 1.0
	rm.height = 2.0
	rm.radial_segments = 6
	rm.rings = 3
	_multimesh(rm, rubble, stone_mat)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.48
	cm.height = 1.0
	cm.radial_segments = 10
	_multimesh(cm, columns, stone_mat)

## open a region in 3D, looking at `at` (world metres; the map's centre when null)
## `staged` (world flight, Nov 18): the build is spread over frames — the ground, sea and sky first, then the
## buildings, roads, trees, dressing and lights a frame or so apart — so a region built under a flying craft costs
## a few short frames instead of one long freeze. The camera exists from the first frame. Emits `built` at the end.
signal built
var building := false
func show_region(id: String, at: Variant = null, start_mode: Mode = Mode.CITY, staged := false) -> void:
	map_id = id
	m = Data.map(id)
	road_kinds = []
	grammar_counts = { "sidewalk": 0, "median": 0, "skipped": 0 }
	Sound.ambience(Sound.bed_for(id))
	if _barks == null:
		_barks = Barks.new()
		add_child(_barks)
	_barks.region = String(Barks.MAP_REGION.get(id, ""))
	_barks.visible = start_mode == Mode.STREET
	if m.is_empty():
		return
	_split_ruins()
	_add_road_net(id)
	_title.text = "%s · 3D" % m.name
	var b: Dictionary = m.bounds
	_span = b.span
	_ox = b.x0 + _span / 2.0
	_oz = b.z0 + _span / 2.0
	_water = float(m.get("water", -2.5))
	_load_heights()
	if id == "thalassia":
		_flatten_city_dome()
		_shape_seabed()
	Beaches.shape(self)       # the coasts eased into beaches, the sand mask baked (owner, Dec 3)
	_style = _style_for(id)
	_decks.clear()
	_deck_grid_n = -1
	extra_boxes.clear()
	grass_holes.clear()
	if _style.under:
		# under the sea (Thalassia): no surface over the city, so "water level" sits below the seabed and everything that
		# clamps to it (street view, docks, labels) stands on the floor instead of 30-odd metres up at the surface
		_water = float(m.get("heights", {}).get("lo", _water)) - 6.0
	for c in _vp.get_children():
		c.queue_free()
	_world = Node3D.new()
	_vp.add_child(_world)
	var w := _world
	building = true
	_cam = Camera3D.new()
	_cam.far = 14000.0
	_cam.near = 0.2
	_cam.fov = 62.0
	_world.add_child(_cam)
	_build_env()
	if float(_style.get("aurora", 0.0)) > 0.0:
		# Aurora Gate's sky (scripts/vfx/aurora.gd, the same ribbons as its airport)
		var arng := RandomNumberGenerator.new()
		arng.seed = hash(id)
		_world.add_child(load("res://scripts/vfx/aurora.gd").make(arng, Vector3(0, 300, -_span * 0.95), _span * 0.7))
	_build_ground()
	_build_water()
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	_build_buildings()
	_build_works()
	_build_tower_rooftops_pass_17()
	_build_civic_roofs()
	_build_entrances_pass_18()
	if CITY_ROOF_ACCESSORIES:
		_build_architecture_batch_19_43()
	if CITY_FACADE_FINS:
		_build_facade_fins_batch_19_43()
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	_build_roads()
	_build_tracks()
	_build_highways()
	_build_road_grammar()
	_dress_bridges()
	if CITY_ROAD_MARKINGS:
		_build_road_markings_batch_19_43()
	_build_rings()
	_space = {}
	space_rejected = 0
	Flora.dress_for(self)   # the land's moss and waterline for every rock material built from here
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	_build_trees()
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	_build_slope_rock()
	Flora.rocks(self, _clearings())
	Flora.talus(self, _clearings())
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	Flora.floor(self, _clearings())
	# the owner's coastal promenade layout (Dec 5): South Beach's promenade and seawall, Long Beach's bike path and
	# boardwalk, the Caribbean's leaning palms — along a line back from the water
	promenade = Promenade.build(self, Switcher.biome_tag(map_id))
	beach_things = Beaches.dress(self)
	_build_grass_field()
	_build_floating()
	_build_ruins()
	if id != "thalassia":
		venue_doors = preload("res://scripts/region_shops.gd").new().build(_world, m, _loc, _h)
	if id == "thalassia":
		var tcity = preload("res://scripts/thalassia_city.gd").new()
		tcity.build(_world, m, _loc, _h)
		venue_doors = tcity.venues.doors if tcity.venues else []
		if sea_dome_r > 0.0:
			preload("res://scripts/thalassia_reef.gd").new().build(_world, m, _h, sea_dome, sea_dome_r)
			preload("res://scripts/thalassia_life.gd").new().build(_world, m, _h, sea_dome, sea_dome_r)
			preload("res://scripts/thalassia_skyline.gd").new().build(_world, m, _h, sea_dome, sea_dome_r)
	if staged:
		await get_tree().process_frame
		if _world != w:
			return
	_build_lamps()
	Flora.landmark_fx(self)
	Flora.fracture_set(self)
	preload("res://scripts/region_board.gd").build(self)   # the owner's region boards (Nov 22): their landmarks
	_build_labels()
	_apply_season()
	_weather = Weather.new()
	_weather.ground_at = func(x: float, z: float) -> float: return maxf(_h(x, z), _water)
	_weather.focus_at = func() -> Vector3: return _target if mode != Mode.STREET else _eye + Vector3(-sin(_look_yaw), 0, -cos(_look_yaw)) * 220.0
	_world.add_child(_weather)
	_weather.setup(id, _env, current_season() == 3 and id not in NO_WINTER)
	_weather.follow(_cam)
	_weather.changed.connect(_weather_toast)
	_open_sea = false
	_land.clear()
	for ch in _world.get_children():
		if ch != _sea and ch != _skirt and ch != _cam and ch != _weather and not (ch is WorldEnvironment) and not (ch is Light3D) and not ch.has_meta("not_land"):
			_land.append(ch)
	var p := Vector2(_ox, _oz) if at == null else Vector2(at.x, at.y)
	_target = Vector3(p.x - _ox, 0, p.y - _oz)
	_target.y = _h(_target.x, _target.z)
	var city := id == "nexus" or id == "neon-city"
	_dist = clampf(_span * (0.2 if at != null else (0.8 if city else 0.42)), 60.0, 900.0)
	_pitch = 46.0 if city else 38.0
	# islands in the sky (Storm Islands): look across at their height, not down at the sea under them
	var floats: Array = m.get("floating", [])
	if at == null and not floats.is_empty():
		var tops := 0.0
		for f in floats:
			tops += float(f.top)
		_target.y = tops / floats.size() - 30.0
		_dist = clampf(_span * 0.85, 60.0, 900.0)
		_pitch = 14.0
	_eye = Vector3(_target.x, _h(_target.x, _target.z) + EYE, _target.z)
	_fill_jump()
	set_mode(start_mode)
	building = false
	built.emit()

func _load_heights() -> void:
	var hd: Dictionary = m.get("heights", {})
	_hn = int(hd.get("n", 2))
	var lo := float(hd.get("lo", 0.0))
	var hi := float(hd.get("hi", 1.0))
	_heights.resize(_hn * _hn)
	var img := Data.image("maps/%s.height.pngb" % map_id)
	if img == null:
		_heights.fill(0.0)
		return
	img.convert(Image.FORMAT_RGB8)
	var bytes := img.get_data()
	for k in _hn * _hn:
		var q := (bytes[k * 3] << 8) | bytes[k * 3 + 1]
		_heights[k] = lo + (hi - lo) * q / 65535.0

## Thalassia's city stands on one level deck: lift the bumpy seabed under its big dome to the dome's highest point, so the
## ground, buildings, labels and Street View all stand on the deck the city is built on (thalassia_city.gd)
func _flatten_city_dome() -> void:
	for r in m.get("rings", []):
		if r[3] != "dome" or float(r[2]) < 40.0:
			continue
		var c := _loc(r[0], r[1])
		var rad := float(r[2]) + 2.0
		var top := -INF
		var cells: Array[int] = []
		for j in _hn:
			for i in _hn:
				var lx := (float(i) / (_hn - 1) - 0.5) * _span
				var lz := (float(j) / (_hn - 1) - 0.5) * _span
				if Vector2(lx, lz).distance_to(c) <= rad:
					cells.append(j * _hn + i)
					top = maxf(top, _heights[j * _hn + i])
		for k in cells:
			_heights[k] = top + 0.6

## Thalassia's seven lands carved into the seabed round the dome (scripts/world/seabed.gd): the Coralreef Range, the
## Abyssal Trench, Kelpwood Valley, Leviathan Basin, Crystal Caverns, the Sunken Ruins' terraces. The dome's own ground
## stays as `_flatten_city_dome` made it.
var sea_dome := Vector2.ZERO   # Thalassia's dome: centre in local metres, radius
var sea_dome_r := 0.0
func _shape_seabed() -> void:
	var Seabed := preload("res://scripts/world/seabed.gd")
	for r in m.get("rings", []):
		if r[3] == "dome" and float(r[2]) > sea_dome_r:
			sea_dome = _loc(r[0], r[1])
			sea_dome_r = float(r[2])
	if sea_dome_r <= 0.0:
		return
	for j in _hn:
		for i in _hn:
			var rel := Vector2((float(i) / (_hn - 1) - 0.5) * _span, (float(j) / (_hn - 1) - 0.5) * _span) - sea_dome
			_heights[j * _hn + i] = Seabed.shape(rel, _heights[j * _hn + i], sea_dome_r)

## ground height at a local point (metres from the region's centre), bilinear on the grid
func _h(lx: float, lz: float) -> float:
	var fx := clampf((lx / _span + 0.5) * (_hn - 1), 0.0, _hn - 1.001)
	var fz := clampf((lz / _span + 0.5) * (_hn - 1), 0.0, _hn - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := _heights[j * _hn + i]
	var b := _heights[j * _hn + i + 1]
	var c := _heights[(j + 1) * _hn + i]
	var d := _heights[(j + 1) * _hn + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

func _loc(x: float, z: float) -> Vector2:
	return Vector2(x - _ox, z - _oz)

## Neon City and Nexus keep a day-night cycle (owner, Dec 5: daylight like the South Beach and Long Beach pictures,
## the neon at night): "day" 7–16, "golden" 16–18, "dusk" 18–20 and 6–7, "night" the rest, by the device's clock when the land loads.
## city_hour (or CITY_HOUR in the environment) pins the hour; headless (the tests) keeps the night the tests were made for.
static var city_hour := -1
static func city_phase() -> String:
	var h := city_hour
	if h < 0 and OS.get_environment("CITY_HOUR") != "":
		h = int(OS.get_environment("CITY_HOUR"))
	if h < 0:
		if DisplayServer.get_name() == "headless":
			return "night"
		h = int(Time.get_datetime_dict_from_system().hour)
	if h >= 7 and h < 16:
		return "day"
	if h >= 16 and h < 18:
		return "golden"      # the late-afternoon hour (owner, Dec 6: "work on lighting"; the South Beach picture's light)
	if (h >= 18 and h < 20) or h == 6:
		return "dusk"
	return "night"

func _style_for(id: String) -> Dictionary:
	# the owner's target frames: gritty daylight in the wilds (cracked planet overhead), the cities at night with wet streets
	var s := {"top": "#4a77a6", "hor": "#c2ccd2", "fog": "#aab4ba", "fog_d": 0.0011, "sun": 1.25, "sun_col": "#fff1dc", "sun_el": 38.0,
		"amb": 0.55, "night": 0.0, "neon": 0.0, "wet": 0.0, "sat": 0.86, "planet": true, "under": false}
	match id:
		"neon-city" when city_phase() == "day":
			# South Beach by day (owner, Dec 5: "Day-night cycle" — "make neon city like South beach Miami"): warm late-
			# afternoon sun low enough for long crisp shadows on the sand and the pastel fronts, a deep blue sky going
			# peach at the horizon, a little warm haze
			s.merge({"top": "#2f78d0", "hor": "#ffd6a6", "fog": "#f0d2b2", "fog_d": 0.0008, "sun": 1.3, "sun_col": "#ffd7a0", "sun_el": 30.0,
				"amb": 0.8, "amb_col": "#c8a88c", "night": 0.0, "neon": 0.2, "wet": 0.0, "sat": 1.12, "exp": 1.0, "planet": false}, true)
		"nexus" when city_phase() == "day":
			# GTA V's California by day (owner, Dec 5): bright high sun, a pale blue sky into a white marine haze that softens
			# the distance (Long Beach), warm light on the stucco
			s.merge({"top": "#4f8fd2", "hor": "#dfe8ec", "fog": "#cdd8de", "fog_d": 0.0013, "sun": 1.25, "sun_col": "#fff0d6", "sun_el": 54.0,
				"amb": 0.78, "amb_col": "#a2b6c8", "night": 0.0, "neon": 0.0, "wet": 0.0, "sat": 1.0, "exp": 1.0, "planet": false}, true)
		"neon-city", "nexus" when city_phase() == "golden":
			# the golden hour (owner, Dec 6 "work on lighting"): the sun low in the west, warm amber light raking the fronts
			# and long shadows across the streets, a peach horizon under a clear blue, a warm bounce in the shade (not blue)
			s.merge({"top": "#3a72c2", "hor": "#ffc890", "fog": "#e8b88c", "fog_d": 0.0009, "sun": 1.35, "sun_col": "#ffbe78", "sun_el": 14.0, "sun_az": 250.0,
				"amb": 0.7, "amb_col": "#a88a78", "night": 0.0, "neon": 0.15, "wet": 0.0, "sat": 1.12, "exp": 1.0, "planet": false}, true)
		"neon-city", "nexus" when city_phase() == "dusk":
			# the evening between: the sun down on the sea, an orange horizon under violet, the neon and windows coming on
			s.merge({"top": "#1d1a4a", "hor": "#ff8a52", "fog": "#6a4a5e", "fog_d": 0.0014, "sun": 1.0, "sun_col": "#ff9a5c", "sun_el": 7.0,
				"amb": 0.6, "amb_col": "#6a5272", "night": 0.4, "neon": 0.8, "wet": 0.2, "sat": 1.08, "exp": 1.0, "planet": false, "sky": "sunset",
				"sky_set": {"cover": 0.35, "cloud_dark": Color("#3a2440"), "cloud_lit": Color("#ffa060"), "streak": 0.6}}, true)
		"neon-city":
			# the owner's Neon boards (Nov 15, NFS night): the moonlit navy sky over a magenta horizon glow, navy light on
			# the walls (not a violet wash), warm windows and sodium streets with the neon as the accent (Nov 18 pass)
			s.merge({"top": "#07061a", "hor": "#3b1356", "fog": "#1c1638", "fog_d": 0.0022, "sun": 0.18, "sun_col": "#b4bce6", "sun_el": 34.0, "amb": 0.45, "amb_col": "#343a62", "night": 1.0, "neon": 1.0, "wet": 1.0, "sat": 1.1, "moon_sky": true, "exp": 1.3}, true)
		"nexus":
			# still night, but moonlit enough to read the island, parks and streets (it was near-black outside the towers)
			s.merge({"top": "#0d1a30", "hor": "#3a5278", "fog": "#24324a", "fog_d": 0.0016, "sun": 0.28, "sun_col": "#a9bfff", "sun_el": 34.0, "amb": 0.6, "night": 1.0, "neon": 0.55, "wet": 0.9, "sat": 1.0}, true)
		"ember":
			# the owner's "STORM - EMBER PEAKS" photo (docs/reference/world-photos/storm-ember.jpg, volcano.jpg): a night
			# storm over black basalt — slate-blue cloud, cold light from the storm, the lava the only warm thing in the land
			# (it was an orange noon haze, every surface the same rust, the crater blown out to white)
			# Nov 22, the owner's Ember Peaks / Obsidian Reach boards: a burning dusk — a dark violet zenith over a red-orange
			# horizon under heavy cloud lit from below, the sun down behind the peaks, black rock and the lava the brightest thing
			# (first render: one red wash over everything — a darker violet zenith, a grey-brown haze, more contrast)
			# (Jan 2, against the "EMBER PEAKS" profile: the land was near black away from the lava - the board's whole
			# scene is lit from below by the fire, so a warm ambient off the glow and the sun a little higher)
			s.merge({"top": "#1a0e2a", "hor": "#f0642a", "fog": "#4a2a24", "fog_d": 0.0014, "sun": 1.5, "sun_col": "#ff9a58", "sun_el": 20.0, "sun_az": 150.0,
				# the shade's light: #8a5448 at 0.95 left the slopes out of the sun black
				"amb": 1.3, "amb_col": "#d4947c", "night": 0.25, "sat": 1.08, "exp": 1.15, "planet": false, "sky": "sunset",
				"sky_set": {"cover": 0.55, "cloud_dark": Color("#1e0e1c"), "cloud_lit": Color("#ff8a48"), "streak": 0.5},
				"glow": "#ff4a14", "glow_amt": 0.32, "embers": 1.0, "fill": "#e0aa90", "fill_amt": 1.3}, true)
		"frostspire":
			# the owner's "NIGHT / MOON - FROSTSPIRE MOUNTAINS" photos: a big moon over the peaks, deep blue night, the snow
			# lit blue-white, the dark rock showing on the steep faces, the settlements' lights warm in the valleys (it was
			# a white-out: white sky, white fog, white ground, no shape)
			# (first render: the snow blew out to flat white — lower exposure and moon so it keeps its blue shading)
			# Nov 22, the owner's Frostspire / Frostveil boards: polar twilight rather than full night — a deep blue zenith
			# over a lighter horizon, the aurora green across the north, the snow lit blue-white, the Fracture spire glowing
			# Jan 2, owner: "I want each area to match the reference images lighting ..." - the FROSTSPIRE MOUNTAINS board is
			# a bright snow day (blue sky, the aurora still across it, white snow with blue shade, the peaks sunlit), not the
			# moonlit night of the earlier photo
			s.merge({"top": "#2a5cb4", "hor": "#c4dcf2", "fog": "#b0c8e4", "fog_d": 0.0015, "sun": 1.3, "sun_col": "#fff2e0", "sun_el": 26.0, "sun_az": 120.0,
				"amb": 0.6, "amb_col": "#8aa8dc", "sat": 1.1, "exp": 0.8, "planet": false, "sky": "day", "sky_set": {"cover": 0.3, "cloud_scale": 0.8},
				"glow": "#cfe0ff", "glow_amt": 0.2, "aurora": 1.0, "tint": Vector3(0.88, 0.93, 1.0), "fill": "#a8c4f0", "fill_amt": 0.12}, true)
		"swamps":
			# the Shrouded Swamps (owner's world board: bioluminescent wetlands, mangroves, the sunken temple, a High Risk
			# Fracture Zone): a misty green twilight under the moon, standing water through the marsh, glowing fungi and
			# fireflies in the trees (Nov 18 pass; it was a flat grey-green noon over what read as a dry pine forest)
			s.merge({"top": "#0f2024", "hor": "#4a6e5a", "fog": "#34493f", "fog_d": 0.003, "sun": 0.95, "sun_col": "#c4dccf", "sun_el": 26.0, "sun_az": 60.0,
				"amb": 1.0, "amb_col": "#4a6c62", "night": 0.7, "sat": 1.0, "exp": 1.45, "planet": false, "sky": "moon", "glow": "#3f8a6a", "glow_amt": 0.3,
				"bog": 1.0}, true)
		"veridan":
			# the owner's Verdant Forest / Eldergrove boards (Nov 22, docs/reference/regions): a bright clear day, deep blue
			# sky with big white cumulus, the sun high and warm, saturated greens, turquoise water
			# (Jan 2, owner "match the reference images lighting texture detail shadows shader": the greens were lime next to
			# the board's emerald, the light clean and flat - a warmer, lower sun for longer shadows, the waterfall mist in
			# the valley, less green push, and a green bounce in the shade)
			s.merge({"top": "#2f6fc4", "hor": "#d6e4e0", "fog": "#a8c2b6", "fog_d": 0.0021, "sun": 1.45, "sun_col": "#ffe6b8", "sun_el": 33.0, "sun_az": 140.0,
				"amb": 0.6, "amb_col": "#6a8a74", "sat": 1.08, "exp": 0.74, "sky": "day", "sky_set": {"cover": 0.42, "cloud_scale": 0.85},
				"tint": Vector3(0.76, 0.9, 0.64), "fill": "#9cc49a", "fill_amt": 0.14}, true)
		"riverdale":
			s.merge({"top": "#6a879e", "hor": "#c6cdc8", "fog": "#a3ada7", "fog_d": 0.0019, "sun": 0.95, "sun_col": "#fff0d8", "sun_el": 34.0, "amb": 0.6}, true)
		"wastelands":
			# the owner's "SUNSET - THE WASTELANDS" photo: the sun on the horizon, an orange sky under streaked cloud, red
			# earth in long shadows (it was a white noon: the ground bleached to cream, no shadow, no shape)
			# (Jan 2, against THE WASTELANDS board: a dusty late afternoon - the earth a sun-baked tan-brown rather than red,
			# dust hanging in the air down the road, the sun higher so the ruins stand in it)
			s.merge({"top": "#3a5286", "hor": "#f0a468", "fog": "#c89a6a", "fog_d": 0.0022, "sun": 1.6, "sun_col": "#ffb46c", "sun_el": 17.0, "sun_az": 150.0,
				"amb": 0.45, "sat": 1.0, "exp": 0.9, "planet": true, "sky": "sunset", "glow": "#ff8a40", "glow_amt": 0.3, "tint": Vector3(0.92, 0.8, 0.64),
				"fill": "#e0b080", "fill_amt": 0.12}, true)
		"solara":
			# the owner's Solmara boards (Nov 22, docs/reference/regions/solmara-*.jpg): late golden hour — the sun low
			# over the dunes, a blue zenith over gold and coral cloud, orange sand and red rock in long shadow (the Nov 18
			# "DAY - SOLARA" noon read pale next to the boards)
			# (Jan 2, against the newer "SOLARA DESERT" profile: golden sand and tan-ochre rock, not the deep orange the
			# 0.74 green tint and the orange sun gave - the sun a touch higher and yellower, the tint lifted)
			s.merge({"top": "#2d5aa8", "hor": "#ffc882", "fog": "#d8a068", "fog_d": 0.0011, "sun": 1.6, "sun_col": "#ffc47e", "sun_el": 17.0, "sun_az": 150.0,
				"amb": 0.52, "amb_col": "#9a8a80", "exp": 0.8, "sat": 1.08, "sky": "sunset", "sky_set": {"cover": 0.38, "cloud_lit": Color("#ffcf8a"), "cloud_dark": Color("#8a5a6a"), "streak": 0.5},
				"glow": "#ffa850", "glow_amt": 0.28, "tint": Vector3(1.0, 0.85, 0.64)}, true)
		"storm":
			# the board's floating islands under a storm at dusk: a heavy cloud deck, the low sun breaking warm along the
			# horizon, the crystals glowing (Nov 18 pass: the region_sky storm deck with a warm horizon, lightning on)
			s.merge({"top": "#1b1f42", "hor": "#8a6a9e", "fog": "#4e4a72", "fog_d": 0.0022, "sun": 1.1, "sun_col": "#ffb98a", "sun_el": 18.0, "sun_az": 150.0,
				# (Nov 21, Street View: the ground and the trees were black in the shade — more violet ambient, a higher sun)
				"amb": 1.5, "amb_col": "#7a6aa2", "sat": 1.1, "exp": 1.1, "planet": false, "sky": "storm", "glow": "#ff9a5a", "glow_amt": 0.45}, true)
		"crystal-badlands":
			# the owner's "MOONLIGHT - FRACTURE ZONE" photo: a full moon over dark rock spires, deep blue night, the crystals
			# and rift seams glowing cyan and violet (it was a flat pink-orange dusk)
			# Nov 22, the owner's Shattered Expanse boards (this land is the Expanse — airport SHX): a violet storm dusk,
			# heavy cloud lit purple from below, the Fracture spire's light over dark rock
			# (first render: one purple wash — darker grey rock, a deeper haze, the violet left to the light and the crystals)
			s.merge({"top": "#140a30", "hor": "#7a3ab8", "fog": "#1e1630", "fog_d": 0.0013, "sun": 0.9, "sun_col": "#c8a8ff", "sun_el": 18.0, "sun_az": 140.0,
				"amb": 0.45, "amb_col": "#40385e", "night": 0.6, "sat": 1.0, "exp": 1.0, "planet": false, "sky": "storm",
				"sky_set": {"cover": 0.7, "cloud_dark": Color("#140a24"), "cloud_lit": Color("#9a5ad8")}, "glow": "#a040ff", "glow_amt": 0.4,
				"tint": Vector3(0.42, 0.4, 0.48)}, true)
		"old-harrow":
			# the board's town picture: dusk over the roofs, the last sun on the spire, windows coming on (Nov 18: the
			# region_sky sunset deck, streaked cloud lit from below)
			s.merge({"top": "#2a3866", "hor": "#f0a468", "fog": "#a88468", "fog_d": 0.0016, "sun": 1.1, "sun_col": "#ffb27a", "sun_el": 9.0, "sun_az": 150.0,
				"amb": 0.85, "amb_col": "#9a8c8a", "night": 0.4, "sat": 1.05, "exp": 1.0, "sky": "sunset", "glow": "#ff8a44", "glow_amt": 0.3}, true)   # Nov 22: dusk fill, the shaded streets were near black
		"goldenreach":
			# the owner's flower-field photo: late-afternoon gold, the sun low and warm behind haze, a blue sky with cloud
			s.merge({"top": "#3f7cc8", "hor": "#f2d9ae", "fog": "#d8c49e", "fog_d": 0.0012, "sun": 1.4, "sun_col": "#ffd49a", "sun_el": 20.0, "sun_az": 150.0,
				"amb": 0.45, "sat": 1.15, "exp": 0.56, "sky": "day", "glow": "#ffc070", "glow_amt": 0.25,
				"tint": Vector3(0.88, 0.9, 0.7)}, true)
		"azure-isles":
			# the owner's "OCEAN" photo: a deep blue sky with white cloud, a bright sun, turquoise water
			s.merge({"top": "#1d68cc", "hor": "#bfe2f4", "fog": "#a8d8ea", "fog_d": 0.0006, "sun": 1.45, "sun_col": "#fff6e2", "sun_el": 48.0, "sun_az": 150.0,
				"amb": 0.6, "sat": 1.1, "exp": 0.76, "sky": "day", "hdri_amt": 0.5,
				"tint": Vector3(0.96, 0.9, 0.78), "fill": "#bfe6d0", "fill_amt": 0.12}, true)   # Jan 2: the AZURE ISLES board is bright tropical sun; at 0.6 the grass went near black   # the beaches blew out to white (Nov 18); Dec 6: the owner's cove
				# picture 15 — the painted bright blue carries the sky, the photographed cloud only half over it (the full
				# panorama read as a dark storm top)
		"frostveil":
			# a low polar sun across the ice under thin high cloud, blue shadows (it read as white haze)
			# (region-vs-reference pass, Jan 2: at exposure 0.48 and an 11° sun the land rendered as a moonlit night — the
			# Frostveil board is a bright snow day under an aurora; the sun up to 22°, the exposure near the other lands')
			s.merge({"top": "#3a64a0", "hor": "#d8e6f2", "fog": "#b8cade", "fog_d": 0.0016, "sun": 1.15, "sun_col": "#ffe8d4", "sun_el": 22.0, "sun_az": 150.0,
				"amb": 0.55, "exp": 0.78, "sat": 1.1, "sky": "day", "sky_set": {"cover": 0.22, "cloud_scale": 0.7}, "glow": "#ffd2b0", "glow_amt": 0.2,
				"tint": Vector3(0.84, 0.9, 1.0), "fill": "#a8c4f0", "fill_amt": 0.12}, true)
		"eldergrove":
			# the 12-airport board's Eldergrove (Nov 22): an old forest in late-afternoon light — sun shafts low through
			# the canopy, a green-gold haze down the valley, the falls' spray catching the light
			# (Jan 2, against the Eldergrove key art in clear weather: the valley haze a little thinner and greener, the
			# meadow's lime pulled back toward the art's deep, mossy greens)
			# (Jan 2 13:48, the look pass after the owner's lush fantasy clip — the key art's bright, soft light: a lighter
			# sky into a warm pale horizon, more golden valley haze, the shade lifted (it read as a dim evening), more bloom)
			s.merge({"top": "#4f88c4", "hor": "#ece6c8", "fog": "#bcc6a0", "fog_d": 0.0029, "sun": 1.42, "sun_col": "#ffdca4", "sun_el": 26.0, "sun_az": 140.0,
				"amb": 0.72, "amb_col": "#6f8a62", "sat": 1.06, "exp": 0.95, "sky": "day", "glow": "#ffd08a", "glow_amt": 0.32,
				"tint": Vector3(0.74, 0.84, 0.6), "fill": "#b4cc98", "fill_amt": 0.2}, true)
		"skyhaven":
			# the board's Skyhaven: bright high air over the Sea of Gales, cloud below the pinnacles' tops, a clean sun
			s.merge({"top": "#2f6fc6", "hor": "#d6e8f6", "fog": "#c4d8ea", "fog_d": 0.0013, "sun": 1.35, "sun_col": "#fff4e0", "sun_el": 36.0, "sun_az": 140.0,
				"amb": 0.55, "sat": 1.08, "exp": 0.66, "sky": "day", "sky_set": {"cover": 0.45, "cloud_scale": 0.9}}, true)
		"aurora-gate":
			# the board's Aurora Gate: a clear polar night, the aurora green over the snow, the town's windows warm, the
			# frozen lake catching the sky
			s.merge({"top": "#03101e", "hor": "#16486a", "fog": "#122a40", "fog_d": 0.0014, "sun": 0.7, "sun_col": "#a8e0d0", "sun_el": 22.0, "sun_az": 150.0,
				"amb": 0.42, "amb_col": "#2f5a6a", "night": 0.8, "sat": 1.1, "exp": 1.15, "planet": false, "sky": "moon", "glow": "#2fd89a", "glow_amt": 0.35,
				"tint": Vector3(0.78, 0.86, 0.95), "aurora": 1.0}, true)
		"horizon-gate":
			# the board's Horizon Gate: the sun on the horizon behind the mesas, red rock in long shadows, a violet zenith
			s.merge({"top": "#3a2f78", "hor": "#ff9a52", "fog": "#c27a52", "fog_d": 0.0013, "sun": 1.75, "sun_col": "#ffa058", "sun_el": 7.0, "sun_az": 160.0,
				"amb": 0.45, "sat": 0.98, "exp": 0.92, "planet": true, "sky": "sunset", "glow": "#ff8838", "glow_amt": 0.3, "tint": Vector3(0.95, 0.8, 0.66)}, true)
		"shattered-reefs":
			# the owner's "OCEAN" photo, as Azure Isles
			s.merge({"top": "#2370c8", "hor": "#cfe6f0", "fog": "#b6d6e4", "fog_d": 0.0007, "sun": 1.4, "sun_col": "#fff6e4", "sun_el": 45.0, "sun_az": 150.0,
				"amb": 0.5, "sat": 1.12, "exp": 0.6, "sky": "day"}, true)   # Nov 21: the ground washed out at street level
		"thalassia":
			# the city inside the dome carries its own lights: a dimmer, bluer deep so they read (it was blown out to white)
			s.merge({"fog": "#063f6c", "fog_d": 0.018, "sun": 0.45, "sun_col": "#a8e6ff", "sun_el": 70.0, "amb": 0.34, "amb_col": "#2a78a0", "planet": false, "under": true, "night": 0.6, "exp": 0.66, "tint": Vector3(1.15, 1.2, 1.25),
				"glow": "#4ad8ff", "glow_amt": 0.4}, true)   # Jan 2, the THALASSIA board: a deep blue sea round a city that glows, not a bright teal hall
	# the owner's env presets by biome (Dec 5): warm gold for Miami, soft marine haze for Long Beach, crisp tropical light
	# for the Caribbean — by day (the night keeps its moon)
	var bp := Switcher.for_land(id)
	if not bp.is_empty() and float(s.get("night", 0.0)) < 0.5:
		if String(bp.sun_col) != "":
			s.sun_col = bp.sun_col
		s.fog_d = float(s.get("fog_d", 0.0011)) + float(bp.haze)
	return s

func _build_env() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	if _style.under:
		_env.background_mode = Environment.BG_SKY
		_env.sky = preload("res://scripts/vfx/sea_sky.gd").sky(Color("#52d2e6"), Color(_style.fog), Color("#020f22"))
	else:
		_env.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		if _style.get("moon_sky", false):
			# the street's night sky (night_fx.gd): navy overhead, the city's glow on the horizon, clouds, the moon
			sky.sky_material = preload("res://scripts/city/night_fx.gd").sky()
			sky.radiance_size = Sky.RADIANCE_SIZE_64
			_env.sky = sky
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color(_style.top)
		sm.sky_horizon_color = Color(_style.hor)
		sm.ground_horizon_color = Color(_style.hor).darkened(0.2)
		sm.ground_bottom_color = Color(_style.fog).darkened(0.5)
		sm.sun_angle_max = 8.0
		if _style.has("sky"):
			# the owner's world photos: a cloud deck, the sun's or the moon's disc, a glow on the horizon (region_sky.gd)
			var to_light := Basis.from_euler(Vector3(deg_to_rad(-float(_style.sun_el)), deg_to_rad(-float(_style.get("sun_az", 35.0))), 0.0)).z
			sky.sky_material = preload("res://scripts/region_sky.gd").make(String(_style.sky), _style, to_light)
			sky.radiance_size = Sky.RADIANCE_SIZE_64
			_env.sky = sky
		elif not _style.get("moon_sky", false):
			sky.sky_material = sm
			_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if not _style.under else Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(_style.fog)
	_env.ambient_light_energy = _style.amb + _style.night * 0.5
	# a style that names its ambient colour gets it by day too (the Storm Islands' dark cloud deck lit nothing: black shade)
	if _style.night > 0.5 or _style.has("amb_col"):
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(_style.get("amb_col", Color(_style.hor).lightened(0.25)))
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = float(_style.get("exp", 0.85 if _style.night < 0.5 else 1.15))
	_env.fog_enabled = true
	_env.fog_light_color = Color(_style.fog)
	_env.fog_density = _style.fog_d * 0.4
	_env.fog_sky_affect = 0.0 if _style.under else 0.15
	_env.fog_aerial_perspective = 0.4
	_env.glow_enabled = true
	_env.glow_intensity = 0.45 + _style.neon * 0.25
	_env.glow_bloom = 0.05 + _style.night * 0.1
	_env.adjustment_enabled = true
	_env.adjustment_saturation = _style.sat
	_env.adjustment_contrast = 1.08
	we.environment = _env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(_style.sun_col)
	sun.light_energy = _style.sun
	sun.rotation_degrees = Vector3(-float(_style.sun_el), -float(_style.get("sun_az", 35.0)), 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 320.0
	Phone.fit_sun(sun, 160.0)
	_world.add_child(sun)
	if _style.planet:
		_build_planet_in_sky()

## the giant cracked planet in the sky (the owner's wilds frame): the globe's painting on a far sphere, cracks glowing
func _build_planet_in_sky() -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1500.0
	s.height = 3000.0
	s.radial_segments = 48
	s.rings = 24
	mi.mesh = s
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform float night = 0.0;
float hash2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p), s = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), s.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), s.x), s.y); }
void fragment() {
	vec3 c = texture(albedo, UV).rgb * mix(0.85, 0.6, night);
	float n = abs(vnoise(UV * vec2(18.0, 9.0)) * 2.0 - 1.0) + abs(vnoise(UV * vec2(44.0, 22.0)) * 2.0 - 1.0) * 0.5;
	float crack = 1.0 - smoothstep(0.0, 0.06, n);
	c = mix(c, vec3(1.0, 0.55, 0.25) * 2.0, crack * 0.9);
	ALBEDO = c;
	ALPHA = 1.0;
}"""
	mat.shader = sh
	mat.set_shader_parameter("albedo", Data.texture("veyra.jpgb", true))
	mat.set_shader_parameter("night", _style.night)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(-5200.0, 3800.0, -7600.0)
	mi.rotation_degrees = Vector3(18, 40, -12)
	_world.add_child(mi)

## the whole ground as one mesh (a grid that is not a whole number of chunks; the chunked ground is the normal path)
func _ground_mesh() -> ArrayMesh:
	var n := _hn
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	var step := _span / (n - 1)
	for j in n:
		for i in n:
			var k := j * n + i
			verts[k] = Vector3(-_span / 2.0 + i * step, _heights[k], -_span / 2.0 + j * step)
			uvs[k] = Vector2(float(i) / (n - 1), float(j) / (n - 1))
	for j in n:
		for i in n:
			var hl := _heights[j * n + maxi(i - 1, 0)]
			var hr := _heights[j * n + mini(i + 1, n - 1)]
			var hu := _heights[maxi(j - 1, 0) * n + i]
			var hd := _heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * step, hu - hd).normalized()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

func _build_ground() -> void:
	var n := _hn
	var chunked := Chunks.compatible(n)
	var mesh: ArrayMesh = null
	if not chunked:
		mesh = _ground_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain3d.gdshader")
	if Craters.available():
		mat.shader = Craters.ground_variant(mat.shader)   # the round holes the craters cut
	var covers: Array = Data.styles.get("covers", [])
	var pal := PackedVector3Array()
	for cv in covers:
		var rgb: Array = Data.styles.satColor[cv]
		pal.append(Vector3(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0))
	while pal.size() < 32:
		pal.append(Vector3(0.3, 0.3, 0.3))
	mat.set_shader_parameter("pal", pal)
	_ground_mat = mat
	_base_pal = pal.duplicate()
	var b: Dictionary = m.bounds
	mat.set_shader_parameter("bounds", Vector4(b.x0, b.z0, b.span, 0))
	mat.set_shader_parameter("data_tex", Data.texture("maps/%s.data.pngb" % map_id))
	mat.set_shader_parameter("wet", _style.wet)
	mat.set_shader_parameter("bog", float(_style.get("bog", 0.0)))
	mat.set_shader_parameter("embers", float(_style.get("embers", 0.0)))
	mat.set_shader_parameter("tint", _style.get("tint", Vector3.ONE))
	mat.set_shader_parameter("sea", 1.0 if _style.get("under", false) else 0.0)
	if shore_tex:
		var sc := Beaches.sand_colour(map_id)
		mat.set_shader_parameter("shore_tex", shore_tex)
		mat.set_shader_parameter("shore_on", 1.0)
		mat.set_shader_parameter("sand_col", Vector3(sc.r, sc.g, sc.b))
		mat.set_shader_parameter("water_y", _water)
	# real ground detail (terrain3d.gdshader `detail`); the lowest phone tier keeps the plain palette
	if ResourceLoader.exists("res://textures/terrain_detail.jpg"):
		mat.set_shader_parameter("detail", load("res://textures/terrain_detail.jpg"))
		mat.set_shader_parameter("detail_mean", PackedVector3Array([Vector3(0.416, 0.352, 0.265), Vector3(0.396, 0.329, 0.201),
			Vector3(0.507, 0.447, 0.357), Vector3(0.385, 0.336, 0.286), Vector3(0.575, 0.503, 0.418), Vector3(0.536, 0.513, 0.468),
			Vector3(0.513, 0.412, 0.316), Vector3(0.579, 0.517, 0.454)]))   # tools/build_terrain_detail.py (Dec 6: 1K layers, rock_face_03 cliffs)
		mat.set_shader_parameter("detail_on", 0.0 if Phone.tier() == "low" else 1.0)
	var bake := TerrainBake.texture(map_id)
	if bake != null and Phone.tier() != "low":
		mat.set_shader_parameter("bake_tex", bake)
		mat.set_shader_parameter("bake_on", 1.0)
	var occ := _contact_occlusion()
	if occ:
		mat.set_shader_parameter("occ_tex", occ)
		mat.set_shader_parameter("occ_amt", 1.0)
	if _style.has("fill"):
		var fc := Color(_style.fill)
		mat.set_shader_parameter("fill_light", Vector3(fc.r, fc.g, fc.b) * float(_style.get("fill_amt", 0.3)))
	var sunmap := _terrain_sun_shadow()
	if sunmap:
		mat.set_shader_parameter("sun_tex", sunmap)
		mat.set_shader_parameter("sun_n", float(sunmap.get_width()))
		mat.set_shader_parameter("sun_on", 1.0)
	for pair in [["i_forest", "forest"], ["i_dense", "denseForest"], ["i_marsh", "marsh"], ["i_meadow", "meadow"], ["i_grass", "grass"], ["i_scrub", "scrub"],
			["i_desert", "desert"], ["i_dunes", "dunes"], ["i_sandstone", "sandstone"], ["i_wash", "wash"], ["i_lava", "lava"], ["i_magma", "magma"],
			["i_urban", "urban"], ["i_paved", "paved"], ["i_town", "town"], ["i_snow", "snow"], ["i_ice", "ice"], ["i_crystal", "crystal"], ["i_rift", "rift"],
			["i_ash", "ash"], ["i_basalt", "basalt"], ["i_dirt", "dirt"], ["i_crop", "crop"]]:
		mat.set_shader_parameter(pair[0], covers.find(pair[1]))
	_craters = null
	if Craters.available():
		_craters = Craters.new()
		_craters.name = "Craters"
		_world.add_child(_craters)
		_craters.setup(self, mat, _cam, _span)
	_t3d = null
	if T3DGround.available():
		# Terrain3D clipmap ground with our own look (t3d_ground.gd); the chunks / single mesh are the fallback
		var tg := T3DGround.new()
		tg.name = "GroundT3D"
		_world.add_child(tg)
		if tg.setup(_heights, n, _span, mat, _cam):
			_t3d = tg
		else:
			tg.queue_free()
	if _t3d:
		pass
	elif chunked:
		# chunked level-of-detail ground (scripts/world/terrain_chunks.gd): full detail near the camera, coarser out to the horizon
		var ch := Chunks.new()
		ch.name = "GroundChunks"
		_world.add_child(ch)
		ch.setup(_heights, n, _span, mat)
		_chunks = ch
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		# the ground is lit by its own slope; drawing its 131k triangles into every shadow cascade too cost more than the rest
		# of the region together. It still receives the shadows of trees and buildings.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(mi)
	# a skirt of land / sea floor beyond the map so the horizon never shows an edge
	var skirt := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	# open sea (the Storm Islands are seen from low down) runs much further so its edge sinks into the haze
	var sea := 40.0 if not m.get("floating", []).is_empty() else 24.0   # 24 spans: the Skyways airspace (3.6 spans out) never sees the edge
	pm.size = Vector2.ONE * maxf(_span * sea, 40000.0)   # at least 40 km: it travels with Skyways aircraft
	skirt.mesh = pm
	skirt.position = Vector3(0, _water - 18.0, 0)
	var sk := StandardMaterial3D.new()
	sk.albedo_color = Color(_style.fog).darkened(0.55)
	skirt.material_override = sk
	_world.add_child(skirt)
	_skirt = skirt

func _build_water() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	# open sea (the Storm Islands are seen from low down) runs much further so its edge sinks into the haze
	var sea := 40.0 if not m.get("floating", []).is_empty() else 24.0   # 24 spans: the Skyways airspace (3.6 spans out) never sees the edge
	pm.size = Vector2.ONE * maxf(_span * sea, 40000.0)   # at least 40 km: it travels with Skyways aircraft
	pm.subdivide_width = 4
	pm.subdivide_depth = 4
	mi.mesh = pm
	mi.position = Vector3(0, _water, 0)
	# the owner's ocean & shoreline foam shader (Dec 6: "i gave you code … use it"), his colours or his land preset
	var night: bool = float(_style.night) > 0.5
	var mat := CoastWater.material(map_id, night)
	if map_id == "frostveil":
		CoastWater.colours(mat, Color(0.12, 0.3, 0.38), Color(0.02, 0.08, 0.14), night)
	elif map_id == "swamps":
		CoastWater.colours(mat, Color(0.16, 0.2, 0.12), Color(0.04, 0.06, 0.04), night)
		mat.set_shader_parameter("wave_height", 0.04)
	elif Switcher.for_land(map_id).is_empty() and not (Beaches.kind(map_id) != "none" and shore_n > 0):
		# a land with no beach (lakes, rivers, the cold coasts): a darker, less tropical water than his turquoise
		CoastWater.colours(mat, Color(0.1, 0.36, 0.42), Color(0.03, 0.12, 0.2), night)
	elif Switcher.for_land(map_id).is_empty():
		CoastWater.colours(mat, Beaches.shallow(map_id, false), CoastWater.DEEP, night)
	# the ground's sand, wet band and tint from his presets (the switcher; the water already has his colours)
	Switcher.apply(map_id, null, _ground_mat, night)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(mi)
	_sea = mi
	# true reflections on the water on a computer's graphics card (planar_reflection.gd; owner, Dec 25)
	var PR := preload("res://scripts/vfx/planar_reflection.gd")
	if PR.supported():
		var refl := PR.new()
		_world.add_child(refl)
		refl.setup(mi.global_position, Vector3.UP)
		refl.add_material(mat)
		refl.add_surface(mi)

## the footprints a real building model stands on (_city_building): sized to fit inside the footprint, so often shorter
## than the map's height — the passes that put roofs, penthouses, parapets, fins and doors on the map's box at the map's
## height skip them, or those hang in the air over the model (owner, Jan 1: "some roofs don't even touch the buildings")
var _modeled := {}
static func _bd_key(bd: Array) -> String:
	return "%.2f,%.2f" % [float(bd[0]), float(bd[1])]
func _is_modeled(bd: Array) -> bool:
	return _modeled.has(_bd_key(bd))

func _build_buildings() -> void:
	_modeled.clear()
	if m.buildings.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for bd in m.buildings:
		var p := _loc(bd[0], bd[1])
		var hx: float = bd[2]
		var hz: float = bd[3]
		var yaw: float = bd[4]
		var use: String = bd[5]
		var hgt := _bh(bd)
		if _city_building(p, hx, hz, yaw, use, hgt):
			_modeled[_bd_key(bd)] = true
			continue   # a real building stands on the footprint (the realistic modern city, Nov 29)
		var c := cos(yaw)
		var s := sin(yaw)
		var corners: Array[Vector2] = []
		for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = uv.x * hx
			var lz: float = uv.y * hz
			corners.append(Vector2(p.x + lx * c + lz * s, p.y - lx * s + lz * c))
		var base := INF
		for q in corners:
			base = minf(base, _h(q.x, q.y))
		base -= 0.6
		var top := maxf(base + 3.0, _h(p.x, p.y) + hgt)
		var wall := Color(WALL.get(use, "#8a8f96"))
		if _style.night > 0.5:
			wall = wall.darkened(0.35)
		var seed := fposmod(float(k) * 0.6180339, 1.0)
		k += 1
		# Pass 16: preserve footprint and height but introduce upper-floor setbacks.
		# Short buildings retain their original one-piece shape.
		var tiers: int = 1
		if hgt >= 75.0 and minf(hx, hz) >= 4.0:
			tiers = 3 if hgt >= 115.0 else 2
		var levels: Array[float] = [base]
		for tier_i in range(1, tiers + 1):
			levels.append(lerpf(base, top, float(tier_i) / float(tiers)))
		var last_corners: Array[Vector2] = corners
		for tier_i in range(tiers):
			var scale_factor := 1.0 - float(tier_i) * 0.115
			var tier_corners: Array[Vector2] = []
			for corner in corners:
				tier_corners.append(p + (corner - p) * scale_factor)
			for f in 4:
				var a: Vector2 = tier_corners[f]
				var b2: Vector2 = tier_corners[(f + 1) % 4]
				var L := a.distance_to(b2)
				var lo := levels[tier_i]
				var hi := levels[tier_i + 1]
				var quad := [Vector3(a.x, lo, a.y), Vector3(b2.x, lo, b2.y), Vector3(b2.x, hi, b2.y), Vector3(a.x, hi, a.y)]
				var uvq := [Vector2(0, lo - base), Vector2(L, lo - base), Vector2(L, hi - base), Vector2(0, hi - base)]
				var mid := (a + b2) / 2.0 - p
				var out := Vector3(mid.x, 0, mid.y).normalized()
				for t in [[0, 1, 2], [0, 2, 3]]:
					_tri(st, [quad[t[0]], quad[t[1]], quad[t[2]]], [uvq[t[0]], uvq[t[1]], uvq[t[2]]], out, Color(wall, 0.0), seed)
			# Close the visible ledge between successive tiers.
			if tier_i > 0:
				for f in 4:
					var prev_a: Vector2 = last_corners[f]
					var prev_b: Vector2 = last_corners[(f + 1) % 4]
					var curr_a: Vector2 = tier_corners[f]
					var curr_b: Vector2 = tier_corners[(f + 1) % 4]
					var ledge_y := levels[tier_i]
					var ledge := [Vector3(prev_a.x, ledge_y, prev_a.y), Vector3(prev_b.x, ledge_y, prev_b.y), Vector3(curr_b.x, ledge_y, curr_b.y), Vector3(curr_a.x, ledge_y, curr_a.y)]
					for t in [[0, 1, 2], [0, 2, 3]]:
						_tri(st, [ledge[t[0]], ledge[t[1]], ledge[t[2]]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP, Color(wall.darkened(0.16), 1.0), seed)
			last_corners = tier_corners
		if _pitched(use, hgt, hx, hz):
			_gable(st, last_corners, top, hx, hz, wall, seed)
		else:
			var roof := [Vector3(last_corners[0].x, top, last_corners[0].y), Vector3(last_corners[1].x, top, last_corners[1].y), Vector3(last_corners[2].x, top, last_corners[2].y), Vector3(last_corners[3].x, top, last_corners[3].y)]
			for t in [[0, 1, 2], [0, 2, 3]]:
				_tri(st, [roof[t[0]], roof[t[1]], roof[t[2]]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP, Color(wall.darkened(0.1), 1.0), seed)
		if tiers == 1 and hgt < 40.0 and use != "dome":
			_dress_building(st, p, yaw, hx, hz, base, top, use, wall, seed, _pitched(use, hgt, hx, hz))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/building3d.gdshader")
	mat.set_shader_parameter("night", _style.night)
	mat.set_shader_parameter("neon", _style.neon)
	# facade styles drawn in the shader (Nov 22, no new models): a half-timbered town, scrap-built outposts
	mat.set_shader_parameter("town", 1.0 if map_id in TOWN_MAPS else 0.0)
	mat.set_shader_parameter("rust", 1.0 if map_id in ["wastelands", "ember"] else 0.0)
	# real wall surfaces (building3d.gdshader `surf`); the lowest phone tier keeps the plain facades
	if ResourceLoader.exists("res://textures/building_detail.jpg"):
		mat.set_shader_parameter("surf", load("res://textures/building_detail.jpg"))
		mat.set_shader_parameter("surf_mean", PackedVector3Array([Vector3(0.553, 0.522, 0.44), Vector3(0.734, 0.684, 0.606),
			Vector3(0.416, 0.327, 0.295), Vector3(0.553, 0.542, 0.531), Vector3(0.467, 0.432, 0.33), Vector3(0.379, 0.361, 0.294),
			Vector3(0.382, 0.464, 0.293), Vector3(0.536, 0.513, 0.468)]))
		mat.set_shader_parameter("surf_on", 0.0 if Phone.tier() == "low" else 1.0)
	mi.material_override = mat
	_world.add_child(mi)
	# Neon City's signs: strips of colour along the rooflines of the taller towers
	if _style.neon > 0.5:
		var sst := SurfaceTool.new()
		sst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cols := [Color(0.2, 0.9, 1.0), Color(1.0, 0.18, 0.66), Color(0.7, 0.4, 1.0), Color(1.0, 0.8, 0.3)]
		var i := 0
		for bd in m.buildings:
			if _bh(bd) < 40.0 or _city_eligible(float(bd[2]), float(bd[3]), String(bd[5]), _bh(bd)):
				continue   # (a real building there wears its own facade)
			var p := _loc(bd[0], bd[1])
			var top := _h(p.x, p.y) + _bh(bd)
			var y := top - 6.0 - (i % 3) * 9.0
			var col: Color = cols[i % cols.size()]
			i += 1
			var hx: float = float(bd[2]) + 0.05
			var hz: float = float(bd[3]) + 0.05
			for f in 4:
				var a := Vector2(-hx, -hz) if f == 0 else (Vector2(hx, -hz) if f == 1 else (Vector2(hx, hz) if f == 2 else Vector2(-hx, hz)))
				var b2 := Vector2(hx, -hz) if f == 0 else (Vector2(hx, hz) if f == 1 else (Vector2(-hx, hz) if f == 2 else Vector2(-hx, -hz)))
				var q := [Vector3(p.x + a.x, y, p.y + a.y), Vector3(p.x + b2.x, y, p.y + b2.y), Vector3(p.x + b2.x, y + 1.2, p.y + b2.y), Vector3(p.x + a.x, y + 1.2, p.y + a.y)]
				for t in [[0, 2, 1], [0, 3, 2], [0, 1, 2], [0, 2, 3]]:
					for vi in t:
						sst.set_color(col)
						sst.add_vertex(q[vi])
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.vertex_color_use_as_albedo = true
		smat.emission_enabled = true
		smat.emission_energy_multiplier = 3.0
		var smi := MeshInstance3D.new()
		smi.mesh = sst.commit()
		smi.material_override = smat
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(smi)

## the low buildings' trim (region pass, Nov 18: Riverdale and the swamp boardwalks were bare boxes): a darker plinth
## round the foot, a cornice under a flat roof, a chimney on most pitched houses, and a front door on the long side
## with an awning over shops. Plain-coloured (alpha 1: the shader draws no windows on them), in the one merged mesh.
func _dress_building(st: SurfaceTool, p: Vector2, yaw: float, hx: float, hz: float, base: float, top: float, use: String, wall: Color, seed: float, pitched: bool) -> void:
	var ground := base + 0.6
	_detail_box(st, p, yaw, Vector2.ZERO, hx + 0.12, hz + 0.12, base, ground + 0.7, wall.darkened(0.38), seed)
	if not pitched:
		_detail_box(st, p, yaw, Vector2.ZERO, hx + 0.32, hz + 0.32, top - 0.5, top + 0.06, wall.lightened(0.12), seed)
	elif (use == "house" or use == "apartment") and seed > 0.3:
		var cx := (hx if hx >= hz else 0.0) * 0.55 * (1.0 if seed > 0.6 else -1.0)
		var cz := (hz if hz > hx else 0.0) * 0.55 * (1.0 if seed > 0.6 else -1.0)
		_detail_box(st, p, yaw, Vector2(cx, cz), 0.3, 0.3, top - 0.5, top + minf(hx, hz) * 0.5 + 0.9, Color("#6a4434"), seed)
	# the door on the long side's middle (local -z when the x side is longer)
	var along_x := hx >= hz
	var face := Vector2(0.0, -hz) if along_x else Vector2(-hx, 0.0)
	var dhalf := Vector2(0.6, 0.06) if along_x else Vector2(0.06, 0.6)
	_detail_box(st, p, yaw, face, dhalf.x, dhalf.y, ground, ground + 2.3, Color("#2a211b"), seed)
	if use == "store" or use == "entertainment" or use == "mall":
		const AWN := [Color("#7a2e2a"), Color("#2e4a6a"), Color("#3f5a34"), Color("#8a6a2a")]
		var out := face + (Vector2(0.0, -0.7) if along_x else Vector2(-0.7, 0.0))
		var ahalf := Vector2(minf(hx * 0.7, 3.5), 0.7) if along_x else Vector2(0.7, minf(hz * 0.7, 3.5))
		_detail_box(st, p, yaw, out, ahalf.x, ahalf.y, ground + 2.6, ground + 2.85, AWN[int(seed * 31.0) % AWN.size()], seed)

## a box of trim at a building's local offset (rotated with it), five faces (no floor)
func _detail_box(st: SurfaceTool, p: Vector2, yaw: float, off: Vector2, hx: float, hz: float, y0: float, y1: float, col: Color, seed: float) -> void:
	var c := cos(yaw)
	var s := sin(yaw)
	var pts: Array[Vector2] = []
	for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var lx: float = off.x + uv.x * hx
		var lz: float = off.y + uv.y * hz
		pts.append(Vector2(p.x + lx * c + lz * s, p.y - lx * s + lz * c))
	var ctr := (pts[0] + pts[2]) * 0.5
	var z := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for f in 4:
		var a: Vector2 = pts[f]
		var b: Vector2 = pts[(f + 1) % 4]
		var q := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		var mid := (a + b) * 0.5 - ctr
		var n := Vector3(mid.x, 0.0, mid.y).normalized()
		_tri(st, [q[0], q[1], q[2]], z, n, Color(col, 1.0), seed)
		_tri(st, [q[0], q[2], q[3]], z, n, Color(col, 1.0), seed)
	var t := [Vector3(pts[0].x, y1, pts[0].y), Vector3(pts[1].x, y1, pts[1].y), Vector3(pts[2].x, y1, pts[2].y), Vector3(pts[3].x, y1, pts[3].y)]
	_tri(st, [t[0], t[1], t[2]], z, Vector3.UP, Color(col, 1.0), seed)
	_tri(st, [t[0], t[2], t[3]], z, Vector3.UP, Color(col, 1.0), seed)

## one triangle facing `n` (Godot's front faces wind clockwise as seen from the front), with its normal, colour and uvs
func _tri(st: SurfaceTool, v: Array, uv: Array, n: Vector3, col: Color, seed: float) -> void:
	var order := [0, 1, 2] if (v[1] - v[0]).cross(v[2] - v[0]).dot(n) < 0.0 else [0, 2, 1]
	for i in order:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(uv[i])
		st.set_uv2(Vector2(seed, 0))
		st.add_vertex(v[i])

## a building's height in metres: its real one when the data has it, else from its 0..1 tallness (the city towers)
## the land's working industry (scripts/world/working_machines.gd; owner, Dec 25: "Machines in factorys will continue
## working"): a yard of running machinery — gantry crane, conveyor, press, cooling fans, a smoking stack — beside each of
## the bigger industrial buildings, at most MAX_WORKS, at least 110 m apart; the yard sits off the building's side on dry
## ground
const MAX_WORKS := 5
var works: Array[Node3D] = []
func _build_works() -> void:
	if map_id == "thalassia" or Phone.tier() == "low":
		return
	var cands: Array = []
	for bd in m.buildings:
		if String(bd[5]) == "industrial":
			cands.append(bd)
	cands.sort_custom(func(a, b): return float(a[2]) * float(a[3]) > float(b[2]) * float(b[3]))
	var placed: Array[Vector2] = []
	for bd in cands:
		if works.size() >= MAX_WORKS:
			break
		var p := _loc(bd[0], bd[1])
		var hx: float = bd[2]
		var yaw: float = bd[4]
		var off := Vector2(hx + 14.0, 0.0).rotated(-yaw)
		var at := p + off
		var near := false
		for q in placed:
			if q.distance_to(at) < 110.0:
				near = true
				break
		if near or over_water(at.x, at.y) or over_water(at.x + 12.0, at.y) or over_water(at.x - 12.0, at.y):
			continue
		var w := preload("res://scripts/world/working_machines.gd").new()
		_world.add_child(w)
		w.build(Vector3(at.x, _h(at.x, at.y), at.y), yaw, clampf(_bh(bd) + 8.0, 14.0, 40.0))
		works.append(w)
		placed.append(at)

func _bh(bd: Array) -> float:
	if bd.size() > 8 and float(bd[8]) > 0.0:
		return float(bd[8])
	return 3.5 + 120.0 * pow(float(bd[6]), 1.6)

## dirt tracks and footpaths (Nov 28, "grass and dirt don't look right": a farm track was a flat brown strip with ruler
## edges): a ribbon hugging the ground whose shader wears two wheel ruts and a grass crown down a track, a worn path
## down a trail, soil with stones, and edges that fray into the grass instead of stopping
const TRACK_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform vec3 soil : source_color = vec3(0.42, 0.33, 0.22);
uniform vec3 verge : source_color = vec3(0.32, 0.4, 0.2);
uniform float ruts = 1.0;          // 1 a track (two ruts, grass down the middle), 0 a footpath
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p), s = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), s.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), s.x), s.y); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float u = UV.x;                     // 0..1 across
	float a = abs(u - 0.5) * 2.0;       // 0 centre .. 1 edge
	vec2 w = wp.xz;
	float n = vn(w * 1.3) * 0.6 + vn(w * 4.0) * 0.4;
	float crown = (1.0 - smoothstep(0.12, 0.3, a)) * ruts;          // grass down the middle of a track
	float rut = ruts * (1.0 - smoothstep(0.0, 0.16, abs(a - 0.55)));  // the wheel lines
	vec3 c = soil * (0.78 + 0.35 * n);
	c = mix(c, c * 0.68, rut);                                        // darker, packed
	vec2 sc = w * 9.0;
	float stone = step(0.97, h2(floor(sc))) * (1.0 - smoothstep(0.18, 0.34, length(fract(sc) - 0.5)));
	c = mix(c, vec3(0.55, 0.53, 0.5) * (0.8 + 0.4 * n), stone * 0.7 * (1.0 - rut));   // small stones
	c = mix(c, verge * (0.75 + 0.4 * n), crown * smoothstep(0.35, 0.65, n + 0.2));
	// the edge frays: grass tufts reach in, the soil thins out
	float edge = smoothstep(0.62, 1.0, a + (n - 0.5) * 0.45);
	c = mix(c, verge * (0.8 + 0.3 * n), edge * 0.6);
	ALBEDO = c;
	ROUGHNESS = 0.97;
	ALPHA = 1.0 - smoothstep(0.78, 1.0, a + (n - 0.5) * 0.35);
}
"""
func _build_tracks() -> void:
	var gr: Array = Data.styles.satColor.get("grass", [86, 110, 54])
	var verge := Color(gr[0] / 255.0, gr[1] / 255.0, gr[2] / 255.0) * 0.85
	for cls in ["track", "trail"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for r in m.roads:
			if String(r.cls) != cls:
				continue
			var pts: Array = r.pts
			if pts.size() < 2:
				continue
			# a little wider than the map's line, so the frayed edge has room
			var w := maxf(1.2, float(r.w)) * 1.25
			var line: Array[Vector2] = []
			for i in pts.size() - 1:
				var a := _loc(pts[i][0], pts[i][1])
				var b := _loc(pts[i + 1][0], pts[i + 1][1])
				var steps := maxi(1, int(a.distance_to(b) / 3.0))
				for k in steps:
					line.append(a.lerp(b, float(k) / steps))
			line.append(_loc(pts[-1][0], pts[-1][1]))
			for i in line.size() - 1:
				var a := line[i]
				var b := line[i + 1]
				var d := (b - a).normalized()
				var nrm := Vector2(-d.y, d.x) * w / 2.0
				var q := [Vector3(a.x - nrm.x, _h(a.x - nrm.x, a.y - nrm.y) + 0.05, a.y - nrm.y), Vector3(a.x + nrm.x, _h(a.x + nrm.x, a.y + nrm.y) + 0.05, a.y + nrm.y),
					Vector3(b.x + nrm.x, _h(b.x + nrm.x, b.y + nrm.y) + 0.05, b.y + nrm.y), Vector3(b.x - nrm.x, _h(b.x - nrm.x, b.y - nrm.y) + 0.05, b.y - nrm.y)]
				var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
				# wound to face up (the first cut faced down and the ribbon lit black from above)
				for t in [[0, 2, 1], [0, 3, 2]]:
					for vi in t:
						st.set_uv(uvs[vi])
						st.set_normal(Vector3.UP)
						st.add_vertex(q[vi])
				any = true
		if not any:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = TRACK_SHADER
		var sc := Color(ROAD[cls]).lightened(0.12)
		var vg := verge
		if map_id in SNOW_LANDS:
			# packed snow with the dirt only faintly through it, the verge snow-covered (the Frostspire board's tracks)
			sc = sc.lerp(Color(0.74, 0.76, 0.8), 0.7)
			vg = Color(0.82, 0.85, 0.9)
		mat.set_shader_parameter("soil", sc)
		mat.set_shader_parameter("verge", vg)
		mat.set_shader_parameter("ruts", 1.0 if cls == "track" else 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(mi)

func _build_roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	# the asphalt roads (mains, streets, bridges) in the road kit's surface (owner, Dec 6: "take over and fix all the
	# roads"): UV = metres across from the centre line and along the road, UV2.x = the road's half width; their paint is
	# the road grammar's own geometry (_build_road_paint), so the kit draws the surface only
	var sk := SurfaceTool.new()
	sk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_kit := false
	for r in m.roads:
		var cls: String = r.cls
		if not ROAD.has(cls) or cls == "highway" or cls == "track" or cls == "trail":
			continue   # highways: _build_highways (raised deck, barriers, paint); dirt tracks and trails: _build_tracks
		var pts: Array = r.pts
		if pts.size() < 2:
			continue
		var w := maxf(1.2, float(r.w))
		var col := Color(ROAD[cls])
		if r.color != "":
			col = Color(r.color).darkened(0.2)
		# resample to <= 6 m steps so the ribbon follows the ground
		var line: Array[Vector2] = []
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(a.distance_to(b) / 6.0))
			for s in steps:
				line.append(a.lerp(b, float(s) / steps))
		line.append(_loc(pts[-1][0], pts[-1][1]))
		var lift := 0.18
		var deck_a := 0.0
		var deck_b := 0.0
		var kit := cls == "main" or cls == "street" or cls == "bridge"
		var along := 0.0
		if cls == "bridge":
			deck_a = maxf(_h(line[0].x, line[0].y), _water + 2.5)
			deck_b = maxf(_h(line[-1].x, line[-1].y), _water + 2.5)
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var d := (b - a).normalized()
			var nrm := Vector2(-d.y, d.x) * w / 2.0
			var ya := _h(a.x, a.y) + lift
			var yb := _h(b.x, b.y) + lift
			if cls == "bridge":
				ya = maxf(ya, lerpf(deck_a, deck_b, float(i) / (line.size() - 1)) + 0.3)
				yb = maxf(yb, lerpf(deck_a, deck_b, float(i + 1) / (line.size() - 1)) + 0.3)
				_decks.append([a, b, ya, yb, w / 2.0])
			elif cls == "skybridge":
				ya = _h(a.x, a.y) + 15.0
				yb = _h(b.x, b.y) + 15.0
			elif cls == "boardwalk":
				ya = maxf(ya, _water + 0.6)
				yb = maxf(yb, _water + 0.6)
			var q := [Vector3(a.x - nrm.x, ya, a.y - nrm.y), Vector3(a.x + nrm.x, ya, a.y + nrm.y), Vector3(b.x + nrm.x, yb, b.y + nrm.y), Vector3(b.x - nrm.x, yb, b.y - nrm.y)]
			var seg := a.distance_to(b)
			if kit:
				var hw := w / 2.0
				var uvs := [Vector2(-hw, along), Vector2(hw, along), Vector2(hw, along + seg), Vector2(-hw, along + seg)]
				for t in [[0, 1, 2], [0, 2, 3]]:
					for vi in t:
						sk.set_uv(uvs[vi])
						sk.set_uv2(Vector2(hw, 0.0))
						sk.set_normal(Vector3.UP)
						sk.add_vertex(q[vi])
				any_kit = true
			else:
				for t in [[0, 1, 2], [0, 2, 3]]:
					for vi in t:
						st.set_color(col)
						st.add_vertex(q[vi])
				any = true
			along += seg
	for p in m.pavements:
		var c := _loc(p[0], p[1])
		var y := _h(c.x, c.y) + 0.12
		var hx: float = p[2]
		var hz: float = p[3]
		var yaw: float = p[4]
		var col := Color("#6e6a64") if p[5] == "plaza" else Color("#36393d")
		var cs := cos(yaw)
		var sn := sin(yaw)
		var q := []
		for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = uv.x * hx
			var lz: float = uv.y * hz
			var wx := c.x + lx * cs + lz * sn
			var wz := c.y - lx * sn + lz * cs
			q.append(Vector3(wx, maxf(y, _h(wx, wz) + 0.12), wz))
		for t in [[0, 2, 1], [0, 3, 2]]:
			for vi in t:
				st.set_color(col)
				st.add_vertex(q[vi])
		any = true
	if any_kit:
		var rk := MeshInstance3D.new()
		rk.name = "RoadKitRoads"
		rk.mesh = sk.commit()
		rk.material_override = RoadKitR.material("city", { "lanes": 1, "paint": false, "width_uv2": true,
			"wet": float(_style.wet), "night": float(_style.night) > 0.3 })
		_world.add_child(rk)
	if not any:
		return
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = lerpf(0.9, 0.2, _style.wet)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	_world.add_child(mi)

func _build_rings() -> void:
	for r in m.rings:
		var p := _loc(r[0], r[1])
		var rad: float = r[2]
		var y := _h(p.x, p.y)
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		match r[3]:
			"dome":
				var s := SphereMesh.new()
				s.radius = rad
				s.height = rad
				s.is_hemisphere = true
				mi.mesh = s
				# Thalassia's dome has a city inside it now: keep the glass faint so the city shows through
				var city_inside := map_id == "thalassia" and rad > 40.0
				# the districts' small domes inside it caught the district lights and blew out to white orbs (Nov 18): faint
				# glass for them too
				var in_thal := map_id == "thalassia"
				mat.albedo_color = Color(0.55, 0.85, 0.95, 0.1 if city_inside else (0.12 if in_thal else 0.16))
				mat.roughness = 0.05 if not in_thal or city_inside else 0.4
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.metallic = 0.4
				mat.emission_enabled = true
				mat.emission = Color(0.3, 0.7, 1.0)
				mat.emission_energy_multiplier = 0.12 if city_inside or in_thal else 0.12 + _style.night * 0.15   # it glowed pink-white over Frostspire's crevasses at night
			"hazard":
				# a thin warning line on the ground at the zone's edge (it was a 4 m red glass wall: the "red dome" over
				# Ember's Smoldering Trench, Nov 18)
				var t := TorusMesh.new()
				t.inner_radius = rad - 0.45
				t.outer_radius = rad
				t.rings = 96
				mi.mesh = t
				y += 0.3
				mat.albedo_color = Color(1.0, 0.32, 0.12, 0.55)
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"arena", "fence", "ring":
				var t := TorusMesh.new()
				t.inner_radius = rad - (1.2 if r[3] == "arena" else 0.35)
				t.outer_radius = rad
				mi.mesh = t
				y += 0.5
				mat.albedo_color = Color("#8a6a45") if r[3] != "ring" else Color("#d8dde2")
			_:
				var c := CylinderMesh.new()
				c.top_radius = maxf(2.0, rad)
				c.bottom_radius = maxf(2.0, rad)
				c.height = 0.4
				mi.mesh = c
				y = maxf(y, _water + 0.2) + 0.2
				# weathered concrete: the pale grey deck blew out to white under the island sun (Azure Marina, Nov 21)
				mat.albedo_color = Color("#6e7072")
				mat.roughness = 0.95
				# no grass through the deck (Jan 2: Eldergrove's helipad stood in the meadow as a bare khaki disc with blades
				# through it), and a helipad wears its H and a painted ring
				grass_holes.append(Vector3(p.x, p.y, maxf(2.0, rad) + 0.6))
				if r[3] == "pad" or (r.size() > 4 and String(r[4]).to_lower().contains("helipad")):
					mat.albedo_color = Color("#56585a")     # a darker deck under the paint (it read khaki in the warm lands)
					_pad_marks(p, maxf(2.0, rad), y + 0.21)
		mi.material_override = mat
		mi.position = Vector3(p.x, y, p.y)
		_world.add_child(mi)

## a helipad's markings: a white H in the middle and a yellow ring near the edge, flat on the deck
func _pad_marks(p: Vector2, rad: float, y: float) -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.86, 0.86, 0.82)
	white.roughness = 0.8
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.95, 0.78, 0.2)
	yellow.roughness = 0.8
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = rad * 0.78
	tm.outer_radius = rad * 0.84
	tm.rings = 48
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.02, 1.0)
	ring.material_override = yellow
	ring.position = Vector3(p.x, y, p.y)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(ring)
	var h := rad * 0.42
	for bar in [[Vector3(h * 0.16, 0.02, h), Vector3(-h * 0.32, 0, 0)], [Vector3(h * 0.16, 0.02, h), Vector3(h * 0.32, 0, 0)], [Vector3(h * 0.5, 0.02, h * 0.16), Vector3.ZERO]]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bar[0]
		b.mesh = bm
		b.material_override = white
		b.position = Vector3(p.x, y, p.y) + (bar[1] as Vector3)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(b)

## Houses, shops and small halls outside the big cities get a pitched roof (the board's town, farm and resort pictures):
## a gable along the long side in terracotta, slate or weathered timber
const PITCH_USES := ["house", "store", "civic", "industrial", "school", "entertainment"]
func _pitched(use: String, hgt: float, hx: float, hz: float) -> bool:
	if map_id in ["nexus", "neon-city", "thalassia", "crystal-badlands", "frostveil"]:
		return false
	# a market town's taller halls and inns are roofed too (Old Harrow's 26-30 m blocks were flat-topped boxes, Nov 22)
	if map_id in TOWN_MAPS:
		return use in PITCH_USES and hgt < 34.0 and maxf(hx, hz) < 22.0
	return use in PITCH_USES and hgt < 18.0 and maxf(hx, hz) < 16.0

## the half-timbered towns: building3d.gdshader `town` facades, tiled roofs with eaves
const TOWN_MAPS := ["old-harrow", "goldenreach"]

## the realistic modern city across the regions (owner, Nov 29: "Add more of these buildings across game"): every
## city-use footprint (apartments, shops, malls, offices, civic, schools, venues) outside the half-timbered towns and the
## scrap outposts takes one of the eight Meshy buildings, picked by its height and scaled to sit inside its footprint
## (never taller than the map's height for it). Houses, industry, garages, transport and domes stay as they were.
## Near: the 60k model; past CITY_LOD_M its 8k LOD in the same textures. At night the street's facade shader lights
## the windows.
const CITY_USES := ["apartment", "store", "mall", "office", "civic", "school", "entertainment", "industrial", "garage", "transport"]   # + the city's yards, garages and stations (Nov 29: "remove any of the old buildings")
const CITY_LOD_M := 70.0
const CITY_BY_HEIGHT := [
	[12.0, ["city-glass-shops"]],
	[24.0, ["city-brick-corner", "city-glass-shops"]],
	[34.0, ["city-limestone-mid", "city-brick-corner"]],
	[50.0, ["city-artdeco", "city-hq-glass"]],
	[72.0, ["city-res-tower", "city-hq-glass"]],
	[9999.0, ["city-hotel-tower", "city-glass-tower"]],
]
var _city_cache := {}

func _city_mesh(file: String) -> Array:
	if _city_cache.has(file):
		return _city_cache[file]
	var base := "res://models/buildings/%s" % file
	var full := Flora.glb_mesh(base + ".glb", 1.0)
	var lod: Mesh = Flora.glb_mesh(base + "-lod.glb", 1.0, full) if full else null
	if full and _style.night > 0.5:
		var SS = load("res://scripts/city/street_slice.gd")
		var lit: Array = []
		for mm in [full, lod]:
			if mm == null:
				lit.append(null)
				continue
			var c := (mm as ArrayMesh).duplicate() as ArrayMesh
			for si in c.get_surface_count():
				var src := c.surface_get_material(si) as StandardMaterial3D
				if src and src.albedo_texture:
					c.surface_set_material(si, SS._night_facade_material(src))
			lit.append(c)
		full = lit[0]
		lod = lit[1]
	_city_cache[file] = [full, lod]
	return _city_cache[file]

func _city_eligible(hx: float, hz: float, use: String, hgt: float) -> bool:
	return use in CITY_USES and not (map_id in TOWN_MAPS) and not (map_id in ["wastelands", "ember"]) and minf(hx, hz) >= 1.5 and hgt >= 4.0

func _city_building(p: Vector2, hx: float, hz: float, yaw: float, use: String, hgt: float) -> bool:
	if not _city_eligible(hx, hz, use, hgt):
		return false
	var kinds: Array = []
	for row in CITY_BY_HEIGHT:
		if hgt <= float(row[0]):
			kinds = row[1]
			break
	# the map's slender towers (6 m footprints, 30-110 m tall) take the two slimmest towers
	var slender := hgt / (2.0 * minf(hx, hz)) > 4.0
	if slender:
		kinds = ["city-glass-tower", "city-res-tower"]
	var seed := int(absf(p.x * 13.0 + p.y * 7.0))
	var file: String = kinds[seed % kinds.size()]
	var meshes := _city_mesh(file)
	if meshes[0] == null:
		return false
	var a: AABB = (meshes[0] as Mesh).get_aabb()
	# fit inside the footprint, no taller than the map asks
	var s := minf(minf(hx * 2.0 / maxf(a.size.x, 0.01), hz * 2.0 / maxf(a.size.z, 0.01)), hgt * 1.1 / maxf(a.size.y, 0.01))
	var stretch := 1.0
	if slender:
		# a slim tower spreads to 2.2x its footprint and stands up to 1.8x taller than its proportions, short of the
		# map's height (the curtain wall carries a taller storey; no tower is as slim as the map's)
		s = minf(minf(hx * 4.4 / maxf(a.size.x, 0.01), hz * 4.4 / maxf(a.size.z, 0.01)), hgt / maxf(a.size.y, 0.01))
		stretch = clampf(hgt / maxf(a.size.y * s, 0.01), 1.0, 1.8)
	var base := INF
	for q in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
		var c := cos(yaw)
		var sn := sin(yaw)
		base = minf(base, _h(p.x + q.x * c + q.y * sn, p.y - q.x * sn + q.y * c))
	var holder := Node3D.new()
	holder.position = Vector3(p.x, base - 0.3, p.y)
	holder.rotation.y = yaw
	holder.scale = Vector3(s, s * stretch, s)
	holder.set_meta("dynamic", true)   # StaticBatch leaves it be
	var near := MeshInstance3D.new()
	near.mesh = meshes[0]
	if _style.night > 0.5 or Phone.tier() != "high":
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # a night tower's shadow is unseen and costs it 3x
	var far := MeshInstance3D.new()
	far.mesh = meshes[1] if meshes[1] else meshes[0]
	if meshes[1]:
		near.visibility_range_end = CITY_LOD_M
		near.visibility_range_end_margin = 10.0
		near.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		far.visibility_range_begin = CITY_LOD_M
		far.visibility_range_begin_margin = 10.0
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(far)
	holder.add_child(near)
	_world.add_child(holder)
	return true

func _gable(st: SurfaceTool, c: Array[Vector2], top: float, hx: float, hz: float, wall: Color, seed: float) -> void:
	const ROOFS := [Color("#8e4a33"), Color("#6b3a2c"), Color("#4b5058"), Color("#5e4a3a"), Color("#9a5a3c")]
	var roof_col: Color = ROOFS[int(seed * 997.0) % ROOFS.size()]
	# the ridge runs along the longer pair of edges; c[0]-c[1] is the local x edge
	var along_x := hx >= hz
	var a0: Vector2 = c[0]
	var a1: Vector2 = c[1]
	var a2: Vector2 = c[2]
	var a3: Vector2 = c[3]
	var rise := minf(hx, hz) * 0.75 + 0.3
	var orig: Array = []
	if map_id in TOWN_MAPS:
		# a steeper roof that oversails the walls: push the corners out 0.5 m from the middle for the eaves
		rise = minf(hx, hz) * 1.05 + 0.4
		orig = [a0, a1, a2, a3]
		var mid := (a0 + a1 + a2 + a3) * 0.25
		var grow := func(v: Vector2) -> Vector2: return v + (v - mid).normalized() * 0.7
		a0 = grow.call(a0)
		a1 = grow.call(a1)
		a2 = grow.call(a2)
		a3 = grow.call(a3)
	var r0: Vector2
	var r1: Vector2
	var slopes: Array
	var ends: Array
	if along_x:
		r0 = (a0 + a3) * 0.5
		r1 = (a1 + a2) * 0.5
		slopes = [[a0, a1, r1, r0], [a3, r0, r1, a2]]
		ends = [[a0, r0, a3], [a1, a2, r1]]
	else:
		r0 = (a0 + a1) * 0.5
		r1 = (a3 + a2) * 0.5
		slopes = [[a1, a2, r1, r0], [a0, r0, r1, a3]]
		ends = [[a0, a1, r0], [a3, r1, a2]]
	var y := func(v: Vector2, ridge: bool) -> Vector3: return Vector3(v.x, top + (rise if ridge else 0.0), v.y)
	if not orig.is_empty():
		# the gable walls stay on the wall line under the oversailing roof
		var o0: Vector2 = orig[0]
		var o1: Vector2 = orig[1]
		var o2: Vector2 = orig[2]
		var o3: Vector2 = orig[3]
		if along_x:
			r0 = (o0 + o3) * 0.5
			r1 = (o1 + o2) * 0.5
			ends = [[o0, r0, o3], [o1, o2, r1]]
		else:
			r0 = (o0 + o1) * 0.5
			r1 = (o3 + o2) * 0.5
			ends = [[o0, o1, r0], [o3, r1, o2]]
	for q in slopes:
		var p0: Vector3 = y.call(q[0], false)
		var p1: Vector3 = y.call(q[1], false)
		var p2: Vector3 = y.call(q[2], true)
		var p3: Vector3 = y.call(q[3], true)
		var n := (p1 - p0).cross(p3 - p0).normalized()
		if n.y < 0.0:
			n = -n
		for t in [[p0, p1, p2], [p0, p2, p3]]:
			_tri(st, t, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n, Color(roof_col, 1.0), seed)
	for e in ends:
		var q0: Vector3 = y.call(e[0], false)
		var q1: Vector3 = y.call(e[1], e[1] == r0 or e[1] == r1)
		var q2: Vector3 = y.call(e[2], e[2] == r0 or e[2] == r1)
		var n2 := (q1 - q0).cross(q2 - q0).normalized()
		_tri(st, [q0, q1, q2], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n2, Color(wall.darkened(0.05), 1.0), seed)

## forests (and pines on the cold maps) and the crystal fields, scattered where the land cover says, from the map's data
func _build_trees() -> void:
	var img := Data.image("maps/%s.data.pngb" % map_id)
	if img == null:
		return
	img = img.duplicate()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_width()
	var bytes := img.get_data()
	var covers: Array = Data.styles.get("covers", [])
	var chance := {}
	for pair in [["forest", 0.32], ["denseForest", 0.5], ["marsh", 0.12], ["meadow", 0.012], ["grass", 0.025], ["scrub", 0.03]]:
		var ci := covers.find(pair[0])
		if ci >= 0:
			chance[ci] = pair[1]
	var crystal := covers.find("crystal")
	var rift := covers.find("rift")
	var tears: Array[Vector3] = []
	_tree_pts.clear()
	var stride := maxi(2, int(w / 300.0))
	var clear := _clearings()
	var trees: Array[Transform3D] = []
	var shards: Array[Transform3D] = []
	var mpp := _span / w
	var hs := 1
	for j in range(0, w, stride):
		for i in range(0, w, stride):
			var cv := bytes[(j * w + i) * 3]
			hs = (hs * 1103515245 + 12345) & 0x7fffffff
			var roll := float(hs % 10000) / 10000.0
			var lx := -_span / 2.0 + (i + roll * stride) * mpp
			var lz := -_span / 2.0 + (j + fposmod(roll * 7.3, 1.0) * stride) * mpp
			if clear[_cell(lx, lz)] == 1:
				continue
			if chance.has(cv) and roll < chance[cv] and trees.size() < TREE_CAP:
				if shore_n > 0 and Beaches.sand_at(self, lx, lz) > 0.4:
					continue        # no forest on the sand: the beach grows palms (Beaches.dress)
				var y := _h(lx, lz)
				if y >= _water + 0.5:
					_tree_pts.append(Vector2(lx, lz))
				if y < _water + 0.5:
					continue
				var s := 0.75 + fposmod(roll * 13.7, 1.0) * 0.7
				# the trunk and the crown's core (the crown's skirt may brush a neighbour's, as in a real forest)
				if not _space_claim(lx, lz, 1.1 * s):
					continue
				trees.append(Transform3D(Basis(Vector3.UP, roll * TAU).scaled(Vector3(s, s * (0.9 + roll * 0.4), s)), Vector3(lx, y - 0.2, lz)))
			elif cv == rift and rift >= 0 and roll < 0.02 and tears.size() < 60:
				if _space_claim(lx, lz, 6.0):
					tears.append(Vector3(lx, _h(lx, lz), lz))
			elif cv == crystal and roll < 0.12 and shards.size() < 4000:
				var s2 := 0.6 + roll * 8.0
				if not _space_claim(lx, lz, 0.35 * s2):
					continue
				shards.append(Transform3D(Basis.from_euler(Vector3((roll - 0.06) * 3.0, roll * 40.0, (0.06 - roll) * 2.0)).scaled(Vector3(s2 * 0.5, s2 * 1.6, s2 * 0.5)), Vector3(lx, _h(lx, lz), lz)))
	var cold := map_id in ["frostspire", "frostveil", "aurora-gate"]
	# the fracture's corruption takes its share first (the Shattered Expanse, the ground round every rift tear)
	trees = Flora.corrupted(self, trees, tears)
	if not trees.is_empty():
		if map_id == "azure-isles" and _palms(trees):
			# the two thirds the palms leave: bamboo clumps among them (and no conifers on the isles)
			var rest: Array[Transform3D] = []
			for i in trees.size():
				if i % 3 != 0:
					rest.append(trees[i])
			Flora.plant(self, rest)
		else:
			# the region's species mix (oak, cherry, baobab, bamboo, alien flora); the conifers take what is left
			var pines := Flora.plant(self, trees)
			# the deserts keep their baobabs and palms but grow no pines in the sand (a lone green pine stood in the
			# Wastelands sandstorm, Nov 28 "clean up those scenes"); the root flares go only under the trees that stand
			# Neon City and Nexus are South Beach and California (owner, Dec 3–5): no pine forest by the sea — half the
			# conifers' places grow palms (thinner, the way palms stand), the rest open ground
			if map_id in ["neon-city", "nexus"] and not pines.is_empty():
				_palms(pines, 2)
			if map_id in ["wastelands", "horizon-gate", "solara", "neon-city", "nexus"] and not pines.is_empty():
				var gone := {}
				for t in pines:
					gone[t.origin] = true
				var standing: Array[Transform3D] = []
				for t in trees:
					if not gone.has(t.origin):
						standing.append(t)
				pines = [] as Array[Transform3D]
				Flora.roots(self, standing)
			else:
				Flora.roots(self, trees)
			if not pines.is_empty():
				# the Meshy pine near, its leaf cards beyond (Flora.tree_lods; the 1k / 340-triangle remeshes read as
				# grey shards, so the far trees are the pine's own rendered silhouette on crossed cards)
				var lods := Flora.tree_lods("conifer", 13.0 if not cold else 11.5)
				if lods.is_empty():
					_multimesh(_tree_mesh(cold), pines, _tree_material(cold))
				else:
					_multimesh_lod(lods, pines, null)
	if not tears.is_empty():
		Flora.rift_tears(self, tears)
	if not shards.is_empty():
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.6
		cm.height = 2.0
		cm.radial_segments = 6
		cm.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.72, 0.58, 1.0, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.6, 0.35, 1.0)
		mat.emission_energy_multiplier = 1.6
		mat.roughness = 0.1
		mat.metallic = 0.3
		_multimesh(cm, shards, mat)

## the tropical isles grow palms, not oaks: the city's palm model, scaled to 7-11 m, one in three of the forest's places
func _palms(trees: Array[Transform3D], every := 3) -> bool:
	const PALM := "res://models/city/palm.glb"
	if not ResourceLoader.exists(PALM):
		return false
	var sc := (load(PALM) as PackedScene).instantiate()
	var mis := sc.find_children("*", "MeshInstance3D", true, false)
	if mis.is_empty():
		sc.free()
		return false
	var mesh: Mesh = (mis[0] as MeshInstance3D).mesh
	sc.free()
	var bb := mesh.get_aabb()
	var k := 9.0 / maxf(bb.size.y, 0.01)
	var lift := Vector3(-(bb.position.x + bb.size.x * 0.5), -bb.position.y, -(bb.position.z + bb.size.z * 0.5)) * k
	var xf: Array[Transform3D] = []
	for i in trees.size():
		if i % every != 0:
			continue
		var t := trees[i]
		var s := t.basis.get_scale().y
		xf.append(Transform3D(Basis(Vector3.UP, float(i) * 2.4).scaled(Vector3.ONE * k * s), t.origin + lift * s))
	_multimesh(mesh, xf, null, 700.0)
	return true

# ---------------- spacing: trees, rocks and shards never stand inside each other ----------------
## Scattered things are placed on a jittered grid, and two neighbours could land on top of each other (a pine growing out
## of another pine's trunk, a boulder through a trunk, a crystal through a tree). Each placed thing claims a footprint
## circle in a 6 m hash; a new one that would overlap a claimed footprint is dropped.
const SPACE_CELL := 6.0
var _space := {}
var space_rejected := 0

func _space_free(x: float, z: float, r: float) -> bool:
	var c := Vector2i(floori(x / SPACE_CELL), floori(z / SPACE_CELL))
	var reach := int(ceil((r + 4.0) / SPACE_CELL))
	for dj in range(-reach, reach + 1):
		for di in range(-reach, reach + 1):
			for q: Vector3 in _space.get(c + Vector2i(di, dj), []):
				if Vector2(q.x - x, q.y - z).length() < q.z + r:
					space_rejected += 1
					return false
	return true

func _space_take(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / SPACE_CELL), floori(z / SPACE_CELL))
	if not _space.has(c):
		_space[c] = []
	_space[c].append(Vector3(x, z, r))

func _space_claim(x: float, z: float, r: float) -> bool:
	if not _space_free(x, z, r):
		return false
	_space_take(x, z, r)
	return true

const CLEAR_N := 256
func _cell(lx: float, lz: float) -> int:
	var i := clampi(int((lx / _span + 0.5) * CLEAR_N), 0, CLEAR_N - 1)
	var j := clampi(int((lz / _span + 0.5) * CLEAR_N), 0, CLEAR_N - 1)
	return j * CLEAR_N + i

## open ground kept free of trees: roads and their verges, paved ground, buildings and a clearing round every place
func _clearings() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(CLEAR_N * CLEAR_N)
	var cs := _span / CLEAR_N
	var mark := func(c: Vector2, r: float):
		var n := int(ceil(r / cs))
		var ci := int((c.x / _span + 0.5) * CLEAR_N)
		var cj := int((c.y / _span + 0.5) * CLEAR_N)
		for dj in range(-n, n + 1):
			for di in range(-n, n + 1):
				var i := ci + di
				var j := cj + dj
				if i >= 0 and j >= 0 and i < CLEAR_N and j < CLEAR_N and Vector2(di, dj).length() * cs <= r + cs * 0.5:
					g[j * CLEAR_N + i] = 1
	for r in m.roads:
		var pts: Array = r.pts
		var rad := float(r.w) / 2.0 + 3.0
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(a.distance_to(b) / (cs * 0.8)))
			for k in steps + 1:
				mark.call(a.lerp(b, float(k) / steps), rad)
	for p in m.pavements:
		mark.call(_loc(p[0], p[1]), maxf(float(p[2]), float(p[3])) + 2.0)
	for bd in m.buildings:
		mark.call(_loc(bd[0], bd[1]), maxf(float(bd[2]), float(bd[3])) + 2.5)
	for p in m.pois:
		mark.call(_loc(p.x, p.z), 16.0)
	return g

## Instanced props, split into ground tiles so each tile is culled on its own (off screen, out of the shadow cascades, past
## its draw distance). One multimesh over a whole region was drawn whole every pass: 9000 trees in every shadow cascade.
const TILE_M := 110.0
## the same instances at three detail levels (the Meshy upgrade's trees, owner Nov 16 "forestation"): `lods` is
## [[mesh, up_to_m], …] from the finest; each level draws between the previous level's reach and its own, so a
## forest of 10k-triangle pines costs the phone a few hundred near trees at full detail and silhouettes beyond
## (28 m cells: 14 m ones were tried and doubled the draw calls for more, not fewer, near triangles)
func _multimesh_lod(lods: Array, xf: Array[Transform3D], mat: Material, shadow := true) -> void:
	var from := 0.0
	for lv in lods:
		var mesh: Mesh = lv[0]
		var to := float(lv[1])
		# small cells, so a level switches within a few metres of its reach rather than a whole 110 m tile at once
		_multimesh(mesh, xf, mat, to, shadow, from, LOD_CELL_M)
		from = to

const LOD_CELL_M := 28.0

func _multimesh(mesh: Mesh, xf: Array[Transform3D], mat: Material, draw_m := 900.0, shadow := true, from_m := 0.0, cell_m := TILE_M) -> void:
	var tiles := {}
	for t in xf:
		var key := Vector2i(floori(t.origin.x / cell_m), floori(t.origin.z / cell_m))
		if not tiles.has(key):
			tiles[key] = [] as Array[Transform3D]
		tiles[key].append(t)
	for key in tiles:
		var list: Array[Transform3D] = tiles[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = draw_m
		mmi.visibility_range_end_margin = draw_m * 0.1
		if from_m > 0.0:
			mmi.visibility_range_begin = from_m
			mmi.visibility_range_begin_margin = from_m * 0.1
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_world.add_child(mmi)

## a conifer: a trunk and three stacked crowns (the Road to Vostok forest look: dark, dense, uneven)
func _tree_mesh(cold: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.3
	trunk.height = 3.0
	trunk.radial_segments = 6
	trunk.rings = 0
	trunk.cap_top = false # inside the crown
	trunk.cap_bottom = false # in the ground
	st.append_from(trunk, 0, Transform3D(Basis(), Vector3(0, 1.5, 0)))
	for k in 3:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 2.4 - k * 0.55
		c.height = 4.2 - k * 0.6
		c.radial_segments = 7
		c.rings = 0
		c.cap_top = false
		c.cap_bottom = false # the crown's underside: seen only from below the branches
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 3.2 + k * 2.3, 0)))
	return st.commit()

func _tree_material(cold: bool) -> Material:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
""" + WeatherRules.WIND_GLSL + """
uniform float cold = 0.0;
uniform int season = 1;        // 0 spring, 1 summer, 2 autumn, 3 winter
uniform float evergreen = 0.0; // the tropics and the deserts don't turn
varying float hy;
void vertex() {
	hy = VERTEX.y;
	// the crown leans downwind (scripts/world/weather.gd); the trunk's foot stays put
	vec2 push = wind_push(MODEL_MATRIX[3].xyz, clamp(VERTEX.y / 10.0, 0.0, 1.2), 10.0 * length(MODEL_MATRIX[1].xyz));
	VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(push.x, 0.0, push.y) / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 1e-4);
}
void fragment() {
	float n = fract(sin(dot(floor(NODE_POSITION_WORLD.xz), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 leaf = mix(vec3(0.1, 0.2, 0.09), vec3(0.22, 0.32, 0.13), n);
	if (evergreen < 0.5 && cold < 0.5) {
		if (season == 0) leaf = n > 0.72 ? mix(vec3(0.85, 0.5, 0.65), vec3(0.95, 0.75, 0.85), fract(n * 7.0)) : leaf * vec3(1.15, 1.35, 1.05);
		if (season == 2 && n > 0.42) leaf = mix(vec3(0.62, 0.22, 0.06), vec3(0.85, 0.55, 0.12), fract(n * 5.3)) * (n > 0.9 ? 0.6 : 1.0);
		if (season == 3 && n > 0.42) leaf = mix(vec3(0.24, 0.2, 0.17), vec3(0.32, 0.27, 0.22), n);
	}
	vec3 c = hy < 2.6 ? vec3(0.22, 0.15, 0.1) : leaf * (0.75 + 0.35 * smoothstep(2.6, 10.0, hy));
	if ((cold > 0.5 || (season == 3 && evergreen < 0.5)) && hy > 2.6) c = mix(c, vec3(0.88, 0.92, 0.96), smoothstep(5.0, 9.5, hy) * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.95;
}"""
	mat.shader = sh
	mat.set_shader_parameter("cold", 1.0 if cold else 0.0)
	mat.set_shader_parameter("evergreen", 1.0 if map_id in EVERGREEN else 0.0)
	mat.set_shader_parameter("season", (0 if map_id in ["eldergrove", "veridan"] else 1) if map_id in EVERGREEN else current_season())
	_tree_mats.append(mat)
	return mat

static func current_season() -> int:
	if season >= 0:
		return season
	var month := int(Time.get_date_dict_from_system().month)
	return [3, 3, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3][month - 1]

## the weather in force, for a HUD line ("RAIN · 6 m/s"; "" before the region is up)
func weather_line() -> String:
	return _weather.line() if _weather else ""

## a new weather setting in: its name fades in and out at the top of the view (not the first one, on arrival)
var _toast: Label
var _toast_tw: Tween
func _weather_toast(name: String) -> void:
	if _toast == null:
		_toast = Label.new()
		_toast.add_theme_font_size_override("font_size", 15)
		_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		_toast.add_theme_constant_override("outline_size", 4)
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_toast.position.y = 92.0
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_toast)
	_toast.text = "WEATHER · " + name
	_toast.modulate.a = 0.0
	if _toast_tw:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_property(_toast, "modulate:a", 1.0, 0.6)
	_toast_tw.tween_interval(3.5)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 1.0)

## recolour for the season: the ground's growing covers (green in spring, gold and rust in autumn, under snow in winter
## where winter comes) and every tree material; nothing is rebuilt
func _apply_season() -> void:
	var sn := current_season()
	if _season_btn:
		_season_btn.text = SEASONS[sn]
	for tm in _tree_mats:
		# an evergreen land's trees stay in leaf; the lush ones in their spring (fresh green, cherries in full blossom)
		tm.set_shader_parameter("season", (0 if map_id in ["eldergrove", "veridan"] else 1) if map_id in EVERGREEN else sn)
	if _weather:
		_weather.set_winter(sn == 3 and map_id not in NO_WINTER)
	if not _ground_mat or _base_pal.is_empty():
		return
	var covers: Array = Data.styles.get("covers", [])
	var pal := _base_pal.duplicate()
	var green := ["meadow", "grass", "forest", "denseForest", "scrub", "marsh", "crop"]
	var bare := ["dirt", "rock", "cliff", "town", "wash"]
	var turns := map_id not in EVERGREEN
	for i in covers.size():
		var cv: String = covers[i]
		var c: Vector3 = pal[i]
		if turns and cv in green:
			match sn:
				0: c = c * Vector3(0.95, 1.12, 0.9) + Vector3(0.0, 0.03, 0.0)
				2: c = c.lerp(Vector3(0.55, 0.38, 0.14) if cv != "crop" else Vector3(0.7, 0.55, 0.22), 0.55)
				3: c = c.lerp(Vector3(0.9, 0.93, 0.97), 0.0 if map_id in NO_WINTER else 0.8)
		if sn == 3 and map_id not in NO_WINTER and cv in bare:
			c = c.lerp(Vector3(0.88, 0.9, 0.94), 0.55)
		# the snow lands lie under snow all year (Jan 2, against the Frostspire / Frostveil boards: green grass and brown
		# dirt bands ran through the snowfield at the spawn): their meadows and bare ground snow-covered, a little of the
		# ground's own colour still through it
		if map_id in SNOW_LANDS and (cv in green or cv in bare):
			c = c.lerp(Vector3(0.84, 0.87, 0.92), 0.82)
		pal[i] = c
	_ground_mat.set_shader_parameter("pal", pal)
	if _grass_field and is_instance_valid(_grass_field):
		var col := _grass_colours()
		_grass_field.colours(col[0], col[1], col[2], col[3])

## the Storm Islands: torn-off chunks of land in the sky. Each has a jagged rock underside that tapers to a broken point,
## a slightly domed grass top with pines and boulders, and hangs over a sea that runs out to the haze.
func _build_floating() -> void:
	var floats: Array = m.get("floating", [])
	if floats.is_empty():
		return
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color("#5a5560")
	rock.roughness = 0.97
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#5d7a43")
	grass.roughness = 0.9
	# both sides drawn: the hand-built rings and dome are seen from below and above
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trees: Array[Transform3D] = []
	var boulders: Array[Transform3D] = []
	for fi in floats.size():
		var f: Dictionary = floats[fi]
		var p := _loc(f.x, f.z)
		var r: float = f.r
		var top: float = f.top
		var rng := RandomNumberGenerator.new()
		rng.seed = fi * 7919 + 17
		# the underside: rings from the rim down to a tip, every vertex pushed in or out so the rock reads as broken
		const SEG := 22
		const RINGS := 9
		var depth := r * (1.5 + rng.randf() * 0.5)
		var tip := Vector2((rng.randf() - 0.5) * r * 0.4, (rng.randf() - 0.5) * r * 0.4)
		var ring_pts: Array = []
		for k in RINGS + 1:
			var t := float(k) / RINGS
			var row: Array[Vector3] = []
			var rad := r * pow(1.0 - t, 0.75)
			for sgi in SEG:
				var ang := sgi * TAU / SEG
				var jag := 1.0 + (rng.randf() - 0.5) * (0.12 if k == 0 else 0.38)
				var c := tip * t
				row.append(Vector3(p.x + c.x + cos(ang) * rad * jag, top - 1.0 - depth * t + (rng.randf() - 0.5) * r * 0.08 * t, p.y + c.y + sin(ang) * rad * jag))
			ring_pts.append(row)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in RINGS:
			for sgi in SEG:
				var a0: Vector3 = ring_pts[k][sgi]
				var a1: Vector3 = ring_pts[k][(sgi + 1) % SEG]
				var b0: Vector3 = ring_pts[k + 1][sgi]
				var b1: Vector3 = ring_pts[k + 1][(sgi + 1) % SEG]
				for v in [a0, b0, a1, a1, b0, b1]:
					st.add_vertex(v)
		st.generate_normals()
		var under := MeshInstance3D.new()
		under.mesh = st.commit()
		under.material_override = rock
		_world.add_child(under)
		# the top: a low dome over the rim ring, grassed
		var ct := SurfaceTool.new()
		ct.begin(Mesh.PRIMITIVE_TRIANGLES)
		var centre := Vector3(p.x, top + r * 0.06, p.y)
		var rim: Array[Vector3] = ring_pts[0]
		for sgi in SEG:
			var v0: Vector3 = rim[sgi] + Vector3(0, 1.0, 0)
			var v1: Vector3 = rim[(sgi + 1) % SEG] + Vector3(0, 1.0, 0)
			for v in [centre, v1, v0]:
				ct.add_vertex(v)
		ct.generate_normals()
		var cap := MeshInstance3D.new()
		cap.mesh = ct.commit()
		cap.material_override = grass
		_world.add_child(cap)
		# pines and boulders on top (fewer near the rim)
		var n_trees := int(r * 0.45)
		for ti in n_trees:
			var ang := rng.randf() * TAU
			var d := sqrt(rng.randf()) * r * 0.75
			var lx := p.x + cos(ang) * d
			var lz := p.y + sin(ang) * d
			var ly := top + r * 0.06 * (1.0 - d / r) - 0.3
			var sc := 0.8 + rng.randf() * 0.7
			if not _space_claim(lx, lz, 1.1 * sc):
				continue
			trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * (0.9 + rng.randf() * 0.4), sc)), Vector3(lx, ly, lz)))
		for bi in 3 + int(r / 12.0):
			var ang2 := rng.randf() * TAU
			var d2 := (0.4 + rng.randf() * 0.5) * r
			var bs := 1.2 + rng.randf() * 2.4
			if not _space_claim(p.x + cos(ang2) * d2, p.y + sin(ang2) * d2, bs):
				continue
			boulders.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(bs, bs * 0.7, bs)),
				Vector3(p.x + cos(ang2) * d2, top + r * 0.06 * (1.0 - d2 / r) + bs * 0.2, p.y + sin(ang2) * d2)))
	if not trees.is_empty():
		# the islands' trees were still the old stacked-cone stand-in (near-black trunks under the storm, Nov 22): the
		# same pine as the ground forests, its leaf cards beyond
		var lods := Flora.tree_lods("conifer", 11.0)
		if lods.is_empty():
			_multimesh(_tree_mesh(false), trees, _tree_material(false))
		else:
			_multimesh_lod(lods, trees, null)
	if not boulders.is_empty():
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 7
		sm.rings = 4
		_multimesh(sm, boulders, rock)
	_floating_extras(floats, rock, grass)

## The board's Floating Islands region ("levitating landmasses, anti-gravity zones, and otherworldly resources"): round the
## six named islands a swarm of smaller torn-off islets at every height; waterfalls pouring off the rims into nothing and
## fading to mist; violet and cyan crystal clusters on the tops and hanging from the undersides (the otherworldly resource);
## and rubble that hangs and bobs in the air round each island (the anti-gravity zones), moving in the vertex shader.
func _floating_extras(floats: Array, rock: Material, grass: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var falls := SurfaceTool.new()
	falls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crystals: Array[Transform3D] = []
	var debris: Array[Transform3D] = []
	var islets := SurfaceTool.new()
	islets.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caps := SurfaceTool.new()
	caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sources: Array = []
	for f in floats:
		var p := _loc(f.x, f.z)
		sources.append([p, float(f.r), float(f.top)])
		# islets: 5-7 per island, 3-12 m across, scattered round it and up to 60 m above or below
		for k in 5 + rng.randi() % 3:
			var a := rng.randf() * TAU
			var d := float(f.r) * (1.6 + rng.randf() * 2.2)
			var ir := 3.0 + rng.randf() * 9.0
			var ip := p + Vector2(cos(a), sin(a)) * d
			var itop := float(f.top) + rng.randf_range(-60.0, 50.0)
			_islet(islets, caps, ip, ir, itop, rng)
			sources.append([ip, ir, itop])
	for src in sources:
		var p: Vector2 = src[0]
		var r: float = src[1]
		var top: float = src[2]
		# waterfalls off the bigger rims
		if r >= 9.0:
			for w in (2 if r >= 20.0 else 1):
				var a := rng.randf() * TAU
				var width := clampf(r * 0.12, 1.6, 4.5)
				var drop := r * 2.2 + rng.randf() * 60.0
				var c := p + Vector2(cos(a), sin(a)) * r * 0.96
				var side := Vector2(-sin(a), cos(a)) * width * 0.5
				var out := Vector2(cos(a), sin(a))
				# its roar, by the lip of the bigger islets' first fall (the sound pass, Dec 1)
				if w == 0 and r >= 20.0:
					Sound.emitter(_world, "waterfall", Vector3(c.x + out.x * 3.0, top - drop * 0.3, c.y + out.y * 3.0), 2.0, 90.0)
				# a curtain that leaves the lip, arcs out a little and falls; v runs down it for the shader
				var steps := 6
				for i in steps:
					var t0 := float(i) / steps
					var t1 := float(i + 1) / steps
					var o0 := out * (sqrt(t0) * 4.0)
					var o1 := out * (sqrt(t1) * 4.0)
					var y0 := top + 0.6 - drop * t0
					var y1 := top + 0.6 - drop * t1
					var q := [Vector3(c.x - side.x + o0.x, y0, c.y - side.y + o0.y), Vector3(c.x + side.x + o0.x, y0, c.y + side.y + o0.y),
						Vector3(c.x + side.x * (1.0 + t1) + o1.x, y1, c.y + side.y * (1.0 + t1) + o1.y), Vector3(c.x - side.x * (1.0 + t1) + o1.x, y1, c.y - side.y * (1.0 + t1) + o1.y)]
					var uvs := [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]
					for tri in [[0, 1, 2], [0, 2, 3]]:
						for vi in tri:
							falls.set_uv(uvs[vi])
							falls.add_vertex(q[vi])
		# crystals: a cluster on top, a few hanging under the tip
		var nc := 2 + int(r / 10.0)
		for i in nc:
			var a2 := rng.randf() * TAU
			var d2 := rng.randf() * r * 0.6
			var s2 := 0.6 + rng.randf() * (1.2 + r * 0.04)
			crystals.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))).scaled(Vector3(s2 * 0.6, s2 * 2.2, s2 * 0.6)),
				Vector3(p.x + cos(a2) * d2, top + 0.4, p.y + sin(a2) * d2)))
		for i in 1 + int(r / 14.0):
			var s3 := 0.8 + rng.randf() * 2.0
			crystals.append(Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(s3 * 0.6, s3 * 2.6, s3 * 0.6)),
				Vector3(p.x + rng.randf_range(-r, r) * 0.3, top - r * 1.2 - rng.randf() * r * 0.4, p.y + rng.randf_range(-r, r) * 0.3)))
		# hovering rubble
		for i in 6 + int(r / 3.0):
			var a4 := rng.randf() * TAU
			var d4 := r * (1.05 + rng.randf() * 0.9)
			var s4 := 0.3 + rng.randf() * 1.4
			debris.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3(s4, s4 * 0.7, s4)),
				Vector3(p.x + cos(a4) * d4, top - rng.randf() * r * 1.4 + 2.0, p.y + sin(a4) * d4)))
	var im := MeshInstance3D.new()
	islets.generate_normals()
	im.mesh = islets.commit()
	im.material_override = rock
	_world.add_child(im)
	var cm2 := MeshInstance3D.new()
	caps.generate_normals()
	cm2.mesh = caps.commit()
	cm2.material_override = grass
	_world.add_child(cm2)
	# the falls: streaked white water thinning to spray, they pour off into nothing (scripts/vfx/waterfall_fx.gd)
	var fm := preload("res://scripts/vfx/waterfall_fx.gd").sheet(true)
	var fmi := MeshInstance3D.new()
	fmi.mesh = falls.commit()
	fmi.material_override = fm
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(fmi)
	# crystals
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.6
	cyl.height = 2.0
	cyl.radial_segments = 6
	cyl.rings = 1
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.6, 0.45, 1.0, 0.85)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = Color(0.55, 0.3, 1.0)
	cmat.emission_energy_multiplier = 2.4
	cmat.roughness = 0.1
	_multimesh(cyl, crystals, cmat, 900.0, false)
	# hovering rubble: bobs and turns slowly in the vertex shader, each piece on its own phase
	var dsh := Shader.new()
	dsh.code = """shader_type spatial;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
	float a = TIME * 0.3 + ph;
	VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
	VERTEX.y += sin(TIME * 0.6 + ph) * 0.8 / max(length(MODEL_MATRIX[1].xyz), 0.01);
}
void fragment() { ALBEDO = vec3(0.36, 0.34, 0.4); ROUGHNESS = 0.95; }"""
	var dm := ShaderMaterial.new()
	dm.shader = dsh
	var rk := SphereMesh.new()
	rk.radius = 1.0
	rk.height = 1.6
	rk.radial_segments = 5
	rk.rings = 3
	_multimesh(rk, debris, dm, 800.0, false)
	Flora.vines(self, sources)
	# a cold glow from the crystals under each named island
	for f in floats:
		var p := _loc(f.x, f.z)
		var l := OmniLight3D.new()
		l.light_color = Color(0.6, 0.4, 1.0)
		l.light_energy = 2.0
		l.omni_range = float(f.r) * 2.5
		l.position = Vector3(p.x, float(f.top) - float(f.r) * 1.2, p.y)
		_world.add_child(l)

## a small torn-off islet: a jagged cone under a grassed cap
func _islet(under: SurfaceTool, cap: SurfaceTool, p: Vector2, r: float, top: float, rng: RandomNumberGenerator) -> void:
	const SEG := 9
	var depth := r * (1.3 + rng.randf() * 0.8)
	var rim: Array[Vector3] = []
	for i in SEG:
		var a := i * TAU / SEG
		var j := 1.0 + (rng.randf() - 0.5) * 0.35
		rim.append(Vector3(p.x + cos(a) * r * j, top, p.y + sin(a) * r * j))
	var mid: Array[Vector3] = []
	for i in SEG:
		var a := i * TAU / SEG
		mid.append(Vector3(p.x + cos(a) * r * 0.55 * (0.8 + rng.randf() * 0.4), top - depth * 0.45, p.y + sin(a) * r * 0.55 * (0.8 + rng.randf() * 0.4)))
	var tip := Vector3(p.x + rng.randf_range(-r, r) * 0.25, top - depth, p.y + rng.randf_range(-r, r) * 0.25)
	for i in SEG:
		var i2 := (i + 1) % SEG
		for v in [rim[i], mid[i], rim[i2], rim[i2], mid[i], mid[i2], mid[i], tip, mid[i2]]:
			under.add_vertex(v)
		for v in [Vector3(p.x, top + r * 0.08, p.y), rim[i2] + Vector3(0, 0.3, 0), rim[i] + Vector3(0, 0.3, 0)]:
			cap.add_vertex(v)

## street lights along the roads at night (the wet-neon city frames): a glowing head every 24 m on both kerbs
## every road's segments (and the buildings) in 32 m buckets, so a lamp post can see it would stand in another road's lanes,
## a junction, a highway deck or a house (owner, Nov 23: "lightpost ... showing up in the middle of road freeways and roads")
var _seg_grid := {}
func _index_segments() -> void:
	_seg_grid.clear()
	for r in m.roads:
		var pts: Array = r.pts
		var hw := float(r.get("w", 4.0)) * 0.5
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var lo := Vector2i(floori((minf(a.x, b.x) - hw) / 32.0), floori((minf(a.y, b.y) - hw) / 32.0))
			var hi := Vector2i(floori((maxf(a.x, b.x) + hw) / 32.0), floori((maxf(a.y, b.y) + hw) / 32.0))
			for gj in range(lo.y, hi.y + 1):
				for gi in range(lo.x, hi.x + 1):
					var key := Vector2i(gi, gj)
					if not _seg_grid.has(key):
						_seg_grid[key] = []
					_seg_grid[key].append([a, b, hw])
	for bd in m.buildings:
		var c := _loc(bd[0], bd[1])
		var rr := maxf(float(bd[2]), float(bd[3]))
		var key2 := Vector2i(floori(c.x / 32.0), floori(c.y / 32.0))
		if not _seg_grid.has(key2):
			_seg_grid[key2] = []
		_seg_grid[key2].append([c, c, rr])

func _lamp_ok(q: Vector2) -> bool:
	if _h(q.x, q.y) < _water + 0.3:
		return false      # a post in the river (a bridge's own lamps are its railings)
	for gj in range(-1, 2):
		for gi in range(-1, 2):
			for sg in _seg_grid.get(Vector2i(floori(q.x / 32.0) + gi, floori(q.y / 32.0) + gj), []):
				var a: Vector2 = sg[0]
				var b: Vector2 = sg[1]
				var ab := b - a
				var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				if q.distance_to(a + ab * t) < float(sg[2]) + 0.5:
					return false
	return true

func _build_lamps() -> void:
	if _style.night < 0.5:
		return
	_index_segments()
	var xf: Array[Transform3D] = []
	for r in m.roads:
		if not (r.cls in ["street", "main", "bridge"]) or xf.size() > 3000:
			continue
		var pts: Array = r.pts
		var off := float(r.w) / 2.0 + 0.8
		var carry := 0.0
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var L := a.distance_to(b)
			if L < 0.01:
				continue
			var d := (b - a) / L
			var n := Vector2(-d.y, d.x)
			var t := carry
			while t < L:
				for sd in [-1.0, 1.0]:
					var q: Vector2 = a + d * t + n * off * sd
					if _lamp_ok(q):
						xf.append(Transform3D(Basis(), Vector3(q.x, _h(q.x, q.y) + 6.0, q.y)))
				t += 24.0
			carry = t - L
	for p in m.pavements:
		if p[5] != "street" or xf.size() > 4000:
			continue
		var c := _loc(p[0], p[1])
		var long := maxf(float(p[2]), float(p[3]))
		var along_x := float(p[2]) >= float(p[3])
		var t := -long
		while t < long:
			for sd in [-1.0, 1.0]:
				var q: Vector2 = c + (Vector2(t, sd * (float(p[3]) + 0.6)) if along_x else Vector2(sd * (float(p[2]) + 0.6), t))
				if _lamp_ok(q):
					xf.append(Transform3D(Basis(), Vector3(q.x, _h(q.x, q.y) + 6.0, q.y)))
			t += 24.0
	if xf.is_empty():
		return
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# sodium heads in every city: the Neon boards light their streets amber too, with the neon on the buildings
	mat.albedo_color = Color(1.0, 0.72, 0.4) if _style.neon > 0.5 else Color(1.0, 0.82, 0.55)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 4.0
	_multimesh(sm, xf, mat)
	# the posts under the heads (they hung in the air on their own — polish, Nov 21)
	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.09
	post.height = 6.0
	post.radial_segments = 6
	post.rings = 1
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.16, 0.17, 0.19)
	pm.roughness = 0.5
	pm.metallic = 0.6
	var posts: Array[Transform3D] = []
	for t in xf:
		posts.append(Transform3D(Basis(), t.origin - Vector3(0, 3.0, 0)))
	_multimesh(post, posts, pm, 300.0, false)
	# and the pool each one throws on the wet street under it (night_fx.gd's additive pools, one multimesh): the
	# boards' amber-lit roads, which the heads alone left dark (Nov 18 Neon pass)
	if map_id in ["neon-city", "nexus"]:
		var pools: Array = []
		for t in xf:
			pools.append([t.origin - Vector3(0, 5.95, 0), mat.albedo_color, 7.0])
		preload("res://scripts/city/night_fx.gd")._pools(_world, pools, 1.3)

var _labels: Array = []
var _declutter_t := 0.0

## place names that never pile up: every few frames the nearer, more important names win their spot on screen
func _declutter() -> void:
	if _cam == null:
		return
	var placed: Array[Rect2] = []
	var vs := _vp.get_visible_rect().size
	# names are sized against the view's height: on an upright phone that made them as wide as the screen, so they
	# shrink with a narrow view
	var shrink := clampf(vs.x / maxf(vs.y, 1.0) * 1.4, 0.55, 1.0)
	var order := _labels.duplicate()
	order.sort_custom(func(a, b): return a.rank < b.rank or (a.rank == b.rank and a.node.global_position.distance_to(_cam.global_position) < b.node.global_position.distance_to(_cam.global_position)))
	for e in order:
		var l: Label3D = e.node
		if bool(l.get_meta("hidden", false)):
			l.visible = false
			continue
		var wp := l.global_position
		if _cam.is_position_behind(wp) or wp.distance_to(_cam.global_position) > l.visibility_range_end:
			l.visible = false
			continue
		l.pixel_size = float(l.get_meta("px", l.pixel_size)) * shrink
		var sp := _cam.unproject_position(wp)
		# the name's real size on screen: a fixed-size Label3D is pixel_size × font_size tall at one metre, so a fraction
		# of the view's height. The old guess (11 px a letter) was a third of the real width on a phone, so names that
		# looked apart to the guess sat on top of each other (owner's phone test, Nov 9)
		var gh := l.pixel_size * float(l.font_size) / (2.0 * tan(deg_to_rad(_cam.fov) * 0.5)) * vs.y
		var w := float(l.text.length()) * gh * 0.56 + gh * 0.8
		var r := Rect2(sp - Vector2(w / 2.0, gh * 0.65), Vector2(w, gh * 1.3))
		var ok := Rect2(Vector2.ZERO, vs).intersects(r)
		for q in placed:
			if q.intersects(r):
				ok = false
				break
		l.visible = ok
		if ok:
			placed.append(r)

func _build_labels() -> void:
	_labels.clear()
	for p in m.pois:
		if int(p.rank) > 2:
			continue
		var at := _loc(p.x, p.z)
		var y := _h(at.x, at.y)
		var fl := _floating_top(p.x, p.z)
		if fl > -INF:
			y = fl
		var l := Label3D.new()
		l.text = p.name
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.0016
		l.set_meta("px", 0.0016)
		l.font_size = 30
		l.outline_size = 10
		l.modulate = Color(Data.styles.poi.get(p.cat, {"color": "#ffffff"}).color).lightened(0.45)
		l.outline_modulate = Color(0.02, 0.05, 0.09, 0.9)
		l.no_depth_test = true    # over the towers: a name half behind a building could not be read (the declutter keeps them apart)
		l.position = Vector3(at.x, maxf(y, _water) + 9.0, at.y)
		l.visibility_range_end = 1200.0 if int(p.rank) == 0 else (420.0 if int(p.rank) == 1 else 180.0)
		l.set_meta("cat", String(p.get("cat", "")))
		_world.add_child(l)
		_labels.append({"node": l, "rank": int(p.rank)})
	_fit_labels()

## the POI labels are sized for the city overview; on foot (STREET / PLAY) they shrink to a street sign, show only
## nearby, and the transit stations stay out of the way altogether
func _fit_labels() -> void:
	var foot := mode == Mode.STREET or mode == Mode.PLAY
	for e in _labels:
		var l := e.node as Label3D
		var rank := int(e.rank)
		var cat := String(l.get_meta("cat", ""))
		if foot:
			l.pixel_size = 0.0007
			l.set_meta("px", 0.0007)
			l.font_size = 22
			l.outline_size = 6
			l.visibility_range_end = 220.0 if rank == 0 else (110.0 if rank == 1 else 60.0)
			l.set_meta("hidden", cat in ["station", "transit"])
			l.visible = not bool(l.get_meta("hidden"))
		else:
			l.pixel_size = 0.0016
			l.set_meta("px", 0.0016)
			l.font_size = 30
			l.outline_size = 10
			l.visibility_range_end = 1200.0 if rank == 0 else (420.0 if rank == 1 else 180.0)
			l.set_meta("hidden", false)
			l.visible = true

func _floating_top(x: float, z: float) -> float:
	for f in m.get("floating", []):
		if Vector2(x - f.x, z - f.z).length() < f.r:
			return f.top
	return -INF

# ---------------- cameras ----------------

func set_mode(md: Mode) -> void:
	mode = md
	_mode_btn.text = "3D CITY" if mode == Mode.STREET else "STREET VIEW"
	_mode_btn.visible = mode != Mode.PLAY
	# a mission draws its own HUD over the view
	if _head:
		_head.visible = mode != Mode.PLAY
	if _zoom_buttons:
		_zoom_buttons.visible = mode != Mode.PLAY
	if _jump:
		_jump.visible = mode != Mode.PLAY
	_pad_city.visible = mode == Mode.CITY
	_pad_street.visible = mode == Mode.STREET
	if _gps:
		_gps.visible = mode == Mode.STREET
	_fit_labels()
	if _barks:
		_barks.visible = mode == Mode.STREET
	if mode == Mode.STREET or mode == Mode.PLAY:
		_stand_near(Vector2(_target.x, _target.z))
	if mode == Mode.PLAY:
		return   # a mission (scripts/mission/descent.gd) owns the camera and the input
	_apply_cam()

# ---------------- play (the Fracture Descent missions walk the regions with the on-foot operator) ----------------
func world() -> Node3D:
	return _world
## the map coordinates of this view's local origin (local = map − origin): the waypoint and the map's YOU use map ones
func origin() -> Vector2:
	return Vector2(_ox, _oz)
func camera() -> Camera3D:
	return _cam
## the region is drawn at night (its style)
func is_night() -> bool:
	return float(_style.get("night", 0.0)) > 0.5
func span() -> float:
	return _span
## the open sea and the ground skirt re-centred under a point (Skyways aircraft fly without a limit): the sea's shader
## works in world space, so moving its plane never slides the waves. Snapped to 64 m steps.
var _sea: Node3D
var _skirt: Node3D
func follow_horizon(lx: float, lz: float) -> void:
	var x := snappedf(lx, 64.0)
	var z := snappedf(lz, 64.0)
	for n in [_sea, _skirt]:
		if n:
			n.position.x = x
			n.position.z = z
## where Street View would stand: open ground near the place the region opened at
## the street-mode eye moved to a point, looking along a yaw (the shot hook eye:…)
func set_eye(x: float, z: float, yaw: float) -> void:
	_eye = Vector3(x, _ground(x, z) + EYE, z)
	_look_yaw = yaw
	_apply_cam()
func stand_point() -> Vector3:
	return Vector3(_eye.x, _ground(_eye.x, _eye.z), _eye.z)
## walkable height at a local point (operator_player.gd ground_at). Off the map (where Skyways aircraft fly on, Nov 18)
## it is the open sea, not the map's edge heights stretched out to the horizon.
func ground(lx: float, lz: float) -> float:
	if _off_map(lx, lz):
		return _water + 0.4
	return _ground(lx, lz)

## the ground under (x, z) for a body whose feet are at `y`: a highway or bridge deck counts only when the feet are at
## its height or above (within DECK_REACH below it, for the ramps) — `ground` takes the highest deck, so walking under
## an overpass lifted the operator 17 m up onto it (Neon City, the Descent's walk to the core, Nov 28)
const DECK_REACH := 1.5
func ground_below(lx: float, lz: float, y: float) -> float:
	if _off_map(lx, lz):
		return _water + 0.4
	return _ground(lx, lz, y)
## the terrain height alone (below the water where the sea is) and the sea level, for boats and subs
func terrain(lx: float, lz: float) -> float:
	if _off_map(lx, lz):
		return _water - 18.0
	return _h(lx, lz)
func _exit_tree() -> void:
	Sound.underwater(0.0)

func water_level() -> float:
	return _water

## no crater at q (region-local x, z) within `pad`: a road's ribbon or a building's footprint is there
func crater_blocked(q: Vector2, pad: float) -> bool:
	_road_kinds_now()
	if _on_other_road(q, -1, pad):
		return true
	for bd in m.buildings:
		var c := _loc(bd[0], bd[1])
		if q.distance_to(c) < maxf(float(bd[2]), float(bd[3])) * 0.75 + pad:
			return true
	return false

## a blast on the land (region-local): a crater where it meets open ground, a cave where it meets a cliff, a tunnel's next
## bite inside one (craters.gd; computers with Voxel Tools)
func crater(at: Vector3, radius: float) -> bool:
	return _craters != null and _craters.blast(at, radius)

## the rock ahead is a wall for a walker in a blasted cave, feet at `feet` (not a step up onto the clifftop)
func cave_wall(lx: float, lz: float, feet: float) -> bool:
	return _craters != null and _craters.wall_at(lx, lz, feet)

## inside a blast's carving (a crater, a cave, a tunnel): rockets and grenades fly on through
func carved(p: Vector3) -> bool:
	return _craters != null and not _craters.craters.is_empty() and p.y < _h(p.x, p.z) and not _craters.solid(p)

## what a foot lands on here (operator_player.gd footsteps, Nov 22): "step" (paving, rock, the city), "step_grass",
## "step_dirt", "step_sand", "step_snow" or "step_water", from the map's land cover
const STEP_FOR := { "beach": "step_sand", "desert": "step_sand", "dunes": "step_sand", "sandstone": "step_sand", "wash": "step_sand",
	"meadow": "step_grass", "grass": "step_grass", "forest": "step_grass", "denseForest": "step_grass", "crop": "step_grass",
	"scrub": "step_dirt", "dirt": "step_dirt", "ash": "step_dirt", "marsh": "step_water", "shallow": "step_water", "river": "step_water",
	"lake": "step_water", "reef": "step_water", "snow": "step_snow", "ice": "step_snow" }
var _cover_bytes := PackedByteArray()
var _cover_w := 0
func surface(lx: float, lz: float) -> String:
	if _off_map(lx, lz) or over_water(lx, lz):
		return "step_water"
	if shore_n > 0 and Beaches.sand_at(self, lx, lz) > 0.5:
		return "step_sand"
	return String(STEP_FOR.get(cover_at(lx, lz), "step"))

## the map's land cover under a point ("grass", "crop", "dirt" …; "" off the map or without data)
func cover_at(lx: float, lz: float) -> String:
	if _off_map(lx, lz):
		return ""
	if _cover_w == 0:
		var img := Data.image("maps/%s.data.pngb" % map_id)
		if img == null:
			_cover_w = -1
		else:
			img = img.duplicate()
			img.convert(Image.FORMAT_RGB8)
			_cover_w = img.get_width()
			_cover_bytes = img.get_data()
	if _cover_w <= 0:
		return ""
	var i := clampi(int((lx / _span + 0.5) * _cover_w), 0, _cover_w - 1)
	var j := clampi(int((lz / _span + 0.5) * _cover_w), 0, _cover_w - 1)
	var covers: Array = Data.styles.get("covers", [])
	var cv := int(_cover_bytes[(j * _cover_w + i) * 3])
	return String(covers[cv]) if cv < covers.size() else ""
func over_water(lx: float, lz: float) -> bool:
	if _off_map(lx, lz):
		return true
	return _h(lx, lz) < _water - 0.3

## out past the map's square (or anywhere, while the land is hidden for open-sea flight)
func _off_map(lx: float, lz: float) -> bool:
	if _open_sea:
		return true
	var half := _span * 0.5 + 1.0
	return absf(lx) > half or absf(lz) > half

## open-sea flight (skyways_view.gd world flight, Nov 18): between continents the region's land, buildings, trees and
## labels are hidden and only the sky, the sea and its floor remain, so the craft's frame can be re-centred on it freely
var _open_sea := false
var _land: Array = []
var _tree_pts := PackedVector2Array()   # where the trees stand (some may have been dealt out to a species), for Street View
var _gps: Control
func set_open_sea(on: bool) -> void:
	_open_sea = on
	for n in _land:
		if is_instance_valid(n) and n is Node3D:
			(n as Node3D).visible = not on
	if _barks:
		_barks.visible = false if on else _barks.visible
func is_open_sea() -> bool:
	return _open_sea
## a local point back to the map's own (world) coordinates
func map_point(lx: float, lz: float) -> Vector2:
	return Vector2(lx + _ox, lz + _oz)
## the buildings as world boxes (local space, metres from the region centre), for the on-foot movers to slide around
## boxes the region's own set pieces add to the walls (region_board.gd: the overlook crag's cliffs)
var extra_boxes: Array[AABB] = []
var talus_count := 0   # boulder piles placed (Flora.talus)
func building_boxes() -> Array[AABB]:
	var out: Array[AABB] = []
	if _open_sea:
		return out
	out.append_array(extra_boxes)
	for bd in m.buildings:
		var p := _loc(bd[0], bd[1])
		var hx := float(bd[2])
		var hz := float(bd[3])
		var yaw := float(bd[4])
		var c := cos(yaw)
		var sn := sin(yaw)
		var ex := absf(hx * c) + absf(hz * sn)
		var ez := absf(hx * sn) + absf(hz * c)
		var y := _h(p.x, p.y)
		out.append(AABB(Vector3(p.x - ex, y - 2.0, p.y - ez), Vector3(ex * 2.0, _bh(bd) + 4.0, ez * 2.0)))
	return out
## a local point from a map (world) one
func local_point(x: float, z: float) -> Vector2:
	return _loc(x, z)

## stand a few metres off a place (it is often a building) on open ground, facing it
func _stand_near(at: Vector2) -> void:
	# the most open spot round it (14-30 m off, 16 bearings): the first one clear by 7 m, else the clearest — the first
	# free point used to drop you in a 2 m gap between two buildings (the Swamps' boardwalks, Nov 18)
	var best := Vector2(at.x + 12.0, at.y + 12.0)
	var best_clear := -1.0
	var boxes := building_boxes()
	for rad: float in [14.0, 22.0, 30.0]:
		for k in 16:
			var a := k * TAU / 16.0
			var q := at + Vector2(cos(a), sin(a)) * rad
			if absf(q.x) > _span * 0.5 - 4.0 or absf(q.y) > _span * 0.5 - 4.0 or _in_building(q):
				continue
			var clear := 99.0
			for tp in _tree_pts:
				if absf(tp.x - q.x) < 8.0 and absf(tp.y - q.y) < 8.0:
					clear = minf(clear, tp.distance_to(q) - 1.2)   # a trunk and its low crown
			for bx in boxes:
				var dx := maxf(maxf(bx.position.x - q.x, q.x - bx.end.x), 0.0)
				var dz := maxf(maxf(bx.position.z - q.y, q.y - bx.end.z), 0.0)
				clear = minf(clear, Vector2(dx, dz).length())
			# steep ground is where the slope rocks stand (Ember opened beside a black outcrop, Nov 22): prefer the flat
			var rise := maxf(absf(_h(q.x + 3.0, q.y) - _h(q.x - 3.0, q.y)), absf(_h(q.x, q.y + 3.0) - _h(q.x, q.y - 3.0))) / 6.0
			if rise > 0.45:
				clear = minf(clear, 1.5)
			if clear > best_clear:
				best_clear = clear
				best = q
		if best_clear >= 7.0:
			break
	_eye = Vector3(best.x, _ground(best.x, best.y) + EYE, best.y)
	_look_yaw = atan2(_eye.x - at.x, _eye.z - at.y)
	# in a dense town the place can be behind a wall 3 m away (Old Harrow, Nov 22): if the view towards it is blocked
	# within 10 m, look down the longest open line instead
	var want := Vector2(at.x - best.x, at.y - best.y).normalized()
	if _open_run(best, want, boxes) < 10.0:
		var far := 0.0
		for k in 16:
			var d := Vector2(cos(k * TAU / 16.0), sin(k * TAU / 16.0))
			var run := _open_run(best, d, boxes)
			if run > far:
				far = run
				_look_yaw = atan2(-d.x, -d.y)
	_look_pitch = 4.0

## how far you can see from p along d before a building (up to 60 m)
func _open_run(p: Vector2, d: Vector2, boxes: Array[AABB]) -> float:
	var eye_y := _ground(p.x, p.y) + EYE
	var t := 2.0
	while t < 60.0:
		var q := p + d * t
		for bx in boxes:
			if q.x > bx.position.x and q.x < bx.end.x and q.y > bx.position.z and q.y < bx.end.z:
				return t
		# rising ground blocks the view too (Ember's Street View opened on a black slope, Nov 22): a bank that climbs
		# above the eye's sight line
		if _ground(q.x, q.y) > eye_y + t * 0.12:
			return t
		t += 2.0
	return 60.0

func _in_building(q: Vector2) -> bool:
	for bd in m.buildings:
		var p := _loc(bd[0], bd[1])
		var c := cos(-float(bd[4]))
		var sn := sin(-float(bd[4]))
		var dx := q.x - p.x
		var dz := q.y - p.y
		if absf(dx * c + dz * sn) < float(bd[2]) + 1.5 and absf(-dx * sn + dz * c) < float(bd[3]) + 1.5:
			return true
	return false

## where you stand in Street View: the ground, an island top in the sky, or the deck over water
func _ground(lx: float, lz: float, feet := INF) -> float:
	var fl := _floating_top(lx + _ox, lz + _oz)
	if fl > -INF:
		return fl
	var th := _h(lx, lz)
	if _craters:
		th = _craters.floor_at(lx, lz, th, feet)   # into a crater's bowl, onto a cave's floor under the rock
	var g := maxf(th, _water + 0.4)
	# a bridge's deck carries you over the river (or the gap between Skyhaven's pinnacles); highways add hundreds of
	# deck pieces, so look only at the pieces bucketed in this 32 m cell
	if _deck_grid_n != _decks.size():
		_index_decks()
	for di in _deck_grid.get(Vector2i(floori(lx / 32.0), floori(lz / 32.0)), []):
		var b: Array = _decks[di]
		var a: Vector2 = b[0]
		var e: Vector2 = b[1]
		var ab := e - a
		var t := clampf((Vector2(lx, lz) - a).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
		if Vector2(lx, lz).distance_to(a + ab * t) <= float(b[4]):
			var dy := lerpf(float(b[2]), float(b[3]), t) + 0.12
			if dy <= feet + DECK_REACH:
				g = maxf(g, dy)
	return g
## the ground's contact shadow (realism pass, Nov 24; terrain3d.gdshader occ_tex): every building's footprint dark, fading
## out over a few metres round it (wider round taller ones) — a soft occlusion map at ~1 m a texel, max 512², built
## once per region
func _contact_occlusion() -> ImageTexture:
	var bs: Array = m.get("buildings", [])
	if bs.is_empty():
		return null
	var n := clampi(int(_span / 1.0), 128, 512)
	var px := _span / float(n)
	var occ := PackedFloat32Array()
	occ.resize(n * n)
	occ.fill(1.0)
	for bd in bs:
		var p := _loc(bd[0], bd[1])
		var hx := float(bd[2])
		var hz := float(bd[3])
		var yaw := float(bd[4])
		var c := cos(yaw)
		var sn := sin(yaw)
		var fall := clampf(2.5 + _bh(bd) * 0.06, 2.5, 7.0)
		var ex := absf(hx * c) + absf(hz * sn) + fall
		var ez := absf(hx * sn) + absf(hz * c) + fall
		var i0 := maxi(0, int((p.x - ex) / px + n * 0.5))
		var i1 := mini(n - 1, int((p.x + ex) / px + n * 0.5))
		var j0 := maxi(0, int((p.y - ez) / px + n * 0.5))
		var j1 := mini(n - 1, int((p.y + ez) / px + n * 0.5))
		for j in range(j0, j1 + 1):
			var lz := (float(j) + 0.5 - n * 0.5) * px - p.y
			for i in range(i0, i1 + 1):
				var lx := (float(i) + 0.5 - n * 0.5) * px - p.x
				# into the building's own frame: distance outside its footprint
				var u := absf(lx * c - lz * sn) - hx
				var v := absf(lx * sn + lz * c) - hz
				var d := Vector2(maxf(u, 0.0), maxf(v, 0.0)).length()
				var o := 0.35 + 0.65 * smoothstep(0.0, fall, d)
				var k := j * n + i
				if o < occ[k]:
					occ[k] = o
	var bytes := PackedByteArray()
	bytes.resize(n * n)
	for k in n * n:
		bytes[k] = int(clampf(occ[k], 0.0, 1.0) * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, bytes))

## the land's own shadow from the sun (owner, Jan 2: "match the reference images ... shadows"): the ground casts no shadow
## map (its triangles in every cascade cost more than the rest of a region), so ridges, mesas and cliffs threw no shade and
## the long mountain shadows of every board were missing. The sun is fixed once a region loads, so the shade is swept once
## over the height grid: walking from the sun's side, each point keeps the highest line of sight a ridge upstream left
## (dropping by tan(elevation) a metre), and is in shadow where that line passes over it. terrain3d.gdshader `sun_tex`
## masks only the sun (light()), so the shade keeps the sky light and stays blue-grey, not black.
func _terrain_sun_shadow() -> ImageTexture:
	if _hn < 16 or _heights.size() < _hn * _hn:
		return null
	var el := deg_to_rad(clampf(float(_style.sun_el), 2.0, 89.0))
	var b := Basis.from_euler(Vector3(-el, deg_to_rad(-float(_style.get("sun_az", 35.0))), 0.0))
	var to_sun := Vector2(b.z.x, b.z.z)
	if to_sun.length() < 0.01:
		return null
	to_sun = to_sun.normalized()
	var n := _hn
	var cell := _span / float(n - 1)
	var along_x := absf(to_sun.x) >= absf(to_sun.y)
	# one step goes a whole cell along the main axis and a fraction across it
	var st := to_sun / (absf(to_sun.x) if along_x else absf(to_sun.y))
	var drop := st.length() * cell * tan(el)
	var line := PackedFloat32Array()   # the sight line height at each grid point
	line.resize(n * n)
	var out := PackedByteArray()
	out.resize(n * n)
	var si := 1 if st.x > 0.0 else -1
	var sj := 1 if st.y > 0.0 else -1
	for a in n:
		# the main axis runs from the sun's side inward
		var m0 := (n - 1 - a) if (si if along_x else sj) > 0 else a
		for c in n:
			var i := m0 if along_x else c
			var j := c if along_x else m0
			var h := _heights[j * n + i]
			# the upstream point, toward the sun: one cell along, a fraction across (linear between two grid points)
			var ui := float(i) + st.x
			var uj := float(j) + st.y
			var up := -INF
			if ui >= 0.0 and uj >= 0.0 and ui <= n - 1 and uj <= n - 1:
				var i0 := int(ui)
				var j0 := int(uj)
				var i1 := mini(i0 + 1, n - 1)
				var j1 := mini(j0 + 1, n - 1)
				if along_x:
					up = lerpf(line[j0 * n + i0], line[j1 * n + i0], uj - j0)
				else:
					up = lerpf(line[j0 * n + i0], line[j0 * n + i1], ui - i0)
				up -= drop
			line[j * n + i] = maxf(h, up)
			# soft edge over the first two metres under the line (the grid is coarse; a hard step would show its cells)
			out[j * n + i] = int(255.0 * (1.0 - smoothstep(0.0, 2.0 + cell * 0.15, up - h)))
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, out))

## bridge decks you can walk: [from, to, deck y at each end, half width] in local metres (the bridge roads)
var _decks: Array = []
var _deck_grid := {}
var _deck_grid_n := -1

func _index_decks() -> void:
	_deck_grid.clear()
	_deck_grid_n = _decks.size()
	for k in _decks.size():
		var a: Vector2 = _decks[k][0]
		var e: Vector2 = _decks[k][1]
		var r := float(_decks[k][4])
		for j in range(floori((minf(a.y, e.y) - r) / 32.0), floori((maxf(a.y, e.y) + r) / 32.0) + 1):
			for i in range(floori((minf(a.x, e.x) - r) / 32.0), floori((maxf(a.x, e.x) + r) / 32.0) + 1):
				var key := Vector2i(i, j)
				if not _deck_grid.has(key):
					_deck_grid[key] = []
				_deck_grid[key].append(k)

## real 3D grass round the camera on every grassy cover (scripts/vfx/grass_field.gd; owner, Nov 23 "make the grass look
## real"), kept off every road and bridge by a 2 m road mask; autumn turns the tips gold, winter has none
var _road_mask := PackedByteArray()
var _road_mask_n := 0
func _build_grass_field() -> void:
	if map_id in ["thalassia", "storm"] or season == 3:
		return
	_road_mask_n = int(ceil(_span / 2.0)) + 1
	_road_mask.resize(_road_mask_n * _road_mask_n)
	_road_mask.fill(0)
	for r in m.roads:
		var pts: Array = r.pts
		var hw := float(r.get("w", 4.0)) * 0.5 + 1.2
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(a.distance_to(b) / 1.5))
			for k in steps + 1:
				var c := a.lerp(b, float(k) / steps)
				var ci := int((c.x / _span + 0.5) * (_road_mask_n - 1))
				var cj := int((c.y / _span + 0.5) * (_road_mask_n - 1))
				var rr := int(ceil(hw / 2.0))
				for dj in range(-rr, rr + 1):
					for di in range(-rr, rr + 1):
						var ii := ci + di
						var jj := cj + dj
						if ii >= 0 and jj >= 0 and ii < _road_mask_n and jj < _road_mask_n:
							_road_mask[jj * _road_mask_n + ii] = 1
	var g := preload("res://scripts/vfx/grass_field.gd").new()
	# the green lands' fuller fields and wildflower drifts (grass_field.gd lush / flowers; owner Jan 2 13:48)
	var lf: Dictionary = LUSH.get(map_id, {})
	var sn := current_season() if map_id not in EVERGREEN else 1
	if not lf.is_empty() and sn != 3:
		g.lush = float(lf.lush)
		var fl: PackedColorArray = []
		if sn != 2:      # autumn: the flowers are over
			for h in lf.flowers:
				fl.append(Color(String(h)))
		g.flowers = fl
	_world.add_child(g)
	_grass_field = g
	g.world_off = Vector2(_ox, _oz)
	var col := _grass_colours()
	g.setup(_grass_here, func(x: float, z: float) -> float: return _ground(x, z), col[0], col[1], Color(0.62, 0.56, 0.3), _grass_kind)
	g.colours(col[0], col[1], col[2], col[3])
	if _ground_mat and g.visible:
		_ground_mat.set_shader_parameter("grass_near", g.radius)
	if _ground_mat:
		_ground_mat.set_shader_parameter("lush_amt", g.lush)

var _grass_field: Node
## the green lands: how much fuller the grass (0..1) and the wildflowers' colours (Jan 2 13:48, "Do what you can do":
## the owner's lush fantasy clip and the Eldergrove key art — red and pink drifts, white, a glowing blue)
const LUSH := {
	"eldergrove": { "lush": 1.0, "flowers": ["#e0284a", "#ff5c9a", "#f4f0e6", "#5aa8ff", "#ff7a3a"] },
	"veridan": { "lush": 0.8, "flowers": ["#ff6fa8", "#f6f2ea", "#ffd84a"] },
	"riverdale": { "lush": 0.5, "flowers": ["#ffd84a", "#f6f2ea"] },
	"old-harrow": { "lush": 0.6, "flowers": ["#a070d0", "#f6f2ea"] },
	"goldenreach": { "lush": 0.6, "flowers": ["#ffc23a", "#ff8a2a", "#f6f2ea"] },
	"skyhaven": { "lush": 0.5, "flowers": ["#f6f2ea", "#9ccaff"] },
}
## the farmland plot's kind at a world point, as terrain3d.gdshader picks it (0..1: grain, green rows, ploughing, stubble)
static func crop_plot(wx: float, wz: float) -> float:
	var plot := (Vector2(wx, wz) / 55.0).floor()
	return fposmod(plot.x * 0.75487766 + plot.y * 0.56984029 + 0.13, 1.0)
## which way the plot's rows run: true = crests at fixed x (rows along z)
static func crop_rows_x(wx: float, wz: float) -> bool:
	var plot := (Vector2(wx, wz) / 55.0).floor()
	return fposmod(plot.x * 0.56984029 + plot.y * 0.75487766 + 0.71, 1.0) > 0.5
## the blades' colours from the ground's own (the palette as the season has it): rooted in the sward's colour, lighter
## at the tip; the grain in the fields from the crop colour (Nov 28 — the blades were a fixed dark green on any ground)
func _grass_colours() -> Array:
	var covers: Array = Data.styles.get("covers", [])
	var pal: PackedVector3Array = _ground_mat.get_shader_parameter("pal") if _ground_mat else PackedVector3Array()
	var gi := covers.find("grass")
	var ci := covers.find("crop")
	var gv: Vector3 = pal[gi] if gi >= 0 and gi < pal.size() else Vector3(0.34, 0.43, 0.21)
	var cv: Vector3 = pal[ci] if ci >= 0 and ci < pal.size() else Vector3(0.75, 0.64, 0.27)
	var tv := _style.get("tint", Vector3.ONE) as Vector3
	var g := Color(gv.x * tv.x, gv.y * tv.y, gv.z * tv.z)
	var c := Color(cv.x * tv.x, cv.y * tv.y, cv.z * tv.z)
	return [g.darkened(0.1), g.lightened(0.32), c.darkened(0.4), c.lightened(0.15)]

## what grows here for the grass field: 2 grain in a field, 3 the forest floor, 1 grass
func _grass_kind(lx: float, lz: float) -> int:
	var cv := cover_at(lx, lz)
	if cv == "crop":
		# the same plots as the ground shader's farmland (terrain3d.gdshader i_crop): grain stands only where the plot
		# is ripe grain or green rows (green blades), none on fresh ploughing, short on stubble
		var k := crop_plot(lx + _ox, lz + _oz)
		var rx := crop_rows_x(lx + _ox, lz + _oz)
		if k < 0.4:
			return 2 if rx else 5      # grain, in rows
		if k < 0.68:
			return 7 if rx else 8      # green rows: green blades, in rows
		if k < 0.86:
			return 0                   # fresh ploughing: bare
		return 4 if rx else 6          # stubble
	if cv == "forest" or cv == "denseForest":
		return 3
	return 1

## circles (local x, z, radius) the region's set pieces stand on, where no grass grows (region_board.gd: the overlook
## crag — blades sprouted out of its bare rock cap)
var grass_holes: Array[Vector3] = []
func _grass_here(lx: float, lz: float) -> bool:
	if _off_map(lx, lz):
		return false
	for gh in grass_holes:
		if Vector2(lx - gh.x, lz - gh.y).length() < gh.z:
			return false
	var ii := int((lx / _span + 0.5) * (_road_mask_n - 1))
	var jj := int((lz / _span + 0.5) * (_road_mask_n - 1))
	if ii < 0 or jj < 0 or ii >= _road_mask_n or jj >= _road_mask_n or _road_mask[jj * _road_mask_n + ii] == 1:
		return false
	if shore_n > 0 and Beaches.sand_at(self, lx, lz) > 0.35:
		return false
	if shore_n > 0 and absf(_h(lx + 1.0, lz) - _h(lx - 1.0, lz)) + absf(_h(lx, lz + 1.0) - _h(lx, lz - 1.0)) > 2.6:
		return false        # no blades up a bluff's face (it is rock)
	return surface(lx, lz) == "step_grass" and _h(lx, lz) > _water + 0.25

## the generated road network (tools/gen_road_net.gd → data/road_net.json; owner, Nov 23 "Generate roads and highway"):
## roads to every place and an expressway across the bigger regions, added to the region's own roads
static var _road_net: Dictionary = {}
func _add_road_net(id: String) -> void:
	if _road_net.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_net.json")) if FileAccess.file_exists("res://data/road_net.json") else null
		_road_net = d if d is Dictionary else { "_": [] }
	var extra: Array = _road_net.get(id, [])
	if extra.is_empty():
		return
	m = m.duplicate()
	m.roads = (m.get("roads", []) as Array) + _off_existing(m.get("roads", []), extra)

## The generated roads (gen_road_net.gd) sometimes run right beside a road the map already has, leaving two ribbons with
## a strip of grass and a green spike between them (the Verdant trail, Nov 28 "clean up those scenes"): a generated
## road keeps only the stretches that are off the existing roads, plus the one segment that joins each stretch on.
## Highways are left whole (they ride their own deck). Map units are metres.
static func _off_existing(roads: Array, extra: Array) -> Array:
	var grid := {}
	for r in roads:
		var pts: Array = r.get("pts", [])
		var hw := float(r.get("w", 4.0)) * 0.5
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			for gj in range(floori((minf(a.y, b.y) - hw) / 32.0), floori((maxf(a.y, b.y) + hw) / 32.0) + 1):
				for gi in range(floori((minf(a.x, b.x) - hw) / 32.0), floori((maxf(a.x, b.x) + hw) / 32.0) + 1):
					var key := Vector2i(gi, gj)
					if not grid.has(key):
						grid[key] = []
					grid[key].append([a, b, hw])
	var near := func(q: Vector2, reach: float) -> bool:
		for gj in range(-1, 2):
			for gi in range(-1, 2):
				for sg in grid.get(Vector2i(floori(q.x / 32.0) + gi, floori(q.y / 32.0) + gj), []):
					var a: Vector2 = sg[0]
					var ab: Vector2 = sg[1] - a
					var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					if q.distance_to(a + ab * t) < float(sg[2]) + reach:
						return true
		return false
	var out := []
	for r in extra:
		if String(r.get("cls", "")) == "highway":
			out.append(r)
			continue
		var pts: Array = r.get("pts", [])
		var reach := float(r.get("w", 4.0)) * 0.5 + 3.0
		# walk the road every 4 m; a point is "on" an existing road when its ribbon would touch one
		var dense: Array = []
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var n := maxi(1, ceili(a.distance_to(b) / 4.0))
			for k in n:
				dense.append(a.lerp(b, float(k) / n))
		if pts.size() > 0:
			dense.append(Vector2(pts[-1][0], pts[-1][1]))
		var on: Array[bool] = []
		for q in dense:
			on.append(near.call(q, reach))
		var run: Array = []
		for i in dense.size():
			# keep a point that is off the roads, or that joins a kept neighbour on (so the stretch meets the road)
			var keep := not on[i] or (i > 0 and not on[i - 1]) or (i + 1 < dense.size() and not on[i + 1])
			if keep:
				run.append([dense[i].x, dense[i].y])
			elif run.size() >= 2:
				var piece: Dictionary = r.duplicate()
				piece.pts = run
				out.append(piece)
				run = []
			else:
				run = []
		if run.size() >= 2:
			var piece2: Dictionary = r.duplicate()
			piece2.pts = run
			out.append(piece2)
	return out

## the highways (exported and generated): a deck that rides the ground but never dips with it — dips and water are
## crossed on fill (retaining walls) or a bridge (piers), never in a cutting — with jersey barriers, lane paint, a
## median of lamps and, at night, neon trim along the barrier tops (the boards' lit expressway). The deck is walkable
## and drivable where it stands above the ground (_decks). Two draws: the concrete/asphalt mesh and the glowing trim.
func _build_highways() -> void:
	var st := SurfaceTool.new()
	# the deck tops in the road kit's surface (owner, Dec 6: "take over and fix all the roads"): UV across / along,
	# UV2.x the half width; the lane paint stays the strips below
	var hk := SurfaceTool.new()
	hk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_hk := false
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var any_glow := false
	var night: float = _style.night
	var neon_col := Color(0.62, 0.25, 1.0) if float(_style.neon) > 0.0 or map_id == "neon-city" else Color(0.25, 0.75, 1.0)
	var asphalt := Color("#3a3d42")
	var paint := Color(0.86, 0.86, 0.82)
	var yellow := Color(0.9, 0.72, 0.2)
	var concrete := Color(0.55, 0.55, 0.53)
	var wall := Color(0.42, 0.42, 0.41)
	var sign_green := Color(0.05, 0.36, 0.18)
	for r in m.roads:
		if r.cls != "highway":
			continue
		var pts: Array = r.pts
		if pts.size() < 2:
			continue
		var w := maxf(10.0, float(r.w))
		var line: Array[Vector2] = []
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(a.distance_to(b) / 6.0))
			for k in steps:
				line.append(a.lerp(b, float(k) / steps))
		line.append(_loc(pts[-1][0], pts[-1][1]))
		var n := line.size()
		if n < 2:
			continue
		# a normal at every point (mitred between the two segments) so the deck, paint and barriers run on through curves
		var nrms: Array[Vector2] = []
		for i in n:
			var d0 := (line[i] - line[maxi(i - 1, 0)]).normalized() if i > 0 else (line[1] - line[0]).normalized()
			var d1 := (line[mini(i + 1, n - 1)] - line[i]).normalized() if i < n - 1 else d0
			var avg := (d0 + d1).normalized()
			if avg == Vector2.ZERO:
				avg = d0
			var miter := avg.orthogonal()
			var k := 1.0 / maxf(0.5, miter.dot(d0.orthogonal()))
			nrms.append(miter * k)
		# the profile: ground, raised over water; averaged over ±36 m; never below the ground (fills, no cuttings)
		var gnd := PackedFloat32Array()
		var base := PackedFloat32Array()
		gnd.resize(n)
		base.resize(n)
		for i in n:
			var h := _h(line[i].x, line[i].y)
			gnd[i] = h
			base[i] = h if h > _water + 0.3 else _water + 6.0
		var hw := w * 0.5
		var deck := PackedFloat32Array()
		deck.resize(n)
		for i in n:
			var sum := 0.0
			var cnt := 0
			for k in range(maxi(0, i - 6), mini(n, i + 7)):
				sum += base[k]
				cnt += 1
			var side := nrms[i] * hw
			var under := maxf(gnd[i], maxf(_h(line[i].x + side.x, line[i].y + side.y), _h(line[i].x - side.x, line[i].y - side.y)))
			deck[i] = maxf(sum / cnt, under + 0.35)
		# junctions: where another road ends at the highway, the barrier opens on that side, a ramp brings it up to the
		# deck if the deck stands high, and a green sign 60 m before names the place
		var gaps: Array = []        # [index, side]
		for o in m.roads:
			if o == r or not (String(o.cls) in ["main", "street", "track", "bridge"]):
				continue
			var opts: Array = o.pts
			for e in [0, opts.size() - 1]:
				var ep := _loc(opts[e][0], opts[e][1])
				var best := -1
				var bd := 16.0
				for i in n:
					var dd := line[i].distance_to(ep)
					if dd < bd:
						bd = dd
						best = i
				if best < 0:
					continue
				var sd := signf((ep - line[best]).dot(nrms[best]))
				if sd == 0.0:
					sd = 1.0
				gaps.append([best, sd])
				var inner: Array = opts[1 if e == 0 else opts.size() - 2]
				var away := (_loc(inner[0], inner[1]) - ep).normalized()
				var edge := line[best] + nrms[best].normalized() * sd * hw
				var lift := deck[best] - _h(edge.x, edge.y)
				if lift > 0.6:
					# the ramp: 8 m wide, from the deck edge down to the ground at 1 in 12
					var run := clampf(lift * 12.0, 12.0, 60.0)
					var foot := edge + away * run
					var rn := away.orthogonal() * 4.0
					var y0 := deck[best]
					var y1 := _h(foot.x, foot.y) + 0.2
					_quad(st, Vector3(edge.x - rn.x, y0, edge.y - rn.y), Vector3(edge.x + rn.x, y0, edge.y + rn.y), Vector3(foot.x + rn.x, y1, foot.y + rn.y), Vector3(foot.x - rn.x, y1, foot.y - rn.y), asphalt)
					for sd5: float in [-1.0, 1.0]:
						var pa5 := Vector3(edge.x + rn.x * sd5, y0, edge.y + rn.y * sd5)
						var pb5 := Vector3(foot.x + rn.x * sd5, y1, foot.y + rn.y * sd5)
						_quad(st, pa5, pb5, Vector3(pb5.x, _h(pb5.x, pb5.z) - 0.3, pb5.z), Vector3(pa5.x, _h(pa5.x, pa5.z) - 0.3, pa5.z), wall)
					_decks.append([edge, foot, y0, y1, 4.0])
				# the green sign, 60 m before the junction (10 steps of 6 m) on the junction's side
				var si := maxi(best - 10, 0)
				var sp := line[si] + nrms[si].normalized() * sd * (hw + 1.6)
				var sy := deck[si]
				var dir2 := (line[mini(si + 1, n - 1)] - line[si]).normalized()
				var face := atan2(dir2.x, dir2.y)
				for po: float in [-1.6, 1.6]:
					var pp := sp + dir2.orthogonal() * po
					_pillar(st, Vector3(pp.x, sy, pp.y), sy + 5.8, 0.09, Color(0.55, 0.56, 0.58))
				var panel := Vector3(sp.x, sy + 5.0, sp.y)
				var pm := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(4.6, 1.8, 0.12)
				pm.mesh = bm
				var gm := StandardMaterial3D.new()
				gm.albedo_color = sign_green
				gm.roughness = 0.4
				gm.metallic = 0.2
				pm.material_override = gm
				pm.position = panel
				pm.rotation.y = face
				_world.add_child(pm)
				var lbl := Label3D.new()
				var dest := String(o.get("name", "")).replace("Road to ", "")
				lbl.text = ("EXIT  %s\n%s" % ["↖" if sd > 0 else "↗", dest.to_upper()]) if dest != "" else "EXIT"
				lbl.font_size = 64
				lbl.pixel_size = 0.012
				lbl.outline_size = 0
				lbl.modulate = Color(0.97, 0.97, 0.95)
				lbl.position = panel + Vector3(sin(face), 0, cos(face)) * -0.08
				lbl.rotation.y = face + PI
				lbl.width = 360.0
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
				lbl.double_sided = false
				_world.add_child(lbl)
		# the gantry over the start, with the highway's name
		var g0 := line[0]
		var gd := (line[1] - line[0]).normalized()
		var gn := gd.orthogonal()
		for sd6: float in [-1.0, 1.0]:
			var gp := g0 + gn * sd6 * (hw + 0.8) + gd * 8.0
			_pillar(st, Vector3(gp.x, deck[1], gp.y), deck[1] + 7.2, 0.18, Color(0.55, 0.56, 0.58))
		var gc := g0 + gd * 8.0
		var gantry := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = Vector3(w + 1.6, 1.9, 0.14)
		gantry.mesh = gbm
		var ggm := StandardMaterial3D.new()
		ggm.albedo_color = sign_green
		ggm.roughness = 0.4
		gantry.material_override = ggm
		gantry.position = Vector3(gc.x, deck[1] + 6.4, gc.y)
		gantry.rotation.y = atan2(gd.x, gd.y)
		_world.add_child(gantry)
		var gl := Label3D.new()
		gl.text = String(r.get("name", "EXPRESSWAY")).to_upper()
		gl.font_size = 72
		gl.pixel_size = 0.014
		gl.modulate = Color(0.97, 0.97, 0.95)
		gl.position = gantry.position - Vector3(gd.x, 0, gd.y) * 0.09
		gl.rotation.y = atan2(gd.x, gd.y) + PI
		gl.double_sided = false
		_world.add_child(gl)
		var dash := 0.0
		for i in n - 1:
			var a := line[i]
			var b := line[i + 1]
			var d := (b - a).normalized()
			var na := nrms[i]
			var nb := nrms[i + 1]
			var ya := deck[i]
			var yb := deck[i + 1]
			var seg := a.distance_to(b)
			var high := maxf(ya - gnd[i], yb - gnd[i + 1])
			var wet := gnd[i] < _water + 0.3 or gnd[i + 1] < _water + 0.3
			# deck top
			var dq := [Vector3(a.x - na.x * hw, ya, a.y - na.y * hw), Vector3(a.x + na.x * hw, ya, a.y + na.y * hw), Vector3(b.x + nb.x * hw, yb, b.y + nb.y * hw), Vector3(b.x - nb.x * hw, yb, b.y - nb.y * hw)]
			var duv := [Vector2(-hw, dash), Vector2(hw, dash), Vector2(hw, dash + seg), Vector2(-hw, dash + seg)]
			for vi in [0, 1, 2, 0, 2, 3]:
				hk.set_uv(duv[vi])
				hk.set_uv2(Vector2(hw, 0.0))
				hk.set_normal(Vector3.UP)
				hk.add_vertex(dq[vi])
			any_hk = true
			for off: float in [-0.18, 0.18]:
				_strip(st, a, b, ya + 0.03, yb + 0.03, off, 0.12, na, nb, yellow)
			for off2: float in [-hw + 0.9, hw - 0.9]:
				_strip(st, a, b, ya + 0.03, yb + 0.03, off2, 0.15, na, nb, paint)
			if fmod(dash, 12.0) < 4.0:
				for off3: float in [-hw * 0.5, hw * 0.5]:
					_strip(st, a, b, ya + 0.03, yb + 0.03, off3, 0.13, na, nb, paint)
			dash += seg
			for sd: float in [-1.0, 1.0]:
				var open := false
				for gp2 in gaps:
					if gp2[1] == sd and absi(int(gp2[0]) - i) <= 2:
						open = true
				if open:
					continue
				var o := sd * (hw - 0.2)
				_wall(st, a, b, ya, yb, 0.85, 0.4, na, nb, o, concrete)
				if night > 0.3:
					_strip(glow, a, b, ya + 0.87, yb + 0.87, o, 0.12, na, nb, neon_col)
					any_glow = true
			if high > 0.5:
				for sd2: float in [-1.0, 1.0]:
					var pa := Vector3(a.x + na.x * sd2 * hw, ya, a.y + na.y * sd2 * hw)
					var pb := Vector3(b.x + nb.x * sd2 * hw, yb, b.y + nb.y * sd2 * hw)
					var ga := ya - 1.4 if wet else _h(pa.x, pa.z) - 0.3
					var gb := yb - 1.4 if wet else _h(pb.x, pb.z) - 0.3
					_quad(st, pa, pb, Vector3(pb.x, gb, pb.z), Vector3(pa.x, ga, pa.z), wall)
				if wet:
					_quad(st, Vector3(a.x - na.x * hw, ya - 1.4, a.y - na.y * hw), Vector3(b.x - nb.x * hw, yb - 1.4, b.y - nb.y * hw), Vector3(b.x + nb.x * hw, yb - 1.4, b.y + nb.y * hw), Vector3(a.x + na.x * hw, ya - 1.4, a.y + na.y * hw), wall.darkened(0.3))
					if i % 5 == 0:
						for sd3: float in [-0.55, 0.55]:
							var c := a + na * sd3 * hw
							_pillar(st, Vector3(c.x, _water - 3.0, c.y), ya - 1.4, 0.9, concrete.darkened(0.15))
				_decks.append([a, b, ya, yb, hw])
			if i % 8 == 0:
				# the lamps stand outside the barrier on alternate shoulders and reach over the lanes (they stood on the
				# centreline in the traffic: owner, Nov 23 "lightpost ... in the middle of road freeways"), none at a ramp gap
				var sd4: float = 1.0 if (i / 8) % 2 == 0 else -1.0
				var lamp_open := false
				for gp3 in gaps:
					if gp3[1] == sd4 and absi(int(gp3[0]) - i) <= 3:
						lamp_open = true
				if not lamp_open:
					var foot := a + na * sd4 * (hw + 0.45)
					_pillar(st, Vector3(foot.x, ya, foot.y), ya + 9.0, 0.14, Color(0.3, 0.3, 0.32))
					var arm := a + na * sd4 * (hw - 3.2)
					_strip(st, foot, arm, ya + 9.0, ya + 8.95, 0.0, 0.1, d, d, Color(0.3, 0.3, 0.32))
					if night > 0.3:
						_box_tri(glow, Vector3(arm.x, ya + 8.9, arm.y), Vector3(0.7, 0.18, 0.35), Color(1.0, 0.72, 0.4) * 2.0)
						any_glow = true
			any = true
	if any:
		st.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = lerpf(0.85, 0.25, _style.wet)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.name = "Highways"
		_world.add_child(mi)
	if any_hk:
		var hm := MeshInstance3D.new()
		hm.name = "HighwayDecks"
		hm.mesh = hk.commit()
		hm.material_override = RoadKitR.material("highway", { "lanes": 4, "paint": false, "width_uv2": true,
			"wet": float(_style.wet), "night": float(_style.night) > 0.3 })
		_world.add_child(hm)
	if any_glow:
		var gm2 := StandardMaterial3D.new()
		gm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm2.vertex_color_use_as_albedo = true
		gm2.albedo_color = Color(2.2, 2.2, 2.2)
		var gi := MeshInstance3D.new()
		gi.mesh = glow.commit()
		gi.material_override = gm2
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.name = "HighwayGlow"
		_world.add_child(gi)

## the bridges (exported and generated `bridge` roads): the deck the ribbon already draws gets a slab edge under it,
## railings with posts, piers down to the bed every ~16 m and, over a span longer than 36 m, a steel arch each side
## with hangers down to the deck (owner, Nov 23: "add … bridges"). One mesh for every bridge.
func _dress_bridges() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var slab := Color(0.5, 0.5, 0.49)
	var steel := Color(0.32, 0.36, 0.42) if _style.night < 0.5 else Color(0.25, 0.27, 0.33)
	var rail := Color(0.62, 0.63, 0.65)
	for r in m.roads:
		if r.cls != "bridge":
			continue
		var pts: Array = r.pts
		if pts.size() < 2:
			continue
		var w := maxf(1.2, float(r.w))
		var hw := w * 0.5
		var line: Array[Vector2] = []
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(a.distance_to(b) / 6.0))
			for s in steps:
				line.append(a.lerp(b, float(s) / steps))
		line.append(_loc(pts[-1][0], pts[-1][1]))
		var n := line.size()
		# the same deck heights the ribbon uses (_build_roads)
		var deck_a := maxf(_h(line[0].x, line[0].y), _water + 2.5)
		var deck_b := maxf(_h(line[-1].x, line[-1].y), _water + 2.5)
		var ys := PackedFloat32Array()
		ys.resize(n)
		for i in n:
			ys[i] = maxf(_h(line[i].x, line[i].y) + 0.18, lerpf(deck_a, deck_b, float(i) / maxf(n - 1, 1)) + 0.3)
		var length := 0.0
		for i in n - 1:
			length += line[i].distance_to(line[i + 1])
		var walked := 0.0
		for i in n - 1:
			var a := line[i]
			var b := line[i + 1]
			var d := (b - a).normalized()
			var nrm := d.orthogonal()
			var ya := ys[i]
			var yb := ys[i + 1]
			for sd: float in [-1.0, 1.0]:
				var ea := a + nrm * sd * hw
				var eb := b + nrm * sd * hw
				# the slab's edge, 0.9 m deep
				_quad(st, Vector3(ea.x, ya, ea.y), Vector3(eb.x, yb, eb.y), Vector3(eb.x, yb - 0.9, eb.y), Vector3(ea.x, ya - 0.9, ea.y), slab)
				# railing: top rail and a mid rail, posts every 3 m
				var ra := a + nrm * sd * (hw - 0.15)
				var rb := b + nrm * sd * (hw - 0.15)
				_strip(st, ra, rb, ya + 1.05, yb + 1.05, 0.0, 0.1, nrm, nrm, rail)
				_quad(st, Vector3(ra.x, ya + 1.05, ra.y), Vector3(rb.x, yb + 1.05, rb.y), Vector3(rb.x, yb + 0.95, rb.y), Vector3(ra.x, ya + 0.95, ra.y), rail)
				_quad(st, Vector3(ra.x, ya + 0.55, ra.y), Vector3(rb.x, yb + 0.55, rb.y), Vector3(rb.x, yb + 0.48, rb.y), Vector3(ra.x, ya + 0.48, ra.y), rail)
				var seg := a.distance_to(b)
				var k := 0.0
				while k < seg:
					var pp := ra + d * k
					_pillar(st, Vector3(pp.x, lerpf(ya, yb, k / seg), pp.y), lerpf(ya, yb, k / seg) + 1.05, 0.04, rail)
					k += 3.0
			# underside
			_quad(st, Vector3(a.x - nrm.x * hw, ya - 0.9, a.y - nrm.y * hw), Vector3(b.x - nrm.x * hw, yb - 0.9, b.y - nrm.y * hw), Vector3(b.x + nrm.x * hw, yb - 0.9, b.y + nrm.y * hw), Vector3(a.x + nrm.x * hw, ya - 0.9, a.y + nrm.y * hw), slab.darkened(0.35))
			# piers where the deck stands well clear of the bed (one each ~16 m)
			if i > 0 and i % 3 == 0 and ya - _h(a.x, a.y) > 2.0:
				var foot := minf(_h(a.x, a.y), _water) - 2.0
				for sd2: float in [-0.6, 0.6]:
					var c := a + nrm * sd2 * hw
					_pillar(st, Vector3(c.x, foot, c.y), ya - 0.9, 0.45 + w * 0.02, slab.darkened(0.15))
				_quad(st, Vector3(a.x - nrm.x * hw * 0.8, ya - 0.9, a.y - nrm.y * hw * 0.8), Vector3(a.x + nrm.x * hw * 0.8, ya - 0.9, a.y + nrm.y * hw * 0.8), Vector3(a.x + nrm.x * hw * 0.8, ya - 1.5, a.y + nrm.y * hw * 0.8), Vector3(a.x - nrm.x * hw * 0.8, ya - 1.5, a.y - nrm.y * hw * 0.8), slab.darkened(0.2))
			# the arches over a long span: a parabola each side, hangers every 6 m
			if length > 36.0:
				var u0 := walked / length
				var u1 := (walked + a.distance_to(b)) / length
				var rise := minf(length * 0.18, 16.0)
				var ha := ya + 1.0 + rise * 4.0 * u0 * (1.0 - u0)
				var hb := yb + 1.0 + rise * 4.0 * u1 * (1.0 - u1)
				for sd3: float in [-1.0, 1.0]:
					var aa := a + nrm * sd3 * (hw + 0.3)
					var bb := b + nrm * sd3 * (hw + 0.3)
					_quad(st, Vector3(aa.x, ha + 0.35, aa.y), Vector3(bb.x, hb + 0.35, bb.y), Vector3(bb.x, hb - 0.35, bb.y), Vector3(aa.x, ha - 0.35, aa.y), steel)
					_strip(st, aa, bb, ha + 0.35, hb + 0.35, 0.0, 0.5, nrm, nrm, steel)
					if ha - ya > 1.6:
						_pillar(st, Vector3(aa.x, ya, aa.y), ha - 0.35, 0.05, steel)
				walked += a.distance_to(b)
			any = true
	if not any:
		return
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.7
	mat.metallic = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = "Bridges"
	_world.add_child(mi)

func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	for v in [p0, p1, p2, p0, p2, p3]:
		st.set_color(col)
		st.add_vertex(v)

## a flat strip along a→b at `off` across, `w` wide, at heights ya..yb (normals na at a, nb at b: mitred through curves)
func _strip(st: SurfaceTool, a: Vector2, b: Vector2, ya: float, yb: float, off: float, w: float, na: Vector2, nb: Vector2, col: Color) -> void:
	var a0 := a + na * (off - w * 0.5)
	var a1 := a + na * (off + w * 0.5)
	var b0 := b + nb * (off - w * 0.5)
	var b1 := b + nb * (off + w * 0.5)
	_quad(st, Vector3(a0.x, ya, a0.y), Vector3(a1.x, ya, a1.y), Vector3(b1.x, yb, b1.y), Vector3(b0.x, yb, b0.y), col)

## a barrier at `off` across: two sloped faces and a top, `h` high, `w` wide at the foot (mitred like _strip)
func _wall(st: SurfaceTool, a: Vector2, b: Vector2, ya: float, yb: float, h: float, w: float, na: Vector2, nb: Vector2, off: float, col: Color) -> void:
	var lo := w * 0.5
	var hi := w * 0.2
	for sd: float in [-1.0, 1.0]:
		var fa := a + na * (off + sd * lo)
		var fb := b + nb * (off + sd * lo)
		var ta := a + na * (off + sd * hi)
		var tb := b + nb * (off + sd * hi)
		_quad(st, Vector3(fa.x, ya, fa.y), Vector3(fb.x, yb, fb.y), Vector3(tb.x, yb + h, tb.y), Vector3(ta.x, ya + h, ta.y), col)
	_strip(st, a, b, ya + h, yb + h, off, hi * 2.0, na, nb, col.lightened(0.1))

## a square column from `foot` up to height `top`
func _pillar(st: SurfaceTool, foot: Vector3, top: float, r: float, col: Color) -> void:
	var c := [Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]
	for k in 4:
		var p: Vector2 = c[k]
		var q: Vector2 = c[(k + 1) % 4]
		_quad(st, Vector3(foot.x + p.x, foot.y, foot.z + p.y), Vector3(foot.x + q.x, foot.y, foot.z + q.y), Vector3(foot.x + q.x, top, foot.z + q.y), Vector3(foot.x + p.x, top, foot.z + p.y), col)

## a small box (lamp heads)
func _box_tri(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s * 0.5
	_quad(st, c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z), col)
	_quad(st, c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z), col)

func _apply_cam() -> void:
	if _cam == null:
		return
	if mode == Mode.CITY:
		var pr := deg_to_rad(_pitch)
		var off := Vector3(sin(_yaw) * cos(pr), sin(pr), cos(_yaw) * cos(pr)) * _dist
		_cam.position = _target + off
		_cam.look_at(_target, Vector3.UP)
		_cam.fov = 55.0
	else:
		_cam.position = _eye
		_cam.rotation = Vector3(deg_to_rad(_look_pitch), _look_yaw, 0)
		_cam.fov = 70.0

func _process(dt: float) -> void:
	# under the sea the whole mix goes muffled with a bed of water and bubbles (audio.gd `set_underwater`, eased)
	if _cam != null and _cam.is_inside_tree():
		Sound.underwater(1.0 if _cam.global_position.y < _water - 0.05 else 0.0)
	if _cam == null or mode == Mode.PLAY:
		return
	_declutter_t -= dt
	if _declutter_t <= 0.0:
		_declutter_t = 0.2
		_declutter()
	if _move != Vector2.ZERO:
		if mode == Mode.CITY:
			var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
			var right := Vector3(cos(_yaw), 0, -sin(_yaw))
			_target += (right * _move.x + fwd * -_move.y) * _dist * 0.9 * dt
			_target.x = clampf(_target.x, -_span / 2.0, _span / 2.0)
			_target.z = clampf(_target.z, -_span / 2.0, _span / 2.0)
			_target.y = _h(_target.x, _target.z)
		else:
			var dir := Vector3(-sin(_look_yaw), 0, -cos(_look_yaw)) * -_move.y
			var nx := clampf(_eye.x + dir.x * 6.0 * dt, -_span / 2.0, _span / 2.0)
			var nz := clampf(_eye.z + dir.z * 6.0 * dt, -_span / 2.0, _span / 2.0)
			_eye = Vector3(nx, lerpf(_eye.y, _ground(nx, nz) + EYE, minf(1.0, dt * 10.0)), nz)
		_apply_cam()
	_update_enter()

## the ENTER button: shown in Street View within a door's reach (venue_doors)
func _update_enter() -> void:
	if _enter_btn == null:
		return
	var near := ""
	var label := ""
	if mode == Mode.STREET:
		var here := Vector2(_eye.x, _eye.z)
		for dr in venue_doors:
			if here.distance_to(dr.pos) < float(dr.r):
				near = String(dr.kind)
				label = String(dr.label)
				break
	if near != _enter_kind:
		_enter_kind = near
		_enter_btn.visible = near != ""
		_enter_btn.text = "ENTER  %s" % label

func _zoom(f: float) -> void:
	if mode == Mode.CITY:
		_dist = clampf(_dist * f, 15.0, _span * 1.1)
	else:
		_cam.fov = clampf(_cam.fov * f, 30.0, 85.0)
		return
	_apply_cam()

func _turn(rel: Vector2) -> void:
	_moved += rel.length()
	if mode == Mode.CITY:
		_yaw -= rel.x * 0.006
		_pitch = clampf(_pitch + rel.y * 0.25, 8.0, 85.0)
	else:
		_look_yaw -= rel.x * 0.005
		_look_pitch = clampf(_look_pitch - rel.y * 0.2, -60.0, 60.0)
	_apply_cam()

func _input_3d(ev: InputEvent) -> void:
	if mode == Mode.PLAY:
		return
	if ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.88)
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.14)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			_press(ev.pressed, ev.position)
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_turn(ev.relative)
	elif ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
		_pinch_d = 0.0
		if _touches.size() <= 1:
			_press(ev.pressed, ev.position)
	elif ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var ks := _touches.keys()
			var d: float = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]])
			if _pinch_d > 0.0:
				_zoom(_pinch_d / d)
			_pinch_d = d
			_moved += 100.0
		else:
			_turn(ev.relative)
	elif ev is InputEventMagnifyGesture:
		_zoom(1.0 / ev.factor)

func _press(down: bool, pos: Vector2) -> void:
	if down:
		_moved = 0.0
		return
	if _moved > 12.0 or mode != Mode.CITY:
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap < 300:
		var hit: Variant = _ground_hit(pos)
		if hit != null:
			_target = hit
			_dist = maxf(40.0, _dist * 0.6)
			_apply_cam()
		_last_tap = 0
		return
	_last_tap = now

## the ground under a screen point: march the camera ray until it goes below the surface
func _ground_hit(pos: Vector2) -> Variant:
	var o := _cam.project_ray_origin(pos)
	var d := _cam.project_ray_normal(pos)
	var t := 0.0
	while t < 3000.0:
		var p := o + d * t
		if p.y < maxf(_h(p.x, p.z), _water):
			return Vector3(p.x, _h(p.x, p.z), p.z)
		t += 2.0
	return null

func _fill_jump() -> void:
	_jump.clear()
	_jump.add_item("JUMP TO A PLACE")
	for p in m.pois:
		if int(p.rank) <= 2:
			_jump.add_item(p.name)
			_jump.set_item_metadata(_jump.item_count - 1, p)

func _on_jump(i: int) -> void:
	if i <= 0:
		return
	var p: Dictionary = _jump.get_item_metadata(i)
	var at := _loc(p.x, p.z)
	_target = Vector3(at.x, _h(at.x, at.y), at.y)
	if mode == Mode.STREET:
		_stand_near(at)
	else:
		_dist = clampf(_span * 0.12, 50.0, 300.0)
	_apply_cam()
	_jump.select(0)


# Pass 17: batched rooftop mechanical penthouses and perimeter parapets.
# Original building data, placement, footprint and gameplay remain unchanged.
# Uses one additional mesh for the entire region, rather than one node per roof.
func _build_tower_rooftops_pass_17() -> void:
	if m.buildings.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for bd in m.buildings:
		if _is_modeled(bd):
			continue
		var hgt := _bh(bd)
		if hgt < 75.0:
			continue
		var hx: float = bd[2]
		var hz: float = bd[3]
		if minf(hx, hz) < 4.0:
			continue
		var p := _loc(bd[0], bd[1])
		var yaw: float = bd[4]
		var c := cos(yaw)
		var si := sin(yaw)
		var corners: Array[Vector2] = []
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = v.x * hx
			var lz: float = v.y * hz
			corners.append(Vector2(p.x + lx * c + lz * si, p.y - lx * si + lz * c))
		var base := INF
		for q in corners:
			base = minf(base, _h(q.x, q.y))
		base -= 0.6
		var top := maxf(base + 3.0, _h(p.x, p.y) + hgt)
		var tiers := 3 if hgt >= 115.0 else 2
		var shrink := 1.0 - float(tiers - 1) * 0.115
		var roof_hx := hx * shrink
		var roof_hz := hz * shrink
		var seed := fposmod(float(count) * 0.6180339, 1.0)
		var tone := Color(0.24, 0.27, 0.29)
		# The raised central equipment house has four walls and a roof.
		var pent_hx := roof_hx * 0.30
		var pent_hz := roof_hz * 0.35
		var pent_h := clampf(hgt * 0.045, 2.0, 6.0)
		_roof_box_pass_17(st, p, c, si, Vector2.ZERO,
			pent_hx, pent_hz, top, top + pent_h, tone, seed)
		# Two small mechanical blocks; no extra nodes or draw calls.
		for j in range(2):
			var off := Vector2(roof_hx * (0.62 if j == 0 else -0.62), 0.0)
			_roof_box_pass_17(st, p, c, si, off,
				roof_hx * 0.13, roof_hz * 0.18, top, top + 1.6,
				tone.darkened(0.15), seed)
		# Perimeter parapets: short thin boxes along the roof edge.
		var parapet := minf(0.3, minf(roof_hx, roof_hz) * 0.08)
		for side in [-1.0, 1.0]:
			_roof_box_pass_17(st, p, c, si, Vector2(side * (roof_hx - parapet), 0),
				parapet, roof_hz, top, top + 0.9, tone.lightened(0.12), seed)
			_roof_box_pass_17(st, p, c, si, Vector2(0, side * (roof_hz - parapet)),
				roof_hx, parapet, top, top + 0.9, tone.lightened(0.12), seed)
		count += 1
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Pass17_BatchedTowerRooftops"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.82
	mat.metallic = 0.15
	mi.material_override = mat
	_world.add_child(mi)

func _roof_box_pass_17(st: SurfaceTool, origin: Vector2, c: float, si: float,
		offset: Vector2, hx: float, hz: float, lo: float, hi: float,
		tint: Color, seed: float) -> void:
	var corners: Array[Vector2] = []
	for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var lx: float = offset.x + v.x * hx
		var lz: float = offset.y + v.y * hz
		corners.append(Vector2(origin.x + lx * c + lz * si,
			origin.y - lx * si + lz * c))
	for f in range(4):
		var a := corners[f]
		var b := corners[(f + 1) % 4]
		var quad := [Vector3(a.x, lo, a.y), Vector3(b.x, lo, b.y),
			Vector3(b.x, hi, b.y), Vector3(a.x, hi, a.y)]
		var mid := (a + b) * 0.5 - origin
		var normal := Vector3(mid.x, 0, mid.y).normalized()
		for t in [[0, 1, 2], [0, 2, 3]]:
			_tri(st, [quad[t[0]], quad[t[1]], quad[t[2]]],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], normal,
				Color(tint, 1.0), seed)
	var roof := [Vector3(corners[0].x, hi, corners[0].y),
		Vector3(corners[1].x, hi, corners[1].y),
		Vector3(corners[2].x, hi, corners[2].y),
		Vector3(corners[3].x, hi, corners[3].y)]
	for t in [[0, 1, 2], [0, 2, 3]]:
		_tri(st, [roof[t[0]], roof[t[1]], roof[t[2]]],
			[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP,
			Color(tint, 1.0), seed)

# Pass 18: batched ground-floor entrances for urban buildings.
# Non-interactive facade accents only; original building collision and data are unchanged.
func _build_entrances_pass_18() -> void:
	if m.buildings.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for bd in m.buildings:
		if _is_modeled(bd):
			continue
		var hgt := _bh(bd)
		if hgt < 16.0:
			continue
		var hx: float = bd[2]
		var hz: float = bd[3]
		if minf(hx, hz) < 3.5:
			continue
		var p := _loc(bd[0], bd[1])
		var yaw: float = bd[4]
		var c := cos(yaw)
		var si := sin(yaw)
		var corners: Array[Vector2] = []
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = v.x * hx
			var lz: float = v.y * hz
			corners.append(Vector2(p.x + lx * c + lz * si, p.y - lx * si + lz * c))
		var base := INF
		for q in corners:
			base = minf(base, _h(q.x, q.y))
		base -= 0.6
		# Negative local Z frontage; details sit close to the existing wall.
		var front := -hz - 0.12
		var entrance_width := minf(2.0, hx * 0.32)
		var accent := Color(0.11, 0.16, 0.20)
		var trim := Color(0.33, 0.35, 0.37)
		var glass := Color(0.08, 0.15, 0.20)
		var seed := fposmod(float(count) * 0.75487766, 1.0)
		# Door, double side jambs, lintel and overhanging entry canopy.
		_roof_box_pass_17(st, p, c, si, Vector2(0, front), entrance_width, 0.07,
			base + 0.15, base + 3.25, glass, seed)
		for side in [-1.0, 1.0]:
			_roof_box_pass_17(st, p, c, si,
				Vector2(side * (entrance_width + 0.14), front - 0.03), 0.12, 0.13,
				base + 0.1, base + 3.65, trim, seed)
		_roof_box_pass_17(st, p, c, si, Vector2(0, front - 0.02),
			entrance_width + 0.25, 0.14, base + 3.3, base + 3.65, trim, seed)
		_roof_box_pass_17(st, p, c, si, Vector2(0, front - 0.68),
			entrance_width + 0.75, 0.73, base + 3.65, base + 3.86, accent, seed)
		# Repeated pilasters at storefront frontage, restrained for performance.
		for side in [-1.0, 1.0]:
			var offset_x: float = side * minf(hx * 0.75, entrance_width + 2.4)
			_roof_box_pass_17(st, p, c, si, Vector2(offset_x, front + 0.04),
				0.16, 0.16, base + 0.1, base + 4.1, trim, seed)
		count += 1
	if count == 0:
		return
	var mesh := st.commit()
	if mesh == null:
		return
	var node := MeshInstance3D.new()
	node.name = "Pass18_BatchedGroundFloorEntrances"
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.58
	material.metallic = 0.18
	node.material_override = material
	_world.add_child(node)

# Batch 19–43: first integrated production slice.
# Roof accessories are batched into a single draw surface, keeping original
# footprint data and procedural buildings intact.
func _build_architecture_batch_19_43() -> void:
	if m.buildings.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for bd in m.buildings:
		if _is_modeled(bd):
			continue
		var hgt := _bh(bd)
		var hx: float = bd[2]
		var hz: float = bd[3]
		if hgt < 75.0 or minf(hx, hz) < 6.0:
			continue
		var p := _loc(bd[0], bd[1])
		var yaw: float = bd[4]
		var c := cos(yaw)
		var si := sin(yaw)
		var corners: Array[Vector2] = []
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = v.x * hx
			var lz: float = v.y * hz
			corners.append(Vector2(p.x + lx * c + lz * si, p.y - lx * si + lz * c))
		var base := INF
		for q in corners:
			base = minf(base, _h(q.x, q.y))
		base -= 0.6
		var roof_y := maxf(base + 3.0, _h(p.x, p.y) + hgt)
		var tiers := 3 if hgt >= 115.0 else 2
		var shrink := 1.0 - float(tiers - 1) * 0.115
		var roof_hx := hx * shrink
		var roof_hz := hz * shrink
		# Two banks of dark solar panels, elevated on shallow steel bases.
		var solar := Color(0.045, 0.075, 0.115)
		var steel := Color(0.23, 0.26, 0.29)
		for side in [-1.0, 1.0]:
			var off := Vector2(0, side * roof_hz * 0.66)
			_roof_box_pass_17(st, p, c, si, off,
				roof_hx * 0.36, roof_hz * 0.12,
				roof_y + 0.10, roof_y + 0.18, steel, 0.0)
			_roof_box_pass_17(st, p, c, si, off,
				roof_hx * 0.34, roof_hz * 0.11,
				roof_y + 0.19, roof_y + 0.27, solar, 0.0)
		# Rooftop vent caps with small stepped necks.
		for side in [-1.0, 1.0]:
			var off := Vector2(side * roof_hx * 0.67, roof_hz * 0.34)
			_roof_box_pass_17(st, p, c, si, off,
				roof_hx * 0.09, roof_hz * 0.10,
				roof_y, roof_y + 1.0, steel, 0.0)
			_roof_box_pass_17(st, p, c, si, off,
				roof_hx * 0.13, roof_hz * 0.14,
				roof_y + 1.0, roof_y + 1.17, steel.lightened(0.15), 0.0)
		count += 1
		if count >= CITY_MAX_ROOF_DETAIL_BUILDINGS:
			break
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Batch19_43_RooftopAccessories"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.65
	mat.metallic = 0.42
	mi.material_override = mat
	_world.add_child(mi)

# Batch 19–43, update 2: lane marking geometry follows the existing road data.
# Main streets and highways only. Excludes elevated structures and footpaths.
func _build_road_markings_batch_19_43() -> void:
	if m.roads.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dash_count := 0
	var edge_count := 0
	var kinds := _road_kinds_now()
	for ri in m.roads.size():
		var r: Dictionary = m.roads[ri]
		var cls: String = r.cls
		if cls != "main" and cls != "street":
			continue   # highways paint their own lanes on the deck (_build_highways)
		var pts: Array = r.pts
		if pts.size() < 2:
			continue
		var width := maxf(1.2, float(r.w))
		if width < 5.0:
			continue
		# the road grammar (world/road_grammar.gd): a double centre line on two-way mains, lane dashes either side of an
		# avenue's divider, a centre dash on side streets, nothing on alleys and lanes
		var prof := RoadGrammar.profile(String(kinds[ri]), width)
		var centre := String(prof.centre)
		var lanes: Array = prof.lanes
		if centre == "" and lanes.is_empty() and not bool(prof.edges):
			continue
		var line: Array[Vector2] = []
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(ceilf(a.distance_to(b) / 3.0)))
			for k in steps:
				line.append(a.lerp(b, float(k) / steps))
		line.append(_loc(pts[-1][0], pts[-1][1]))
		if dash_count + edge_count >= CITY_MAX_ROAD_PAINT_SEGMENTS:
			break
		var travelled := 0.0
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var tangent := (b - a) / length
			var normal := Vector2(-tangent.y, tangent.x)
			# dashes every 9 m (4 m paint, 5 clear), split at segment ends so they follow the curves: the centre dash
			# of a side street, the lane dashes beside an avenue's divider
			var dash_at: Array = lanes.duplicate()
			if centre == "dash":
				dash_at.append(0.0)
			var cursor := 0.0
			while cursor < length and not dash_at.is_empty():
				var phase := fposmod(travelled + cursor, 9.0)
				var remaining := 4.0 - phase if phase < 4.0 else 9.0 - phase
				var take := minf(length - cursor, remaining)
				if phase < 4.0 and take > 0.04:
					var p0 := a + tangent * cursor
					var p1 := a + tangent * (cursor + take)
					for off: float in dash_at:
						_road_paint_quad_pass_19_43(st, p0 + normal * off, p1 + normal * off, normal, 0.08, 0.22,
							Color(0.86, 0.86, 0.82))
						dash_count += 1
				cursor += maxf(take, 0.01)
			# a two-way main road: the double yellow centre line, solid
			if centre == "double":
				for off2: float in [-0.14, 0.14]:
					_road_paint_quad_pass_19_43(st, a + normal * off2, b + normal * off2, normal, 0.06, 0.22,
						Color(0.85, 0.72, 0.3))
					dash_count += 1
			# Subtle outer edge lines avoid full-bright arcade-like streets.
			if bool(prof.edges):
				for side in [-1.0, 1.0]:
					var lateral: Vector2 = normal * (side * (width * 0.5 - 0.42))
					_road_paint_quad_pass_19_43(st, a + lateral, b + lateral,
						normal, 0.055, 0.22, Color(0.65, 0.67, 0.66))
					edge_count += 1
			travelled += length
			if dash_count + edge_count >= CITY_MAX_ROAD_PAINT_SEGMENTS:
				break
	if dash_count == 0 and edge_count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Batch19_43_RoadMarkings"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mi.material_override = mat
	_world.add_child(mi)

func _road_paint_quad_pass_19_43(st: SurfaceTool, a: Vector2, b: Vector2,
		normal: Vector2, half_width: float, lift: float, paint: Color) -> void:
	var n := normal * half_width
	var p := [a - n, a + n, b + n, b - n]
	var v: Array[Vector3] = []
	for point in p:
		v.append(Vector3(point.x, _h(point.x, point.y) + lift, point.y))
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for idx in tri:
			st.set_color(paint)
			st.add_vertex(v[idx])

# Batch 19–43, Update 5: physically modeled facade fins for high-rise towers.
# Geometry is batched and uses the same existing building transforms and tier profile.
func _build_facade_fins_batch_19_43() -> void:
	if m.buildings.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for bd in m.buildings:
		if _is_modeled(bd):
			continue
		var hgt := _bh(bd)
		var hx: float = bd[2]
		var hz: float = bd[3]
		if hgt < 75.0 or minf(hx, hz) < 6.0:
			continue
		var p := _loc(bd[0], bd[1])
		var yaw: float = bd[4]
		var c := cos(yaw)
		var si := sin(yaw)
		var corners: Array[Vector2] = []
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var lx: float = v.x * hx
			var lz: float = v.y * hz
			corners.append(Vector2(p.x + lx * c + lz * si, p.y - lx * si + lz * c))
		var base := INF
		for q in corners:
			base = minf(base, _h(q.x, q.y))
		base -= 0.6
		var top := maxf(base + 3.0, _h(p.x, p.y) + hgt)
		var tiers := 3 if hgt >= 115.0 else 2
		var color := Color(0.21, 0.25, 0.29) if count % 3 != 0 else Color(0.49, 0.51, 0.52)
		# Recessed curtain wall effect: a few full-height exterior metal fins,
		# aligned to the stepped tiers, not per-window mesh objects.
		for tier in range(tiers):
			var scale := 1.0 - float(tier) * 0.11
			var lo := lerpf(base, top, float(tier) / float(tiers)) + 0.45
			var hi := lerpf(base, top, float(tier + 1) / float(tiers)) - 0.45
			if hi <= lo:
				continue
			var tx := hx * scale
			var tz := hz * scale
			for side in [-1.0, 1.0]:
				for j in range(5):
					var along := (float(j) / 4.0 * 2.0 - 1.0) * tx * 0.85
					_roof_box_pass_17(st, p, c, si,
						Vector2(along, side * (tz + 0.09)),
						0.085, 0.13, lo, hi, color, 0.0)
				for j in range(5):
					var along := (float(j) / 4.0 * 2.0 - 1.0) * tz * 0.85
					_roof_box_pass_17(st, p, c, si,
						Vector2(side * (tx + 0.09), along),
						0.13, 0.085, lo, hi, color, 0.0)
		count += 1
		if count >= CITY_MAX_FACADE_FIN_BUILDINGS:
			break
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Batch19_43_ArchitecturalFacadeFins"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.62
	mat.roughness = 0.38
	mi.material_override = mat
	_world.add_child(mi)

# --------------------------------------------------------------------------------------------- the road grammar
## (owner, Dec 5 list: "Roads … dividers, dirt roads, side roads, alleys, sidewalks — read as real"; world/road_grammar.gd)
## each map road's kind, worked out once per land: [kind per m.roads index]
const RoadGrammar := preload("res://scripts/world/road_grammar.gd")
const RoadKitR := preload("res://scripts/world/road_kit.gd")
var road_kinds: Array = []
## what the grammar built (the tests): sidewalk / median segments laid
var grammar_counts := { "sidewalk": 0, "median": 0, "skipped": 0 }
var _road_grid := {}              # 32 m buckets of [a, b, half width, road index]

func _road_kinds_now() -> Array:
	if road_kinds.size() == m.roads.size():
		return road_kinds
	var blds: Array = []
	for bd in m.buildings:
		blds.append([_loc(bd[0], bd[1]), maxf(float(bd[2]), float(bd[3]))])
	road_kinds = []
	_road_grid.clear()
	for ri in m.roads.size():
		var r: Dictionary = m.roads[ri]
		var pts: Array = r.pts
		var samples: Array = []
		var hw := float(r.get("w", 4.0)) * 0.5
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var n := maxi(1, int(a.distance_to(b) / 20.0))
			for k in n:
				samples.append(a.lerp(b, float(k) / n))
			var lo := Vector2i(floori((minf(a.x, b.x) - hw) / 32.0), floori((minf(a.y, b.y) - hw) / 32.0))
			var hi := Vector2i(floori((maxf(a.x, b.x) + hw) / 32.0), floori((maxf(a.y, b.y) + hw) / 32.0))
			for gj in range(lo.y, hi.y + 1):
				for gi in range(lo.x, hi.x + 1):
					var key := Vector2i(gi, gj)
					if not _road_grid.has(key):
						_road_grid[key] = []
					_road_grid[key].append([a, b, hw, ri])
		road_kinds.append(RoadGrammar.kind(String(r.cls), float(r.get("w", 4.0)), RoadGrammar.is_town(samples, blds)))
	return road_kinds

## is `q` on a road other than `own` (within `pad` of its ribbon): a junction, a crossing, a bridge
func _on_other_road(q: Vector2, own: int, pad: float) -> bool:
	for gj in range(-1, 2):
		for gi in range(-1, 2):
			for sg in _road_grid.get(Vector2i(floori(q.x / 32.0) + gi, floori(q.y / 32.0) + gj), []):
				if int(sg[3]) == own:
					continue
				var a: Vector2 = sg[0]
				var ab: Vector2 = sg[1] - a
				var t := 0.0 if ab.length_squared() < 0.001 else clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				if q.distance_to(a + ab * t) < float(sg[2]) + pad:
					return true
	return false

## one raised slab beside or down the middle of a road: the top at `top` over the ground, its faces down to the road
func _slab(st: SurfaceTool, a: Vector2, b: Vector2, nrm: Vector2, from: float, to: float, base: float, top: float, face: Color, cap: Color) -> void:
	var pa := [a + nrm * from, a + nrm * to]
	var pb := [b + nrm * from, b + nrm * to]
	var ya := [_h(pa[0].x, pa[0].y), _h(pa[1].x, pa[1].y)]
	var yb := [_h(pb[0].x, pb[0].y), _h(pb[1].x, pb[1].y)]
	var ga := maxf(ya[0], ya[1])
	var gb := maxf(yb[0], yb[1])
	var t := [Vector3(pa[0].x, ga + top, pa[0].y), Vector3(pa[1].x, ga + top, pa[1].y), Vector3(pb[1].x, gb + top, pb[1].y), Vector3(pb[0].x, gb + top, pb[0].y)]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for vi in tri:
			st.set_color(cap)
			st.add_vertex(t[vi])
	# the kerb faces on both long edges, down to the road
	for e in [[0, 3], [1, 2]]:
		var p0: Vector3 = t[e[0]]
		var p1: Vector3 = t[e[1]]
		var q := [p0, p1, Vector3(p1.x, p1.y - top + base, p1.z), Vector3(p0.x, p0.y - top + base, p0.z)]
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for vi in tri:
				st.set_color(face)
				st.add_vertex(q[vi])

## the kerbs, sidewalks and dividers (one draw): sidewalks along town roads, open at junctions, bridges and water; a
## planted divider down the avenues, open at the junctions too
func _build_road_grammar() -> void:
	var kinds := _road_kinds_now()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walk := Color("#8f8b84")
	var kerb := Color("#b8b4ab")
	var plant := Color(0.27, 0.36, 0.2)
	var any := false
	const LIFT := 0.18            # the road ribbon's lift (_build_roads)
	for ri in m.roads.size():
		var r: Dictionary = m.roads[ri]
		var k := String(kinds[ri])
		var w := maxf(1.2, float(r.get("w", 4.0)))
		var prof := RoadGrammar.profile(k, w)
		var sw := float(prof.sidewalk)
		var med := float(prof.median)
		if sw <= 0.0 and med <= 0.0:
			continue
		var pts: Array = r.pts
		var line: Array[Vector2] = []
		for i in pts.size() - 1:
			var a := _loc(pts[i][0], pts[i][1])
			var b := _loc(pts[i + 1][0], pts[i + 1][1])
			var steps := maxi(1, int(ceilf(a.distance_to(b) / 4.0)))
			for s in steps:
				line.append(a.lerp(b, float(s) / steps))
		line.append(_loc(pts[-1][0], pts[-1][1]))
		var hw := w * 0.5
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			if a.distance_to(b) < 0.05:
				continue
			var d := (b - a).normalized()
			var nrm := Vector2(-d.y, d.x)
			var mid := (a + b) * 0.5
			if sw > 0.0:
				for side: float in [-1.0, 1.0]:
					var q := mid + nrm * side * (hw + sw * 0.5)
					if _h(q.x, q.y) < _water + 0.3 or _on_other_road(q, ri, sw * 0.5 + 0.5):
						grammar_counts.skipped += 1
						continue
					_slab(st, a, b, nrm * side, hw, hw + sw, LIFT, LIFT + RoadGrammar.KERB_H, kerb, walk)
					grammar_counts.sidewalk += 1
					any = true
			if med > 0.0:
				# open where another road crosses, and a turning gap at each end
				var along := float(i) / maxf(1.0, line.size() - 1.0)
				var end_gap := 10.0 / maxf(10.0, a.distance_to(line[0]) + a.distance_to(line[-1]))
				if _on_other_road(mid, ri, 6.0) or along < end_gap or along > 1.0 - end_gap:
					continue
				_slab(st, a, b, nrm, -med * 0.5, med * 0.5, LIFT, LIFT + RoadGrammar.KERB_H, kerb, plant)
				grammar_counts.median += 1
				any = true
	if not any:
		return
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = lerpf(0.92, 0.35, _style.wet)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "RoadGrammar"
	mi.mesh = st.commit()
	mi.material_override = mat
	_world.add_child(mi)
