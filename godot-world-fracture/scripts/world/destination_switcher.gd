extends RefCounted
## The owner's biome & destination switcher (sent Dec 5, destination_switcher.gd: "apply_biome_for_tag" — south_beach,
## long_beach, caribbean, volcanic_badlands), adapted to this game: each land has a BIOME tag and region_3d.gd applies
## its preset when the land loads — the water's shallow / deep colours and depth (the owner's depth_ocean.gdshader blend:
## mix(shallow, deep, pow(depth / max_depth, 0.65))), the wet sand's tint and band (the owner's beach_shore recipe:
## wet_band_height, wet_tint_mult), the dry sand's albedo, and the light (the owner's env_presets: warm gold for Miami,
## soft marine haze for Long Beach, crisp tropical daylight for the Caribbean, a dusk for the badlands).
## The owner's three beach fronts (Dec 5): South Beach (white / pale coral sand, a crisp dark damp band, translucent aqua
## with clean white wave lines, golden-hour light), Long Beach (golden-tan sand, a wide reflective swash zone, cooler
## blue-green / slate Pacific, marine haze), the Caribbean (ivory sand, a subtle wet band, crystal turquoise to sapphire).

## the owner's presets, his colours as he sent them; sand / wet band / light from his build recipe — the sand white on
## every beach since the owner's word (Dec 25: "beach sand should be white sand"); the volcanic land keeps its black
const PRESETS := {
	"south_beach": { "shallow": Color(0.06, 0.80, 0.82), "deep": Color(0.03, 0.24, 0.45), "wet_tint": Color(0.58, 0.56, 0.52),
		"sand": Color(0.97, 0.92, 0.83), "wet_band": 0.22, "max_depth": 9.0, "foam_depth": 0.35, "surf": 0.7,
		"sun_col": "#ffd49a", "haze": 0.0, "preset_mode": 0 },
	"long_beach": { "shallow": Color(0.11, 0.52, 0.58), "deep": Color(0.03, 0.16, 0.28), "wet_tint": Color(0.45, 0.40, 0.34),
		"sand": Color(0.96, 0.9, 0.8), "wet_band": 0.45, "max_depth": 14.0, "foam_depth": 0.45, "surf": 1.25,
		"sun_col": "#fff1dc", "haze": 0.0006, "preset_mode": 0 },
	"caribbean": { "shallow": Color(0.05, 0.85, 0.78), "deep": Color(0.01, 0.12, 0.36), "wet_tint": Color(0.60, 0.58, 0.54),
		"sand": Color(0.97, 0.93, 0.85), "wet_band": 0.16, "max_depth": 16.0, "foam_depth": 0.25, "surf": 0.35,
		"sun_col": "#fffaf0", "haze": 0.0, "preset_mode": 0 },
	"volcanic_badlands": { "shallow": Color(0.45, 0.12, 0.06), "deep": Color(0.08, 0.03, 0.04), "wet_tint": Color(0.28, 0.24, 0.22),
		"sand": Color(0.16, 0.15, 0.15), "wet_band": 0.2, "max_depth": 10.0, "foam_depth": 0.8,
		"sun_col": "", "haze": 0.0, "preset_mode": 1 },
}
## which land wears which preset (the owner: Neon City → South Beach, Nexus → GTA V's California / Long Beach, the
## isles → the Caribbean; Ember is his volcanic badlands)
const BIOME := { "neon-city": "south_beach", "nexus": "long_beach", "azure-isles": "caribbean", "shattered-reefs": "caribbean",
	"ember": "volcanic_badlands" }

static func biome_tag(land: String) -> String:
	return String(BIOME.get(land, ""))

## the owner's apply_biome_for_tag: the preset for a tag ({} for none)
static func apply_biome_for_tag(biome_tag: String) -> Dictionary:
	return PRESETS.get(biome_tag, {})

static func for_land(land: String) -> Dictionary:
	return apply_biome_for_tag(biome_tag(land))

## onto the land's materials: the water (depth_ocean blend) and the ground (sand albedo, wet band and tint). At night the
## water keeps the preset's hue darkened (a moonlit sea)
static func apply(land: String, water_mat: ShaderMaterial, ground_mat: ShaderMaterial, night: bool) -> bool:
	var p := for_land(land)
	if p.is_empty():
		return false
	if water_mat:
		var k := 0.38 if night else 1.0
		water_mat.set_shader_parameter("shallow_col", (p.shallow as Color) * k)
		water_mat.set_shader_parameter("deep_col", (p.deep as Color) * (0.6 if night else 1.0))
		water_mat.set_shader_parameter("max_depth", float(p.max_depth))
		water_mat.set_shader_parameter("foam_depth", float(p.foam_depth))
		water_mat.set_shader_parameter("surf_amt", float(p.get("surf", 1.0)))
	if ground_mat:
		var sc: Color = p.sand
		var wt: Color = p.wet_tint
		ground_mat.set_shader_parameter("sand_col", Vector3(sc.r, sc.g, sc.b))
		ground_mat.set_shader_parameter("wet_tint_mult", Vector3(wt.r, wt.g, wt.b) / maxf(0.01, (sc.r + sc.g + sc.b) / 3.0))
		ground_mat.set_shader_parameter("wet_band_height", float(p.wet_band))   # his per-beach band (his Dec 6 shader's default 1.35 m elsewhere)
	return true
