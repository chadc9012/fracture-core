class_name SurfaceTrackSpawner
extends Node3D
## The owner's pooled tire-track & footprint spawner, as he sent it (Dec 6): Decals in a ring buffer, fading.

@export var track_texture: Texture2D
@export var track_size: Vector3 = Vector3(0.42, 0.25, 0.65)
@export var min_spacing: float = 0.55
@export var max_tracks: int = 240
@export var fade_time: float = 18.0
@export var wet_sand_albedo_tint: Color = Color(0.24, 0.20, 0.15, 0.85)
@export var dry_sand_albedo_tint: Color = Color(0.55, 0.45, 0.30, 0.65)

var _tracks: Array[Dictionary] = []
var _last_positions: Dictionary = {} # emitter_id -> Vector3

func try_spawn_track(
	emitter_id: String,
	world_pos: Vector3,
	ground_normal: Vector3,
	forward_dir: Vector3,
	surface_tag: String = "dry_sand",
	custom_size: Vector3 = Vector3.ZERO
) -> void:
	if track_texture == null:
		return

	if _last_positions.has(emitter_id):
		var last_pos: Vector3 = _last_positions[emitter_id]
		if world_pos.distance_to(last_pos) < min_spacing:
			return

	_last_positions[emitter_id] = world_pos

	var decal := _acquire_decal()
	var size_to_use := custom_size if custom_size != Vector3.ZERO else track_size
	decal.size = size_to_use
	decal.albedo_mix = 1.0
	decal.modulate = _tint_for_surface(surface_tag)

	var up := ground_normal.normalized()
	if up.length_squared() < 0.01:
		up = Vector3.UP
	var fwd := (forward_dir - up * forward_dir.dot(up)).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	var right := up.cross(fwd).normalized()
	fwd = right.cross(up).normalized()

	# Godot Decal projects along local -Y by default; orient local +Y along surface normal
	decal.global_basis = Basis(right, up, -fwd)
	decal.global_position = world_pos + up * (size_to_use.y * 0.35)
	decal.visible = true

	_tracks.append({
		"node": decal,
		"age": 0.0,
		"base_color": decal.modulate
	})

func _process(delta: float) -> void:
	var i := _tracks.size() - 1
	while i >= 0:
		var entry: Dictionary = _tracks[i]
		var age: float = float(entry["age"]) + delta
		entry["age"] = age

		var decal: Decal = entry["node"]
		if age >= fade_time:
			decal.visible = false
			_tracks.remove_at(i)
		else:
			var t := 1.0 - (age / maxf(fade_time, 0.01))
			var base_c: Color = entry["base_color"]
			decal.modulate = Color(base_c.r, base_c.g, base_c.b, base_c.a * t)
		i -= 1

func _acquire_decal() -> Decal:
	if _tracks.size() >= max_tracks:
		var oldest: Dictionary = _tracks.pop_front()
		return oldest["node"] as Decal

	var d := Decal.new()
	d.texture_albedo = track_texture
	d.cull_mask = 0xFFFFF
	add_child(d)
	return d

func _tint_for_surface(tag: String) -> Color:
	match tag:
		"wet_sand", "submerged_sand", "mud":
			return wet_sand_albedo_tint
		_:
			return dry_sand_albedo_tint
