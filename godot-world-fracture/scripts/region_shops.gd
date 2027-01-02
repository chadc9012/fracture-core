extends RefCounted
## Walk-in shops for the other regions: a lit shopfront beside each settlement-type place of a 3D region (a village, a store, an
## outpost, a port, a station, a research site, a temple, a park...), with an ENTER door like Thalassia's (region_3d.gd
## `venue_doors`; main.gd `_enter_venue`; rooms in city/shop_interiors.gd). One small building per place, a handful per region.
##
## `build(root, m, loc, h)`: `m` the region's map (pois), `loc` maps (world x, z) to local x/z, `h` is the ground height.
## Returns the doors [{kind, label, pos, r}].

## a place's `cat` -> the shop it gets
const SHOP_OF := {
	"village": "general", "store": "general",
	"outpost": "outfitter", "camp": "outfitter", "garage": "outfitter",
	"port": "depot", "dock": "depot", "station": "depot", "terminal": "depot", "airport": "depot", "transit": "depot",
	"research": "lab", "temple": "shrine",
	"park": "cafe", "entertainment": "cafe", "nightclub": "cafe", "mall": "cafe", "casino": "cafe", "arena": "cafe",
}
const SIGN := {"general": "GENERAL STORE", "outfitter": "OUTFITTERS", "depot": "TRAVEL DEPOT", "lab": "RESEARCH LAB",
	"shrine": "SHRINE", "cafe": "CAFE"}
const MAX_PER_REGION := 8
const Materials := preload("res://scripts/city/materials.gd")
## the Poly Haven sets a shop's walls and roof wear (textures/pbr/), by the kind of shop
const WALL_OF := {"general": "red_brick_03", "outfitter": "corrugated_iron", "depot": "concrete_wall_008", "lab": "factory_wall",
	"shrine": "plastered_wall_04", "cafe": "plastered_wall_04"}
const ROOF_OF := {"general": "grey_roof_tiles", "outfitter": "rusty_metal_sheet", "depot": "metal_plate_02", "lab": "grey_roof_tiles",
	"shrine": "grey_roof_tiles", "cafe": "grey_roof_tiles"}

## the building a land's shop is (region-vs-reference pass, Jan 2: every land had the same brick or concrete box with a
## neon awning — the boards show timber lodges in the forests, sandstone in the deserts, stone and iron by the lava,
## insulated prefab by the ice, stilt huts on the isles): walls, roof, trim, roof shape, the sign's colour
const LOOK := {
	"forest": {"wall": "brown_planks_03", "roof": "grey_roof_tiles", "trim": "pine_bark", "pitch": 0.55, "sign": Color(1.0, 0.86, 0.6), "tint": Color(0.8, 0.66, 0.5)},
	"desert": {"wall": "white_stucco", "roof": "", "trim": "brown_planks_03", "pitch": 0.0, "sign": Color(1.0, 0.82, 0.55), "tint": Color(0.93, 0.78, 0.6)},
	"waste": {"wall": "corrugated_iron", "roof": "rusty_metal_sheet", "trim": "rusty_metal_02", "pitch": 0.2, "sign": Color(1.0, 0.6, 0.3), "tint": Color(0.82, 0.7, 0.6)},
	"lava": {"wall": "rock_wall_08", "roof": "metal_plate_02", "trim": "rusty_metal_02", "pitch": 0.35, "sign": Color(1.0, 0.55, 0.25), "tint": Color(0.55, 0.5, 0.48)},
	"ice": {"wall": "box_profile_metal_sheet", "roof": "snow_02", "trim": "metal_plate", "pitch": 0.45, "sign": Color(0.7, 0.92, 1.0), "tint": Color(0.86, 0.9, 0.95)},
	"isle": {"wall": "wood_planks_dirt", "roof": "", "trim": "brown_planks_03", "pitch": 0.6, "sign": Color(0.6, 1.0, 0.9), "tint": Color(0.95, 0.85, 0.7), "thatch": true},
}
const LAND_LOOK := {
	"veridan": "forest", "eldergrove": "forest", "riverdale": "forest", "old-harrow": "forest", "swamps": "forest", "goldenreach": "forest",
	"solara": "desert", "crystal-badlands": "desert", "horizon-gate": "desert",
	"wastelands": "waste",
	"ember": "lava",
	"frostspire": "ice", "frostveil": "ice", "aurora-gate": "ice",
	"azure-isles": "isle", "shattered-reefs": "isle", "storm": "isle", "skyhaven": "forest",
}

