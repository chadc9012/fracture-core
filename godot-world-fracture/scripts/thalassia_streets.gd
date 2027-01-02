extends RefCounted
## Life inside Thalassia's dome: the avenues that join the plaza to each district, with lamps, benches and planters along
## them, the paving of the deck, and the people (crowd.gd: one MultiMesh, walking in the shader) strolling the avenues and
## standing about in each district. thalassia_city.gd builds the districts; this is what makes them a city you can walk.
##
## `build(root, spots, centre, radius, deck_y)`: `spots` maps a district id ("th-market") to its local position. The
## avenues run from the plaza (the dome's centre) to every other spot that sits inside the glass.

const Crowd := preload("res://scripts/city/crowd.gd")

const PAVER_SHADER := """
shader_type spatial;
// the dome deck: dark polished slate pavers with a dark joint, a little grain per paver, and the sea's light rippling
// across it (Jan 2, against the THALASSIA board: pale stone under the cyan light read as a bright teal hall; the board's
// decks are dark and glossy under the glowing city)
uniform vec3 stone : source_color = vec3(0.2, 0.24, 0.29);
uniform float tile = 2.4;
varying vec3 wpos;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz / tile;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float joint = step(min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)), 0.035);
	float v = h21(id);
	vec3 c = stone * (0.82 + 0.3 * v);
	c = mix(c, vec3(0.05, 0.08, 0.1), joint * 0.85);
	float a = sin(wpos.x * 0.9 + TIME * 0.8 + sin(wpos.z * 0.7 + TIME * 0.5) * 1.6);
	float b = sin(wpos.z * 1.1 - TIME * 0.7 + sin(wpos.x * 0.8 - TIME * 0.4) * 1.4);
	float ca = pow(clamp(0.5 + 0.5 * a * b, 0.0, 1.0), 4.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.42, 0.24, v);
	EMISSION = vec3(0.35, 0.8, 0.95) * ca * 0.5;
}
"""

var _root: Node3D
var _rng := RandomNumberGenerator.new()
var _mats := {}
var _y := 0.0
var _pole: Array[Transform3D] = []
var _head: Array[Transform3D] = []
var _bench: Array[Transform3D] = []
var _pot: Array[Transform3D] = []
var _leaf: Array[Transform3D] = []
var _strip: Array[Transform3D] = []
var _edge: Array[Transform3D] = []
var counts := {}

## paving for the deck: a shader material, shared with thalassia_city.gd's deck
static func paving() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = PAVER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func build(root: Node3D, spots: Dictionary, centre: Vector2, radius: float, deck_y: float, budget := 1.0) -> void:
	_root = root
	_y = deck_y
	_rng.seed = 5521
	if radius <= 0.0:
		return
	var avenues := 0
	var walkers := 0
	for id in spots:
		var p: Vector2 = spots[id]
		var d := (p - centre).length()
		if d < 20.0 or d > radius - 8.0:
			continue
		# a spot with another further out along the same bearing shares that one's avenue
		var shared := false
		for o in spots:
			var q: Vector2 = spots[o]
			var qd := (q - centre).length()
			if o != id and qd > d and qd <= radius - 8.0 and absf(angle_difference((p - centre).angle(), (q - centre).angle())) < deg_to_rad(10.0):
				shared = true
		if shared:
			continue
		avenues += 1
		_avenue(centre, p, d)
		walkers += _walkers(centre, p, d, budget)
	_stand(spots, centre, radius, budget)
	_flush()
	counts["avenues"] = avenues
	counts["walkers"] = walkers

# ---------------------------------------------------------------- avenues
func _avenue(c: Vector2, p: Vector2, d: float) -> void:
	var dir := (p - c) / d
	var yaw := atan2(dir.x, dir.y)
	var start := 11.0   # leave the fountain basin clear
	var run := d - start - 6.0
	if run <= 4.0:
		return
	var mid := c + dir * (start + run * 0.5)
	var side := dir.orthogonal()
	_strip.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.5, 0.06, run)), Vector3(mid.x, _y + 0.1, mid.y)))
	for s in [-1.0, 1.0]:
		var e: Vector2 = mid + side * 4.2 * s
		_edge.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.18, 0.08, run)), Vector3(e.x, _y + 0.1, e.y)))
	# lamps every 12 m on alternate sides, a planter beside each, a bench between every other pair
	var n := int(run / 12.0)
	for k in n:
		var t := start + 6.0 + k * 12.0
		var s := 1.0 if k % 2 == 0 else -1.0
		var lp := c + dir * t + side * 5.0 * s
		_pole.append(Transform3D(Basis.IDENTITY, Vector3(lp.x, _y + 2.4, lp.y)))
		_head.append(Transform3D(Basis.IDENTITY, Vector3(lp.x, _y + 4.9, lp.y)))
		var pp := lp + dir * 2.2
		_pot.append(Transform3D(Basis.IDENTITY, Vector3(pp.x, _y + 0.45, pp.y)))
		for l in 3:
			var lf := pp + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
			_leaf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(1, _rng.randf_range(0.8, 1.6), 1)), Vector3(lf.x, _y + 1.2, lf.y)))
		if k % 2 == 1:
			var bp := c + dir * (t + 6.0) - side * 4.9 * s
			_bench.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(bp.x, _y + 0.3, bp.y)))

