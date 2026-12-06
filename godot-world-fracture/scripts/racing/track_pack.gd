extends RefCounted
## Track Pack 01 (the owner's eight tracks, Nov 11: docs/reference/racing/track-pack-01/): the centre lines and checkpoints
## come from their tracks.json (copied to data/track_pack_01.json), full scale — 12 to 86 km a lap. What the game adds per
## track is here: where it is, the time of day, laps (the board's range; the lobby picks), the prize, the rivals, and the
## width it's driven at. The owner's meshes are 38–75 m wide (NOTES.md flags that as a modelling default, three to six
## times a real road); `width` is the driven width and `owner_width` keeps theirs — change one number to go back.
## track.gd turns a def into a Track like any venue; pack_venue.gd builds the scenery. Pure, no nodes.

const DATA := "res://data/track_pack_01.json"
## the racing board's three tracks beyond the pack (no route files came with them: tools/make_board_tracks.py lays them
## out at the board's lengths)
const DATA_BOARD := "res://data/track_pack_board.json"

const TRACKS := {
	"neon-midnight-run": { "src": "Neon_Midnight_Run", "region": "Neon City", "style": "Underground street circuit",
		"env": "city", "laps": 3, "lap_range": [3, 5], "width": 16.0, "prize": [6000, 3000, 1500, 500],
		"rivals": ["Ghost", "Vex", "Nightjar"] },
	"neon-ring-express": { "src": "Neon_Ring_Express", "region": "Neon City", "style": "Elevated highway circuit",
		"env": "highway-night", "laps": 3, "lap_range": [3, 7], "width": 20.0, "prize": [9000, 4500, 2200, 700],
		"rivals": ["Nightjar", "Sable", "Vex"] },
	"nexus-grand-prix": { "src": "Nexus_Grand_Prix", "region": "Nexus City", "style": "Professional city circuit",
		"env": "circuit", "laps": 5, "lap_range": [5, 10], "width": 16.0, "prize": [15000, 7500, 3800, 1200],
		"rivals": ["K. Voss", "Mara Lin", "D. Okafor"] },
	"nexus-outlaw-highway": { "src": "Nexus_Outlaw_Highway", "region": "Nexus Region", "style": "Highway run",
		"env": "highway", "laps": 1, "lap_range": [1, 2], "width": 20.0, "prize": [9000, 4500, 2200, 700],
		"rivals": ["Rook", "Sable", "Kilo"] },
	"glass-flats-rally": { "src": "Glass_Flats_Rally", "region": "Solara Desert", "style": "Desert rally",
		"env": "desert", "laps": 1, "lap_range": [1, 1], "width": 22.0, "prize": [20000, 10000, 5000, 1500],
		"rivals": ["Dune", "Marlin", "Rook"], "offroad": true },
	"frostveil-summit": { "src": "Frostveil_Summit", "region": "Frostveil", "style": "Mountain and glacier",
		"env": "snow", "laps": 2, "lap_range": [2, 4], "width": 14.0, "prize": [18000, 9000, 4500, 1400],
		"rivals": ["Ryu", "Sable", "Juno"], "offroad": true },
	"azure-coastal-rush": { "src": "Azure_Coastal_Rush", "region": "Azure Isles", "style": "Coastal road",
		"env": "coast", "laps": 3, "lap_range": [3, 6], "width": 16.0, "prize": [12000, 6000, 3000, 900],
		"rivals": ["Marlin", "Juno", "Reef"] },
	"azure-hover-challenge": { "src": "Azure_Hover_Challenge", "region": "Azure Isles", "style": "Water and hovercraft",
		"env": "water", "laps": 3, "lap_range": [3, 5], "width": 30.0, "prize": [11000, 5500, 2700, 800],
		"rivals": ["Reef", "Marlin", "Juno"], "hover": true },
	"eldergrove-circuit": { "src": "Eldergrove_Circuit", "region": "Eldergrove", "style": "Forest / technical",
		"env": "forest", "laps": 3, "lap_range": [3, 6], "width": 14.0, "prize": [14000, 7000, 3500, 1100],
		"rivals": ["Ryu", "Juno", "Rook"] },
	"obsidian-volcano-run": { "src": "Obsidian_Volcano_Run", "region": "Obsidian Reach", "style": "Volcanic / endurance",
		"env": "volcano", "laps": 2, "lap_range": [2, 4], "width": 16.0, "prize": [22000, 11000, 5500, 1700],
		"rivals": ["Dune", "Sable", "Nightjar"], "offroad": true },
	"shattered-expanse-gp": { "src": "Shattered_Expanse_GP", "region": "Shattered Expanse", "style": "Fracture / high risk",
		"env": "fracture", "laps": 3, "lap_range": [3, 7], "width": 16.0, "prize": [24000, 12000, 6000, 1800],
		"rivals": ["Ghost", "Nightjar", "Vex"] },
}

