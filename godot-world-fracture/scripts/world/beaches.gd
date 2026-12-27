extends RefCounted
## The lands' beaches (owner, Dec 3: "how do the beaches look" → fix them; "think aruba Miami beach California Jamaica and
## all the best beaches in the world"). The maps mark beach cover, but the ground met the sea as a steep green bank with
## pines down to the water. Here, for region_3d.gd:
##   shape(r)   right after the heights load: every natural low coast on the sea or a lake is eased into a beach profile —
##              a gentle rise inland (about 1 in 16 over SHORE_M) and a shallow sandy shelf out to sea (about 1 in 14 over
##              SHELF_M), so the water turns from clear turquoise over the sand to deep blue and you walk straight in.
##              Higher ground at the water (to BLUFF_MAX) gets a strip of beach cut at its foot under a sandstone bluff;
##              mountain walls, cities, paving, roads, buildings and rivers are left as they are;
##              no shelf is raised off a city's waterfront (the harbours keep their depth for the boats).
##              It also bakes the SAND MASK (shore_tex: 1 sand … 0 none) the ground shader paints from and the props read.
##   dress(r)   after the trees: what makes it a beach — leaning palms and (Aruba) wind-bent divi-divi trees at the back of
##              the sand, Miami's pastel lifeguard towers along the water, striped umbrellas with loungers round them,
##              thatched palapas, bleached driftwood, and dark rocks where the sand runs out against a headland. The
##              cold lands get the driftwood and rocks only; Ember's sand is black.
## Per land: KIND (warm / temperate / cold / black / none) and SAND colours.

const Flora := preload("res://scripts/region_flora.gd")
const SHORE_M := 38.0      # how far inland the beach profile reaches
const SHELF_M := 42.0      # how far out the sandy shelf reaches
const SAND_M := 30.0       # how far inland the sand itself runs (the rest of the profile greens back in)
const CLIFF_H := 7.0
const BLUFF_MAX := 28.0    # higher than this at the water is a mountain wall: no beach is cut under it
const CUT_M := 24.0
const PORT_M := 240.0
const DEEP_KEEP := 6.0
const EDGE_DEEP := 9.0     # the sea's depth at the map's edge where a low coast was turned into shelf     # sea bed deeper than this under the water is not raised into the shelf      # round a harbour nothing is reshaped
const PORT_WORDS := ["port", "dock", "marina", "pier", "ferry", "harbor", "harbour", "wharf", "quay", "yacht"]        # how far into a bluff the beach at its foot is cut
const EDGE_M := 34.0       # a low coast at the map's edge: this much of it (on average) goes under as the shelf       # land higher than this over the water at the coast stays a cliff / headland
const RISE := 0.062        # metres up per metre inland
const BERM := 0.35         # the step up the beach a few metres above the waterline
const FALL := 0.072        # metres down per metre out

## warm: palms, divi-divi, towers, umbrellas, palapas · temperate: towers, a few palms, driftwood · cold: driftwood, rocks
const KIND := { "azure-isles": "warm", "nexus": "warm", "neon-city": "warm", "solara": "warm", "goldenreach": "warm",
	"shattered-reefs": "warm", "riverdale": "temperate", "veridan": "temperate", "eldergrove": "temperate",
	"old-harrow": "temperate", "crystal-badlands": "temperate", "horizon-gate": "warm", "wastelands": "warm",
	"frostveil": "cold", "frostspire": "cold", "aurora-gate": "cold", "skyhaven": "temperate", "storm": "cold",
	"ember": "black", "swamps": "none", "thalassia": "none" }
## dry sand (the shader darkens it at the waterline): white powder sand on every beach (owner, Dec 25: "beach sand should
## be white sand") — a hair warmer in the desert lands, a hair cooler in the cold ones; Ember's volcanic beaches stay black
const SAND := { "solara": Color(0.96, 0.9, 0.79), "wastelands": Color(0.95, 0.89, 0.78), "horizon-gate": Color(0.96, 0.9, 0.79),
	"goldenreach": Color(0.97, 0.91, 0.8), "ember": Color(0.16, 0.15, 0.15),
	"frostveil": Color(0.92, 0.92, 0.91), "frostspire": Color(0.92, 0.92, 0.91), "aurora-gate": Color(0.92, 0.92, 0.91) }
const SAND_DEFAULT := Color(0.97, 0.92, 0.82)
## the shallows' colour over the sand (the water shader's shallow_col): turquoise in the warm seas
## the owner's looks per land (Dec 3 15:08: "make neon city like South beach Miami with a touch of the Caribbeans and
## nexus like GTA V California Jamaica Dominican Republic"): towers closer, umbrella rows bigger, more palms, palapas,
## the shallows' colour, and at night neon on the towers (Ocean Drive)
const THEME := {
	"neon-city": { "red_towers": true, "boats": 5, "tower_gap": 85.0, "umbrellas": [6, 10], "palms": 0.3, "palapa": 0.0, "shallow": Color(0.1, 0.66, 0.68), "neon": true },
	"nexus": { "boats": 4, "harbour": true, "tower_gap": 110.0, "umbrellas": [4, 7], "palms": 0.28, "palapa": 0.03, "shallow": Color(0.12, 0.6, 0.62), "neon": false },
	"azure-isles": { "sand": 40.0, "palapa": 0.02, "boulders": true, "boats": 4 },
	"shattered-reefs": { "sand": 36.0, "boulders": true, "boats": 2 },
}
static func theme(id: String) -> Dictionary:
	return THEME.get(id, {})
## the shallows over the sand for a land (the water shader's shallow_col); at night a moonlit teal
static func shallow(id: String, night: bool) -> Color:
	var c: Color = theme(id).get("shallow", SHALLOW.get(kind(id), SHALLOW.temperate))
	return c.darkened(0.62) if night else c
const SHALLOW := { "warm": Color(0.12, 0.62, 0.64), "temperate": Color(0.12, 0.44, 0.48), "black": Color(0.08, 0.26, 0.3) }

static func kind(id: String) -> String:
	return String(KIND.get(id, "temperate"))

static func sand_colour(id: String) -> Color:
	return SAND.get(id, SAND_DEFAULT)

