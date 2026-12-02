extends Node3D
## Buildings that come down (owner, Dec 1: "blow a whole building up if you have the right weaponry"). Every building
## on Fracture Isle is made of pieces — wall panels, window panels, corner columns and floor slabs, storey by storey —
## each with its own strength. `blast(at, radius, damage)` breaks what the blast reaches: a broken piece is gone (its
## gap walkable on the ground floor), throws chunks and dust. When a storey has lost most of what holds it up, it and
## everything above it comes down: the pieces fall, land as a rubble heap, and whoever is under it is crushed (the
## `crushed` signal, an AABB). One building = three MultiMeshes (walls, windows, structure), so a city of them is cheap.
## Pure-ish: the rules live in plain arrays, tests/royale/destructible_test.gd drives them without drawing.

signal crushed(box: AABB)
## a piece broke (sound, score), at its centre
signal broke(at: Vector3, kind: String)
## the building's ground-floor walls changed: the movers' boxes have been updated in place
signal walls_changed

const PANEL := 4.0          # wall panel width
const WALL_T := 0.35        # wall thickness
const SLAB_T := 0.3
const HP := { "brick": 140.0, "plaster": 110.0, "concrete": 200.0, "metal": 90.0, "wood": 70.0, "glass": 60.0 }
## a storey stands while this share of its walls and columns stands
const HOLD := 0.42
const G := 22.0

## what the building is: lot size, storeys, style. Set before `build`.
var w := 16.0
var d := 12.0
var floors := 3
var storey := 3.4
var kind := "block"
var material := "concrete"     # brick | plaster | concrete | metal | wood
## the shared obstacle list of the movers (operator, gunplay, enemies): the ground floor's wall boxes live in it and
## leave it as they break
var obstacles: Array[AABB] = []

## inside and up (owner, Dec 1: "buildings climb able like COD and buildings you can enter"): every storey's floor is
## walkable (its slab a box top the operator stands on), every storey's walls are boxes at their own height, and the
## way up is outside — a steel stair (a fire escape) up one side to a door on every storey and onto the roof for the
## blocks, towers and houses, a ladder to the flat roof for the sheds, barns, hangars and warehouses (`ladders`,
## climbed in royale_view.gd). A couple of desks and cabinets per storey to hide behind.
const STEP_RISE := 0.33
const STEP_RUN := 0.3
const LANDING := 1.6
## how far the ground falls away below the building's floor (island_view.gd: the floor stands at the footprint's highest
## corner) at the front door and at the stair's foot: steps are added down to it
var door_drop := 0.0
var stair_drop := 0.0
## where the ladders are, local: { at: Vector3 (foot of the ladder, against the wall), top: float, out: Vector3 }
var ladders: Array = []
## the side the stair climbs (+x wall), and its kind: "stair" | "ladder" | ""
var climb := ""

## pieces: { t: wall|window|col|slab|roof|stair|prop, floor, pos (local centre), size, hp, alive, mm, i, box, fall }
var pieces: Array = []
var _mm := {}                   # wall | window | struct → MultiMesh
var _falling: Array = []        # pieces coming down: { p, v, spin }
var collapsed_from := -1        # the storey the building came down from (-1 standing)
var heap: MeshInstance3D

static var _box_mesh: BoxMesh
static var _mats := {}

