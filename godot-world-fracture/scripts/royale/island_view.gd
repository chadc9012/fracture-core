extends Control
## Fracture Isle drawn (island_gen.gd is the island; this is how it looks and the ground the royale walks on). It
## stands in for region_3d.gd under royale_view.gd: world(), camera(), span(), ground(), ground_below(),
## building_boxes(), stand_point(), over_water(), water_level(), _tree_pts. The buildings are destructible.gd — they
## come down — and their ground-floor walls live in the one shared box list the movers use, updated as they break.

signal closed
## a building came down: its footprint box (royale_view crushes whoever is in it)
signal crushed(box: AABB)

const RoadKit := preload("res://scripts/world/road_kit.gd")
const Gen := preload("res://scripts/royale/island_gen.gd")
const Destructible := preload("res://scripts/royale/destructible.gd")
const Flora := preload("res://scripts/region_flora.gd")
const Materials := preload("res://scripts/city/materials.gd")
const Phone := preload("res://scripts/phone.gd")

var map_id := "fracture-isle"
var gen: Gen
var buildings: Array = []      # destructible.gd nodes
var _tree_pts := PackedVector2Array()
var _boxes: Array[AABB] = []
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _sea: MeshInstance3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	Phone.fit_viewport(_vp)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_cam = Camera3D.new()
	_cam.far = 5000.0
	_cam.near = 0.2
	_cam.fov = 62.0
	_world.add_child(_cam)

## region_3d.gd's call: build the island (the id and the rest are ignored — there is one island)
func show_region(_id := "", _a = null, _b = null, s := 7) -> void:
	gen = Gen.new(s)
	_env()
	_terrain()
	_sea_plane()
	_roads()
	_buildings()
	_landmarks()
	_trees()
	_wood()
	_cover()

func world() -> Node3D:
	return _world
func camera() -> Camera3D:
	return _cam
func span() -> float:
	return Gen.SPAN
func water_level() -> float:
	return Gen.SEA
func is_open_sea() -> bool:
	return false
func map_point(x: float, z: float) -> Vector2:
	return Vector2(x, z)
func over_water(x: float, z: float) -> bool:
	return gen.is_sea(x, z)
## the ground underfoot: the land, or the shallows' floor no lower than wading depth
func ground(x: float, z: float) -> float:
	return maxf(gen.height(x, z), Gen.SEA - 1.1)
func ground_below(x: float, z: float, _y: float) -> float:
	return ground(x, z)
func terrain(x: float, z: float) -> float:
	return gen.height(x, z)
func building_boxes() -> Array[AABB]:
	return _boxes
## the island's middle (the first circle is placed by the royale itself)
func stand_point() -> Vector3:
	return Vector3(0, ground(0, 0), 0)

# --------------------------------------------------------------------------------------------- the look
func _env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3d74b8")
	sm.sky_horizon_color = Color("#b9d2e6")
	sm.ground_horizon_color = Color("#a8bfd1")
	sm.ground_bottom_color = Color("#3b5568")
	sm.sun_angle_max = 6.0
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("#b4c8d8")
	env.fog_density = 0.0006
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	we.environment = env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260.0
	Phone.fit_sun(sun, 140.0)
	_world.add_child(sun)

