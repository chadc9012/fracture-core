extends RefCounted
## Thalassia's working districts, walk-in (thalassia_venues.gd doors; interiors.gd registry): the Sunken Market bazaar, the
## Coral Garden conservatory, the Research Ring lab, the Aqua Farms hall and the Port terminal. Each is a room with staff at
## counters and a few things to buy for Nex — small, honest purchases (a toast and the price; no stat effects).
##   kinds: bazaar, conservatory, lab, farm, harbour

const Materials := preload("res://scripts/city/materials.gd")
## the Poly Haven sets (textures/pbr/) the regional halls are lined with: [floor, wall]
const HALL_SETS := {"general": ["wood_planks_dirt", "plastered_wall_04"], "outfitter": ["concrete_floor_worn_001", "corrugated_iron"],
	"depot": ["concrete_floor_worn_001", "concrete_wall_008"], "shrine": ["wood_planks_dirt", "plastered_wall_04"],
	"cafe": ["wood_planks_dirt", "red_brick_03"]}

const SHOPS := {
	"bazaar": {"title": "SUNKEN MARKET", "label": "SUNKEN MARKET BAZAAR"},
	"conservatory": {"title": "CORAL GARDEN CONSERVATORY", "label": "CORAL GARDEN"},
	"lab": {"title": "RESEARCH RING · LAB", "label": "RESEARCH RING LAB"},
	"farm": {"title": "AQUA FARMS HALL", "label": "AQUA FARMS"},
	"harbour": {"title": "THALASSIA PORT TERMINAL", "label": "PORT TERMINAL"},
	# the other regions' places (region_shops.gd): the style passed in is the region's id, which tints the room
	"general": {"title": "GENERAL STORE", "label": "GENERAL STORE"},
	"outfitter": {"title": "OUTFITTERS", "label": "OUTFITTERS"},
	"depot": {"title": "TRAVEL DEPOT", "label": "TRAVEL DEPOT"},
	"shrine": {"title": "SHRINE HALL", "label": "SHRINE"},
	"cafe": {"title": "CAFE", "label": "CAFE"},
}
## what each counter sells: spot id -> [label, price, line]
const WARES := {
	"kelp": ["KELP NOODLES", 9, "A steaming paper tub of kelp noodles in ginger broth."],
	"pearls": ["PEARL JEWELLERY", 60, "A single black pearl on a silver chain, wrapped in blue silk."],
	"charts": ["SEA CHARTS", 30, "A waterproof chart of the Thalassian shelf, trench marks inked in red."],
	"seeds": ["REEF SEEDS", 14, "A packet of glow-moss spores. \"Water daily. Sing optional.\""],
	"bouquet": ["SEA-FLOWER BOUQUET", 18, "Anemone and sea-lavender, tied with a ribbon of kelp."],
	"tea": ["CONSERVATORY TEA", 8, "Hot jasmine-and-dulse tea in a tiny porcelain cup."],
	"sample": ["LAB SAMPLE KIT", 35, "Sealed vials, a hand lens and a field notebook."],
	"coffee": ["LAB COFFEE", 6, "Black as the trench. The kettle has a sticker: \"NO NAPS\"."],
	"oysters": ["FARM OYSTERS", 16, "Half a dozen fresh oysters on crushed ice with lemon."],
	"crate": ["PRODUCE CRATE", 22, "A crate of sea-grapes, samphire and pink dulse."],
	"fare": ["SURFACE FARE", 40, "A stamped ticket for the next tube to the surface. The dock master nods you toward the platform."],
	"harbourmap": ["PORT MAP", 5, "Berths, lanes and tube times — the whole port on one sheet."],
	"bread": ["FRESH BREAD", 6, "A warm loaf wrapped in paper. The baker says it is still rising."],
	"preserves": ["JARRED PRESERVES", 12, "Three jars of local fruit preserves with hand-written labels."],
	"rope": ["CLIMBING ROPE", 28, "Fifty metres of braided rope, rated and stamped."],
	"lantern": ["TRAIL LANTERN", 20, "A crank lantern that glows steady for hours."],
	"rations": ["FIELD RATIONS", 10, "A week of sealed rations. Tastes better than it looks."],
	"pass": ["TRAVEL PASS", 25, "A stamped day pass for the next departure from this depot."],
	"routemap": ["ROUTE MAP", 4, "A folded map of the region's roads and lines."],
	"incense": ["INCENSE", 7, "A bundle of sandal incense. The attendant bows."],
	"charm": ["PRAYER CHARM", 15, "A small woven charm on a red cord."],
	"coffee2": ["HOT COFFEE", 5, "Strong, hot and poured the old way."],
	"pastry": ["PASTRY", 7, "A flaky pastry, still warm from the oven."],
}

