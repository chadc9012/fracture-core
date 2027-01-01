extends Node3D
## The sidewalk crowd from the owner's own Meshy people (Jan 1: "Vertex Animation texture" + LODs). crowd.gd drew the
## background walkers as one built box figure; this draws the street's eight real people (catalog.gd PEOPLE), each
## decimated to ~3k triangles with its walk baked into a vertex animation texture (tools/make_crowd_lod.py,
## tools/bake_vat.gd → models/vat/<id>.res), and played back in shaders/crowd_vat.gdshader: one MultiMesh per person
## type, no skeleton, animation player or script per person. Same walk as crowd.gd: both sidewalks, two lanes, each at
## their own pace, wrapped inside the district's active span and shrunk away at its ends. Same calls as crowd.gd
## (setup / set_span / set_player), so street_slice.gd uses whichever it has.

const IDS := ["civ-tee", "people-beige-suit", "people-hoodie-backpack", "people-grey-suit", "civ-business", "people-crop-jeans", "people-sundress", "people-leather-jacket"]
var layers: Array[MultiMeshInstance3D] = []
var count := 0

static func available() -> bool:
	for id in IDS:
		if not ResourceLoader.exists("res://models/vat/%s.res" % id):
			return false
	return true

func setup(n: int, span_lo: float, span_hi: float, walk_x: float, walk_w: float, seed := 41) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	count = n
	var per := ceili(float(n) / IDS.size())
	for k in IDS.size():
		var src: ArrayMesh = load("res://models/vat/%s.res" % IDS[k])
		# a copy of the mesh with its own materials set walking (the .res stays as baked)
		var mesh := src.duplicate() as ArrayMesh
		for si in mesh.get_surface_count():
			var m := (src.surface_get_material(si) as ShaderMaterial).duplicate() as ShaderMaterial
			m.set_shader_parameter("walking", 1.0)
			mesh.surface_set_material(si, m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		var here := mini(per, n - k * per)
		mm.instance_count = maxi(here, 0)
		for i in mm.instance_count:
			var side := -1.0 if (i + k) % 2 == 0 else 1.0
			var lane := walk_x + rng.randf_range(-walk_w * 0.3, walk_w * 0.25) * side
			var z := rng.randf_range(span_lo, span_hi)
			var h := rng.randf_range(0.94, 1.06)
			var dir := 1.0 if rng.randf() < 0.5 else -1.0
			var basis := Basis(Vector3.UP, 0.0 if dir > 0.0 else PI) * Basis.from_scale(Vector3.ONE * h)
			mm.set_instance_transform(i, Transform3D(basis, Vector3(side * lane, 0.18, z)))
			mm.set_instance_custom_data(i, Color(rng.randf(), 1.0, rng.randf_range(1.1, 1.6), 0.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Vat_" + IDS[k]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# they travel in the shader: the culling box covers the whole span
		mmi.custom_aabb = AABB(Vector3(-walk_x - walk_w, -1, span_lo - 10.0), Vector3((walk_x + walk_w) * 2.0, 4.0, span_hi - span_lo + 20.0))
		add_child(mmi)
		layers.append(mmi)
	set_span(span_lo, span_hi)

## the crowd walks a WINDOW-metre stretch round the player, inside the district's active span: spread over the whole
## span (780 m on the Nexus avenue) two-thirds of them were always out of sight. Sliding the window's start moves
## nobody who stays inside it (z = lo + mod(z0 - lo + travel, len) is the same point for the same len); only the ones
## crossing an end wrap to the other end, where the shader has shrunk them to nothing — so it follows seamlessly.
const WINDOW := 240.0
var _span := Vector2(-120.0, 120.0)

func set_span(lo: float, hi: float) -> void:
	_span = Vector2(lo, hi)
	_apply(Vector2(lo, hi) if hi - lo <= WINDOW else Vector2(lo, lo + WINDOW))

func set_player(p: Vector3) -> void:
	if _span.y - _span.x <= WINDOW:
		return
	var lo := clampf(p.z - WINDOW * 0.5, _span.x, _span.y - WINDOW)
	_apply(Vector2(lo, lo + WINDOW))

func _apply(w: Vector2) -> void:
	var lo := w.x
	var hi := w.y
	for mmi in layers:
		var mesh := mmi.multimesh.mesh
		for si in mesh.get_surface_count():
			(mesh.surface_get_material(si) as ShaderMaterial).set_shader_parameter("span", Vector2(lo, hi))
		var a := mmi.custom_aabb
		mmi.custom_aabb = AABB(Vector3(a.position.x, a.position.y, lo - 10.0), Vector3(a.size.x, a.size.y, hi - lo + 20.0))

