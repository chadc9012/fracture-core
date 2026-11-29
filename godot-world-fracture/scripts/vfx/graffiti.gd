extends RefCounted
## Graffiti on a wall (owner, Nov 29: "Jetset radio style" for the black market and the races): the pieces in
## textures/graffiti/ (tools/make_graffiti.py, the game's own words) as alpha-scissored quads laid a few centimetres off a
## wall. One material per piece, shared; no Decal nodes (the phone renderer has none).
##
##   Graffiti.piece(parent, "rusty", pos, normal, width)   -> MeshInstance3D facing along `normal`

const DIR := "res://textures/graffiti/"
const PIECES := ["rusty", "no-questions", "neon-rats", "grind-kings", "fracture", "rush", "outlaw", "zap"]
static var _mats := {}

static func material(name: String) -> StandardMaterial3D:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	var path := DIR + name + ".png"
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[name] = m
	return m

## a piece `width` metres across (half as tall), its face along `normal`, centred on `pos` (lifted 4 cm off the wall)
static func piece(parent: Node, name: String, pos: Vector3, normal: Vector3, width := 6.0, tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, width * 0.5)
	mi.mesh = q
	mi.material_override = material(name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := normal.normalized()
	mi.position = pos + n * 0.04
	# a QuadMesh faces +Z: turn it to face `normal`
	mi.basis = Basis(Vector3.UP, atan2(n.x, n.z)) * Basis(Vector3.BACK, tilt)
	parent.add_child(mi)
	return mi

## a deterministic pick for a spot (the same wall shows the same piece every visit)
static func pick(key: String) -> String:
	return PIECES[abs(hash(key)) % PIECES.size()]