## the covers a beach may be shaped into (wild ground) and the water a beach faces (sea or a lake, not a river)
const LAND_OK := ["beach", "meadow", "grass", "forest", "denseForest", "scrub", "dirt", "desert", "dunes", "wash", "sandstone"]
const WATER_OK := ["deep", "sea", "shallow", "lake", "reef", "beach"]

## two-pass chamfer distance (metres) from the cells where `src` is 1, over an n×n grid of `cell` metres
static func _dist(src: PackedByteArray, n: int, cell: float) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(n * n)
	var big := 1e9
	for k in n * n:
		d[k] = 0.0 if src[k] == 1 else big
	var a := cell
	var b := cell * 1.41421
	for j in n:
		for i in n:
			var k := j * n + i
			var v := d[k]
			if v == 0.0:
				continue
			if i > 0: v = minf(v, d[k - 1] + a)
			if j > 0:
				v = minf(v, d[k - n] + a)
				if i > 0: v = minf(v, d[k - n - 1] + b)
				if i < n - 1: v = minf(v, d[k - n + 1] + b)
			d[k] = v
	for j in range(n - 1, -1, -1):
		for i in range(n - 1, -1, -1):
			var k := j * n + i
			var v := d[k]
			if v == 0.0:
				continue
			if i < n - 1: v = minf(v, d[k + 1] + a)
			if j < n - 1:
				v = minf(v, d[k + n] + a)
				if i < n - 1: v = minf(v, d[k + n + 1] + b)
				if i > 0: v = minf(v, d[k + n - 1] + b)
			d[k] = v
	return d

