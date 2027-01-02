extends SceneTree
## The region ground on Terrain3D (t3d_ground.gd): the heights arrive where the walking grid has them, the shader is
## composed from Terrain3D's vertex stage and our fragment, our parameters reach the Terrain3D material.
const T3DGround := preload("res://scripts/world/t3d_ground.gd")
var failed := 0
func ok(c: bool, what: String) -> void:
	if not c:
		failed += 1
	print(("ok   " if c else "FAIL ") + what)

func _init() -> void:
	OS.set_environment("T3D", "1")
	ok(T3DGround.available(), "available on this computer with T3D=1")
	var n := 65
	var span := 1280.0
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = 30.0 * sin(i * 0.2) * cos(j * 0.15) + 0.2 * i
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain3d.gdshader")
	mat.set_shader_parameter("bounds", Vector4(100.0, 200.0, span, 0.0))
	mat.set_shader_parameter("wet", 0.4)
	var cam := Camera3D.new()
	root.add_child(cam)
	var g: Node3D = T3DGround.new()
	root.add_child(g)
	await process_frame
	ok(g.setup(h, n, span, mat, cam), "setup builds Terrain3D")
	await process_frame
	var data: Object = g.terrain.get("data")
	var step := span / (n - 1)
	var worst := 0.0
	for k in [[0, 0], [10, 20], [32, 32], [50, 7], [64, 64], [5, 60]]:
		var x: float = -span * 0.5 + k[0] * step
		var z: float = -span * 0.5 + k[1] * step
		var th: float = data.call("get_height", Vector3(x, 0, z))
		worst = maxf(worst, absf(th - h[k[1] * n + k[0]]))
	ok(worst < 0.05, "Terrain3D heights on the grid's samples match the walking grid (worst %.3f m)" % worst)
	var code: String = ((g.terrain.get("material") as Object).get("shader_override") as Shader).code
	ok(code.contains("_height_maps") and code.contains("interpolated_height"), "shader keeps Terrain3D's clipmap vertex stage")
	ok(code.contains("data_tex") and code.contains("detail_mean") and code.contains("void fragment()"), "shader carries our ground fragment")
	ok(code.count("void vertex()") == 1 and code.count("void fragment()") == 1, "one vertex() and one fragment()")
	ok(code.contains("wnorm = normalize("), "our varyings are filled in the vertex stage")
	var tm: Object = g.terrain.get("material")
	ok(tm != null and (tm.call("get_material_rid") as RID).is_valid(), "Terrain3D's material is there to take our parameters")
	ok(g._params.get("wet") == 0.4 and g._params.has("bounds"), "our parameters are pushed to it")
	mat.set_shader_parameter("wet", 0.9)
	g.sync()
	ok(g._params.get("wet") == 0.9, "a later change is pushed with sync()")
	# the upsample keeps every original sample and stays between them on a straight slope
	var up := T3DGround.upsample(PackedFloat32Array([0, 1, 2, 3, 4, 5, 6, 7, 8]), 3, 2)
	ok(up.size() == 25 and absf(up[0]) < 1e-5 and absf(up[2] - 1.0) < 1e-5 and absf(up[24] - 8.0) < 1e-5, "upsample keeps the original samples")
	ok(absf(up[1] - 0.5) < 1e-4 and absf(up[12] - 4.0) < 1e-4, "upsample is exact on a straight slope")
	ok(T3DGround.compose("nothing", "here") == "", "compose gives up (empty) when the code isn't as expected")
	OS.set_environment("T3D", "0")
	ok(not T3DGround.available(), "T3D=0 keeps the chunked ground")
	print("t3d_ground: %d failed" % failed)
	quit(1 if failed else 0)