## wares you keep (the rest are eaten or drunk on the spot): they go on the character menu's KEEPSAKES shelf
const KEEP := ["pearls", "charts", "seeds", "bouquet", "sample", "harbourmap", "rope", "lantern", "routemap", "incense", "charm"]

static func is_shop(kind: String) -> bool:
	return SHOPS.has(kind)

static func title_of(kind: String) -> String:
	return String(SHOPS[kind].title)

static func label_of(kind: String) -> String:
	return String(SHOPS[kind].label)

static func build(v) -> void:
	match String(v.kind):
		"bazaar": _bazaar(v)
		"conservatory": _conservatory(v)
		"lab": _lab(v)
		"farm": _farm(v)
		"harbour": _harbour(v)
		"general": _general(v)
		"outfitter": _outfitter(v)
		"depot": _depot(v)
		"shrine": _shrine(v)
		"cafe": _cafe(v)

## a counter with a lit sign, goods on top and a spot to buy from
static func _counter(v, id: String, at: Vector3, col: Color, width := 4.0) -> void:
	var wood = v.mat(Color(0.32, 0.22, 0.14), 0.7)
	v.box(Vector3(width, 1.1, 1.0), Vector3(at.x, 0.55, at.z), wood)
	v.box(Vector3(width + 0.2, 0.08, 1.2), Vector3(at.x, 1.14, at.z), v.mat(Color(0.8, 0.72, 0.6), 0.5), false)
	for k in int(width):
		v.box(Vector3(0.4, 0.4, 0.4), Vector3(at.x - width * 0.5 + 0.5 + k, 1.4, at.z), v.glow(Color.from_hsv(fmod(col.h + k * 0.07, 1.0), 0.6, 1.0), 0.8), false)
	v.sign(String(WARES[id][0]), Vector3(at.x, 2.9, at.z - 0.2), 0.0, col, 40)
	v.spot(id, "%s · %d NEX" % [WARES[id][0], WARES[id][1]], Vector3(at.x, 0, at.z + 1.7))
	v.light(Vector3(at.x, 3.6, at.z + 0.6), col, 1.3, 7.0)

static func _bazaar(v) -> void:
	var r := Rect2(-12, -26, 24, 26)
	v.environment(Color(1.0, 0.8, 0.6), 0.9, Color(0.04, 0.05, 0.07), true)
	v.shell(r, 5.0, Materials.pbr("wood_planks_dirt", Color(0.9, 0.8, 0.7), 2.5) if Materials.has("wood_planks_dirt") else v.mat(Color(0.28, 0.24, 0.2), 0.85), Materials.pbr("plastered_wall_04", Color(0.7, 0.95, 1.0), 3.0) if Materials.has("plastered_wall_04") else v.mat(Color(0.3, 0.42, 0.46), 0.8), v.mat(Color(0.12, 0.16, 0.2), 0.9))
	v.sign("SUNKEN MARKET", Vector3(0, 4.0, -0.2), PI, Color(1.0, 0.8, 0.4), 80)
	var cols := [Color(1.0, 0.5, 0.35), Color(1.0, 0.82, 0.4), Color(0.4, 0.9, 0.7), Color(0.95, 0.4, 0.55)]
	_counter(v, "kelp", Vector3(-7.0, 0, -8.0), cols[0])
	_counter(v, "pearls", Vector3(7.0, 0, -8.0), cols[1])
	_counter(v, "charts", Vector3(-7.0, 0, -16.0), cols[2])
	_counter(v, "seeds", Vector3(7.0, 0, -16.0), cols[3])
	# string lights down the aisle and awnings over the stalls
	for k in 8:
		v.box(Vector3(0.25, 0.25, 0.25), Vector3(-0.6 + (k % 2) * 1.2, 4.3 - 0.2 * (k % 2), -2.0 - k * 3.0), v.glow(cols[k % 4], 2.4), false)
	v.box(Vector3(24.0, 0.05, 0.05), Vector3(0, 4.45, -13.0), v.glow(Color(1.0, 0.9, 0.6), 1.2), false)
	v.light(Vector3(0, 4.2, -6), Color(1.0, 0.85, 0.6), 1.4, 12.0)
	v.light(Vector3(0, 4.2, -18), Color(1.0, 0.85, 0.6), 1.4, 12.0)
	v.staff([[Vector3(-7.0, 0, -9.2), 0.0, "npc-apron", "female"], [Vector3(7.0, 0, -9.2), 0.0, "npc-beige-suit", "male"],
		[Vector3(-7.0, 0, -17.2), 0.0, "npc-apron", "male"], [Vector3(7.0, 0, -17.2), 0.0, "npc-crop-jeans", "female"]])
	v.people([[Vector3(0, 0, -6.0), PI], [Vector3(-2.0, 0, -13.0), 0.5], [Vector3(2.5, 0, -19.5), -0.4], [Vector3(-4.0, 0, -21.5), 0.0]], 61)