## the land: one grid over the island, coloured by height and slope — sand on the shore, grass, dirt in the spots,
## rock on the steep and the high ground, noise over all of it so no slope is one flat colour
func _terrain() -> void:
	var n := Gen.N
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := Gen.SPAN / (n - 1)
	for j in n:
		for i in n:
			var x := (float(i) / (n - 1) - 0.5) * Gen.SPAN
			var z := (float(j) / (n - 1) - 0.5) * Gen.SPAN
			var h := gen.heights[j * n + i]
			var hx := gen.heights[j * n + mini(i + 1, n - 1)] - gen.heights[j * n + maxi(i - 1, 0)]
			var hz := gen.heights[mini(j + 1, n - 1) * n + i] - gen.heights[maxi(j - 1, 0) * n + i]
			st.set_normal(Vector3(-hx, 2.0 * step, -hz).normalized())
			# the spots' worked ground in the colour channel's red (dirt, gravel), the road corridors too
			var worked := 0.0
			var sp := gen.spot_at(Vector2(x, z))
			if not sp.is_empty() and sp.kind != "forest":     # Thornwood keeps its forest floor
				worked = 1.0 - smoothstep(float(sp.r) * 0.6, float(sp.r), Vector2(x, z).distance_to(sp.p))
			st.set_color(Color(worked, 0, 0))
			st.add_vertex(Vector3(x, h, z))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + n)
			st.add_index(a + 1)
			st.add_index(a + n + 1)
			st.add_index(a + n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = TERRAIN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 512
	noise.height = 512
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	noise.noise = fn
	m.set_shader_parameter("noise", noise)
	for k in ["rock", "dirt"]:
		var set := "brushed_concrete" if k == "rock" else "asphalt_02"
		if ResourceLoader.exists("res://textures/pbr/%s_diff.jpg" % set):
			m.set_shader_parameter(k + "_tex", load("res://textures/pbr/%s_diff.jpg" % set))
	mi.material_override = m
	_world.add_child(mi)

const TERRAIN_SHADER := """
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wpos;
varying vec3 wnrm;
varying float worked;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	worked = COLOR.r;
}
void fragment() {
	float n1 = texture(noise, wpos.xz * 0.004).r;
	float n2 = texture(noise, wpos.xz * 0.03).r;
	float n3 = texture(noise, wpos.xz * 0.25).r;
	float slope = 1.0 - wnrm.y;
	vec3 grass = mix(vec3(0.16, 0.24, 0.09), vec3(0.3, 0.34, 0.14), n1);
	grass = mix(grass, vec3(0.34, 0.31, 0.17), smoothstep(0.55, 0.75, n2) * 0.7);
	grass *= 0.85 + 0.3 * n3;
	vec3 sand = mix(vec3(0.76, 0.69, 0.52), vec3(0.66, 0.6, 0.45), n2) * (0.9 + 0.2 * n3);
	vec3 rock = texture(rock_tex, wpos.xz * 0.12 + wpos.y * 0.07).rgb * vec3(0.78, 0.76, 0.72) * (0.85 + 0.3 * n2);
	vec3 dirt = texture(dirt_tex, wpos.xz * 0.15).rgb * vec3(0.95, 0.85, 0.72);
	vec3 col = grass;
	col = mix(col, sand, 1.0 - smoothstep(1.2, 3.0 + n2 * 1.5, wpos.y));
	col = mix(col, dirt, clamp(worked * 1.2, 0.0, 1.0) * (0.75 + 0.25 * n2));
	col = mix(col, rock, smoothstep(0.28, 0.45, slope + (n2 - 0.5) * 0.15));
	col = mix(col, rock * 1.1, smoothstep(48.0, 70.0, wpos.y + n1 * 10.0) * 0.8);
	col = mix(col, sand * 0.55, 1.0 - smoothstep(-1.5, 0.3, wpos.y));    // the wet shore and the sea floor
	ALBEDO = col;
	ROUGHNESS = 0.92 - 0.25 * (1.0 - smoothstep(-0.5, 1.0, wpos.y));
	SPECULAR = 0.25;
}
"""

func _sea_plane() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(Gen.SPAN * 4.0, Gen.SPAN * 4.0)
	pm.subdivide_width = 64
	pm.subdivide_depth = 64
	_sea = MeshInstance3D.new()
	_sea.mesh = pm
	_sea.position = Vector3(0, Gen.SEA, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water3d.gdshader")
	m.set_shader_parameter("deep_col", Color(0.02, 0.14, 0.24))
	m.set_shader_parameter("shallow_col", Color(0.1, 0.42, 0.46))
	_sea.material_override = m
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_sea)

## the roads: an asphalt ribbon 9 m wide laid on the ground, a dashed centre line, kerbs of worn concrete
func _roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rd in gen.roads:
		var pts: PackedVector2Array = rd
		var along := 0.0
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			var seg := a.distance_to(b)
			var from := along
			var quad := func(tool: SurfaceTool, half: float, lift: float, t0 := 0.0, t1 := 1.0) -> void:
				var p0 := a.lerp(b, t0)
				var p1 := a.lerp(b, t1)
				var v := [p0 + side * half, p0 - side * half, p1 + side * half, p1 - side * half]
				# the road kit's UV: metres across from the centre line, metres along the road
				var uv := [Vector2(half, from + seg * t0), Vector2(-half, from + seg * t0), Vector2(half, from + seg * t1), Vector2(-half, from + seg * t1)]
				var y := []
				for q in v:
					y.append(gen.height(q.x, q.y) + lift)
				tool.set_normal(Vector3.UP)
				for idx in [0, 1, 2, 1, 3, 2]:
					tool.set_uv(uv[idx])
					tool.add_vertex(Vector3(v[idx].x, y[idx], v[idx].y))
			quad.call(st, 4.5, 0.18)
			quad.call(lines, 0.12, 0.2, 0.1, 0.45)
			along += seg
	# Port Veyra's street grid: asphalt between the blocks, both ways (island_gen.gd lays its lots 34 m apart)
	for sp in gen.spots:
		if sp.kind != "city":
			continue
		var c: Vector2 = sp.p
		var r: float = float(sp.r) * 0.95
		var y: float = float(sp.level) + 0.14
		var n := int(r / 34.0) + 1
		for k in range(-n, n):
			var off := (k + 0.5) * 34.0
			if absf(off) >= r:
				continue
			var half := sqrt(maxf(0.0, r * r - off * off))
			for along in 2:
				var a := c + (Vector2(off, -half) if along == 0 else Vector2(-half, off))
				var b := c + (Vector2(off, half) if along == 0 else Vector2(half, off))
				var side := (Vector2(-1, 0) if along == 0 else Vector2(0, 1)) * 5.0   # (the roads' winding: left of the way along)
				var v := [a + side, a - side, b + side, b - side]
				var ln := a.distance_to(b)
				var uv := [Vector2(5.0, 0.0), Vector2(-5.0, 0.0), Vector2(5.0, ln), Vector2(-5.0, ln)]
				st.set_normal(Vector3.UP)
				for idx in [0, 1, 2, 1, 3, 2]:
					st.set_uv(uv[idx])
					st.add_vertex(Vector3(v[idx].x, y, v[idx].y))
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	# the road kit's surface (owner, Dec 6: "take over and fix all the roads"): worn asphalt, its own centre dash is the
	# painted ribbon below, so the kit draws the surface and the edge lines
	road.material_override = RoadKit.material("coast", { "half_width": 4.5, "lanes": 1, "centre": "none", "wear": 0.6 })
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(road)
	var paint := MeshInstance3D.new()
	paint.mesh = lines.commit()
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.92, 0.85, 0.55)
	pm.roughness = 0.7
	paint.material_override = pm
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(paint)