## the World Street Championship's six tracks (owner, Dec 5: "use this link to design races in game";
## docs/racing-championship-design.md), laid out by tools/make_street_series.py to the design's routes, lengths and
## named checkpoints. Sprints (`open`) run from a start line to a finish line somewhere else; `round` is their place in
## the season (street_championship.gd); `field` is the design's grid (race_view.gd fits it to the device); `night` the
## design's night-only race; `tight` drives the city's corners the street circuit's way (looks further ahead, brakes harder).
const DATA_SERIES := "res://data/street_series.json"
const SERIES := {
	"wsc-neon-rush": { "src": "WSC_Neon_Rush", "round": 1, "region": "Neon City", "style": "Night street circuit",
		"env": "city", "laps": 3, "lap_range": [3, 3], "width": 16.0, "field": 12, "difficulty": "Medium–Hard",
		"prize": [8000, 4000, 2000, 800], "skill": [0.84, 0.93], "tight": true,
		"blurb": "Neon Plaza, the financial boulevard, the tunnel, the shopping hairpin, the chicane, the expressway. The last waterfront corner narrows." },
	"wsc-coastal-pursuit": { "src": "WSC_Coastal_Pursuit", "round": 2, "region": "Nexus Coast", "style": "Coastal highway sprint",
		"env": "coast", "laps": 1, "lap_range": [1, 1], "width": 16.0, "field": 12, "difficulty": "Medium",
		"prize": [9000, 4500, 2200, 900], "skill": [0.85, 0.93], "tight": true,
		"blurb": "Flat out on the coast highway, then the cliffs, the ocean bridge and the lighthouse hairpin." },
	"wsc-skyline-showdown": { "src": "WSC_Skyline_Showdown", "round": 3, "region": "Neon City", "style": "Elevated highway sprint",
		"env": "highway-night", "laps": 1, "lap_range": [1, 1], "width": 18.0, "field": 16, "difficulty": "Hard",
		"prize": [11000, 5500, 2700, 1000], "skill": [0.87, 0.96], "tight": true,
		"blurb": "Up onto the expressway, through the three-level interchange, over the bridge and down to the waterfront." },
	"wsc-midnight-run": { "src": "WSC_Midnight_Run", "round": 4, "region": "Neon City", "style": "Underground sprint · night only",
		"env": "city", "laps": 1, "lap_range": [1, 1], "width": 12.0, "field": 10, "difficulty": "Hard", "night": true,
		"legal": false, "prize": [14000, 7000, 3500, 1200], "skill": [0.88, 0.97], "tight": true,
		"blurb": "Warehouses, the garage ramps, the service tunnel, the freight yard and the flood channel, to a finish nobody advertises." },
	"wsc-nexus-grand-prix": { "src": "WSC_Nexus_Grand_Prix", "round": 5, "region": "Nexus City", "style": "Professional circuit",
		"env": "circuit", "laps": 5, "lap_range": [5, 5], "width": 15.0, "field": 16, "difficulty": "Hard",
		"prize": [18000, 9000, 4500, 1500], "skill": [0.88, 0.97], "tight": true,
		"blurb": "The sanctioned Grand Prix: pit straight, Civic Plaza hairpin, the hotel esses, the waterfront straight, the marina hairpin." },
	"wsc-mountain-king": { "src": "WSC_Mountain_King", "round": 6, "region": "Ember Peaks", "style": "Mountain sprint",
		"env": "mountain", "laps": 1, "lap_range": [1, 1], "width": 10.0, "field": 10, "difficulty": "Expert",
		"prize": [25000, 12000, 6000, 2000], "skill": [0.9, 0.99], "tight": true,
		"blurb": "From the village to the summit, 600 m up: hairpins, the cliff tunnel, the narrow bridge. One mistake costs places." },
}
## the season's drivers (the street crews and the pro teams the game already has), fastest last
const SERIES_DRIVERS := ["Kilo", "Reef", "Dune", "Juno", "Marlin", "Rook", "Ryu", "Sable", "D. Okafor", "Mara Lin",
	"Vex", "Nightjar", "K. Voss", "Ghost", "Ash Calder"]

static func series_ids() -> Array:
	var out := SERIES.keys()
	out.sort_custom(func(a, b): return int(SERIES[a].round) < int(SERIES[b].round))
	return out

static var _cache := {}

static func ids() -> Array:
	return TRACKS.keys()

static func has(id: String) -> bool:
	return TRACKS.has(id) or SERIES.has(id)

static func _entry(id: String) -> Dictionary:
	return TRACKS.get(id, SERIES.get(id, {}))

## the owner's data for one track: {name, target_km, environment, road_width_m, centerline_xyz, checkpoints}
static func source(id: String) -> Dictionary:
	if _cache.is_empty():
		for path in [DATA, DATA_BOARD, DATA_SERIES]:
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var d: Variant = JSON.parse_string(f.get_as_text())
				if d is Dictionary:
					for t in d.get("tracks", []):
						_cache[String(t.id)] = t
	return _cache.get(String(_entry(id).get("src", "")), {})

## a track.gd def: the owner's centre line as the control points (closed), the start at their checkpoint 0
static func def(id: String) -> Dictionary:
	var t: Dictionary = _entry(id)
	var src := source(id)
	if t.is_empty() or src.is_empty():
		return {}
	var d := t.duplicate(true)
	d.name = String(src.name)
	d.kind = "pack"
	d.points = src.centerline_xyz
	d.checkpoints = src.get("checkpoints", [])
	d.owner_width = float(src.get("road_width_m", 0.0))
	d.target_km = float(src.get("target_km", 0.0))
	d.start = 0.0
	if SERIES.has(id):
		d.series = "street"
		d.rivals = SERIES_DRIVERS
		d.checkpoint_names = src.get("checkpoint_names", [])
		d.features = src.get("features", [])
		d.open = bool(src.get("open", false))
		if d.open:
			# a sprint: the grid sits on the run-up before its start line, the finish line at its own control point
			# (track.gd measures them along the road)
			d.start_point = int(src.start_point)
			d.finish_point = int(src.finish_point)
	return d
