extends RefCounted
## Footprints in the sand (the owner's Dec 6 track code and his shoreline picture 01: footprints held in the dry sand,
## sharper and darker in the wet): his SurfaceTrackSpawner with a shoe print, a TrackEmitterHook per foot (his note: a
## hook per foot or wheel, its own emitter_id) and his ShorelineSurfaceSampler deciding wet / dry, fed from the operator's
## own footfalls (operator_player.gd `on_step`) where the ground is sand.
##
##   Footprints.attach(world, operator, water_level, func(p): return <is sand at p>)

const PRINT := "res://textures/tracks/footprint.png"

static func attach(world: Node3D, operator: Node, water_level: float, is_sand: Callable, wet_band := 1.35) -> SurfaceTrackSpawner:
	if not ResourceLoader.exists(PRINT):
		return null
	var sampler := ShorelineSurfaceSampler.new()
	sampler.water_level = water_level
	sampler.wet_band_height = wet_band
	world.add_child(sampler)
	var spawner := SurfaceTrackSpawner.new()
	spawner.track_texture = load(PRINT)
	spawner.track_size = Vector3(0.15, 0.25, 0.3)
	spawner.min_spacing = 0.35
	spawner.max_tracks = 160
	spawner.fade_time = 25.0
	world.add_child(spawner)
	var hooks := []
	for id in ["foot_l", "foot_r"]:
		var h := TrackEmitterHook.new()
		h.emitter_id = id
		h.spawner = spawner
		h.shoreline_sampler = sampler
		h.allowed_surfaces = PackedStringArray(["wet_sand", "dry_sand"])
		world.add_child(h)
		hooks.append(h)
	operator.on_step = func(pos: Vector3, _cue: String, heading: float, left: bool) -> void:
		if not is_sand.call(pos):
			return
		var fwd := Vector3(sin(heading), 0.0, cos(heading))
		var side := Vector3(fwd.z, 0.0, -fwd.x) * (0.11 if left else -0.11)
		(hooks[0 if left else 1] as TrackEmitterHook).emit_at(pos + side, Vector3.UP, fwd * 1.5)
	return spawner