## shape the coast and bake the sand mask (sets r.shore, r.shore_n, r.shore_tex). Returns the number of cells reshaped.
static func shape(r: Node) -> int:
	var id: String = r.map_id
	var n: int = r._hn
	r.shore = PackedFloat32Array()
	r.shore_n = 0
	r.shore_tex = null
	if kind(id) == "none" or n < 16:
		return 0
	var img: Image = Data.image("maps/%s.data.pngb" % id)
	if img == null:
		return 0
	img = img.duplicate()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_width()
	var bytes := img.get_data()
	var covers: Array = Data.styles.get("covers", [])
	var land_ok := {}
	for c in LAND_OK:
		if covers.find(c) >= 0:
			land_ok[covers.find(c)] = true
	var water_ok := {}
	for c in WATER_OK:
		if covers.find(c) >= 0:
			water_ok[covers.find(c)] = true
	var beach_i := covers.find("beach")
	var river_i := covers.find("river")
	var span: float = r._span
	var water: float = r._water
	var cell := span / (n - 1)
	var clear: PackedByteArray = r._clearings()
	var clear_n := int(sqrt(float(clear.size())))
	var orig: PackedFloat32Array = r._heights
	var hts := orig.duplicate()         # the heights being worked (the map edge's band is cut into first)
	var wet := PackedByteArray()        # water a beach may face
	var dry := PackedByteArray()        # any land
	var nat := PackedByteArray()        # wild land (a shelf may be raised off it)
	var cv := PackedByteArray()
	wet.resize(n * n)
	dry.resize(n * n)
	nat.resize(n * n)
	cv.resize(n * n)
	var keep := PackedByteArray()       # roads, buildings, places: their ground is not touched
	keep.resize(n * n)
	# the harbours (a seaport, docks, a marina, a pier, a ferry): their water keeps its depth for the boats and the subs
	# that start there (Skyways' watercraft dive from the Nexus seaport), and their shore stays as built
	var ports: Array[Vector2] = []
	for poi in (r.m.get("pois", []) as Array):
		var tag := "%s %s" % [String(poi.get("cat", "")), String(poi.get("id", ""))]
		tag = tag.to_lower().replace("airport", "")
		for word in PORT_WORDS:
			if tag.to_lower().contains(word):
				ports.append(r._loc(float(poi.x), float(poi.z)))
				break
	for j in n:
		for i in n:
			var k := j * n + i
			var px := clampi(int(float(i) / (n - 1) * w), 0, w - 1)
			var pz := clampi(int(float(j) / (n - 1) * w), 0, w - 1)
			var c := bytes[(pz * w + px) * 3]
			cv[k] = c
			var lx := (float(i) / (n - 1) - 0.5) * span
			var lz := (float(j) / (n - 1) - 0.5) * span
			var ci := clampi(int((lx / span + 0.5) * clear_n), 0, clear_n - 1)
			var cj := clampi(int((lz / span + 0.5) * clear_n), 0, clear_n - 1)
			keep[k] = clear[cj * clear_n + ci]
			for pt in ports:
				if pt.distance_to(Vector2(lx, lz)) < PORT_M:
					keep[k] = 1
					break
			# past the map's square is open sea (the skirt sinks 18 m under the water): a wild coast running into the edge
			# was a straight green wall there. One continuous profile cuts it: EDGE_DEEP under the water at the edge, up
			# through the waterline a cove-ragged edge_m in, then a beach's rise inland — min'd with the ground, so it
			# only ever lowers, faded out over high ground (a mountain at the edge stays) and further inland
			var db := float(mini(mini(i, j), mini(n - 1 - i, n - 1 - j))) * cell
			var along := float(j if mini(i, n - 1 - i) < mini(j, n - 1 - j) else i) * cell
			var edge_m := EDGE_M * (1.0 + 0.4 * sin(along * 0.011 + 0.7) + 0.25 * sin(along * 0.037 + 2.1))
			if land_ok.has(c) and keep[k] == 0 and hts[k] > water - EDGE_DEEP and db < edge_m + SHORE_M:
				var f := water - 0.1 - (1.0 - db / edge_m) * EDGE_DEEP if db < edge_m else water - 0.1 + (db - edge_m) * RISE
				var wgt := (1.0 - smoothstep(BLUFF_MAX - 6.0, BLUFF_MAX + 6.0, hts[k] - water)) * (1.0 - smoothstep(edge_m + SHORE_M * 0.6, edge_m + SHORE_M, db))
				hts[k] = lerpf(hts[k], minf(hts[k], f), wgt)
			if hts[k] < water:
				wet[k] = 0 if c == river_i else 1      # a river's banks stay banks
			else:
				dry[k] = 1
				nat[k] = 1 if land_ok.has(c) and keep[k] == 0 else 0
	var to_water := _dist(wet, n, cell)
	var to_land := _dist(dry, n, cell)
	var to_nat := _dist(nat, n, cell)
	# a land's theme may ask for a broad beach (South Beach is 100 m of sand in front of Ocean Drive)
	var th := theme(id)
	var cut_m := float(th.get("cut", CUT_M))
	var sand_m := float(th.get("sand", SAND_M))
	var shore_m := maxf(SHORE_M, sand_m * 1.25)
	var mask := PackedFloat32Array()
	mask.resize(n * n)
	var bluff := PackedFloat32Array()
	bluff.resize(n * n)
	var changed := 0
	var out := hts.duplicate()
	for k in n * n:
		var h := hts[k]
		if dry[k] == 1:
			var d := to_water[k]
			if not land_ok.has(int(cv[k])):
				continue
			bluff[k] = 1.0 - smoothstep(50.0, 75.0, d)     # the coast's steep faces read as sandstone bluffs
			if d > shore_m:
				continue
			var s := 1.0 - smoothstep(sand_m * 0.6, sand_m, d)
			var reach := shore_m
			if h > water + CLIFF_H + d * RISE:
				# high ground at the water: a strip of beach cut at the foot of a bluff (California, Negril's cliffs);
				# a mountain wall stays a wall
				if h > water + BLUFF_MAX or d > cut_m:
					continue
				reach = cut_m
				s = 1.0 - smoothstep(cut_m * 0.45, cut_m * 0.7, d)
			if cv[k] == beach_i:
				s = maxf(s, 0.85)
			if keep[k] == 1:
				# a road or a building's ground is not lowered: sand only where it already sits near the water
				mask[k] = s if h < water + 2.5 else 0.0
				continue
			mask[k] = s
			# a berm (the owner's shoreline notes, Dec 5): the beach steps up ~0.35 m a few metres above the tide line, so
			# it reads as shaped by the waves, not a flat plane into the sea
			var target := water + 0.08 + d * RISE + BERM * smoothstep(4.0, 10.0, d)
			var nh := lerpf(minf(h, target), h, smoothstep(reach * 0.62, reach, d))
			if absf(nh - h) > 0.01:
				out[k] = nh
				changed += 1
		else:
			var dl := to_land[k]
			if dl > SHELF_M + cell:
				mask[k] = 1.0 if dl < SHELF_M * 2.0 else 0.0
				continue
			mask[k] = 1.0
			# only off wild land: a city's waterfront keeps its depth (the harbours, the boats' lanes)
			if to_nat[k] > dl + cell * 1.6:
				mask[k] = 0.0
				continue
			if keep[k] == 1:
				continue
			# (Dec 6, the owner's cove picture: the water is see-through now, so the shelf must be a clean slope — the
			# map's lumps showed as white sandbars and its pits as dark holes all over the shallows. Near the beach the
			# floor IS the slope, both ways; further out it only fills up toward it, and deep water stays deep)
			var target := water - 0.1 - dl * FALL
			var near := 1.0 - smoothstep(SHELF_M * 0.45, SHELF_M * 0.75, dl)
			if h < water - DEEP_KEEP and near <= 0.0:
				continue        # deep water stays deep (a drop-off, a channel: the subs dive there)
			var nh := lerpf(maxf(h, target), h, smoothstep(SHELF_M * 0.6, SHELF_M, dl))
			nh = lerpf(nh, target, near)
			nh = minf(nh, water - 0.06)       # the shelf never comes out of the water: the coastline stays where it was
			if absf(nh - h) > 0.01:
				out[k] = nh
				changed += 1
	# smooth what was reshaped (twice, 3×3), so the new waterline follows a curve, not the grid's stair-steps; the cells
	# left alone (roads, buildings, cliffs, the deep) hold their heights and anchor it
	var moved := PackedByteArray()
	moved.resize(n * n)
	for k in n * n:
		moved[k] = 1 if absf(out[k] - orig[k]) > 0.01 else 0
	for it in 2:
		var src := out.duplicate()
		for j in range(1, n - 1):
			for i in range(1, n - 1):
				var k := j * n + i
				if moved[k] == 0:
					continue
				var sum := 0.0
				for dj in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						sum += src[k + dj * n + di] * (4.0 if di == 0 and dj == 0 else (2.0 if di == 0 or dj == 0 else 1.0))
				out[k] = sum / 16.0
	# no sand up a steep face (a cut bluff's slope stays the bluff's: sandstone, not a sand wall)
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var k := j * n + i
			if mask[k] <= 0.0 or out[k] < water:
				continue
			var sl := maxf(absf(out[k + 1] - out[k - 1]), absf(out[k + n] - out[k - n])) / (2.0 * cell)
			mask[k] *= 1.0 - smoothstep(0.2, 0.38, sl)
	# soften the mask once (its edges are the grid's)
	var soft := mask.duplicate()
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var k := j * n + i
			soft[k] = (mask[k] * 4.0 + mask[k - 1] + mask[k + 1] + mask[k - n] + mask[k + n]) / 8.0
	r._heights = out
	r.shore = soft
	r.shore_n = n
	r.shore_dist = to_water        # metres from each height cell to the beach's water (the promenade follows a line of it)
	# B: how much the ground was reshaped here (the baked erosion normals, made from the old heights, fade out there)
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for j in n:
		for i in n:
			im.set_pixel(i, j, Color(soft[j * n + i], bluff[j * n + i], clampf(absf(out[j * n + i] - orig[j * n + i]) * 2.0, 0.0, 1.0)))
	r.shore_tex = ImageTexture.create_from_image(im)
	return changed

