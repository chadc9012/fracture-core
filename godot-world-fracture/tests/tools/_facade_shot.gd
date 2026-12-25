extends Node
## Look-dev for the window rooms (interior_rooms.gdshaderinc) on the Nexus street's buildings, day and night, and the
## standalone interior_mapping.gdshader on a quad (modern / sci-fi). Not a test.
##   NIGHT=1 OUT=/tmp/f.png xvfb-run godot --rendering-driver opengl3 --resolution 1170x540 --path . res://tests/tools/_facade_shot.tscn
var _n := 0
var _main: Node
var _st: Node

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)

func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		_main._open_street(OS.get_environment("NIGHT") == "1", "nexus", true)
	if _n == 40:
		_st = _main.street
		var cam: Camera3D = _st.cam
		_st.set_process(false)
		if _st.operator:
			_st.operator.set_process(false)
			_st.operator.set_physics_process(false)
		if OS.get_environment("QUAD") == "1":
			for sc in [0.0, 1.0]:
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(12, 16)
				q.mesh = qm
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/interior_mapping.gdshader")
				m.set_shader_parameter("room_atlas", load("res://textures/interior_atlas.png"))
				m.set_shader_parameter("room_mask", load("res://textures/interior_atlas_mask.png"))
				m.set_shader_parameter("cols", 4.0)
				m.set_shader_parameter("rows", 5.0)
				m.set_shader_parameter("quad_size", Vector2(12, 16))
				m.set_shader_parameter("scifi", sc)
				m.set_shader_parameter("night", 1.0 if OS.get_environment("NIGHT") == "1" else 0.0)
				q.material_override = m
				_st.add_child(q)
				var xf := cam.global_transform
				q.global_position = xf * Vector3(-6.5 + sc * 13.0, 2.0, -18.0)
				q.global_basis = xf.basis
	if _n == 52:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