static func _conservatory(v) -> void:
	var r := Rect2(-12, -24, 24, 24)
	v.environment(Color(0.5, 0.8, 0.65), 0.7, Color(0.02, 0.1, 0.12), true)
	v.shell(r, 6.0, Materials.pbr("floor_tiles_06", Color(0.8, 1.0, 0.85), 2.0) if Materials.has("floor_tiles_06") else v.mat(Color(0.35, 0.4, 0.35), 0.8), Materials.pbr("plastered_wall_04", Color(0.7, 1.0, 0.9), 3.0) if Materials.has("plastered_wall_04") else v.mat(Color(0.5, 0.75, 0.7), 0.5), v.glass(Color(0.6, 0.95, 1.0, 0.35)))
	v.sign("CORAL GARDEN", Vector3(0, 4.4, -0.2), PI, Color(0.5, 1.0, 0.7), 80)
	var green = v.mat(Color(0.15, 0.5, 0.25), 0.7)
	for k in 14:
		var x := -9.5 + (k % 7) * 3.2
		var z := -6.0 - (k / 7) * 8.0
		if absf(x) < 2.0:
			continue    # the pond's path
		v.cyl(0.7, 0.8, Vector3(x, 0, z), v.mat(Color(0.55, 0.5, 0.45), 0.8))
		v.cyl(0.18, 3.0 + (k % 3) * 0.7, Vector3(x, 0.8, z), green, false, 0.04)
		v.box(Vector3(1.6, 0.5, 1.6), Vector3(x, 3.6 + (k % 3) * 0.5, z), v.glow(Color.from_hsv(0.3 + (k % 5) * 0.12, 0.6, 1.0), 0.7), false)
	# a pond down the middle
	v.box(Vector3(3.0, 0.1, 14.0), Vector3(0, 0.05, -13.0), v.glow(Color(0.3, 0.8, 1.0), 0.8), false)
	_counter(v, "bouquet", Vector3(-8.0, 0, -21.5), Color(1.0, 0.5, 0.75))
	_counter(v, "tea", Vector3(8.0, 0, -21.5), Color(0.95, 0.85, 0.4))
	v.light(Vector3(0, 5.0, -8), Color(0.6, 1.0, 0.8), 1.6, 14.0)
	v.light(Vector3(0, 5.0, -18), Color(0.8, 1.0, 0.7), 1.6, 14.0)
	v.staff([[Vector3(-8.0, 0, -22.7), 0.0, "npc-apron", "female"], [Vector3(8.0, 0, -22.7), 0.0, "npc-apron", "male"]])
	v.people([[Vector3(-3.0, 0, -9.0), 0.8], [Vector3(4.0, 0, -14.0), -2.2], [Vector3(-5.5, 0, -17.0), 1.2]], 62)