## the sand at a local point (0 none … 1 beach), bilinear on the mask
static func sand_at(r: Node, lx: float, lz: float) -> float:
	var n: int = r.shore_n
	if n < 2:
		return 0.0
	var span: float = r._span
	var fx := clampf((lx / span + 0.5) * (n - 1), 0.0, n - 1.001)
	var fz := clampf((lz / span + 0.5) * (n - 1), 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var m: PackedFloat32Array = r.shore
	return lerpf(lerpf(m[j * n + i], m[j * n + i + 1], tx), lerpf(m[(j + 1) * n + i], m[(j + 1) * n + i + 1], tx), tz)

# ------------------------------------------------------------------ the dressing

static func _mat(rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	return m

static func _paint(mesh: Mesh, col: Color) -> Mesh:
	# append_from keeps the source's (missing) colours: recolour the whole surface after
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	var arr := st.commit_to_arrays()
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(col)
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out

## build a mesh from parts, each [Mesh, Transform3D, Color]
static func _assemble(parts: Array) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		st.append_from(_paint(p[0], p[2]) if p[2] != null else p[0], 0, p[1])
	st.generate_normals()
	return st.commit()

static func _cyl_m(top: float, bottom: float, h: float, seg := 8) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 0
	return c

static func _box_m(s: Vector3) -> Mesh:
	var b := BoxMesh.new()
	b.size = s
	return b

## Miami's lifeguard tower: a pastel hut with a striped roof on four legs, a ramp down to the sand, a flag pole.
## Origin at the sand under the hut's centre; it faces +z (the sea).
static func tower_mesh(col: Color, trim: Color) -> Mesh:
	var parts: Array = []
	var wood := Color(0.62, 0.55, 0.46)
	for x in [-1.1, 1.1]:
		for z in [-1.0, 1.0]:
			parts.append([_cyl_m(0.09, 0.11, 2.2), Transform3D(Basis(), Vector3(x, 1.1, z)), wood])
	parts.append([_box_m(Vector3(3.2, 0.14, 2.8)), Transform3D(Basis(), Vector3(0, 2.25, 0)), wood])            # deck
	parts.append([_box_m(Vector3(2.4, 1.6, 2.0)), Transform3D(Basis(), Vector3(0, 3.1, -0.2)), col])            # the hut
	parts.append([_box_m(Vector3(1.6, 0.55, 0.06)), Transform3D(Basis(), Vector3(0, 3.4, 0.82)), Color(0.3, 0.42, 0.48)])   # window
	parts.append([_box_m(Vector3(2.5, 0.12, 0.08)), Transform3D(Basis(), Vector3(0, 2.4, 0.8)), trim])          # trim
	var roof := Basis(Vector3.RIGHT, -0.22)
	parts.append([_box_m(Vector3(2.9, 0.12, 2.6)), Transform3D(roof, Vector3(0, 4.05, -0.15)), trim])
	parts.append([_box_m(Vector3(2.92, 0.06, 0.5)), Transform3D(roof, Vector3(0, 4.12, 0.6)), Color(0.96, 0.95, 0.9)])
	parts.append([_box_m(Vector3(3.0, 0.08, 0.08)), Transform3D(Basis(), Vector3(0, 2.95, 1.35)), Color(0.95, 0.95, 0.92)])  # rail
	parts.append([_box_m(Vector3(0.9, 0.07, 3.4)), Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0, 1.1, 2.6)), wood])  # ramp
	parts.append([_cyl_m(0.03, 0.03, 2.2, 5), Transform3D(Basis(), Vector3(1.3, 5.0, -0.8)), Color(0.8, 0.8, 0.8)])
	parts.append([_box_m(Vector3(0.05, 0.45, 0.7)), Transform3D(Basis(), Vector3(1.3, 5.8, -0.45)), Color(0.9, 0.2, 0.15)])  # flag
	return _assemble(parts)

## the neon on a South Beach tower: thin tubes along the roof's front edge and round the deck (same origin as tower_mesh)
static func neon_mesh() -> Mesh:
	var parts: Array = []
	var w := Color.WHITE
	parts.append([_box_m(Vector3(2.8, 0.06, 0.06)), Transform3D(Basis(), Vector3(0, 3.92, 0.92)), w])
	parts.append([_box_m(Vector3(3.2, 0.05, 0.05)), Transform3D(Basis(), Vector3(0, 2.36, 1.42)), w])
	for x in [-1.6, 1.6]:
		parts.append([_box_m(Vector3(0.05, 0.05, 2.8)), Transform3D(Basis(), Vector3(x, 2.36, 0)), w])
	parts.append([_box_m(Vector3(0.05, 1.6, 0.05)), Transform3D(Basis(), Vector3(-1.22, 3.1, 0.82)), w])
	parts.append([_box_m(Vector3(0.05, 1.6, 0.05)), Transform3D(Basis(), Vector3(1.22, 3.1, 0.82)), w])
	return _assemble(parts)

## a beach umbrella: a pole and an eight-sided canopy in alternating stripes, tilted a little
static func umbrella_mesh(a: Color, b: Color) -> Mesh:
	# the canopy: a shallow cone in the main colour, a band of the second round its rim and a cap on top (the striped
	# fan of triangles before rendered unreliably — Dec 5, poles without tops on Ocean Drive)
	return _assemble([
		[_cyl_m(0.06, 1.35, 0.5, 10), Transform3D(Basis(), Vector3(0, 2.2, 0)), a],
		[_cyl_m(1.36, 1.38, 0.12, 10), Transform3D(Basis(), Vector3(0, 1.98, 0)), b],
		[_cyl_m(0.04, 0.12, 0.14, 6), Transform3D(Basis(), Vector3(0, 2.5, 0)), b],
		[_cyl_m(0.025, 0.03, 2.5, 5), Transform3D(Basis(), Vector3(0, 1.25, 0)), Color(0.92, 0.92, 0.9)]])

## a sun lounger: a white frame, a padded seat raised at the back
static func lounger_mesh(pad: Color) -> Mesh:
	var white := Color(0.94, 0.94, 0.92)
	var parts: Array = []
	for x in [-0.28, 0.28]:
		for z in [-0.8, 0.75]:
			parts.append([_box_m(Vector3(0.05, 0.3, 0.05)), Transform3D(Basis(), Vector3(x, 0.15, z)), white])
	parts.append([_box_m(Vector3(0.66, 0.06, 1.3)), Transform3D(Basis(), Vector3(0, 0.33, 0.3)), white])
	parts.append([_box_m(Vector3(0.6, 0.07, 1.25)), Transform3D(Basis(), Vector3(0, 0.39, 0.3)), pad])
	parts.append([_box_m(Vector3(0.6, 0.07, 0.75)), Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 0.62, -0.55)), pad])
	return _assemble(parts)