static func look_of(land: String) -> Dictionary:
	return LOOK.get(String(LAND_LOOK.get(land, "")), {})

static func kind_of(cat: String) -> String:
	return String(SHOP_OF.get(cat, ""))

func build(root: Node3D, m: Dictionary, loc: Callable, h: Callable) -> Array:
	var doors: Array = []
	var mats := {}
	var n := 0
	for p in m.get("pois", []):
		var kind := kind_of(String(p.get("cat", "")))
		if kind == "" or n >= MAX_PER_REGION:
			continue
		var at: Vector2 = loc.call(p.x, p.z)
		var seed_v := absi(String(p.get("id", "")).hash())
		var yaw := float(seed_v % 628) / 100.0
		var out := Vector2(sin(yaw), cos(yaw))        # the way the shopfront faces
		var c := at + out.orthogonal() * 7.0
		var y: float = float(h.call(c.x, c.y))
		var col := Color.from_hsv(float(seed_v % 360) / 360.0, 0.5, 1.0)
		var key := str(kind)
		if not mats.has(key):
			if Materials.has(String(WALL_OF.get(kind, ""))):
				mats[key] = Materials.pbr(String(WALL_OF[kind]), Color.WHITE, 3.0)
			else:
				var wall := StandardMaterial3D.new()
				wall.albedo_color = Color("#8b8f94")
				wall.roughness = 0.8
				mats[key] = wall
		var b := Node3D.new()
		b.position = Vector3(c.x, y, c.y)
		b.rotation.y = yaw
		root.add_child(b)
		var look := look_of(String(m.get("id", "")))
		if look.is_empty():
			# the towns keep their shopfront: body, roof, door, lit lintel and an awning, all facing +z of the node
			_box(b, Vector3(8.0, 4.2, 5.0), Vector3(0, 2.1, 0), mats[key])
			_box(b, Vector3(8.6, 0.3, 5.6), Vector3(0, 4.35, 0), Materials.pbr(String(ROOF_OF.get(kind, "grey_roof_tiles")), Color.WHITE, 2.5) if Materials.has(String(ROOF_OF.get(kind, ""))) else _flat(Color("#444b52")))
			_box(b, Vector3(2.6, 2.8, 0.2), Vector3(0, 1.4, 2.55), _flat(Color("#151a20")))
			_box(b, Vector3(3.4, 0.2, 0.3), Vector3(0, 2.95, 2.6), _glow(col, 2.0))
			_box(b, Vector3(8.6, 0.25, 2.0), Vector3(0, 3.6, 3.4), _glow(col, 0.6))
		else:
			col = look.sign
			_land_building(b, look, mats)
		var l := Label3D.new()
		l.text = String(SIGN.get(kind, kind.to_upper()))
		l.font_size = 64 if look.is_empty() else 40
		l.pixel_size = 0.02 if look.is_empty() else 0.012
		l.modulate = col.lightened(0.3) if look.is_empty() else col
		l.outline_size = 12 if look.is_empty() else 6
		l.position = Vector3(0, 5.4, 2.7) if look.is_empty() else Vector3(0, 3.05, 2.72)
		b.add_child(l)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.2, 4.5)
		lamp.light_color = col
		lamp.light_energy = 1.2 if look.is_empty() else 0.8
		lamp.omni_range = 9.0
		b.add_child(lamp)
		var front := c + out * 6.5
		doors.append({"kind": kind, "label": "%s · %s" % [String(p.get("name", "")), String(SIGN.get(kind, ""))], "pos": front, "r": 6.0, "region_style": true})
		n += 1
	return doors

