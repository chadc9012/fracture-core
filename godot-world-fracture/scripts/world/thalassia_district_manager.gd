extends Node
## Thalassia's seven districts (owner's notes, Dec 6 15:27: docs/reference/thalassia-dec6/notes-district-systems.txt), with
## the owner's code as given plus `locate()` (which district a point is in) and each district's accent colour.

signal district_changed(district_id: String, is_pressurized: bool, depth_m: float)

@export var progression_manager: Node
@export var default_district: String = "thalassia_central"

var districts: Dictionary = {
	"thalassia_central": {"label": "Thalassia Central", "depth_m": 1200.0, "pressurized": true, "danger": 1},
	"ocean_heights": {"label": "Ocean Heights", "depth_m": 1150.0, "pressurized": true, "danger": 1},
	"neptune_plaza": {"label": "Neptune Plaza", "depth_m": 1180.0, "pressurized": true, "danger": 1},
	"abyssal_harbor": {"label": "Abyssal Harbor", "depth_m": 1250.0, "pressurized": false, "danger": 2},
	"deepwater_research": {"label": "Deepwater Research", "depth_m": 1450.0, "pressurized": true, "danger": 3},
	"triton_entertainment": {"label": "Triton Entertainment", "depth_m": 1220.0, "pressurized": true, "danger": 1},
	"the_abyss": {"label": "The Abyss", "depth_m": 2100.0, "pressurized": false, "danger": 5}
}

## the owner's colour code: civic and commercial hubs cyan/white, industrial and research amber/teal, the Abyss dark deep-sea
const ACCENTS := {
	"thalassia_central": Color(0.7, 0.97, 1.0), "ocean_heights": Color(0.55, 0.9, 1.0), "neptune_plaza": Color(0.4, 0.85, 1.0),
	"triton_entertainment": Color(0.6, 0.8, 1.0), "abyssal_harbor": Color(1.0, 0.72, 0.28), "deepwater_research": Color(0.3, 0.9, 0.8),
	"the_abyss": Color(0.12, 0.2, 0.5)
}

## the game's places that make up each district (poi ids in generated/maps/thalassia.json; "area:" a named area)
const PLACES := {
	"thalassia_central": ["th-central-plaza", "th-royal-palace", "thal-curator"],
	"ocean_heights": ["area:Residential District", "th-garden"],
	"neptune_plaza": ["th-market", "th-arcadia"],
	"abyssal_harbor": ["th-port", "base-04"],
	"deepwater_research": ["th-research", "th-aqua-farms"],
	"triton_entertainment": ["th-entertainment"],
}

var current_district_id: String = ""
## district id -> [Vector2] points (the region's local ground plane), set by setup()
var sites: Dictionary = {}
var dome_c := Vector2.ZERO
var dome_r := 85.0

func _ready() -> void:
	enter_district(default_district)

func enter_district(district_id: String) -> void:
	if not districts.has(district_id):
		return
	current_district_id = district_id
	var info: Dictionary = districts[district_id]
	var pressurized: bool = bool(info.get("pressurized", true))
	var depth_m: float = float(info.get("depth_m", 1200.0))

	if progression_manager != null and progression_manager.has_method("set_destination"):
		progression_manager.call("set_destination", district_id)

	district_changed.emit(district_id, pressurized, depth_m)

## `pts`: place key (poi id, or "area:<name>") -> local Vector2; `c`, `r`: the dome
func setup(pts: Dictionary, c: Vector2, r: float) -> void:
	dome_c = c
	dome_r = r
	sites.clear()
	for id in PLACES:
		sites[id] = []
		for key in PLACES[id]:
			if pts.has(key):
				sites[id].append(pts[key])

## the district a local point (x, z) is in: the nearest place's district inside the dome, the Abyss outside it
func locate(p: Vector2) -> String:
	if p.distance_to(dome_c) > dome_r:
		return "the_abyss"
	var best := default_district
	var bd := INF
	for id in sites:
		for q: Vector2 in sites[id]:
			var d := p.distance_to(q)
			if d < bd:
				bd = d
				best = id
	return best

func accent(id: String) -> Color:
	return ACCENTS.get(id, Color(0.5, 0.9, 1.0))