# --------------------------------------------------------------------------------------------- building it
## the pieces, then (when `draw`) the MultiMeshes. Local space: the footprint centred on the origin, ground at y 0.
func build(draw := true) -> void:
	pieces.clear()
	ladders.clear()
	var hp: float = HP.get(material, 120.0)
	var door_side := 0
	var steps := int(ceil(storey / STEP_RISE))
	var flight := steps * STEP_RUN
	climb = "stair" if kind in ["tower", "skyscraper", "block", "house", "works", "barracks"] and d >= flight + LANDING * 2.0 + 0.4 and floors >= 2 else ("ladder" if kind in ["warehouse", "hangar", "barn", "shed", "barracks", "cabin", "works"] else "")
	# the stair's doors: on storey f (f >= 1) the +x wall's panel at the end where flight f-1 arrives
	var arrive_end := func(f: int) -> int: return 1 if (f - 1) % 2 == 0 else -1
	for f in floors:
		var y0 := f * storey
		# the four walls, PANEL-wide panels along each; every other panel a window above the ground floor
		for side in 4:
			var along_x := side % 2 == 0
			var length := w if along_x else d
			var n := maxi(1, int(round(length / PANEL)))
			var pw := length / n
			for k in n:
				var off := -length * 0.5 + pw * (k + 0.5)
				var pos := Vector3(off, y0 + storey * 0.5, (d * 0.5 - WALL_T * 0.5) * (1 if side == 0 else -1)) if along_x \
					else Vector3((w * 0.5 - WALL_T * 0.5) * (1 if side == 1 else -1), y0 + storey * 0.5, off)
				var size := Vector3(pw, storey, WALL_T) if along_x else Vector3(WALL_T, storey, pw)
				# the door: the middle panel of the front wall on the ground floor is left open
				if f == 0 and side == door_side and k == n / 2:
					continue
				# the stair's door onto each storey above the ground
				if climb == "stair" and f >= 1 and side == 1 and k == (n - 1 if arrive_end.call(f) > 0 else 0):
					continue
				var is_window := f > 0 and (k % 2 == 1 or kind in ["tower", "block", "skyscraper"]) and kind not in ["hangar", "warehouse", "barn", "shed"]
				pieces.append({ "t": "window" if is_window else "wall", "floor": f, "pos": pos, "size": size, "hp": hp * (0.7 if is_window else 1.0), "alive": true })
		# columns at the corners
		for cx in [-1, 1]:
			for cz in [-1, 1]:
				pieces.append({ "t": "col", "floor": f, "pos": Vector3(cx * (w * 0.5 - 0.4), y0 + storey * 0.5, cz * (d * 0.5 - 0.4)), "size": Vector3(0.8, storey, 0.8), "hp": hp * 2.2, "alive": true })
		# the ceiling slab of this storey (the roof on the top one), in four quarters
		for qx in [-1, 1]:
			for qz in [-1, 1]:
				pieces.append({ "t": "slab", "floor": f, "pos": Vector3(qx * (w * 0.25 + 0.125), y0 + storey - SLAB_T * 0.5, qz * (d * 0.25 + 0.125)), "size": Vector3(w * 0.5 + 0.25, SLAB_T, d * 0.5 + 0.25), "hp": hp * 1.6, "alive": true })
		if f == floors - 1:
			# the roof: a parapet round the edge, plant on top (an AC unit, a water tank or a stair hut) — they come down
			# with the top storey
			var top := y0 + storey
			for side in 4:
				if side == 1 and climb == "stair":
					continue     # the stair comes up onto the roof this side
				var along_x := side % 2 == 0
				var size := Vector3(w + 0.5, 0.9, 0.25) if along_x else Vector3(0.25, 0.9, d + 0.5)
				var pos := Vector3(0, top + 0.45, (d * 0.5 + 0.125) * (1 if side == 0 else -1)) if along_x else Vector3((w * 0.5 + 0.125) * (1 if side == 1 else -1), top + 0.45, 0)
				pieces.append({ "t": "roof", "floor": f, "pos": pos, "size": size, "hp": hp, "alive": true })
			if kind in ["tower", "skyscraper", "block", "barracks", "works", "warehouse"]:
				var rng := RandomNumberGenerator.new()
				rng.seed = int(w * 13.0 + d * 7.0 + floors)
				for k in rng.randi_range(1, 3):
					var sz: Vector3 = [Vector3(2.4, 1.4, 1.6), Vector3(2.2, 2.6, 2.2), Vector3(3.0, 2.6, 3.0)][k % 3]
					var at := Vector3(rng.randf_range(-w * 0.3, w * 0.3), top + sz.y * 0.5, rng.randf_range(-d * 0.3, d * 0.3))
					pieces.append({ "t": "roof", "floor": f, "pos": at, "size": sz, "hp": hp, "alive": true })
			elif kind in ["house", "cabin", "barn"]:
				# a pitched roof's ridge: two slabs leaning on each other
				pieces.append({ "t": "roof", "floor": f, "pos": Vector3(0, top + 0.9, 0), "size": Vector3(w + 0.8, 1.8, d * 0.55), "hp": hp, "alive": true })
	# the stair up the +x side: a switchback — each storey's flight in its own lane (the flight above runs in the other
	# lane, so there is headroom), turning at a landing at each end that runs on to that storey's door
	if climb == "stair":
		var x0 := w * 0.5 + 0.15
		var lane := 1.0
		for f in floors:
			var y0 := f * storey
			var dirz := 1.0 if f % 2 == 0 else -1.0
			var z_from := -dirz * flight * 0.5
			var sx := x0 + lane * 0.5 + (f % 2) * lane
			var rise := storey / steps      # an even rise, the last step level with the landing
			for k in steps:
				var top := y0 + (k + 1) * rise
				var z := z_from + dirz * (k + 0.5) * STEP_RUN
				pieces.append({ "t": "stair", "floor": f, "pos": Vector3(sx, top - 0.09, z), "size": Vector3(lane - 0.08, 0.18, STEP_RUN + 0.02), "hp": 400.0, "alive": true })
			# (a walkway from the top step to the far end of the wall, so it always reaches that storey's door)
			var reach_to := maxf(flight * 0.5 + LANDING, d * 0.5 - 1.0)   # short of the corner column, by the door
			var llen := reach_to - flight * 0.5
			var lz := dirz * (flight * 0.5 + llen * 0.5)
			pieces.append({ "t": "stair", "floor": f, "pos": Vector3(x0 + lane, y0 + storey - 0.1, lz), "size": Vector3(lane * 2.0, 0.2, llen), "hp": 400.0, "alive": true })
			# the landing's rails, solid: along its open side and across its far end (no walking off the edge)
			pieces.append({ "t": "stair", "floor": f, "pos": Vector3(x0 + lane * 2.0, y0 + storey + 0.55, lz), "size": Vector3(0.08, 1.1, llen), "hp": 400.0, "alive": true })
			pieces.append({ "t": "stair", "floor": f, "pos": Vector3(x0 + lane, y0 + storey + 0.55, dirz * reach_to), "size": Vector3(lane * 2.0, 1.1, 0.08), "hp": 400.0, "alive": true })
			# the rail along the flight's open side
			pieces.append({ "t": "stair", "floor": f, "pos": Vector3(x0 + lane * 2.0, y0 + storey * 0.5 + 0.55, 0), "size": Vector3(0.06, 0.08, flight), "hp": 400.0, "alive": true, "rail": true })
		# the ground landing the first flight starts from, and steps down to the ground beyond it
		pieces.append({ "t": "stair", "floor": 0, "pos": Vector3(x0 + lane * 0.5, 0.05, -(flight * 0.5 + LANDING * 0.5)), "size": Vector3(lane, 0.1, LANDING), "hp": 400.0, "alive": true })
		_steps_down(Vector3(x0 + lane * 0.5, 0.1, -(flight * 0.5 + LANDING)), Vector3(0, 0, -1), lane, stair_drop + 0.1)
	elif climb == "ladder" and floors * storey > 2.4:
		ladders.append({ "at": Vector3(w * 0.5 + 0.35, 0, d * 0.25), "top": floors * storey + 0.2, "out": Vector3(1, 0, 0) })
		pieces.append({ "t": "stair", "floor": 0, "pos": Vector3(w * 0.5 + 0.3, floors * storey * 0.5, d * 0.25 - 0.25), "size": Vector3(0.06, floors * storey + 1.0, 0.06), "hp": 400.0, "alive": true, "rail": true })
		pieces.append({ "t": "stair", "floor": 0, "pos": Vector3(w * 0.5 + 0.3, floors * storey * 0.5, d * 0.25 + 0.25), "size": Vector3(0.06, floors * storey + 1.0, 0.06), "hp": 400.0, "alive": true, "rail": true })
		for r in int(floors * storey / 0.35):
			pieces.append({ "t": "stair", "floor": 0, "pos": Vector3(w * 0.5 + 0.3, 0.3 + r * 0.35, d * 0.25), "size": Vector3(0.05, 0.05, 0.5), "hp": 400.0, "alive": true, "rail": true })
	# steps up to the front door where the ground falls away
	var front_n := maxi(1, int(round(w / PANEL)))
	var front_pw := w / front_n
	_steps_down(Vector3(-w * 0.5 + front_pw * (front_n / 2 + 0.5), 0.0, d * 0.5), Vector3(0, 0, 1), front_pw, door_drop)
	# a desk and a cabinet or two on every storey of the offices and flats: cover inside
	if kind in ["tower", "skyscraper", "block", "barracks", "works", "house"]:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = int(w * 31.0 + d * 17.0)
		for f in floors:
			for k in (2 if kind != "house" else 1):
				var sz: Vector3 = [Vector3(1.8, 0.95, 0.8), Vector3(0.9, 1.6, 0.6), Vector3(2.2, 1.1, 1.0)][rng2.randi() % 3]
				var at := Vector3(rng2.randf_range(-w * 0.3, w * 0.3), f * storey + sz.y * 0.5, rng2.randf_range(-d * 0.3, d * 0.3))
				pieces.append({ "t": "prop", "floor": f, "pos": at, "size": sz, "hp": 80.0, "alive": true })
	for p in pieces:
		p.box = null
		# every storey's walls at their own height, the floors and roof to stand on, the stair, the furniture (the
		# ladders' rungs and the rails are drawn only)
		if String(p.t) in ["wall", "window", "col", "slab", "roof", "stair", "prop", "struct_step"] and not p.get("rail", false):
			p.box = _world_box(p)
			obstacles.append(p.box)
	if draw:
		_draw()