## every lot a building that comes down; its material and storey height by its kind
const STYLE := {
	"tower": ["concrete", 3.4], "skyscraper": ["concrete", 3.6], "block": ["brick", 3.4], "house": ["plaster", 3.0], "hangar": ["metal", 5.5],
	"barracks": ["concrete", 3.2], "warehouse": ["metal", 5.0], "barn": ["wood", 4.0], "cabin": ["wood", 3.0],
	"shed": ["metal", 3.4], "works": ["concrete", 4.0],
}
func _buildings() -> void:
	var plinth := Materials.pbr("brushed_concrete", Color(0.6, 0.6, 0.6), 2.0, 0.9)
	var k := 0
	for l in gen.lots:
		var style: Array = STYLE.get(String(l.kind), ["concrete", 3.4])
		var mat: String = style[0]
		if l.kind == "block" and k % 3 == 1:
			mat = "plaster"
		if l.kind == "house" and k % 4 == 0:
			mat = "brick"
		var b: Node3D = Destructible.new()
		var turn := posmod(int(round(float(l.yaw) / (PI * 0.5))), 4)
		b.w = float(l.w) if turn % 2 == 0 else float(l.d)
		b.d = float(l.d) if turn % 2 == 0 else float(l.w)
		b.floors = int(l.floors)
		b.storey = float(style[1])
		b.kind = String(l.kind)
		b.material = mat
		b.obstacles = _boxes
		var p: Vector2 = l.p
		# the floor at the footprint's highest corner, a plinth down to its lowest
		var hi := -INF
		var lo := INF
		for cx in [-1, 1]:
			for cz in [-1, 1]:
				var h := gen.height(p.x + cx * b.w * 0.5, p.y + cz * b.d * 0.5)
				hi = maxf(hi, h)
				lo = minf(lo, h)
		b.position = Vector3(p.x, hi, p.y)
		b.rotation.y = PI if turn == 2 else 0.0      # quarter turns are folded into w / d; the door faces front or back
		# steps down to the ground at the front door and at the stair's foot (destructible.gd)
		var flip := -1.0 if turn == 2 else 1.0
		b.door_drop = hi - gen.height(p.x, p.y + flip * (b.d * 0.5 + 1.5))
		b.stair_drop = hi - gen.height(p.x + flip * (b.w * 0.5 + 0.7), p.y - flip * (b.d * 0.5 + 0.5))
		_world.add_child(b)
		b.build(true)
		b.crushed.connect(func(box: AABB): crushed.emit(box))
		if hi - lo > 0.2:
			var pl := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(b.w + 0.6, hi - lo + 0.5, b.d + 0.6)
			pl.mesh = bm
			pl.material_override = plinth
			pl.position = Vector3(p.x, (hi + lo) * 0.5 - 0.25, p.y)
			_world.add_child(pl)
		buildings.append(b)
		k += 1

