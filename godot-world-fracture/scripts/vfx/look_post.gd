extends MeshInstance3D
## The phone look's full-screen pass (shaders/look_post.gdshader; owner, Dec 1: "I need better graphics for this game"):
## depth-only ambient occlusion where the Mobile / web renderers have none, and a split-tone grade with a vignette.
## A quad under the camera, like vfx/cel_post.gd. By graphics tier: high 6 tap pairs, medium 4, low off entirely (the
## screen copy alone costs a phone ~1 ms). Forward+ keeps its own SSAO, so there the pass only grades.
##
##   var look := LookPost.new(); look.preset = "day"; cam.add_child(look)

const Phone := preload("res://scripts/phone.gd")
const Data := preload("res://scripts/data.gd")

## per scene: the grade's shadow and light tints, contrast, vignette and how hard the occlusion reads
const PRESETS := {
	"day": { "shadow": Color(0.9, 0.95, 1.08), "light": Color(1.06, 1.0, 0.92), "contrast": 1.12, "vignette": 0.2, "ao": 1.3 },
	"night": { "shadow": Color(0.9, 0.86, 1.12), "light": Color(1.0, 1.02, 1.06), "contrast": 1.08, "vignette": 0.3, "ao": 1.3 },
	"interior": { "shadow": Color(0.95, 0.95, 1.04), "light": Color(1.05, 1.0, 0.94), "contrast": 1.06, "vignette": 0.24, "ao": 1.2 },
}

var preset := "day"
var _mat: ShaderMaterial

## whether the pass runs at all on this device / tier
static func wanted() -> bool:
	return Phone.tier() != "low"

func _ready() -> void:
	if not wanted():
		visible = false
		set_process(false)
		return
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/look_post.gdshader")
	# drawn first of the transparent pass: it rewrites the whole screen from the opaque frame, so whatever is drawn
	# before it (particles, glass, rain, holograms) would vanish
	_mat.render_priority = -128
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	position = Vector3(0, 0, -0.5)
	# when the street look (cel_post) is also on it draws after this and from the same screen copy, so it wins
	apply(preset)

func apply(name: String) -> void:
	preset = name
	if not _mat:
		return
	var p: Dictionary = PRESETS.get(name, PRESETS.day)
	_mat.set_shader_parameter("shadow_tint", p.shadow)
	_mat.set_shader_parameter("light_tint", p.light)
	_mat.set_shader_parameter("contrast", p.contrast)
	_mat.set_shader_parameter("vignette", p.vignette)
	var ao := float(p.ao)
	if Data.forward_plus():
		ao = 0.0
	_mat.set_shader_parameter("ao", ao)
	_mat.set_shader_parameter("taps", 6 if Phone.tier() == "high" else 4)