## concrete steps from `from` (local, the top) outward along `out` down `drop` metres, each rise under a step
func _steps_down(from: Vector3, out: Vector3, width: float, drop: float) -> void:
	if drop <= 0.12:
		return
	var n := int(ceil(drop / 0.3))
	var r := drop / n
	for k in range(1, n + 1):
		var top := from.y - k * r + r * 0.0
		var c := from + out * (k - 0.5) * 0.34
		var h := top - (from.y - drop) + 0.3
		var size := Vector3(width, h, 0.34) if absf(out.z) > 0.5 else Vector3(0.34, h, width)
		pieces.append({ "t": "struct_step", "floor": 0, "pos": Vector3(c.x, top - h * 0.5 + r, c.z), "size": size, "hp": 400.0, "alive": true })

## a piece's box in the world (the building only turns in quarter turns, so it stays a box)
func _world_box(p: Dictionary) -> AABB:
	var c: Vector3 = global_transform * Vector3(p.pos) if is_inside_tree() else transform * Vector3(p.pos)
	var s: Vector3 = p.size
	var yaw := wrapf(rotation.y, -PI, PI)
	if absf(absf(yaw) - PI * 0.5) < 0.3:
		s = Vector3(s.z, s.y, s.x)
	return AABB(c - s * 0.5, s)