## a palapa: a palm-thatch cone on a timber post, a ring of thatch hanging off its rim
static func palapa_mesh() -> Mesh:
	var thatch := Color(0.62, 0.5, 0.3)
	var parts: Array = []
	parts.append([_cyl_m(0.12, 0.15, 2.7, 7), Transform3D(Basis(), Vector3(0, 1.35, 0)), Color(0.45, 0.33, 0.22)])
	parts.append([_cyl_m(0.05, 2.3, 1.3, 12), Transform3D(Basis(), Vector3(0, 3.1, 0)), thatch])
	parts.append([_cyl_m(2.3, 2.4, 0.35, 12), Transform3D(Basis(), Vector3(0, 2.3, 0)), thatch.darkened(0.15)])
	return _assemble(parts)

## Aruba's divi-divi: a short trunk bent hard with the trade wind, the crown a flat sheet streaming off downwind
static func divi_mesh() -> Mesh:
	var bark := Color(0.38, 0.3, 0.24)
	var leaf := Color(0.3, 0.42, 0.18)
	var parts: Array = []
	var p := Vector3.ZERO
	var dir := Vector3.UP
	for i in 5:
		dir = (dir + Vector3(0.38, -0.04, 0)).normalized()
		var len := 0.75
		var mid := p + dir * len * 0.5
		var b := Basis(Quaternion(Vector3.UP, dir))
		parts.append([_cyl_m(0.16 - i * 0.022, 0.2 - i * 0.022, len, 6), Transform3D(b, mid), bark])
		p += dir * len
	# the crown: a mass of small leaf clumps streaming off the bent top downwind, thick at the trunk and thinning out
	# (Dec 6: the four big flat lumps read as mushrooms from the air)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 14:
		var along := r.randf_range(-0.4, 2.6)
		var c := p + Vector3(along, 0.25 - along * 0.12 + r.randf_range(-0.2, 0.25), r.randf_range(-0.9, 0.9) * (1.0 - along * 0.2))
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 7
		sp.rings = 4
		var rad := r.randf_range(0.45, 0.8) * (1.0 - along * 0.15)
		parts.append([sp, Transform3D(Basis().scaled(Vector3(rad * 1.2, rad * 0.62, rad)), c), leaf.darkened(r.randf_range(0.0, 0.25)).lerp(Color(0.4, 0.5, 0.2), r.randf() * 0.25)])
	return _assemble(parts)

static func driftwood_mesh() -> Mesh:
	var bleached := Color(0.72, 0.67, 0.6)
	var parts: Array = []
	parts.append([_cyl_m(0.14, 0.2, 3.2, 6), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.16, 0)), bleached])
	parts.append([_cyl_m(0.05, 0.09, 1.1, 5), Transform3D(Basis(Vector3.BACK, 0.9) * Basis(Vector3.RIGHT, 0.4), Vector3(0.9, 0.4, 0.2)), bleached.darkened(0.1)])
	parts.append([_cyl_m(0.04, 0.08, 0.9, 5), Transform3D(Basis(Vector3.BACK, -1.1), Vector3(-1.2, 0.3, -0.1)), bleached])
	return _assemble(parts)

