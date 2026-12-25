extends RefCounted
## The weather (owner, Nov 28: "Add wind a breeze and all weather types"). Pure rules, no nodes: which weather a region
## has at a moment, how strong the wind blows and from where, and how two weathers blend while one gives way to the next.
## The views draw it (region_weather.gd: rain, snow, hail, dust, ash, fog, the darker sky, lightning, the sound) and the
## shaders read the wind from the `wind` shader global (project.godot [shader_globals]): grass, trees and water sway
## and roll with it.
##
## The weather changes every SLOT seconds on the device clock and is the same for everyone in a region at that moment
## (a hash of region + slot, not a random roll), so co-op players and a reloaded save see the same sky. Each region
## draws from its CLIMATE's weights; a slot keeps the previous weather about half the time, so spells last.
##
## A type's numbers are its full strength: `wind` m/s (low..high, gusting between), `cloud` 0..1 (dims the sun and the
## sky), `fog` 0..1, and the precipitation / particles 0..1 (`rain`, `snow`, `hail`, `dust`, `ash`), `bolt` (lightning),
## `wet` (sheen on the ground).

const SLOT := 1200.0        # 20 minutes a spell
const BLEND := 90.0         # seconds one weather takes to give way to the next
const STAY := 0.45          # chance a slot keeps the weather before it

const TYPES := {
	"clear": { "name": "CLEAR", "wind": [1.0, 3.0], "cloud": 0.05, "fog": 0.0 },
	"breezy": { "name": "BREEZY", "wind": [5.0, 9.0], "cloud": 0.15, "fog": 0.0 },
	"cloudy": { "name": "CLOUDY", "wind": [3.0, 6.0], "cloud": 0.5, "fog": 0.05 },
	"overcast": { "name": "OVERCAST", "wind": [2.0, 5.0], "cloud": 0.85, "fog": 0.15 },
	"fog": { "name": "FOG", "wind": [0.0, 1.5], "cloud": 0.6, "fog": 1.0, "wet": 0.3 },
	"drizzle": { "name": "DRIZZLE", "wind": [2.0, 4.0], "cloud": 0.75, "fog": 0.2, "rain": 0.3, "wet": 0.6 },
	"rain": { "name": "RAIN", "wind": [4.0, 8.0], "cloud": 0.85, "fog": 0.25, "rain": 0.75, "wet": 1.0 },
	"thunderstorm": { "name": "THUNDERSTORM", "wind": [8.0, 15.0], "cloud": 1.0, "fog": 0.3, "rain": 1.0, "bolt": 1.0, "wet": 1.0 },
	"hail": { "name": "HAIL", "wind": [6.0, 11.0], "cloud": 0.9, "fog": 0.15, "rain": 0.3, "hail": 1.0, "wet": 0.7 },
	"snow": { "name": "SNOW", "wind": [1.0, 4.0], "cloud": 0.7, "fog": 0.25, "snow": 0.6 },
	"blizzard": { "name": "BLIZZARD", "wind": [12.0, 20.0], "cloud": 1.0, "fog": 0.8, "snow": 1.0 },
	"sandstorm": { "name": "SANDSTORM", "wind": [12.0, 22.0], "cloud": 0.4, "fog": 0.9, "dust": 1.0 },
	"ashfall": { "name": "ASHFALL", "wind": [2.0, 5.0], "cloud": 0.8, "fog": 0.45, "ash": 1.0 },
}
const ORDER := ["clear", "breezy", "cloudy", "overcast", "fog", "drizzle", "rain", "thunderstorm", "hail", "snow",
	"blizzard", "sandstorm", "ashfall"]
## what a weather blends: every numeric key a type can carry (missing = 0)
const KEYS := ["cloud", "fog", "rain", "snow", "hail", "dust", "ash", "bolt", "wet"]