static func _lab(v) -> void:
	var r := Rect2(-12, -24, 24, 24)
	v.environment(Color(0.6, 0.75, 0.85), 0.55, Color(0.02, 0.04, 0.08), true)
	v.shell(r, 4.6, Materials.pbr("concrete_floor_worn_001", Color(1.1, 1.2, 1.3), 3.0) if Materials.has("concrete_floor_worn_001") else v.mat(Color(0.55, 0.6, 0.64), 0.4), Materials.pbr("factory_wall", Color(1.2, 1.3, 1.4), 3.0) if Materials.has("factory_wall") else v.mat(Color(0.6, 0.66, 0.7), 0.5), v.mat(Color(0.6, 0.64, 0.68), 0.6))
	v.sign("RESEARCH RING", Vector3(0, 3.8, -0.2), PI, Color(0.5, 0.9, 1.0), 80)
	var steel = v.mat(Color(0.5, 0.56, 0.6), 0.4, 0.5)
	for k in 6:
		var x := -8.0 + (k % 3) * 8.0
		var z := -7.0 - (k / 3) * 7.0
		v.box(Vector3(5.0, 0.95, 1.6), Vector3(x, 0.48, z), steel)
		v.box(Vector3(0.5, 0.6, 0.5), Vector3(x - 1.2, 1.25, z), v.glow(Color.from_hsv(0.5 + k * 0.08, 0.7, 1.0), 1.1), false)
		v.box(Vector3(1.2, 0.8, 0.1), Vector3(x + 1.0, 1.7, z - 0.5), v.glow(Color(0.4, 0.9, 1.0), 1.6), false)
	# a tank with a slow glowing jelly
	v.cyl(1.6, 3.4, Vector3(0, 0, -21.0), v.glass(Color(0.6, 0.9, 1.0, 0.3)), true)
	v.box(Vector3(1.2, 1.2, 1.2), Vector3(0, 1.8, -21.0), v.glow(Color(1.0, 0.6, 0.95), 1.8), false)
	_counter(v, "sample", Vector3(-8.0, 0, -21.5), Color(0.5, 0.9, 1.0))
	_counter(v, "coffee", Vector3(8.0, 0, -21.5), Color(1.0, 0.7, 0.4))
	v.light(Vector3(0, 4.0, -8), Color(0.85, 0.95, 1.0), 1.6, 12.0)
	v.light(Vector3(0, 4.0, -17), Color(0.85, 0.95, 1.0), 1.6, 12.0)
	v.staff([[Vector3(-8.0, 0, -22.7), 0.0, "npc-doctor", "female"], [Vector3(8.0, 0, -22.7), 0.0, "npc-doctor", "male"],
		[Vector3(-4.0, 0, -8.8), 0.0, "npc-doctor", "female"]])
	v.people([[Vector3(5.0, 0, -9.0), PI], [Vector3(-2.0, 0, -15.0), 1.0]], 63)

static func _farm(v) -> void:
	var r := Rect2(-12, -26, 24, 26)
	v.environment(Color(0.55, 0.75, 0.7), 0.8, Color(0.02, 0.06, 0.08), true)
	v.shell(r, 5.0, Materials.pbr("dirty_concrete", Color(0.8, 0.9, 0.8), 3.0) if Materials.has("dirty_concrete") else v.mat(Color(0.3, 0.32, 0.28), 0.9), Materials.pbr("concrete_wall_008", Color(0.7, 1.0, 1.0), 3.0) if Materials.has("concrete_wall_008") else v.mat(Color(0.35, 0.5, 0.5), 0.8), v.mat(Color(0.15, 0.2, 0.2), 0.9))
	v.sign("AQUA FARMS", Vector3(0, 4.0, -0.2), PI, Color(0.6, 1.0, 0.6), 80)
	# long tanks of kelp and oysters, in rows, lit from beneath
	for row in 3:
		for sd in [-1.0, 1.0]:
			var z := -7.0 - row * 5.5
			v.box(Vector3(6.0, 0.9, 2.0), Vector3(sd * 6.5, 0.45, z), v.mat(Color(0.25, 0.3, 0.32), 0.6, 0.3))
			v.box(Vector3(5.6, 0.05, 1.6), Vector3(sd * 6.5, 0.92, z), v.glow(Color(0.2, 0.9, 0.6) if row % 2 == 0 else Color(0.3, 0.7, 1.0), 1.2), false)
			for k in 5:
				v.cyl(0.05, 1.6 + (k % 3) * 0.3, Vector3(sd * 6.5 - 2.0 + k, 0.95, z), v.mat(Color(0.2, 0.55, 0.3), 0.7), false)
	_counter(v, "oysters", Vector3(-6.0, 0, -23.0), Color(0.6, 0.95, 1.0))
	_counter(v, "crate", Vector3(6.0, 0, -23.0), Color(0.6, 1.0, 0.5))
	v.light(Vector3(0, 4.2, -8), Color(0.7, 1.0, 0.9), 1.4, 13.0)
	v.light(Vector3(0, 4.2, -18), Color(0.7, 1.0, 0.9), 1.4, 13.0)
	v.staff([[Vector3(-6.0, 0, -24.2), 0.0, "npc-hivis", "male"], [Vector3(6.0, 0, -24.2), 0.0, "npc-apron", "female"],
		[Vector3(-2.5, 0, -13.0), 1.6, "npc-hivis", "female"]])
	v.people([[Vector3(1.0, 0, -9.0), 0.3], [Vector3(-1.0, 0, -19.0), PI]], 64)