## the beach's things, placed along the sand. Returns counts by kind (for the test and the look-dev tool).
static func dress(r: Node) -> Dictionary:
	var counts := { "palm": 0, "divi": 0, "tower": 0, "umbrella": 0, "lounger": 0, "palapa": 0, "driftwood": 0, "rock": 0, "boulder": 0, "boat": 0, "crane": 0 }
	var id: String = r.map_id
	var k := kind(id)
	if k == "none" or int(r.shore_n) < 2:
		return counts
	var span: float = r._span
	var water: float = r._water
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + ":beach")
	var clear: PackedByteArray = r._clearings()
	# candidate sand points: a jittered 4 m grid over the sand above the waterline, with the way to the sea
	var pts: Array = []
	var step := 4.0
	var cnt := int(span / step)
	for j in cnt:
		for i in cnt:
			var x := -span * 0.5 + (i + rng.randf()) * step
			var z := -span * 0.5 + (j + rng.randf()) * step
			var s := sand_at(r, x, z)
			if s < 0.55:
				continue
			var y: float = r._h(x, z)
			if y < water + 0.25 or y > water + 3.2:
				continue
			if clear[r._cell(x, z)] == 1:
				continue
			# the sea's way: down the slope
			var gx: float = r._h(x + 2.0, z) - r._h(x - 2.0, z)
			var gz: float = r._h(x, z + 2.0) - r._h(x, z - 2.0)
			var g := Vector2(-gx, -gz)
			if g.length() < 0.02:
				continue
			pts.append({ "p": Vector2(x, z), "y": y, "up": y - water, "sea": g.normalized() })
	if pts.is_empty():
		return counts
	pts.shuffle()
	var palm_xf: Array[Transform3D] = []
	var divi_xf: Array[Transform3D] = []
	var palapa_xf: Array[Transform3D] = []
	var drift_xf: Array[Transform3D] = []
	var towers: Array = []      # [xf, colour index]
	var umbrellas: Array = []   # [xf, colour index]
	var loungers: Array = []    # [xf, colour index]
	var warm := k == "warm"
	var th := theme(id)
	var tower_gap := float(th.get("tower_gap", 130.0))
	var umb_n: Array = th.get("umbrellas", [3, 6])
	var palm_p := float(th.get("palms", 0.2))
	var palapa_p := float(th.get("palapa", 0.015))
	var placed_towers: Array[Vector2] = []
	var cap := 900
	for e in pts:
		var p: Vector2 = e.p
		var up: float = e.up
		var sea: Vector2 = e.sea
		var yaw := atan2(sea.x, sea.y)       # +z faces the sea
		var roll := rng.randf()
		# lifeguard towers: along the water's edge, one every tower_gap metres
		if k in ["warm", "temperate"] and up > 0.45 and up < 1.2 and towers.size() < 40:
			var ok := true
			for t in placed_towers:
				if t.distance_to(p) < tower_gap:
					ok = false
					break
			if ok and r._space_claim(p.x, p.y, 3.2):
				placed_towers.append(p)
				towers.append([Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, e.y - 0.05, p.y)), towers.size() % 4])
				# a cluster of umbrellas and loungers round each tower in the warm lands
				if warm or roll < 0.5:
					var n := int(umb_n[0]) + rng.randi() % maxi(1, int(umb_n[1]) - int(umb_n[0]) + 1)
					for u in n:
						var off := Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(-14.0, 4.0)).rotated(-yaw)
						var q := p + off
						if sand_at(r, q.x, q.y) < 0.6:
							continue
						var qy: float = r._h(q.x, q.y)
						if qy < water + 0.4 or not r._space_claim(q.x, q.y, 1.6):
							continue
						var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
						var ci := rng.randi() % 5
						umbrellas.append([Transform3D(tilt, Vector3(q.x, qy - 0.1, q.y)), ci])
						for side in [-0.9, 0.9]:
							var lp := q + Vector2(side, 0.4).rotated(-yaw)
							loungers.append([Transform3D(Basis(Vector3.UP, yaw + PI), Vector3(lp.x, r._h(lp.x, lp.y), lp.y)), ci])
				continue
		# palms (and divi-divi) at the back of the sand
		if (warm or (k == "temperate" and roll < 0.06)) and up > 0.75 and palm_xf.size() + divi_xf.size() < cap and roll < palm_p:
			if not r._space_claim(p.x, p.y, 2.2):
				continue
			var lean := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(0.08, 0.3))   # leaning out over the sand
			# (Dec 6: the isles and the reefs are the owner's palm cove, picture 15 — coconut palms only; the bent divi-divi
			# stays on the dry Aruba-like coasts)
			if warm and id in ["solara", "horizon-gate", "wastelands"] and rng.randf() < 0.3:
				divi_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * 0.6 - 0.3).scaled(Vector3.ONE * rng.randf_range(1.1, 1.6)), Vector3(p.x, e.y - 0.1, p.y)))
			else:
				palm_xf.append(Transform3D(lean.scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), Vector3(p.x, e.y - 0.15, p.y)))
			continue
		if warm and up > 1.0 and roll > 1.0 - palapa_p and palapa_xf.size() < 60:
			if r._space_claim(p.x, p.y, 3.0):
				palapa_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, e.y - 0.1, p.y)))
			continue
		# driftwood near the tide line
		if up < 1.4 and roll > (0.975 if k == "cold" else 0.99) and drift_xf.size() < 300:
			if r._space_claim(p.x, p.y, 1.8):
				drift_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(p.x, e.y - 0.05, p.y)))
	# palms: the city's palm model (the isles' trees), leaning
	if not palm_xf.is_empty():
		const PALM := "res://models/city/palm.glb"
		if ResourceLoader.exists(PALM):
			var sc := (load(PALM) as PackedScene).instantiate()
			Flora.sway_model(sc)     # the beach palms bend and flutter in the wind (owner, Dec 26)
			var mis := sc.find_children("*", "MeshInstance3D", true, false)
			if not mis.is_empty():
				var mesh: Mesh = (mis[0] as MeshInstance3D).mesh
				var bb := mesh.get_aabb()
				var sk := 10.0 / maxf(bb.size.y, 0.01)
				var lift := Vector3(-(bb.position.x + bb.size.x * 0.5), -bb.position.y, -(bb.position.z + bb.size.z * 0.5)) * sk
				var xf: Array[Transform3D] = []
				for t in palm_xf:
					xf.append(Transform3D(t.basis.scaled(Vector3.ONE * sk), t.origin + t.basis * lift))
				r._multimesh(mesh, xf, null, 800.0)
				counts.palm = xf.size()
			sc.free()
	if not divi_xf.is_empty():
		r._multimesh(divi_mesh(), divi_xf, _mat(0.9), 600.0)
		counts.divi = divi_xf.size()
	if not palapa_xf.is_empty():
		r._multimesh(palapa_mesh(), palapa_xf, _mat(0.95), 500.0)
		counts.palapa = palapa_xf.size()
	if not drift_xf.is_empty():
		r._multimesh(driftwood_mesh(), drift_xf, _mat(0.95), 300.0)
		counts.driftwood = drift_xf.size()
	# Miami's pastels: pink, turquoise, lemon, lilac (night lands keep them, under the moon)
	var tower_cols := [[Color(0.98, 0.62, 0.7), Color(0.25, 0.78, 0.8)], [Color(0.4, 0.82, 0.82), Color(0.98, 0.84, 0.3)],
		[Color(0.99, 0.88, 0.42), Color(0.95, 0.45, 0.5)], [Color(0.74, 0.64, 0.92), Color(0.3, 0.7, 0.86)]]
	if bool(th.get("red_towers", false)):
		# the owner's South Beach picture: red lifeguard stands with white trim
		tower_cols = [[Color(0.86, 0.16, 0.12), Color(0.96, 0.96, 0.94)], [Color(0.9, 0.2, 0.14), Color(0.98, 0.84, 0.3)],
			[Color(0.82, 0.14, 0.12), Color(0.96, 0.96, 0.94)], [Color(0.88, 0.18, 0.14), Color(0.25, 0.78, 0.8)]]
	for ci in 4:
		var xf: Array[Transform3D] = []
		for t in towers:
			if t[1] == ci:
				xf.append(t[0])
		if not xf.is_empty():
			r._multimesh(tower_mesh(tower_cols[ci][0], tower_cols[ci][1]), xf, _mat(0.7), 700.0)
	counts.tower = towers.size()
	if bool(th.get("neon", false)) and not towers.is_empty():
		# Ocean Drive at night: a neon line under each tower's roof and round its deck, pink and cyan in turn
		for ni in 2:
			var nxf: Array[Transform3D] = []
			for t in towers:
				if int(t[1]) % 2 == ni:
					nxf.append(t[0])
			if nxf.is_empty():
				continue
			var nm := StandardMaterial3D.new()
			var nc := Color(1.0, 0.3, 0.75) if ni == 0 else Color(0.25, 0.95, 1.0)
			nm.albedo_color = nc
			nm.emission_enabled = true
			nm.emission = nc
			nm.emission_energy_multiplier = 3.0
			nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			r._multimesh(neon_mesh(), nxf, nm, 900.0, false)
	var umb_cols := [[Color(0.95, 0.2, 0.2), Color(0.97, 0.97, 0.95)], [Color(0.1, 0.45, 0.85), Color(0.97, 0.97, 0.95)],
		[Color(0.98, 0.8, 0.15), Color(0.95, 0.4, 0.15)], [Color(0.15, 0.7, 0.6), Color(0.97, 0.97, 0.95)], [Color(0.9, 0.35, 0.6), Color(0.98, 0.85, 0.4)]]
	var pads := [Color(0.95, 0.3, 0.25), Color(0.2, 0.5, 0.85), Color(0.98, 0.82, 0.3), Color(0.2, 0.72, 0.62), Color(0.92, 0.45, 0.65)]
	for ci in 5:
		var uxf: Array[Transform3D] = []
		var lxf: Array[Transform3D] = []
		for u in umbrellas:
			if u[1] == ci:
				uxf.append(u[0])
		for l in loungers:
			if l[1] == ci:
				lxf.append(l[0])
		if not uxf.is_empty():
			var um := _mat(0.8)
			um.cull_mode = BaseMaterial3D.CULL_DISABLED
			r._multimesh(umbrella_mesh(umb_cols[ci][0], umb_cols[ci][1]), uxf, um, 450.0)
		if not lxf.is_empty():
			r._multimesh(lounger_mesh(pads[ci]), lxf, _mat(0.8), 220.0, false)
	counts.umbrella = umbrellas.size()
	counts.lounger = loungers.size()
	counts.rock = _headland_rocks(r, rng)
	if bool(th.get("boulders", false)):
		counts.boulder = _shore_boulders(r, rng)
	if int(th.get("boats", 0)) > 0:
		counts.boat = _boats(r, rng, int(th.boats))
	if bool(th.get("harbour", false)):
		counts.crane = _harbour(r, rng)
	return counts