## the building a world point is in (for the gun's hits on walls), or null
func building_at(at: Vector3) -> Node3D:
	for b in buildings:
		var local: Vector3 = b.to_local(at)
		if absf(local.x) <= float(b.w) * 0.5 + 0.6 and absf(local.z) <= float(b.d) * 0.5 + 0.6 and local.y > -1.0 and local.y < float(b.floors) * float(b.storey) + 1.0:
			return b
	return null

## a blast in the world: every building it reaches takes it. Returns the pieces broken.
func blast(at: Vector3, radius: float, damage: float) -> int:
	var n := 0
	for b in buildings:
		var local: Vector3 = b.to_local(at)
		if absf(local.x) <= float(b.w) * 0.5 + radius and absf(local.z) <= float(b.d) * 0.5 + radius:
			n += int(b.blast(at, radius, damage))
	return n

## the spots' set pieces: Signal Hill's radio mast, the dam wall across the valley, the docks' cranes, the base's fence
func _landmarks() -> void:
	var steel := Materials.pbr("metal_plate", Color(0.62, 0.3, 0.25), 1.5, 0.6, 0.6)
	var grey := Materials.pbr("brushed_concrete", Color(0.75, 0.75, 0.74), 3.0, 0.85)
	var hill: Dictionary = gen.spot("signal-hill")
	var hp: Vector2 = hill.p
	var base := gen.height(hp.x, hp.y)
	for k in 12:
		var y := base + k * 5.0 + 2.5
		var w := 4.0 - k * 0.25
		for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			_box(Vector3(0.35, 5.0, 0.35), Vector3(hp.x + c[0] * w * 0.5, y, hp.y + c[1] * w * 0.5), steel)
		_box(Vector3(w, 0.25, 0.25), Vector3(hp.x, y + 2.4, hp.y - w * 0.5), steel)
		_box(Vector3(w, 0.25, 0.25), Vector3(hp.x, y + 2.4, hp.y + w * 0.5), steel)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1, 0.2, 0.15)
	beacon.omni_range = 12.0
	beacon.position = Vector3(hp.x, base + 62.0, hp.y)
	_world.add_child(beacon)
	# Hollow Dam: a concrete wall across the valley, its crest a road
	var dam: Dictionary = gen.spot("hollow-dam")
	var dp: Vector2 = dam.p
	var dl := gen.height(dp.x, dp.y)
	_box(Vector3(10.0, 22.0, 120.0), Vector3(dp.x - 40.0, dl + 6.0, dp.y), grey, true)
	# Rustwater Docks: two gantry cranes on the quay
	var docks: Dictionary = gen.spot("rustwater-docks")
	var kp: Vector2 = docks.p
	for c in 2:
		var cx := kp.x + 50.0
		var cz := kp.y - 30.0 + c * 50.0
		var cy := gen.height(cx, cz)
		for leg in [[-6, -5], [6, -5], [-6, 5], [6, 5]]:
			_box(Vector3(0.8, 26.0, 0.8), Vector3(cx + leg[0], cy + 13.0, cz + leg[1]), steel)
		_box(Vector3(36.0, 2.0, 11.0), Vector3(cx + 10.0, cy + 26.0, cz), steel)
	# Fort Ridgeback: a square perimeter of concrete barriers, gaps where the roads come in
	var fort: Dictionary = gen.spot("fort-ridgeback")
	var fp: Vector2 = fort.p
	var fr: float = float(fort.r) * 0.85
	for side in 4:
		for k in 14:
			var t := -1.0 + (k + 0.5) * 2.0 / 14.0
			var q := fp + (Vector2(t * fr, fr if side == 0 else -fr) if side < 2 else Vector2(fr if side == 2 else -fr, t * fr))
			if gen.near_road(q, 10.0) or gen.is_sea(q.x, q.y):
				continue
			var len := fr * 2.0 / 14.0 * 0.92
			_box(Vector3(len, 2.6, 0.6) if side < 2 else Vector3(0.6, 2.6, len), Vector3(q.x, gen.height(q.x, q.y) + 1.1, q.y), grey, true)

