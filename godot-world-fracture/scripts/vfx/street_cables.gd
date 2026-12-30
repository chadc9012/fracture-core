extends RefCounted
## OVERHEAD CABLES between poles (the alley picture's tangle of wires; owner's Dec 29 steps): each run is a thin ribbon that
## hangs in a catenary-ish sag, drawn with shaders/cable_sway.gdshader so it moves with the global wind. One mesh per call (all
## runs merged), a single draw.
##   StreetCables.runs(parent, [[a, b], ...], sag) -> MeshInstance3D
const Sway := preload("res://shaders/cable_sway.gdshader")
const SEGMENTS := 10
const WIDTH := 0.035

static var _mat: ShaderMaterial

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Sway
	return _mat

## the hanging height at fraction t (0..1) of a span: zero at the poles, `sag` m lower in the middle (a parabola)
static func sag_at(t: float, sag: float) -> float:
	return -sag * 4.0 * t * (1.0 - t)

static func mesh(pairs: Array, sag: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pr in pairs:
		var a: Vector3 = pr[0]
		var b: Vector3 = pr[1]
		var side := (b - a).cross(Vector3.UP).normalized() * WIDTH
		if side.length() < 0.001:
			side = Vector3(WIDTH, 0, 0)
		var span_sag := sag * clampf(a.distance_to(b) / 20.0, 0.25, 2.0)
		for i in SEGMENTS:
			var t0 := float(i) / SEGMENTS
			var t1 := float(i + 1) / SEGMENTS
			var p0 := a.lerp(b, t0) + Vector3(0, sag_at(t0, span_sag), 0)
			var p1 := a.lerp(b, t1) + Vector3(0, sag_at(t1, span_sag), 0)
			var c0 := Color(sin(t0 * PI), 0, 0, 1)         # 0 at the poles, 1 mid-span
			var c1 := Color(sin(t1 * PI), 0, 0, 1)
			for q in [[p0 - side, c0], [p0 + side, c0], [p1 + side, c1], [p0 - side, c0], [p1 + side, c1], [p1 - side, c1]]:
				st.set_color(q[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
	return st.commit()

static func runs(parent: Node, pairs: Array, sag := 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(pairs, sag)
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Cables"
	parent.add_child(mi)
	return mi