static func _harbour(v) -> void:
	var r := Rect2(-12, -26, 24, 26)
	v.environment(Color(0.55, 0.65, 0.8), 0.65, Color(0.02, 0.04, 0.07), true)
	v.shell(r, 5.5, Materials.pbr("concrete_floor_worn_001", Color(0.8, 0.95, 1.1), 3.0) if Materials.has("concrete_floor_worn_001") else v.mat(Color(0.34, 0.38, 0.42), 0.6, 0.2), Materials.pbr("metal_plate_02", Color(0.8, 0.95, 1.1), 2.5) if Materials.has("metal_plate_02") else v.mat(Color(0.4, 0.5, 0.58), 0.6), v.mat(Color(0.18, 0.22, 0.26), 0.8))
	v.sign("PORT TERMINAL", Vector3(0, 4.4, -0.2), PI, Color(1.0, 0.82, 0.4), 80)
	# departures board
	v.box(Vector3(8.0, 2.4, 0.2), Vector3(0, 3.0, -25.6), v.mat(Color(0.05, 0.07, 0.1), 0.5), false)
	v.box(Vector3(7.4, 0.12, 0.05), Vector3(0, 3.8, -25.45), v.glow(Color(0.4, 0.9, 1.0), 2.0), false)
	v.sign("SURFACE TUBE  ·  EVERY 15 MIN", Vector3(0, 3.1, -25.4), 0.0, Color(0.5, 1.0, 0.8), 36)
	v.sign("SUB SKIFF TOURS  ·  BERTH 2", Vector3(0, 2.5, -25.4), 0.0, Color(1.0, 0.85, 0.5), 36)
	# benches, and the glass wall onto the berths
	for k in 3:
		v.box(Vector3(5.0, 0.5, 0.9), Vector3(-6.0, 0.25, -7.0 - k * 4.0), v.mat(Color(0.3, 0.34, 0.4), 0.7))
		v.box(Vector3(5.0, 0.5, 0.9), Vector3(6.0, 0.25, -7.0 - k * 4.0), v.mat(Color(0.3, 0.34, 0.4), 0.7))
	v.box(Vector3(0.1, 4.0, 18.0), Vector3(-11.8, 2.0, -13.0), v.glass(Color(0.55, 0.85, 1.0, 0.3)), false)
	_counter(v, "fare", Vector3(-5.0, 0, -22.0), Color(1.0, 0.82, 0.4))
	_counter(v, "harbourmap", Vector3(5.0, 0, -22.0), Color(0.5, 0.9, 1.0))
	v.light(Vector3(0, 4.6, -8), Color(0.9, 0.95, 1.0), 1.4, 13.0)
	v.light(Vector3(0, 4.6, -18), Color(0.9, 0.95, 1.0), 1.4, 13.0)
	v.staff([[Vector3(-5.0, 0, -23.2), 0.0, "npc-airline", "female"], [Vector3(5.0, 0, -23.2), 0.0, "npc-security", "male"],
		[Vector3(-8.5, 0, -4.0), PI, "npc-hivis", "male"]])
	v.people([[Vector3(-6.0, 0, -9.0), 1.0], [Vector3(6.2, 0, -13.0), -1.2], [Vector3(2.0, 0, -17.0), 0.0]], 65)

## the region's own colour: a hue from its id, so each region's shops feel of the place
static func _hue(v) -> Color:
	return Color.from_hsv(float(String(v.style).hash() % 360) / 360.0, 0.45, 1.0)

