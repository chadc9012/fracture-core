extends MeshInstance3D
## The street look's full-screen pass (shaders/cel_post.gdshader): a quad under the camera that reads the frame back as
## flat colour bands with ink lines. `on` fades it in or out over FADE seconds; the host sets it (the black market alley,
## the street races, the skate races).
##
##   var cel := CelPost.new(); cam.add_child(cel); cel.on = true

const FADE := 0.6
var on := false
var _amount := 0.0
var _mat: ShaderMaterial

func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/cel_post.gdshader")
	_mat.set_shader_parameter("amount", 0.0)
	# early in the transparent pass, just after the look pass (look_post.gd): particles and glass draw over it
	_mat.render_priority = -127
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0     # the vertex shader puts it over the whole screen whatever the camera sees
	position = Vector3(0, 0, -0.5)
	visible = false

func _process(dt: float) -> void:
	_amount = move_toward(_amount, 1.0 if on else 0.0, dt / FADE)
	visible = _amount > 0.001
	if visible:
		_mat.set_shader_parameter("amount", _amount)

## the pass at full strength now (shots)
func snap(v: bool) -> void:
	on = v
	_amount = 1.0 if v else 0.0
	visible = v
	if _mat:
		_mat.set_shader_parameter("amount", _amount)