func _walkers(c: Vector2, p: Vector2, d: float, budget: float) -> int:
	var n := int(round(10.0 * budget))
	if n <= 0:
		return 0
	var crowd: MultiMeshInstance3D = Crowd.new()
	var dir := (p - c) / d
	crowd.position = Vector3(c.x, _y, c.y)
	crowd.rotation.y = atan2(dir.x, dir.y)
	_root.add_child(crowd)
	crowd.setup(n, 11.0, d - 6.0, 0.0, 5.0, _rng.randi())
	return n

## people standing about in each district, a few metres round its spot (the plaza's ring clear of the fountain basin)
func _stand(spots: Dictionary, centre: Vector2, radius: float, budget: float) -> void:
	var want := {"th-central-plaza": 12, "th-market": 14, "th-entertainment": 12, "th-arcadia": 8, "th-port": 6,
		"th-royal-palace": 6, "th-park": 22, "th-cinema": 10, "th-theatre": 10, "th-garden": 6, "th-aqua-farms": 4, "th-research": 4}
	var list: Array = []
	for id in want:
		if not spots.has(id):
			continue
		var p: Vector2 = spots[id]
		var plaza: bool = id == "th-central-plaza"
		for k in int(round(float(want[id]) * budget)):
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(10.5, 14.0) if plaza else _rng.randf_range(4.0, 12.0)
			var at := p + Vector2(cos(a), sin(a)) * r
			if at.distance_to(centre) > radius - 5.0:
				continue
			list.append([Vector3(at.x, _y, at.y), atan2(p.x - at.x, p.y - at.y) + _rng.randf_range(-0.6, 0.6)])
	if list.is_empty():
		return
	var crowd: MultiMeshInstance3D = Crowd.new()
	_root.add_child(crowd)
	crowd.place(list, 77)
	counts["standing"] = list.size()

# ---------------------------------------------------------------- batching
func _mat(key: String, col: Color, glow := 0.0, metal := 0.0, rough := 0.6) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m

func _multi(mesh: Mesh, xf: Array[Transform3D], mat: Material) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)

func _flush() -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.08
	pole.bottom_radius = 0.12
	pole.height = 4.8
	pole.radial_segments = 6
	pole.rings = 1
	_multi(pole, _pole, _mat("st_steel", Color("#5d7380"), 0.0, 0.6, 0.4))
	var head := SphereMesh.new()
	head.radius = 0.38
	head.height = 0.76
	head.radial_segments = 10
	head.rings = 5
	_multi(head, _head, _mat("st_lamp", Color("#aef4ff"), 1.8))
	var bench := BoxMesh.new()
	bench.size = Vector3(0.7, 0.18, 2.2)
	_multi(bench, _bench, _mat("st_bench", Color("#7d6a55"), 0.0, 0.0, 0.8))
	var pot := CylinderMesh.new()
	pot.top_radius = 0.7
	pot.bottom_radius = 0.55
	pot.height = 0.9
	pot.radial_segments = 8
	pot.rings = 1
	_multi(pot, _pot, _mat("st_pot", Color("#8a8f94"), 0.0, 0.0, 0.7))
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.0
	leaf.bottom_radius = 0.18
	leaf.height = 1.6
	leaf.radial_segments = 4
	leaf.rings = 1
	_multi(leaf, _leaf, _mat("st_leaf", Color("#2fae6a"), 0.25, 0.0, 0.6))
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	_multi(box, _strip, _mat("st_strip", Color("#6fe8ff"), 1.3))
	_multi(box, _edge, _mat("st_edge", Color("#c9f6ff"), 0.9))
	counts["lamps"] = _pole.size()
	counts["benches"] = _bench.size()
