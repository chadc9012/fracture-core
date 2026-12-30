extends RefCounted
## CONTACT DECALS on the road (owner's Dec 29 steps: "manhole covers, oil stains, crosswalk wear, blast marks — nothing
## transitions cleanly between floor and wall"). Like graffiti.gd these are alpha quads a centimetre off the surface, not Decal
## nodes (the phone renderer has none). The textures are drawn here from noise and rings, one shared material per kind.
##   StreetDecals.scatter(parent, seed, x_lanes, z0, z1, count) -> the quads laid
const KINDS := ["manhole", "oil", "scorch", "patch"]
const LIFT := 0.012
static var _mats := {}

static func _tex(kind: String) -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	noise.seed = kind.hash() & 0xffff
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / n * 2.0 - 1.0
			var v := (float(y) + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var c := Color(0, 0, 0, 0)
			var nz := noise.get_noise_2d(x, y) * 0.5 + 0.5
			match kind:
				"manhole":
					# a cast-iron lid in a ring: rim, a hatched face, a darker seam round the frame
					if r < 0.98:
						var ring := smoothstep(0.98, 0.92, r) * (1.0 - smoothstep(0.78, 0.84, r) * 0.0)
						var hatch := 0.5 + 0.5 * sin((u + v) * 38.0)
						var face: float = 0.16 + 0.07 * hatch * (1.0 if r < 0.76 else 0.0)
						var seam := smoothstep(0.76, 0.8, r) * smoothstep(0.86, 0.82, r)
						face *= 1.0 - seam * 0.6
						c = Color(face * 0.95, face * 0.92, face * 0.9, ring)
				"oil":
					# an irregular dark stain, thickest in the middle, glossy (see the material)
					var edge := 0.85 - r + (nz - 0.5) * 0.9
					c = Color(0.02, 0.02, 0.025, clampf(edge * 2.2, 0.0, 1.0) * 0.8)
				"scorch":
					# a blast mark: black core, soot fading out, rough edge
					var s := 1.0 - r + (nz - 0.5) * 0.7
					c = Color(0.015, 0.012, 0.01, clampf(s * 1.8, 0.0, 1.0) * 0.85)
				"patch":
					# a square of newer, darker tar where the road was cut and filled
					var q := maxf(absf(u), absf(v))
					c = Color(0.07, 0.07, 0.075, smoothstep(0.92, 0.86, q) * (0.75 + 0.25 * nz))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func material(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(kind)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.12 if kind == "oil" else (0.5 if kind == "manhole" else 0.9)
	m.metallic = 0.6 if kind == "manhole" else 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.render_priority = 2
	_mats[kind] = m
	return m

## one decal quad of `kind`, `size` m across, flat on the ground at (x, z), turned `yaw` radians
static func lay(parent: Node, kind: String, x: float, z: float, size: float, yaw: float, y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = material(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, y + LIFT, z)
	mi.rotation = Vector3(-PI * 0.5, yaw, 0.0)       # a QuadMesh faces +Z: lay it face-up
	mi.set_meta("street_decal", kind)
	parent.add_child(mi)
	return mi

## a seeded handful along a road: manholes on the lane lines, oil stains near the kerbs, a patch or a scorch now and then.
## `half` = half the road width; z from z0 to z1; avoid[] = z values (crossings) to keep clear (by 7 m)
static func scatter(parent: Node, seed: int, half: float, z0: float, z1: float, count: int, avoid: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array = []
	var tries := 0
	while out.size() < count and tries < count * 8:
		tries += 1
		var z := rng.randf_range(z0 + 4.0, z1 - 4.0)
		var clear := true
		for a in avoid:
			if absf(z - float(a)) < 7.0:
				clear = false
		if not clear:
			continue
		var roll := rng.randf()
		var kind := "manhole" if roll < 0.4 else ("oil" if roll < 0.75 else ("patch" if roll < 0.92 else "scorch"))
		var x := 0.0
		var size := 0.0
		match kind:
			"manhole":
				x = rng.randf_range(-half * 0.55, half * 0.55) if rng.randf() < 0.5 else (-1.0 if rng.randf() < 0.5 else 1.0) * half * 0.5
				size = 0.85
			"oil":
				x = (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(half * 0.55, half * 0.9)
				size = rng.randf_range(1.2, 2.4)
			"patch":
				x = rng.randf_range(-half * 0.8, half * 0.8)
				size = rng.randf_range(1.6, 3.2)
			_:
				x = rng.randf_range(-half * 0.6, half * 0.6)
				size = rng.randf_range(2.2, 3.6)
		out.append(lay(parent, kind, x, z, size, rng.randf() * TAU if kind != "patch" else 0.0))
	return out