## weights per climate (they need not sum to anything)
const CLIMATES := {
	"temperate": { "clear": 30, "breezy": 15, "cloudy": 20, "overcast": 10, "fog": 5, "drizzle": 7, "rain": 8, "thunderstorm": 3, "hail": 2 },
	"city": { "clear": 28, "breezy": 12, "cloudy": 20, "overcast": 12, "fog": 6, "drizzle": 8, "rain": 9, "thunderstorm": 4, "hail": 1 },
	"forest": { "clear": 22, "breezy": 12, "cloudy": 18, "overcast": 12, "fog": 12, "drizzle": 10, "rain": 9, "thunderstorm": 4, "hail": 1 },
	"coast": { "clear": 30, "breezy": 25, "cloudy": 15, "overcast": 5, "fog": 7, "drizzle": 6, "rain": 7, "thunderstorm": 5 },
	"frozen": { "clear": 15, "breezy": 5, "cloudy": 10, "overcast": 10, "fog": 5, "snow": 35, "blizzard": 20 },
	"desert": { "clear": 45, "breezy": 20, "cloudy": 6, "sandstorm": 25, "fog": 0, "thunderstorm": 2 },
	"volcanic": { "overcast": 20, "ashfall": 35, "thunderstorm": 25, "cloudy": 12, "clear": 8 },
	"storm": { "thunderstorm": 55, "rain": 25, "overcast": 10, "hail": 5, "breezy": 5 },
	"swamp": { "fog": 30, "drizzle": 20, "rain": 15, "overcast": 15, "thunderstorm": 12, "cloudy": 8 },
	"high": { "clear": 30, "breezy": 30, "cloudy": 15, "fog": 10, "snow": 10, "hail": 5 },
}
const REGION_CLIMATE := {
	"nexus": "city", "neon-city": "city", "neon": "city", "nexus-region": "city", "riverdale": "temperate",
	"old-harrow": "temperate", "goldenreach": "temperate", "veridan": "forest", "verdant": "forest", "eldergrove": "forest",
	"thalassia": "coast", "azure-isles": "coast", "shattered-reefs": "coast",
	"frostspire": "frozen", "frostveil": "frozen", "aurora-gate": "frozen",
	"wastelands": "desert", "solara": "desert", "horizon-gate": "desert", "crystal-badlands": "desert",
	"ember": "volcanic", "storm": "storm", "swamps": "swamp", "skyhaven": "high",
}

## look-dev override: a type id here wins over everything ("" = none)
static var forced := ""
const Settings := preload("res://scripts/front/settings_store.gd")

## the type held for this moment: the look-dev override, else the player's Settings → Weather (LIVE = "")
static func held() -> String:
	if TYPES.has(forced):
		return forced
	var pref := String(Settings.get_value("weather"))
	return pref if TYPES.has(pref) else ""

static func climate_of(region: String) -> String:
	return REGION_CLIMATE.get(region, "temperate")

static func label(type: String) -> String:
	return String(TYPES.get(type, TYPES.clear).name)

## the weather a region has in one slot (deterministic)
static func pick(region: String, slot: int) -> String:
	# walk back while the coin says "stay", at most a few slots, then draw from the climate at the slot it stopped on
	var s := slot
	for i in 6:
		if _roll(region, s, 1) >= STAY:
			break
		s -= 1
	var weights: Dictionary = CLIMATES[climate_of(region)]
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var r := _roll(region, s, 2) * total
	var got := "clear"
	for k in ORDER:
		if not weights.has(k):
			continue
		r -= float(weights[k])
		if r < 0.0:
			got = k
			break
	# rain comes on rain days only (owner, Dec 5): on a dry day the rain clouds gather and don't break
	if rains(got) and not rain_day(region, floori(s * SLOT / 86400.0)):
		for k in (["cloudy", "overcast"] if got == "drizzle" else ["overcast", "cloudy"]):
			if weights.has(k):
				return k
		return "clear"
	return got

## the share of days it rains at all, by climate (a rain day still has its dry hours)
const RAIN_DAYS := { "temperate": 0.4, "city": 0.35, "forest": 0.5, "coast": 0.3, "frozen": 0.3, "desert": 0.15,
	"volcanic": 0.6, "storm": 1.0, "swamp": 0.7, "high": 0.4 }

## does it rain in this region on this day (days since the epoch, UTC; deterministic like the rest)
static func rain_day(region: String, day: int) -> bool:
	return _roll(region, day, 6) < float(RAIN_DAYS.get(climate_of(region), 0.4))

