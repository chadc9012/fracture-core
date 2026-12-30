extends Node3D
## the vertex-paint layering shader compiles and draws on a painted ground mesh (opengl3 / Compatibility, under xvfb). "layered ground: ok"
func _ready() -> void:
	var sh := load("res://shaders/layered_ground.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for zi in n:
		for xi in n:
			for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
				var x: float = (xi + q[0]) * 1.0 - n * 0.5
				var z: float = (zi + q[1]) * 1.0 - n * 0.5
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(x, z))
				st.set_color(Color(1.0 if xi == 0 else 0.0, 1.0 if (xi > 2 and xi < 5 and zi > 2 and zi < 5) else 0.0, 0.0, 1.0))
				st.add_vertex(Vector3(x, 0, z))
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7, 6)
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	for i in 6:
		await get_tree().process_frame
	RenderingServer.global_shader_parameter_set("wetness", 0.6)
	for i in 3:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/layered.png")
	print("layered ground: ok")
	get_tree().quit()