## the owner's Caribbean picture: smooth dark boulders in clusters along the waterline, some out in the clear shallows
static func _shore_boulders(r: Node, rng: RandomNumberGenerator) -> int:
	const BOULDER := "res://models/foliage/boulder.glb"
	if not ResourceLoader.exists(BOULDER):
		return 0
	var span: float = r._span
	var water: float = r._water
	var xf: Array[Transform3D] = []
	var tries := 0
	while xf.size() < 220 and tries < 9000:
		tries += 1
		var x := (rng.randf() - 0.5) * span * 0.94
		var z := (rng.randf() - 0.5) * span * 0.94
		var y: float = r._h(x, z)
		if y < water - 1.2 or y > water + 0.7 or sand_at(r, x, z) < 0.6:
			continue
		# a cluster of three to seven, the big ones in the middle
		var n := 3 + rng.randi() % 5
		for k in n:
			var o := Vector2(x, z) + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)) * (0.4 + float(k) / n)
			var oy: float = r._h(o.x, o.y)
			var sc := rng.randf_range(0.5, 1.9) * (1.3 if k == 0 else 1.0)
			if not r._space_claim(o.x, o.y, sc * 0.9):
				continue
			xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)).scaled(Vector3(sc, sc * rng.randf_range(0.55, 0.85), sc)), Vector3(o.x, oy - sc * 0.3, o.y)))
	if xf.is_empty():
		return 0
	var mesh: Mesh = preload("res://scripts/region_flora.gd").glb_mesh(BOULDER, 2.0)
	if mesh == null:
		return 0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.2, 0.21)       # dark, wet-smooth basalt
	m.roughness = 0.45
	r._multimesh(mesh, xf, m, 600.0)
	return xf.size()

## boats at anchor off the beaches (the owner's pictures: a speedboat in the shallows, yachts offshore) — the fleet's own
## models, never built here
static func _boats(r: Node, rng: RandomNumberGenerator, n: int) -> int:
	var models := ["res://models/fleet/craft/corsair-speedboat.glb", "res://models/fleet/craft/leviathan-yacht.glb", "res://models/fleet/craft/aurora-superyacht.glb"]
	var span: float = r._span
	var water: float = r._water
	var placed := 0
	var tries := 0
	while placed < n and tries < 4000:
		tries += 1
		var x := (rng.randf() - 0.5) * span * 0.9
		var z := (rng.randf() - 0.5) * span * 0.9
		var y: float = r._h(x, z)
		# over the shelf, 25–120 m off a beach, in water deep enough to float
		if y > water - 1.6 or sand_at(r, x, z) < 0.5:
			continue
		var near := false
		for d in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 30), Vector2(0, -30)]:
			if r._h(x + d.x, z + d.y) > water + 0.3:
				near = true
		if not near or not r._space_claim(x, z, 12.0):
			continue
		var path: String = models[0] if placed % 3 != 2 else models[1 + placed % 2]
		if not ResourceLoader.exists(path):
			continue
		var node := (load(path) as PackedScene).instantiate() as Node3D
		var aabb := _aabb_of(node)
		var length := 9.0 if placed % 3 != 2 else 40.0
		var k := length / maxf(maxf(aabb.size.x, aabb.size.z), 0.01)
		node.scale = Vector3.ONE * k
		node.rotation.y = rng.randf() * TAU
		node.position = Vector3(x, water - aabb.position.y * k - aabb.size.y * k * 0.18, z)
		node.name = "AnchoredBoat"
		r._world.add_child(node)
		placed += 1
	return placed