## a plain walled hall with a lit sign: the base of the regional shops
static func _hall(v, title: String, wall: Color, floor_c: Color, amb: float, tall := 4.8) -> Color:
	var acc: Color = _hue(v)
	var r := Rect2(-12, -22, 24, 22)
	v.environment(wall.lightened(0.3), amb, Color(0.03, 0.04, 0.06), true)
	var sets: Array = HALL_SETS.get(String(v.kind), [])
	var floor_m = v.mat(floor_c, 0.8)
	var wall_m = v.mat(wall, 0.85)
	if sets.size() == 2 and Materials.has(String(sets[0])) and Materials.has(String(sets[1])):
		floor_m = Materials.pbr(String(sets[0]), floor_c.lightened(0.55), 2.5)
		wall_m = Materials.pbr(String(sets[1]), wall.lightened(0.55), 3.0)
	v.shell(r, tall, floor_m, wall_m, v.mat(wall.darkened(0.4), 0.9))
	v.sign(title, Vector3(0, tall - 0.8, -0.2), PI, acc.lightened(0.2), 80)
	v.light(Vector3(0, tall - 0.4, -7), Color(1.0, 0.92, 0.8), 1.5, 12.0)
	v.light(Vector3(0, tall - 0.4, -16), Color(1.0, 0.92, 0.8), 1.5, 12.0)
	return acc

static func _shelves(v, z: float, col: Color) -> void:
	for sd in [-1.0, 1.0]:
		var x: float = sd * 10.8
		v.box(Vector3(0.7, 2.6, 8.0), Vector3(x, 1.3, z), v.mat(Color(0.34, 0.25, 0.17), 0.8))
		for k in 3:
			v.box(Vector3(0.5, 0.3, 7.4), Vector3(x - sd * 0.1, 0.8 + k * 0.7, z), v.glow(Color.from_hsv(fmod(col.h + k * 0.2, 1.0), 0.5, 0.9), 0.5), false)

static func _general(v) -> void:
	var acc: Color = _hall(v, "GENERAL STORE", Color(0.42, 0.34, 0.26), Color(0.3, 0.22, 0.16), 0.8)
	_shelves(v, -8.0, acc)
	_shelves(v, -15.0, acc)
	_counter(v, "bread", Vector3(-5.0, 0, -19.5), acc)
	_counter(v, "preserves", Vector3(5.0, 0, -19.5), acc.lightened(0.1))
	v.staff([[Vector3(-5.0, 0, -20.7), 0.0, "npc-apron", "female"], [Vector3(5.0, 0, -20.7), 0.0, "npc-apron", "male"]])
	v.people([[Vector3(0, 0, -10.0), PI], [Vector3(-3.0, 0, -14.0), 0.7]], 71)

static func _outfitter(v) -> void:
	var acc: Color = _hall(v, "OUTFITTERS", Color(0.3, 0.36, 0.34), Color(0.2, 0.22, 0.2), 0.8)
	_shelves(v, -9.0, acc)
	for k in 4:
		v.cyl(0.4, 1.8, Vector3(-6.0 + k * 4.0, 0, -12.0), v.mat(Color(0.25, 0.3, 0.22), 0.8), true, 0.1)
		v.box(Vector3(1.1, 1.2, 0.5), Vector3(-6.0 + k * 4.0, 1.6, -12.0), v.mat(Color.from_hsv(0.08 + k * 0.1, 0.4, 0.5), 0.8), false)
	_counter(v, "rope", Vector3(-5.0, 0, -19.5), acc)
	_counter(v, "lantern", Vector3(0.0, 0, -19.5), acc.lightened(0.15))
	_counter(v, "rations", Vector3(5.0, 0, -19.5), acc.lightened(0.05))
	v.staff([[Vector3(-5.0, 0, -20.7), 0.0, "npc-hivis", "male"], [Vector3(5.0, 0, -20.7), 0.0, "npc-crop-jeans", "female"]])
	v.people([[Vector3(1.0, 0, -8.0), PI]], 72)

