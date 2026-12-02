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
	# kept gentle (Dec 2): barely-there tints, a light S-curve, faint corners, softer shade
	"day": { "shadow": Color(0.97, 0.99, 1.02), "light": Color(1.02, 1.0, 0.98), "contrast": 1.04, "vignette": 0.06, "ao": 0.7 },
	"night": { "shadow": Color(0.98, 0.97, 1.02), "light": Color(1.0, 1.0, 1.01), "contrast": 1.03, "vignette": 0.08, "ao": 0.6 },
	"interior": { "shadow": Color(0.98, 0.98, 1.01), "light": Color(1.02, 1.0, 0.98), "contrast": 1.03, "vignette": 0.06, "ao": 0.7 },
}

var preset := "day"
var _mat: ShaderMaterial

## whether the pass runs at all on this device / tier
## Off unless the player turns it on (Settings → "Street shading"; owner, Dec 2: it made the game slower, too dark at
## the corners, grainy and off in colour). Never on the low tier.
static func wanted() -> bool:
	return Phone.tier() != "low" and bool(load("res://scripts/front/settings_store.gd").get_value("street_shading"))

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