func _box(size: Vector3, pos: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	_world.add_child(mi)
	if solid:
		_boxes.append(AABB(pos - size * 0.5, size))
	return mi

## the trees, in 200 m cells: the full Meshy tree near, its cards beyond (Flora.tree_lods); pines in the north
func _trees() -> void:
	var cells := {}
	for t in gen.trees:
		var p: Vector3 = t
		_tree_pts.append(Vector2(p.x, p.z))
		var kind := "conifer" if p.z < -120.0 or fposmod(p.x * 0.37 + p.z * 0.11, 1.0) < 0.3 else "broadleaf"
		var key := "%s|%d|%d" % [kind, int(floor(p.x / 200.0)), int(floor(p.z / 200.0))]
		if not cells.has(key):
			cells[key] = []
		var s := 0.8 + fposmod(p.x * 1.31 + p.z * 0.7, 1.0) * 0.5
		cells[key].append(Transform3D(Basis(Vector3.UP, fposmod(p.x * 3.1, TAU)).scaled(Vector3.ONE * s), Vector3(p.x, p.y - 0.2, p.z)))
	var lods := { "conifer": Flora.tree_lods("conifer", 14.0), "broadleaf": Flora.tree_lods("broadleaf", 11.0) }
	for key in cells:
		var kind: String = String(key).split("|")[0]
		var xs: Array = cells[key]
		var levels: Array = lods[kind]
		if levels.is_empty():
			continue
		var near_end: float = levels[0][1]
		for li in levels.size():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = levels[li][0]
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.visibility_range_begin = 0.0 if li == 0 else near_end
			mi.visibility_range_end = near_end if li == 0 else float(levels[li][1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if li == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_world.add_child(mi)

# --------------------------------------------------------------------------------------------- Thornwood
## the old wood: its trees close together (full Meshy trees near, cards beyond, a trunk box each to hide behind),
## bushes under them and fallen trunks across the paths (also cover)
func _wood() -> void:
	var xs: Array[Transform3D] = []
	for t in gen.wood_trees:
		var p: Vector3 = t
		var sc := 0.9 + fposmod(p.x * 0.91 + p.z * 0.37, 1.0) * 0.55
		xs.append(Transform3D(Basis(Vector3.UP, fposmod(p.x * 2.3, TAU)).scaled(Vector3.ONE * sc), Vector3(p.x, p.y - 0.2, p.z)))
		_tree_pts.append(Vector2(p.x, p.z))
		_boxes.append(AABB(Vector3(p.x - 0.35, p.y, p.z - 0.35), Vector3(0.7, 7.0, 0.7)))
	var kinds := ["conifer", "broadleaf"]
	for ki in 2:
		var part: Array[Transform3D] = []
		for i in xs.size():
			if i % 3 == (0 if ki == 0 else 1) or (ki == 0 and i % 3 == 2):
				part.append(xs[i])
		var lods: Array = Flora.tree_lods(kinds[ki], 16.0 if ki == 0 else 12.0)
		if lods.is_empty():
			continue
		for li in lods.size():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = lods[li][0]
			mm.instance_count = part.size()
			for i in part.size():
				mm.set_instance_transform(i, part[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.visibility_range_begin = 0.0 if li == 0 else float(lods[0][1])
			mi.visibility_range_end = float(lods[li][1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if li == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_world.add_child(mi)
	# the undergrowth: low leafy domes, in two greens
	var bush := SphereMesh.new()
	bush.radius = 0.5
	bush.height = 0.7
	bush.radial_segments = 8
	bush.rings = 4
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.11, 0.19, 0.07)
	bm.albedo_texture = load("res://textures/pbr/fabric_pattern_07_diff.jpg") if ResourceLoader.exists("res://textures/pbr/fabric_pattern_07_diff.jpg") else null
	bm.uv1_triplanar = true
	bm.uv1_scale = Vector3.ONE * 1.5
	bm.roughness = 0.95
	var bx: Array[Transform3D] = []
	for b in gen.bushes:
		var p: Vector3 = b
		var k := 1.4 + fposmod(p.x * 1.7, 1.0) * 1.6
		bx.append(Transform3D(Basis.from_scale(Vector3(k, k * 0.8, k * 1.1)), Vector3(p.x, p.y + 0.15, p.z)))
	_multi(bush, bx, bm, 260.0)
	# fallen trunks: a barked log 7 m long across the path, a box along it
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.42
	trunk.bottom_radius = 0.5
	trunk.height = 7.0
	trunk.radial_segments = 10
	var lx: Array[Transform3D] = []
	for lg in gen.logs:
		var p: Vector3 = lg[0]
		var yaw: float = lg[1]
		var along := Vector3(cos(yaw), 0, -sin(yaw))
		lx.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(p.x, p.y + 0.42, p.z)))
		var ext := Vector3(absf(along.x) * 3.5 + 0.5, 0, absf(along.z) * 3.5 + 0.5)
		_boxes.append(AABB(Vector3(p.x, p.y, p.z) - ext, Vector3(ext.x * 2.0, 0.95, ext.z * 2.0)))
	_multi(trunk, lx, Materials.pbr("brown_planks_03", Color(0.45, 0.36, 0.28), 0.8, 0.95), 400.0)

func _multi(mesh: Mesh, xs: Array[Transform3D], mat: Material, reach: float, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat:
		mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(mi)
	return mi

# --------------------------------------------------------------------------------------------- cover
## size of each kind of cover, and what it looks like
const COVER := {
	"barrier": Vector3(2.4, 1.05, 0.7), "sandbags": Vector3(3.0, 1.1, 0.9), "container": Vector3(6.1, 2.3, 2.45),
	"crates": Vector3(1.4, 1.3, 1.4), "dumpster": Vector3(2.0, 1.4, 1.3), "wreck": Vector3(4.4, 1.45, 1.9), "rock": Vector3(2.4, 1.6, 2.2),
}
## the cover on the island, by kind: [{ p, yaw, h }] (h: the ground)
var cover_at := {}

func _cover() -> void:
	var by := {}
	for c in gen.cover:
		var k: String = c.kind
		if not by.has(k):
			by[k] = []
		var p: Vector2 = c.p
		var h := gen.height(p.x, p.y)
		by[k].append({ "p": p, "yaw": float(c.yaw), "h": h })
		# a box the movers slide round, crouch behind, vault (the low ones) and climb onto (container, dumpster)
		var sz: Vector3 = COVER[k]
		var turned := absf(sin(float(c.yaw))) > 0.7
		var fx := sz.z if turned else sz.x
		var fz := sz.x if turned else sz.z
		if k == "crates":
			# a stack: two side by side, one on top — a step to climb
			_boxes.append(AABB(Vector3(p.x - 1.4, h, p.y - 0.7), Vector3(2.8, 1.3, 1.4)))
			_boxes.append(AABB(Vector3(p.x - 1.4, h + 1.3, p.y - 0.7), Vector3(1.4, 1.3, 1.4)))     # the top one over the left: room to stand on the right
		else:
			_boxes.append(AABB(Vector3(p.x - fx * 0.5, h, p.y - fz * 0.5), Vector3(fx, sz.y, fz)))
	cover_at = by
	var concrete := Materials.pbr("brushed_concrete", Color(0.78, 0.77, 0.74), 1.5, 0.9)
	var wood := Materials.pbr("brown_planks_03", Color(0.72, 0.6, 0.45), 1.0, 0.85)
	var steel_cols := [Color(0.55, 0.18, 0.12), Color(0.15, 0.3, 0.5), Color(0.2, 0.42, 0.28), Color(0.62, 0.5, 0.18)]
	for k in by:
		var list: Array = by[k]
		var sz: Vector3 = COVER[k]
		var xs: Array[Transform3D] = []
		for c in list:
			var b := Basis(Vector3.UP, float(c.yaw))
			var at := Vector3(c.p.x, float(c.h), c.p.y)
			match k:
				"crates":
					for o in [Vector3(-0.7, 0.65, 0), Vector3(0.7, 0.65, 0), Vector3(-0.7, 1.95, 0)]:
						xs.append(Transform3D(Basis.from_scale(Vector3(1.35, 1.3, 1.35)), at + o))
				"wreck", "rock":
					xs.append(Transform3D(b, at))
				_:
					xs.append(Transform3D(b * Basis.from_scale(sz), at + Vector3(0, sz.y * 0.5, 0)))
		match k:
			"wreck":
				var m: Mesh = Flora.glb_mesh("res://models/city/wreck.glb", 1.45)
				if m:
					_multi(m, xs, null, 450.0)
			"rock":
				var m2: Mesh = Flora.glb_mesh("res://models/foliage/boulder.glb", 1.6)
				if m2:
					_multi(m2, xs, null, 500.0)
			"container":
				# a shipping container in one of four liveries, ribbed steel
				for ci in 4:
					var part: Array[Transform3D] = []
					for i in xs.size():
						if i % 4 == ci:
							part.append(xs[i])
					if not part.is_empty():
						_multi(_unit_box(), part, Materials.pbr("metal_plate", steel_cols[ci], 0.8, 0.5, 0.6), 600.0)
			"crates":
				_multi(_unit_box(), xs, wood, 300.0)
			"dumpster":
				_multi(_unit_box(), xs, Materials.pbr("metal_plate", Color(0.18, 0.32, 0.22), 0.8, 0.6, 0.5), 300.0)
			"sandbags":
				var sm := StandardMaterial3D.new()
				sm.albedo_color = Color(0.6, 0.53, 0.38)
				sm.roughness = 1.0
				var cap := CapsuleMesh.new()
				cap.radius = 0.5
				cap.height = 1.0
				var bags: Array[Transform3D] = []
				for c in list:
					var b2 := Basis(Vector3.UP, float(c.yaw))
					for row in 3:
						for k2 in 5:
							var off := Vector3(-1.2 + k2 * 0.6 + (0.3 if row % 2 == 1 else 0.0), 0.18 + row * 0.34, 0)
							bags.append(Transform3D(b2 * Basis(Vector3(0, 0, 1), PI * 0.5) * Basis.from_scale(Vector3(0.36, 0.62, 0.5)), Vector3(c.p.x, float(c.h), c.p.y) + b2 * off))
				_multi(cap, bags, sm, 300.0)
			_:
				_multi(_unit_box(), xs, concrete, 400.0)

func _scaled(xs: Array[Transform3D], k: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for x in xs:
		out.append(Transform3D(x.basis.scaled(Vector3.ONE * k), x.origin))
	return out

static var _ubox: BoxMesh
static func _unit_box() -> BoxMesh:
	if _ubox == null:
		_ubox = BoxMesh.new()
		_ubox.size = Vector3.ONE
	return _ubox