static func _depot(v) -> void:
	var acc: Color = _hall(v, "TRAVEL DEPOT", Color(0.32, 0.36, 0.42), Color(0.2, 0.22, 0.26), 0.8, 5.2)
	v.box(Vector3(7.0, 2.0, 0.2), Vector3(0, 3.0, -21.6), v.mat(Color(0.05, 0.07, 0.1), 0.5), false)
	v.sign("DEPARTURES  ·  EVERY HOUR", Vector3(0, 3.4, -21.4), 0.0, Color(0.5, 1.0, 0.8), 36)
	for k in 3:
		v.box(Vector3(5.0, 0.5, 0.9), Vector3(-6.0, 0.25, -7.0 - k * 4.0), v.mat(Color(0.3, 0.34, 0.4), 0.7))
		v.box(Vector3(5.0, 0.5, 0.9), Vector3(6.0, 0.25, -7.0 - k * 4.0), v.mat(Color(0.3, 0.34, 0.4), 0.7))
	_counter(v, "pass", Vector3(-5.0, 0, -18.5), acc)
	_counter(v, "routemap", Vector3(5.0, 0, -18.5), acc.lightened(0.1))
	v.staff([[Vector3(-5.0, 0, -19.7), 0.0, "npc-airline", "female"], [Vector3(5.0, 0, -19.7), 0.0, "npc-security", "male"]])
	v.people([[Vector3(-6.0, 0, -8.0), 1.0], [Vector3(6.2, 0, -12.0), -1.2], [Vector3(0.5, 0, -10.0), 0.0]], 73)

static func _shrine(v) -> void:
	var acc: Color = _hall(v, "SHRINE HALL", Color(0.4, 0.28, 0.22), Color(0.25, 0.18, 0.15), 0.7, 5.6)
	for k in 4:
		v.cyl(0.4, 5.0, Vector3(-9.0 + (k % 2) * 18.0, 0, -6.0 - (k / 2) * 8.0), v.mat(Color(0.55, 0.15, 0.12), 0.7))
	v.box(Vector3(4.0, 1.0, 2.0), Vector3(0, 0.5, -17.0), v.mat(Color(0.3, 0.2, 0.14), 0.7))
	v.box(Vector3(0.5, 1.4, 0.5), Vector3(0, 1.7, -17.0), v.glow(Color(1.0, 0.8, 0.4), 2.0), false)
	_counter(v, "incense", Vector3(-8.0, 0, -19.5), acc)
	_counter(v, "charm", Vector3(8.0, 0, -19.5), acc.lightened(0.1))
	v.staff([[Vector3(-8.0, 0, -20.7), 0.0, "npc-apron", "female"], [Vector3(8.0, 0, -20.7), 0.0, "npc-apron", "male"]])
	v.people([[Vector3(2.0, 0, -9.0), PI]], 74)

static func _cafe(v) -> void:
	var acc: Color = _hall(v, "CAFE", Color(0.4, 0.3, 0.26), Color(0.28, 0.2, 0.16), 0.9, 4.4)
	for k in 6:
		var x := -7.0 + (k % 3) * 7.0
		var z := -7.0 - (k / 3) * 5.0
		v.cyl(0.6, 0.9, Vector3(x, 0, z), v.mat(Color(0.45, 0.33, 0.22), 0.7))
		for sd in [-1.0, 1.0]:
			v.cyl(0.25, 0.5, Vector3(x + sd * 1.0, 0, z), v.mat(Color(0.2, 0.15, 0.12), 0.8), false)
	_counter(v, "coffee2", Vector3(-4.0, 0, -19.5), acc)
	_counter(v, "pastry", Vector3(4.0, 0, -19.5), acc.lightened(0.1))
	v.staff([[Vector3(-4.0, 0, -20.7), 0.0, "npc-apron", "female"], [Vector3(4.0, 0, -20.7), 0.0, "npc-apron", "male"]])
	v.people([[Vector3(-7.0, 0, -8.5), 0.0], [Vector3(0.0, 0, -13.0), PI]], 75)

static func use(v, id: String) -> bool:
	if not WARES.has(id):
		return false
	var w: Array = WARES[id]
	if v.pay(int(w[1]), String(w[0]).to_lower()):
		var kept := ""
		if id in KEEP:
			var Gear := preload("res://scripts/gear/gear_store.gd")
			var gear: Dictionary = Gear.load_save()
			var n: int = Gear.add_keepsake(gear, id, String(w[0]).capitalize(), String(w[2]), title_of(String(v.kind)).capitalize())
			Gear.save(gear)
			kept = " Kept on your KEEPSAKES shelf" + (" (x%d)." % n if n > 1 else ".")
		var goals: String = v.goal("wares")
		if kept != "":
			goals += v.goal("keepsake")
		v.controls.toast("%s — %d Nex. %s%s%s" % [w[0], int(w[1]), w[2], kept, goals])
	return true
