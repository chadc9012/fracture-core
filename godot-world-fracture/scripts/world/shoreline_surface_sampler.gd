class_name ShorelineSurfaceSampler
extends Node
## The owner's shoreline surface sampler, as he sent it (Dec 6): rock / submerged sand / wet sand / dry sand / coastal
## grass from height over the water and the ground's slope, with grip and dirt rates.

@export var water_level: float = 0.0
@export var wet_band_height: float = 1.35
@export var dry_sand_height: float = 5.5

func get_shoreline_surface(world_pos: Vector3, ground_normal: Vector3 = Vector3.UP) -> Dictionary:
	var h_above := world_pos.y - water_level

	if ground_normal.y < 0.62:
		return {"tag": "rock", "wetness": 0.0, "grip_mult": 0.88, "dirt_rate": 0.15}

	if h_above < 0.0:
		return {"tag": "submerged_sand", "wetness": 1.0, "grip_mult": 0.55, "dirt_rate": 0.4}

	if h_above <= wet_band_height:
		var wet := 1.0 - (h_above / maxf(wet_band_height, 0.01))
		return {"tag": "wet_sand", "wetness": wet, "grip_mult": lerpf(0.74, 0.82, wet), "dirt_rate": 0.85}

	if h_above <= dry_sand_height:
		return {"tag": "dry_sand", "wetness": 0.0, "grip_mult": 0.68, "dirt_rate": 1.15}

	return {"tag": "coastal_grass", "wetness": 0.0, "grip_mult": 0.84, "dirt_rate": 0.65}
