extends RefCounted
## THE ROAD GRAMMAR (owner, Dec 5 list: "Roads: highways with on- and off-ramps, dividers, dirt roads, side roads, alleys,
## sidewalks — read as real"). Pure: what a region road is built as, from its map class, its width and whether it runs
## through a town (buildings within TOWN_M of it). region_3d.gd `_build_road_grammar` draws the kerbs, sidewalks and
## dividers; `_build_road_markings_batch_19_43` paints to the kind.
##   avenue   a main road TOWN-side and AVENUE_W wide or more: a raised planted divider down the middle, a lane dash
##            either side of it, sidewalks
##   main     a two-way main road: a double centre line, edge lines; sidewalks in town
##   side     a side street (6 m+): a centre dash; sidewalks in town
##   alley    a narrow street in town: no paint, no sidewalks, the walls close on it
##   lane     a narrow street out of town: no paint, no sidewalks
##   country  a main road out of town: centre and edge lines, no sidewalks
##   dirt     a track (ruts, region_3d `_build_tracks`); trail a footpath; highway its own deck, barriers and ramps
## Bridges keep their own deck and railings; the sidewalks stop at them, and wherever another road crosses (the junction).

const TOWN_M := 35.0          # buildings this near a road make it a town road
const AVENUE_W := 9.5         # m: a main road this wide in town is divided
const SIDE_W := 6.0           # m: a street this wide is a side street, narrower an alley (in town) or a lane
const KERB_H := 0.15          # m the sidewalk stands over the road
const MEDIAN_W := 1.6         # m of divider
const SIDEWALK := { "avenue": 3.2, "main": 2.6, "side": 2.0 }

static func kind(cls: String, w: float, town: bool) -> String:
	match cls:
		"main":
			if town:
				return "avenue" if w >= AVENUE_W else "main"
			return "country"
		"street":
			if w >= SIDE_W:
				return "side"
			return "alley" if town else "lane"
		"track":
			return "dirt"
		"trail":
			return "trail"
		"highway":
			return "highway"
	return cls

## what to build: sidewalk m each side (0 none), median m (0 none), centre paint ("double", "dash", ""), lane dashes at
## these offsets from the centre (m), edge lines
static func profile(k: String, w: float) -> Dictionary:
	var p := { "sidewalk": float(SIDEWALK.get(k, 0.0)), "median": 0.0, "centre": "", "lanes": [], "edges": false }
	match k:
		"avenue":
			p.median = MEDIAN_W
			# two lanes each way when there is room, one when not: the dash between them
			var each := (w - MEDIAN_W) * 0.5
			if each >= 6.0:
				p.lanes = [-(MEDIAN_W * 0.5 + each * 0.5), MEDIAN_W * 0.5 + each * 0.5]
			p.edges = true
		"main", "country":
			p.centre = "double"
			p.edges = true
		"side":
			p.centre = "dash"
	return p

## how far a point of a road is from its nearest building (the town test): `buildings` = [Vector2 centre, radius]
static func town_at(q: Vector2, buildings: Array) -> bool:
	for b: Array in buildings:
		if q.distance_to(b[0] as Vector2) - float(b[1]) < TOWN_M:
			return true
	return false

## a road is a town road when most of its length is: `samples` of its points tested
static func is_town(samples: Array, buildings: Array) -> bool:
	if samples.is_empty():
		return false
	var n := 0
	for q: Vector2 in samples:
		if town_at(q, buildings):
			n += 1
	return n * 2 >= samples.size()