static func _unit() -> BoxMesh:
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
		_box_mesh.size = Vector3.ONE
	return _box_mesh

func _draw() -> void:
	var groups := { "wall": [], "window": [], "struct": [], "steel": [], "prop": [] }
	for p in pieces:
		var g := "struct" if String(p.t) in ["col", "slab", "roof", "struct_step"] else ("steel" if String(p.t) == "stair" else ("prop" if String(p.t) == "prop" else String(p.t)))
		p.mm = g
		p.i = groups[g].size()
		groups[g].append(p)
	for g in groups:
		var list: Array = groups[g]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _unit()
		mm.instance_count = list.size()
		for p in list:
			mm.set_instance_transform(int(p.i), Transform3D(Basis.from_scale(p.size), p.pos))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = material_for(g, material)
		# drawn to 900 m on a PC, nearer on a phone (a city of them is ~300 draw calls)
		mi.visibility_range_end = { "low": 320.0, "medium": 480.0 }.get(load("res://scripts/phone.gd").tier(), 900.0)
		mi.set_meta("dynamic", true)        # not folded by StaticBatch
		add_child(mi)
		_mm[g] = mm

## the look of a building's pieces: its walls in its own material, windows (glass in a frame) and concrete structure.
## World-space triplanar, so a scaled panel never stretches its texture.
static func material_for(group: String, mat: String) -> Material:
	var key := group + "|" + mat
	if _mats.has(key):
		return _mats[key]
	var Materials := load("res://scripts/city/materials.gd")
	var m: Material
	match group:
		"struct":
			m = Materials.pbr("brushed_concrete", Color(0.72, 0.71, 0.7), 2.5, 0.85)
		"window":
			m = _window_material(mat)
		"steel":
			m = Materials.pbr("metal_plate", Color(0.32, 0.34, 0.36), 1.0, 0.55, 0.75)
		"prop":
			m = Materials.pbr("brown_planks_03", Color(0.6, 0.5, 0.42), 1.0, 0.8)
		_:
			var set: String = { "brick": "brick_4", "plaster": "painted_plaster_wall", "concrete": "brushed_concrete", "metal": "metal_plate", "wood": "brown_planks_03" }.get(mat, "brushed_concrete")
			var tint: Color = { "brick": Color(0.85, 0.75, 0.7), "plaster": Color(0.92, 0.88, 0.8), "concrete": Color(0.8, 0.8, 0.82), "metal": Color(0.55, 0.6, 0.62), "wood": Color(0.8, 0.7, 0.6) }.get(mat, Color.WHITE)
			m = Materials.pbr(set, tint, 2.0 if mat != "brick" else 1.4, 0.85, 0.6 if mat == "metal" else -1.0)
	_mats[key] = m
	return m