## a stable 0..1 from region, slot and a salt
static func _roll(region: String, slot: int, salt: int) -> float:
	# the string hash barely moves between neighbouring slots: a seeded PCG step mixes it into a fair draw
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d" % [region, slot, salt])
	return rng.randf()

## In winter where winter comes, what falls is snow: the rains turn to snow, the storms to blizzards.
static func wintry(type: String) -> String:
	match type:
		"drizzle", "rain", "hail": return "snow"
		"thunderstorm": return "blizzard"
	return type

## The weather at a moment: { type, from, mix (0..1 into `type`), name, wind (m/s), wind_dir (Vector2, where it blows
## to, map x/z), strength (0..1 of a gale), and every KEYS value blended between the two }.
static func state(region: String, unix_time: float, winter := false) -> Dictionary:
	var slot := floori(unix_time / SLOT)
	var hold := held()
	var type := hold if hold != "" else pick(region, slot)
	var from := type if hold != "" else pick(region, slot - 1)
	if winter:
		type = wintry(type)
		from = wintry(from)
	var into := clampf((unix_time - slot * SLOT) / BLEND, 0.0, 1.0)
	if from == type:
		into = 1.0
	var a: Dictionary = TYPES[from]
	var b: Dictionary = TYPES[type]
	var out := { "type": type, "from": from, "mix": into, "name": label(type) }
	for k in KEYS:
		out[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), into)
	# the wind: a speed inside the type's band that wanders over minutes, and a direction that turns slowly
	var wa: Array = a.wind
	var wb: Array = b.wind
	var lo := lerpf(float(wa[0]), float(wb[0]), into)
	var hi := lerpf(float(wa[1]), float(wb[1]), into)
	var wander := 0.5 + 0.5 * sin(unix_time / 137.0 + _roll(region, 0, 3) * TAU) * cos(unix_time / 311.0)
	var speed := lerpf(lo, hi, wander)
	var heading := _roll(region, slot, 4) * TAU * 0.35 + _roll(region, 0, 5) * TAU + sin(unix_time / 900.0) * 0.6
	out.wind = speed
	out.wind_dir = Vector2(cos(heading), sin(heading))
	out.strength = clampf(speed / 20.0, 0.0, 1.0)
	return out

## THE WEATHER THAT MATTERS (owner, Dec 5: "no wet road look unless it has rained that day; rain, wind and fog persist
## and change driving and visibility"). The ground's wetness comes from the region's own weather history (the same
## deterministic slots): every slot of rain soaks it toward that rain's `wet` (SOAK of the way a slot), every dry slot
## dries it (half gone every DRY_HALF s). Fog and cloud never wet it; only what falls as rain does. HISTORY slots back
## (a day) is all it remembers: a road that last saw rain yesterday morning is dry.
const SOAK := 0.6
const DRY_HALF := 5400.0
const HISTORY := 72
const DRY_BELOW := 0.04

## does this type rain on the road (drizzle, rain, a storm, hail)
static func rains(type: String) -> bool:
	return float(TYPES.get(type, {}).get("rain", 0.0)) > 0.0

## 0 (dry) .. 1 (soaked): how wet the ground is at this moment, from the rain of the last day
static func wetness(region: String, unix_time: float, winter := false) -> float:
	var hold := held()
	var slot := floori(unix_time / SLOT)
	var w := 0.0
	for s in range(slot - HISTORY, slot + 1):
		var t := hold if hold != "" else pick(region, s)
		if winter:
			t = wintry(t)
		var dur := SLOT if s < slot else maxf(0.0, unix_time - s * SLOT)
		var target := float(TYPES[t].get("wet", 0.0)) if rains(t) else 0.0
		if target > w:
			w = lerpf(w, target, 1.0 - pow(1.0 - SOAK, dur / SLOT))
		else:
			w *= pow(0.5, dur / DRY_HALF)
	return w if w >= DRY_BELOW else 0.0

