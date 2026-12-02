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
		# body, roof, door, lit lintel and an awning, all facing +z of the node
		_box(b, Vector3(8.0, 4.2, 5.0), Vector3(0, 2.1, 0), mats[key])
		_box(b, Vector3(8.6, 0.3, 5.6), Vector3(0, 4.35, 0), Materials.pbr(String(ROOF_OF.get(kind, "grey_roof_tiles")), Color.WHITE, 2.5) if Materials.has(String(ROOF_OF.get(kind, ""))) else _flat(Color("#444b52")))
		_box(b, Vector3(2.6, 2.8, 0.2), Vector3(0, 1.4, 2.55), _flat(Color("#151a20")))
		_box(b, Vector3(3.4, 0.2, 0.3), Vector3(0, 2.95, 2.6), _glow(col, 2.0))
		_box(b, Vector3(8.6, 0.25, 2.0), Vector3(0, 3.6, 3.4), _glow(col, 0.6))
		var l := Label3D.new()
		l.text = String(SIGN.get(kind, kind.to_upper()))
		l.font_size = 64
		l.pixel_size = 0.02
		l.modulate = col.lightened(0.3)
		l.outline_size = 12
		l.position = Vector3(0, 5.4, 2.7)
		b.add_child(l)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.2, 4.5)
		lamp.light_color = col
		lamp.light_energy = 1.2
		lamp.omni_range = 9.0
		b.add_child(lamp)
		var front := c + out * 6.5
		doors.append({"kind": kind, "label": "%s · %s" % [String(p.get("name", "")), String(SIGN.get(kind, ""))], "pos": front, "r": 6.0, "region_style": true})
		n += 1
	return doors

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