static func _window_material(mat: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;
uniform sampler2D wall_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 wall_tint : source_color = vec3(1.0);
uniform float tile = 2.0;
uniform vec3 frame_col : source_color = vec3(0.2, 0.21, 0.22);
uniform vec3 glass_col : source_color = vec3(0.1, 0.15, 0.2);
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}
void fragment() {
	// the wall's own texture (world triplanar) round a window: a dark frame, a pane with the sky in it, a sill
	vec3 bl = pow(wn, vec3(4.0)); bl /= (bl.x + bl.y + bl.z);
	vec3 wall = (texture(wall_tex, wpos.zy / tile).rgb * bl.x + texture(wall_tex, wpos.xz / tile).rgb * bl.y + texture(wall_tex, wpos.xy / tile).rgb * bl.z) * wall_tint;
	vec2 uv = UV;
	float fr = step(0.16, uv.x) * step(uv.x, 0.84) * step(0.18, uv.y) * step(uv.y, 0.78);
	float pane = step(0.19, uv.x) * step(uv.x, 0.81) * step(0.21, uv.y) * step(uv.y, 0.75) * (1.0 - step(abs(uv.x - 0.5), 0.012)) * (1.0 - step(abs(uv.y - 0.42), 0.01));
	float sill = step(0.78, uv.y) * step(uv.y, 0.81) * step(0.14, uv.x) * step(uv.x, 0.86);
	// what the glass shows: the sky high in the pane, a dim room below, a blind half down in some
	float room = fract(sin(dot(floor(wpos.xz * 0.25) + floor(wpos.y / 3.4), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 glass = mix(glass_col * 0.6, vec3(0.55, 0.66, 0.78), smoothstep(0.35, 0.95, 1.0 - uv.y) * 0.7);
	glass = mix(glass, vec3(0.78, 0.74, 0.64), step(0.75, room) * step(uv.y, 0.4) * 0.8);
	vec3 col = mix(wall, frame_col, fr);
	col = mix(col, vec3(0.82, 0.8, 0.76), sill);
	col = mix(col, glass, pane);
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.06, pane);
	METALLIC = mix(0.0, 0.2, pane);
	SPECULAR = mix(0.35, 0.95, pane);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var set: String = { "brick": "brick_4", "plaster": "painted_plaster_wall", "concrete": "brushed_concrete", "metal": "metal_plate", "wood": "brown_planks_03" }.get(mat, "brushed_concrete")
	if ResourceLoader.exists("res://textures/pbr/%s_diff.jpg" % set):
		m.set_shader_parameter("wall_tex", load("res://textures/pbr/%s_diff.jpg" % set))
	m.set_shader_parameter("wall_tint", { "brick": Color(0.85, 0.75, 0.7), "plaster": Color(0.92, 0.88, 0.8), "concrete": Color(0.8, 0.8, 0.82), "metal": Color(0.55, 0.6, 0.62), "wood": Color(0.8, 0.7, 0.6) }.get(mat, Color.WHITE))
	m.set_shader_parameter("tile", 1.4 if mat == "brick" else 2.0)
	m.set_shader_parameter("frame_col", { "plaster": Color(0.3, 0.32, 0.34), "wood": Color(0.95, 0.93, 0.88) }.get(mat, Color(0.16, 0.17, 0.18)))
	return m

# --------------------------------------------------------------------------------------------- breaking it
## the pieces a blast at `at` (world) reaches take `damage`, less with distance to the edge of the piece. Returns how
## many broke.
func blast(at: Vector3, radius: float, damage: float) -> int:
	if collapsed_from == 0:
		return 0
	var local: Vector3 = to_local(at) if is_inside_tree() else transform.affine_inverse() * at
	var n := 0
	for p in pieces:
		if not p.alive:
			continue
		var half: Vector3 = p.size * 0.5
		var c: Vector3 = p.pos
		var q := Vector3(clampf(local.x, c.x - half.x, c.x + half.x), clampf(local.y, c.y - half.y, c.y + half.y), clampf(local.z, c.z - half.z, c.z + half.z))
		var dist := q.distance_to(local)
		if dist > radius:
			continue
		p.hp = float(p.hp) - damage * (1.0 - 0.7 * dist / radius)
		if p.hp <= 0.0:
			_break(p)
			n += 1
	if n > 0:
		_check_collapse()
	return n

func _break(p: Dictionary, quiet := false) -> void:
	p.alive = false
	_hide(p)
	if p.box != null:
		obstacles.erase(p.box)
		p.box = null
		walls_changed.emit()
	if not quiet:
		var at: Vector3 = global_transform * Vector3(p.pos) if is_inside_tree() else Vector3(p.pos)
		broke.emit(at, String(p.t))
		if is_inside_tree():
			debris_burst(self, at, p.size, material)

func _hide(p: Dictionary) -> void:
	if _mm.has(p.get("mm", "")):
		(_mm[p.mm] as MultiMesh).set_instance_transform(int(p.i), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))

## the share of a storey's walls and columns still standing
func support(f: int) -> float:
	var all := 0
	var up := 0
	for p in pieces:
		if int(p.floor) == f and String(p.t) in ["wall", "window", "col"]:
			all += 1
			if p.alive:
				up += 1
	return float(up) / maxf(1.0, all)

## the lowest storey that can't hold: it and everything above comes down
func _check_collapse() -> void:
	for f in floors:
		if collapsed_from >= 0 and f >= collapsed_from:
			return
		if support(f) < HOLD:
			_collapse(f)
			return

func _collapse(f: int) -> void:
	collapsed_from = f
	var base := f * storey
	for p in pieces:
		if p.alive and int(p.floor) >= f:
			p.alive = false
			if p.box != null:
				obstacles.erase(p.box)
				p.box = null
			_falling.append({ "p": p, "v": 0.0, "delay": (int(p.floor) - f) * 0.12 + randf() * 0.15, "spin": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.8, "rot": Vector3.ZERO, "y": float(p.pos.y), "rest": base + 0.4 + randf() * 1.2 })
	walls_changed.emit()
	# whoever stands in the footprint is under it
	var foot := AABB(Vector3(-w * 0.5, base, -d * 0.5), Vector3(w, storey * (floors - f), d))
	var box := (global_transform * foot) if is_inside_tree() else foot
	crushed.emit(box)
	if is_inside_tree():
		var top: Vector3 = global_transform * Vector3(0, base + storey * (floors - f) * 0.5, 0)
		debris_dust(self, top, maxf(w, d), storey * (floors - f))
	set_process(true)

func _process(dt: float) -> void:
	if _falling.is_empty():
		set_process(false)
		return
	var still: Array = []
	for fp in _falling:
		var p: Dictionary = fp.p
		fp.delay = float(fp.delay) - dt
		if float(fp.delay) > 0.0:
			still.append(fp)
			continue
		fp.v = float(fp.v) + G * dt
		fp.y = maxf(float(fp.y) - float(fp.v) * dt, float(fp.rest))
		fp.rot = Vector3(fp.rot) + Vector3(fp.spin) * dt
		var b := Basis.from_euler(fp.rot) * Basis.from_scale(p.size)
		if _mm.has(p.get("mm", "")):
			(_mm[p.mm] as MultiMesh).set_instance_transform(int(p.i), Transform3D(b, Vector3(p.pos.x, fp.y, p.pos.z)))
		if float(fp.y) > float(fp.rest):
			still.append(fp)
	_falling = still
	if _falling.is_empty():
		_heap()

## the rubble heap where the building stood: a low mound of the building's material
func _heap() -> void:
	if heap != null:
		return
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 0.5
	m.radial_segments = 12
	m.rings = 4
	heap = MeshInstance3D.new()
	heap.mesh = m
	heap.material_override = material_for("struct", material)
	var tall := clampf(storey * (floors - collapsed_from) * 0.35, 1.2, 5.0)
	heap.scale = Vector3(w * 1.1, tall * 2.0, d * 1.1)
	heap.position = Vector3(0, collapsed_from * storey, 0)
	add_child(heap)

## standing and how much of it
func standing() -> bool:
	return collapsed_from != 0

func alive_count() -> int:
	return pieces.filter(func(p): return p.alive).size()

# --------------------------------------------------------------------------------------------- chunks and dust
## a handful of chunks flung out of a broken piece, and a puff of dust; they fall, bounce once and fade
static func debris_burst(host: Node3D, at: Vector3, size: Vector3, mat: String) -> void:
	var root := host.get_tree().current_scene if host.get_tree() else null
	var parent: Node = host.get_parent() if host.get_parent() else host
	var n := clampi(int(size.x * size.y * size.z * 1.5) + 4, 4, 10)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _unit()
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material_for("wall", mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	var bits: Array = []
	for i in n:
		var s := Vector3(randf_range(0.2, 0.7), randf_range(0.15, 0.5), randf_range(0.2, 0.6))
		bits.append({ "p": Vector3(randf_range(-size.x, size.x), randf_range(-size.y, size.y), randf_range(-size.z, size.z)) * 0.4,
			"v": Vector3(randf_range(-6, 6), randf_range(2, 9), randf_range(-6, 6)), "r": Vector3.ZERO, "w": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), "s": s })
	var floor_y := -at.y + 0.2
	var t := [0.0]
	var step := func(dt: float) -> bool:
		t[0] += dt
		for i in n:
			var b: Dictionary = bits[i]
			b.v = Vector3(b.v) + Vector3(0, -G, 0) * dt
			b.p = Vector3(b.p) + Vector3(b.v) * dt
			if float(b.p.y) < floor_y:
				b.p.y = floor_y
				b.v = Vector3(b.v.x * 0.4, -float(b.v.y) * 0.25, b.v.z * 0.4)
			b.r = Vector3(b.r) + Vector3(b.w) * dt
			var fade := clampf(1.0 - (t[0] - 3.0) / 1.5, 0.0, 1.0)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(b.r) * Basis.from_scale(Vector3(b.s) * fade + Vector3.ONE * 0.001), b.p))
		return t[0] < 4.5
	var driver := _Driver.new()
	driver.step = step
	driver.target = mi
	mi.add_child(driver)
	debris_dust(host, at, maxf(size.x, size.z) * 0.6, size.y * 0.6)

## a dust cloud: grey particles that billow up and drift, from a break or a collapse
static func debris_dust(host: Node3D, at: Vector3, across: float, tall: float) -> void:
	var parent: Node = host.get_parent() if host.get_parent() else host
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = clampi(int(across * tall * 0.6), 12, 90)
	p.lifetime = 3.5
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(across * 0.5, tall * 0.5, across * 0.5)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 1.3))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.62, 0.58, 0.54, 0.75))
	grad.set_color(1, Color(0.6, 0.58, 0.55, 0.0))
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _puff()
	q.material = m
	p.mesh = q
	parent.add_child(p)
	p.global_position = at
	var timer := p.get_tree().create_timer(p.lifetime + 0.5)
	timer.timeout.connect(p.queue_free)

static var _puff_tex: Texture2D
static func _puff() -> Texture2D:
	if _puff_tex == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		g.width = 64
		g.height = 64
		_puff_tex = g
	return _puff_tex

class _Driver extends Node:
	var step: Callable
	var target: Node
	func _process(dt: float) -> void:
		if not bool(step.call(dt)):
			target.queue_free()