static func _aabb_of(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b := m.transform * m.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

## the owner's Long Beach picture: the harbour's container cranes and stacks in the haze, by the seaport
static func _harbour(r: Node, rng: RandomNumberGenerator) -> int:
	var at := Vector2.INF
	for poi in (r.m.get("pois", []) as Array):
		if String(poi.get("id", "")).begins_with("seaport"):
			at = r._loc(float(poi.x), float(poi.z))
	if at == Vector2.INF:
		return 0
	var water: float = r._water
	# the quay: the seaport's shoreline, the sea's way from it
	var best := Vector2.ZERO
	for a in 16:
		var d := Vector2.from_angle(TAU * a / 16.0)
		if r._h(at.x + d.x * 40.0, at.y + d.y * 40.0) < water - 1.0:
			best += d
	if best.length() < 0.1:
		return 0
	var sea := best.normalized()
	var along := Vector2(-sea.y, sea.x)
	var crane := crane_mesh()
	var cxf: Array[Transform3D] = []
	var stacks: Array[Transform3D] = []
	var cols := [Color(0.75, 0.25, 0.2), Color(0.2, 0.45, 0.7), Color(0.85, 0.65, 0.2), Color(0.3, 0.55, 0.35), Color(0.7, 0.7, 0.72)]
	var stack_cols: Array = []
	for i in 4:
		var p := at + along * (float(i) - 1.5) * 34.0 + sea * 6.0
		var y: float = maxf(r._h(p.x, p.y), water + 0.5)
		cxf.append(Transform3D(Basis(Vector3.UP, atan2(sea.x, sea.y)), Vector3(p.x, y, p.y)))
	# the container yard behind the quay
	for row in 6:
		for col in 10:
			var p := at + along * (float(col) - 4.5) * 13.0 - sea * (22.0 + row * 4.0)
			if r._h(p.x, p.y) < water + 0.3 or rng.randf() < 0.15:
				continue
			var h := 1 + rng.randi() % 3
			for lv in h:
				stacks.append(Transform3D(Basis(Vector3.UP, atan2(along.x, along.y)), Vector3(p.x, r._h(p.x, p.y) + 1.3 + lv * 2.6, p.y)))
				stack_cols.append(cols[rng.randi() % cols.size()])
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.82, 0.3, 0.18)      # the harbour's red-orange cranes
	cm.roughness = 0.6
	cm.metallic = 0.3
	r._multimesh(crane, cxf, cm, 2500.0)
	# the containers: one MultiMesh, coloured per instance
	if not stacks.is_empty():
		var box := BoxMesh.new()
		box.size = Vector3(12.0, 2.6, 2.5)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = box
		mm.instance_count = stacks.size()
		for i in stacks.size():
			mm.set_instance_transform(i, stacks[i])
			mm.set_instance_color(i, stack_cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var bm := StandardMaterial3D.new()
		bm.vertex_color_use_as_albedo = true
		bm.roughness = 0.7
		mmi.material_override = bm
		mmi.name = "Containers"
		r._world.add_child(mmi)
	return cxf.size()

## a ship-to-shore container crane: four legs, a portal frame, the boom out over the water (+z), an A-frame on top
static func crane_mesh() -> Mesh:
	var parts: Array = []
	var w := Color.WHITE
	for x in [-9.0, 9.0]:
		for z in [-6.0, 6.0]:
			parts.append([_box_m(Vector3(1.0, 36.0, 1.0)), Transform3D(Basis(), Vector3(x, 18.0, z)), w])
		parts.append([_box_m(Vector3(1.0, 1.2, 13.0)), Transform3D(Basis(), Vector3(x, 12.0, 0)), w])
	parts.append([_box_m(Vector3(19.0, 1.6, 1.4)), Transform3D(Basis(), Vector3(0, 34.0, -6.0)), w])
	parts.append([_box_m(Vector3(19.0, 1.6, 1.4)), Transform3D(Basis(), Vector3(0, 34.0, 6.0)), w])
	parts.append([_box_m(Vector3(3.0, 2.4, 80.0)), Transform3D(Basis(), Vector3(0, 37.0, 14.0)), w])      # the boom
	parts.append([_box_m(Vector3(6.0, 4.0, 6.0)), Transform3D(Basis(), Vector3(0, 33.0, 2.0)), w])        # the cab / trolley
	parts.append([_box_m(Vector3(0.8, 18.0, 0.8)), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 46.0, -2.0)), w])
	parts.append([_box_m(Vector3(0.8, 18.0, 0.8)), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 46.0, 6.0)), w])
	return _assemble(parts)

## dark rocks where the sand runs out against higher ground at the water (California's coves, Negril's cliffs)
static func _headland_rocks(r: Node, rng: RandomNumberGenerator) -> int:
	const BOULDER := "res://models/foliage/boulder.glb"
	if not ResourceLoader.exists(BOULDER):
		return 0
	var span: float = r._span
	var water: float = r._water
	var xf: Array[Transform3D] = []
	for i in 6000:
		if xf.size() >= 160:
			break
		var x := (rng.randf() - 0.5) * span
		var z := (rng.randf() - 0.5) * span
		var y: float = r._h(x, z)
		if absf(y - water) > 1.6:
			continue
		var s := sand_at(r, x, z)
		if s > 0.5 or s < 0.08:
			continue       # the edge of a beach: not out on the open sand, not far off it
		var steep := absf(r._h(x + 4.0, z) - r._h(x - 4.0, z)) + absf(r._h(x, z + 4.0) - r._h(x, z - 4.0))
		if steep < 1.2:
			continue
		var sc := rng.randf_range(1.2, 3.2)
		if not r._space_claim(x, z, sc * 1.2):
			continue
		xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)).scaled(Vector3(sc, sc * rng.randf_range(0.6, 1.0), sc)), Vector3(x, y - sc * 0.25, z)))
	if xf.is_empty():
		return 0
	var mesh: Mesh = preload("res://scripts/region_flora.gd").glb_mesh(BOULDER, 2.0)
	if mesh == null:
		return 0
	r._multimesh(mesh, xf, null, 700.0)
	return xf.size()


## the surf's loudness at a point (the owner's notes, Dec 5: "surf along beaches"): loud on the sand by the water, gone
## 60 m inland; -80 dB where there is no beach
static func surf_db(r: Node, p: Vector3) -> float:
	if int(r.shore_n) < 2:
		return -80.0
	var water: float = r._water
	var best := 0.0
	for ring in [0.0, 20.0, 40.0]:
		for a in (1 if ring == 0.0 else 8):
			var q: Vector2 = Vector2(p.x, p.z) + Vector2.from_angle(TAU * a / 8.0) * ring
			if sand_at(r, q.x, q.y) > 0.5 and r._h(q.x, q.y) < water + 1.5:
				best = maxf(best, 1.0 - ring / 60.0)
	return -80.0 if best <= 0.0 else lerpf(-26.0, -9.0, best)