## a land's shop as the land would build it: a plinth, walls, corner posts and a beam round the eaves, a pitched or flat
## roof (with overhang), a porch roof on posts over the door, two lit windows, a hanging sign board
static func _land_building(b: Node3D, look: Dictionary, mats: Dictionary) -> void:
	var tint: Color = look.tint
	var wall: Material = _pbr(String(look.wall), tint, 2.5, mats)
	var trim: Material = _pbr(String(look.trim), tint.darkened(0.15), 1.5, mats)
	var stone: Material = _pbr("rock_wall_08", Color(0.6, 0.58, 0.55), 2.0, mats)
	var W := 8.0
	var D := 5.5
	var H := 3.4
	_box(b, Vector3(W + 0.4, 0.45, D + 0.4), Vector3(0, 0.0, 0), stone)                 # plinth, half sunk
	_box(b, Vector3(W, H, D), Vector3(0, 0.2 + H * 0.5, 0), wall)
	for cx in [-W * 0.5, W * 0.5]:
		for cz in [-D * 0.5, D * 0.5]:
			_box(b, Vector3(0.3, H + 0.1, 0.3), Vector3(cx, 0.2 + H * 0.5, cz), trim)      # corner posts
	_box(b, Vector3(W + 0.2, 0.28, D + 0.2), Vector3(0, 0.2 + H, 0), trim)             # eaves beam
	var pitch := float(look.pitch)
	var top := 0.2 + H + 0.14
	if pitch > 0.0:
		# two roof planes over the long sides, overhanging, meeting at the ridge; gable ends filled with the wall
		var half := D * 0.5 + 0.7
		var rise := half * pitch
		var slope := sqrt(half * half + rise * rise)
		var roof: Material = _pbr(String(look.roof), Color.WHITE, 2.0, mats) if String(look.roof) != "" else _flat(Color(0.62, 0.5, 0.32))
		if bool(look.get("thatch", false)):
			roof = _flat(Color(0.66, 0.55, 0.34))
		for sgn in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(W + 1.2, 0.22, slope)
			mi.mesh = bm
			mi.material_override = roof
			mi.position = Vector3(0, top + rise * 0.5, sgn * half * 0.5)
			mi.rotation.x = sgn * atan2(rise, half)
			b.add_child(mi)
		var gable := PrismMesh.new()
		gable.size = Vector3(D, rise, W - 0.05)
		var g := MeshInstance3D.new()
		g.mesh = gable
		g.material_override = wall
		g.position = Vector3(0, top + rise * 0.5 - 0.1, 0)
		g.rotation.y = PI * 0.5
		b.add_child(g)
	else:
		# a flat roof with a parapet and the beam ends poking through (the adobe of the desert boards)
		_box(b, Vector3(W + 0.3, 0.5, D + 0.3), Vector3(0, top + 0.1, 0), wall)
		for k in 6:
			_box(b, Vector3(0.18, 0.18, 0.7), Vector3(-W * 0.4 + k * W * 0.16, top - 0.3, D * 0.5 + 0.3), trim)
	# the door, its frame, the porch on two posts, the sign board under it, two warm windows
	_box(b, Vector3(1.6, 2.4, 0.12), Vector3(0, 0.2 + 1.2, D * 0.5 + 0.04), _flat(Color(0.18, 0.13, 0.09)))
	_box(b, Vector3(1.9, 2.6, 0.08), Vector3(0, 0.2 + 1.3, D * 0.5 + 0.02), trim)
	_box(b, Vector3(3.6, 0.14, 1.8), Vector3(0, 2.95, D * 0.5 + 0.9), trim)
	for px in [-1.6, 1.6]:
		_box(b, Vector3(0.16, 2.8, 0.16), Vector3(px, 1.55, D * 0.5 + 1.7), trim)
	_box(b, Vector3(2.6, 0.55, 0.08), Vector3(0, 3.05, D * 0.5 + 0.16), _flat(Color(0.14, 0.11, 0.08)))
	# the glass dark with a warm lamp behind it: a bright albedo in full sun blew the pane out white (Wastelands, Jan 2)
	var warm := _glow(Color(1.0, 0.7, 0.4), 0.55)
	warm.albedo_color = Color(0.2, 0.15, 0.1)
	warm.roughness = 0.15
	for wx in [-2.6, 2.6]:
		_box(b, Vector3(1.3, 1.0, 0.06), Vector3(wx, 0.2 + 1.9, D * 0.5 + 0.03), warm)
		_box(b, Vector3(1.5, 0.12, 0.2), Vector3(wx, 0.2 + 1.35, D * 0.5 + 0.1), trim)

static func _pbr(set_name: String, tint: Color, tile: float, cache: Dictionary) -> Material:
	var k := "%s|%s" % [set_name, tint.to_html()]
	if not cache.has(k):
		cache[k] = Materials.pbr(set_name, tint, tile) if Materials.has(set_name) else _flat(tint)
	return cache[k]

static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)

static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m

static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
