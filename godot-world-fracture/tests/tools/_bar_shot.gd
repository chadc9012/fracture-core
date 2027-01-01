extends Node
## Look-dev against the owner's quality bar (docs/reference/quality-bar/01): the Nexus avenue at golden hour from a chase
## camera on the road's centre line, looking down the street. Not a test.
##   CITY_HOUR=17 OUT=/tmp/bar.png [YAW=0] xvfb-run godot --rendering-driver opengl3 --resolution 1344x756 --path . res://tests/tools/_bar_shot.tscn
var _n := 0
var _main: Node
var _cam: Camera3D
var _at := Vector3.ZERO
var _look := Vector3.ZERO
func _ready() -> void:
	# WEATHER=rain|snow|… holds that weather everywhere (the settings' Weather option); ROAD_SNOW=0..1 lays the snow at once
	if OS.get_environment("WEATHER") != "":
		load("res://scripts/front/settings_store.gd").set_value("weather", OS.get_environment("WEATHER"))
	process_priority = 10000          # after the street and the operator have placed their camera: ours wins the frame
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		if _main.creator:
			_main._close_creator()
		_main._close_title()
		_main._open_street(false, "nexus", true)
	if _n == 40:
		var st: Node = _main.street
		if st.get("controls"):
			(st.controls as CanvasItem).visible = false
		for cl in st.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		_cam = st.cam
		_cam.fov = 58
		var yaw := deg_to_rad(float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 0.0)
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var at := Vector3(float(OS.get_environment("X")) if OS.get_environment("X") != "" else 1.6, 1.9, -40.0)
		_at = at
		_look = at + fwd * 50.0 + Vector3(0, float(OS.get_environment("LOOK_UP")) if OS.get_environment("LOOK_UP") != "" else 4.0, 0)
		if OS.get_environment("TOP") == "1":
			_at = Vector3(0, 60, -20)
			_look = Vector3(0.01, 0, 0)
	if _n >= 40 and OS.get_environment("ROAD_SNOW") != "":
		_main.street.road_snow = float(OS.get_environment("ROAD_SNOW"))
	if _n >= 40 and _cam:
		_cam.global_position = _at
		_cam.look_at(_look)
	if _n == 69 and OS.get_environment("DEBUG") != "":
		var env: Environment = _main.street.get_viewport().world_3d.environment if _main.street.get_viewport().world_3d.environment else null
		for we in _main.street.find_children("*", "WorldEnvironment", true, false):
			env = (we as WorldEnvironment).environment
		if env:
			var skm = env.sky.sky_material if env.sky else null
			print("SKYDBG fog_mode=", env.fog_mode, " dens=", env.fog_density, " sky_aff=", env.fog_sky_affect, " cover=", skm.get_shader_parameter("cover") if skm is ShaderMaterial else "-", " pano=", skm.get_shader_parameter("pano_amt") if skm is ShaderMaterial else "-", " dark=", skm.get_shader_parameter("cloud_darkness") if skm is ShaderMaterial else "-")
		var cr = _main.street.crowd
		print("CROWDDBG ", cr.get_script().resource_path, " layers=", cr.layers.size() if "layers" in cr else -1, " counts=", cr.layers.map(func(l): return l.multimesh.instance_count) if "layers" in cr else [], " vis=", cr.visible)
		if "layers" in cr:
			var l0: MultiMeshInstance3D = cr.layers[0]
			var m0 := l0.multimesh.mesh.surface_get_material(0) as ShaderMaterial
			print("CROWDDBG walking=", m0.get_shader_parameter("walking"), " span=", m0.get_shader_parameter("span"), " t0=", l0.multimesh.get_instance_transform(0).origin, " global=", l0.global_position, " inside_vp=", l0.get_viewport())
		var rm: ShaderMaterial = _main.street._road_mat
		print("ROADDBG snow=", rm.get_shader_parameter("snow_amount"), " rain=", rm.get_shader_parameter("rain_rate"), " road_snow=", _main.street.road_snow, " weather=", _main.street.weather)
		for mi in _main.street.find_children("*", "MeshInstance3D", true, false):
			var m3 := mi as MeshInstance3D
			if m3.material_override is ShaderMaterial and (m3.material_override as ShaderMaterial).shader == rm.shader:
				print("ROADDBG road mesh ", m3.name, " same=", m3.material_override == rm, " at ", m3.global_position)
	if _n == 70:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		get_tree().quit()
