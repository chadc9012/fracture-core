extends RefCounted
## Safe zones and fast travel (owner, Dec 1: "fast travel system you have to visit area first and locate a safe zone in
## area to fast travel next time do it all over again").
##
## Every region (a map with places) has one to three safe zones, picked from its own places (a village, an outpost, a camp,
## the airport, a station or port ... never a hazard, a lava field or ruins), spread apart. They start unknown. Fast
## travel goes only to a safe zone you have found: walk within RADIUS of it on foot (arrival_view.gd) and it is yours for
## good. A region where you have found none is entered on foot at its border, far from its safe zones, and you find one
## there; then the next region, the same again.
##
## Found safe zones live in the profile (gear_store.gd profile_load / profile_save) under "safe_zones": ["map:poi", ...].
## Inside a found safe zone the operator takes no damage and the hull and ammo come back (arrival_view.gd); going down
## brings you back at the nearest one found in that region.
##
## Rules only (no nodes): the arrival view, the planet map (planet_view.gd), the land's map (region_map.gd activities) and
## main.gd `_fast_travel` all read them.

## how close you must walk to a safe zone to find it, and the area that is safe once found (metres)
const RADIUS := 24.0
const KEY := "safe_zones"
## the kinds of place that can be a safe zone, best first
const CATS := ["village", "outpost", "camp", "airport", "station", "port", "dock", "terminal", "civic", "park", "temple",
	"research", "mall", "university", "school", "store", "landmark", "viewpoint", "lake", "falls"]
const MAX_PER_REGION := 3

static var _cache := {}

## this region's safe zones, always the same: [{ "map", "id", "name", "cat", "x", "z" }] in map coordinates
static func zones(map_id: String) -> Array:
	if _cache.has(map_id):
		return _cache[map_id]
	var out := pick(map_id, Data.map(map_id))
	_cache[map_id] = out
	return out

## the pick itself, from a map's data (the tests feed it maps directly)
static func pick(map_id: String, md: Dictionary) -> Array:
	var out: Array = []
	var pois: Array = md.get("pois", [])
	if pois.is_empty():
		return out
	var span := float(md.get("bounds", {}).get("span", 480.0))
	var sep := span * 0.28
	var limit := MAX_PER_REGION if span >= 380.0 else 2
	var cands: Array = pois.filter(func(p): return String(p.get("cat", "")) in CATS and not String(p.get("id", "")).is_empty())
	cands.sort_custom(func(a, b):
		var ia := CATS.find(String(a.cat))
		var ib := CATS.find(String(b.cat))
		if ia != ib:
			return ia < ib
		if int(a.get("rank", 9)) != int(b.get("rank", 9)):
			return int(a.get("rank", 9)) < int(b.get("rank", 9))
		return String(a.id) < String(b.id))
	for p in cands:
		var at := Vector2(float(p.x), float(p.z))
		if out.any(func(z): return Vector2(z.x, z.z).distance_to(at) < sep):
			continue
		out.append(_zone(map_id, p))
		if out.size() >= limit:
			break
	if out.is_empty():
		# a region of only hazards and ruins still gets one: the place nearest its middle
		var b: Dictionary = md.get("bounds", {})
		var centre := Vector2(float(b.get("x0", 0)) + span * 0.5, float(b.get("z0", 0)) + span * 0.5)
		var best: Dictionary = {}
		for p in pois:
			if best.is_empty() or Vector2(float(p.x), float(p.z)).distance_to(centre) < Vector2(float(best.x), float(best.z)).distance_to(centre):
				best = p
		out.append(_zone(map_id, best))
	return out

static func _zone(map_id: String, p: Dictionary) -> Dictionary:
	return { "map": map_id, "id": String(p.id), "name": String(p.name), "cat": String(p.get("cat", "")),
		"x": float(p.x), "z": float(p.z) }

static func zone(map_id: String, poi_id: String) -> Dictionary:
	for z in zones(map_id):
		if String(z.id) == poi_id:
			return z
	return {}

static func is_zone(map_id: String, poi_id: String) -> bool:
	return not zone(map_id, poi_id).is_empty()

# ---------------- what you have found (the profile) ----------------
static func found_keys(p: Dictionary) -> Array:
	var v: Variant = p.get(KEY, [])
	return v if v is Array else []

static func is_found(p: Dictionary, map_id: String, poi_id: String) -> bool:
	return found_keys(p).has("%s:%s" % [map_id, poi_id])

## the safe zones found in this region, in the region's own order
static func found_in(p: Dictionary, map_id: String) -> Array:
	return zones(map_id).filter(func(z): return is_found(p, map_id, String(z.id)))

## records a find; true if it is new
static func discover(p: Dictionary, map_id: String, poi_id: String) -> bool:
	if poi_id == "" or is_found(p, map_id, poi_id) or not is_zone(map_id, poi_id):
		return false
	var keys := found_keys(p).duplicate()
	keys.append("%s:%s" % [map_id, poi_id])
	p[KEY] = keys
	return true

## can fast travel land here? Only on a safe zone you have found.
static func can_fast_travel(p: Dictionary, map_id: String, poi_id: String) -> bool:
	return poi_id != "" and is_found(p, map_id, poi_id)

## the safe zone a map point stands in (found or not), or {}
static func zone_at(map_id: String, at: Vector2, radius := RADIUS) -> Dictionary:
	for z in zones(map_id):
		if Vector2(z.x, z.z).distance_to(at) <= radius:
			return z
	return {}

## the nearest found safe zone in this region to a map point, or {}
static func nearest_found(p: Dictionary, map_id: String, at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for z in found_in(p, map_id):
		if best.is_empty() or Vector2(z.x, z.z).distance_to(at) < Vector2(best.x, best.z).distance_to(at):
			best = z
	return best

## the border entry for a region you travel to without a found safe zone: of the given points (map coordinates, the
## land around the edge), the one farthest from every safe zone, so the walk in is a search, not a step
static func border_pick(map_id: String, points: Array) -> Variant:
	var best: Variant = null
	var best_d := -1.0
	for pt in points:
		var d := INF
		for z in zones(map_id):
			d = minf(d, (pt as Vector2).distance_to(Vector2(z.x, z.z)))
		if d > best_d:
			best_d = d
			best = pt
	return best

## "2 / 3 safe zones found" for the panels
static func tally(p: Dictionary, map_id: String) -> String:
	var n := zones(map_id).size()
	return "%d / %d SAFE ZONE%s FOUND" % [found_in(p, map_id).size(), n, "" if n == 1 else "S"]
