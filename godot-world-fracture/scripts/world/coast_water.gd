extends RefCounted
## The sea, on the owner's ocean_shoreline_water.gdshader (Dec 6, docs/reference/coast-code-dec6): one place that makes
## the material for every coast (the lands, Ocean Drive, Sunset Beach, the royale island), with his wave normals and his
## colours — shallow (0.05, 0.78, 0.86) to deep (0.015, 0.09, 0.24) — or, on a land with one of his destination presets
## (destination_switcher.gd), that preset's shallow / deep and foam depth.

const SHADER := "res://shaders/ocean_shoreline_water.gdshader"
const SHALLOW := Color(0.05, 0.78, 0.86)
const DEEP := Color(0.015, 0.09, 0.24)

static func material(land := "", night := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	if ResourceLoader.exists("res://textures/water/wave_normal_a.png"):
		m.set_shader_parameter("wave_normal_a", load("res://textures/water/wave_normal_a.png"))
		m.set_shader_parameter("wave_normal_b", load("res://textures/water/wave_normal_b.png"))
	var shallow := SHALLOW
	var deep := DEEP
	var p: Dictionary = preload("res://scripts/world/destination_switcher.gd").for_land(land)
	if not p.is_empty():
		shallow = p.shallow
		deep = p.deep
		m.set_shader_parameter("foam_depth_max", float(p.foam_depth))
	colours(m, shallow, deep, night)
	return m

## his two colours, darkened for a moonlit sea at night (the switcher's rule)
static func colours(m: ShaderMaterial, shallow: Color, deep: Color, night := false) -> void:
	m.set_shader_parameter("shallow_color", shallow * (0.38 if night else 1.0))
	m.set_shader_parameter("deep_color", deep * (0.6 if night else 1.0))

## the beach under it, on the owner's beach_shoreline_terrain.gdshader (Dec 6): his bands from seabed through the dark glossy
## wet sand to matte dry sand, keyed to the same water level as the sea (his note: keep them identical), with real sand
## and rock normal maps (Poly Haven, already in the game) in his two normal slots
static func sand_material(water_level: float, dry := Color(0.84, 0.74, 0.54)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/beach_shoreline_terrain.gdshader")
	m.set_shader_parameter("water_level", water_level)
	m.set_shader_parameter("dry_sand_albedo", dry)
	if ResourceLoader.exists("res://textures/pbr/coast_sand_01_nor.jpg"):
		m.set_shader_parameter("sand_normal_map", load("res://textures/pbr/coast_sand_01_nor.jpg"))
	if ResourceLoader.exists("res://textures/pbr/rock_face_03_nor.jpg"):
		m.set_shader_parameter("rock_normal_map", load("res://textures/pbr/rock_face_03_nor.jpg"))
	return m