## how well the tyres hold (1 dry; a soaked road, snow and hail take it down)
static func grip(st: Dictionary, wet: float) -> float:
	return clampf(1.0 - 0.3 * wet - 0.45 * float(st.get("snow", 0.0)) - 0.15 * float(st.get("hail", 0.0)), 0.35, 1.0)

## the crosswind's push on a car at speed (m/s, map x/z): a breeze does nothing, a gale shoves it across the lanes
static func crosswind(st: Dictionary) -> Vector2:
	var over := maxf(0.0, float(st.get("wind", 0.0)) - 7.0)
	var d: Vector2 = st.get("wind_dir", Vector2.ZERO)
	return d * over * 0.1

## how far eyes reach (a multiplier on sight): fog, snow, sand and heavy rain shorten it
static func sight(st: Dictionary) -> float:
	return clampf(1.0 - 0.55 * float(st.get("fog", 0.0)) - 0.15 * float(st.get("rain", 0.0)) - 0.2 * float(st.get("snow", 0.0)) - 0.2 * float(st.get("dust", 0.0)), 0.35, 1.0)

## The value the shaders read (project.godot `wind`): x, y = the direction it blows to (map x / z), z = strength 0..1,
## w = gust 0..1 for this instant (gust_t: seconds, any clock)
static func shader_wind(st: Dictionary, gust_t: float) -> Vector4:
	var d: Vector2 = st.get("wind_dir", Vector2(1, 0))
	var s := float(st.get("strength", 0.1))
	var gust := clampf(0.5 + 0.35 * sin(gust_t * 0.9) * sin(gust_t * 0.37 + 1.3) + 0.25 * sin(gust_t * 2.3), 0.0, 1.0)
	return Vector4(d.x, d.y, s, gust)

## set the global for every shader in the game (registered in project.godot [shader_globals]; never read it back with
## global_shader_parameter_get — that is editor-only and stalls the renderer)
## where the player stands for body_push (operator_player.gd sets it every step); w 0..1 = how fast they move
static func apply_player(at: Vector3, moving: float) -> void:
	RenderingServer.global_shader_parameter_set("player_pos", Vector4(at.x, at.y, at.z, clampf(moving, 0.0, 1.0)))

static func apply_wind(v: Vector4) -> void:
	last_wind = v
	RenderingServer.global_shader_parameter_set("wind", v)

## the last wind set (apply_wind), for scripts that move things with it (ambient_dust.gd's motes and drifting sand)
static var last_wind := Vector4(1.0, 0.0, 0.15, 0.5)

## the GLSL the swaying shaders share: `wind_push(world_pos, height_0_to_1, size_m)` is how far (world metres, x/z) the
## wind leans a point that stands `height` of the way up something `size` metres tall
const WIND_GLSL := """
global uniform vec4 wind;
vec2 wind_push(vec3 wpos, float hgt, float size) {
	float ph = wpos.x * 0.13 + wpos.z * 0.17;
	float sway = sin(TIME * (1.1 + wind.z * 1.4) + ph) * (0.25 + wind.z * 0.5);
	float lean = wind.z * (0.6 + 0.6 * wind.w);
	float bend = hgt * hgt * size * 0.045;
	return wind.xy * (lean + sway) * bend + vec2(-wind.y, wind.x) * sway * bend * 0.35;
}
// the player pushing through (owner, Dec 25: "Bumping branches and bushes out of the way while walking or running
// through them"): player_pos = xyz where they stand, w = how hard they move (0 standing .. 1 running). A point of
// something `reach` metres round the body is pushed out and down, more the higher up it is, more at a run.
global uniform vec4 player_pos;
vec3 body_push(vec3 wvert, float hgt, float reach) {
	vec2 d = wvert.xz - player_pos.xz;
	float dist = length(d);
	float dy = wvert.y - player_pos.y;
	if (dist > reach || dy < -0.5 || dy > 2.2) { return vec3(0.0); }
	float k = (1.0 - dist / reach);
	k = k * k * (0.55 + 0.45 * player_pos.w);
	vec2 out_dir = dist > 0.001 ? d / dist : vec2(1.0, 0.0);
	return vec3(out_dir.x, -0.6, out_dir.y) * k * reach * 0.75 * clamp(hgt, 0.0, 1.0);
}
"""
