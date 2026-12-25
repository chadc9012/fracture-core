extends Node3D
## Look-dev for the story's lab sets (mission/stage.gd lab / lab_red): a wide shot and a close one of each. Not a test.
var st
var n := 0
var sets := ["lab", "lab_red"]
var cam: Camera3D
func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.02, 0.03)
	env.environment.ambient_light_color = Color(0.4, 0.42, 0.46)
	env.environment.ambient_light_energy = 0.4
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	add_child(env)
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	st = load("res://scripts/mission/stage.gd").new()
	add_child(st)
	var op := Node3D.new()
	add_child(op)
	st.setup(null, op, [])
func _process(_d):
	n += 1
	var k := (n - 5) / 30
	if n >= 5 and (n - 5) % 30 == 0 and k < sets.size():
		st.play(sets[k], Vector3.ZERO, Vector3(0, 0, 1), [])
	if n >= 5 and (n - 5) % 30 == 10 and k < sets.size():
		var w: Vector3 = st._wide
		cam.global_position = st.p(w.x, w.y, w.z)
		cam.look_at(st.p(0, 1.4, 8.0))
	if n >= 5 and (n - 5) % 30 == 20 and k < sets.size():
		get_viewport().get_texture().get_image().save_png("/tmp/lab_%s_wide.png" % sets[k])
		cam.global_position = st.p(-6.5, 1.7, 15.0)
		cam.look_at(st.p(2.0, 1.2, 4.0))
	if n >= 5 and (n - 5) % 30 == 29 and k < sets.size():
		get_viewport().get_texture().get_image().save_png("/tmp/lab_%s_back.png" % sets[k])
	if n > 5 + sets.size() * 30:
		get_tree().quit()
