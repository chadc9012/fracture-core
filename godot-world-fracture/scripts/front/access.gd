extends CanvasLayer
## The accessibility view: a colour-blind filter over the whole game (one full-screen shader pass on a layer above everything,
## rules in access_rules.gd) and the subtitle settings the cutscene reads. `Access.apply(tree)` is called at boot and again
## whenever the setting changes; it adds the layer once under the root and updates it.
const Rules := preload("res://scripts/front/access_rules.gd")
const Store := preload("res://scripts/front/settings_store.gd")
const SHADER := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec3 r0; uniform vec3 r1; uniform vec3 r2;
uniform float shift = 1.5;
void fragment(){
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb;
	vec3 s = vec3(dot(c, r0), dot(c, r1), dot(c, r2));
	vec3 e = c - s;
	COLOR = vec4(clamp(vec3(c.r, c.g + shift * e.r + e.g, c.b + shift * e.r + e.b), 0.0, 1.0), 1.0);
}
"""

static func apply(tree: SceneTree) -> void:
	var m: String = Rules.mode(String(Store.get_value("colorblind")))
	var node: Node = tree.root.get_node_or_null("AccessLayer")
	if m == "off":
		if node:
			node.queue_free()
		return
	if node == null:
		node = (load("res://scripts/front/access.gd") as GDScript).new()
		node.name = "AccessLayer"
		node.layer = 120
		var rect := ColorRect.new()
		rect.name = "Filter"
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		rect.material = mat
		node.add_child(rect)
		tree.root.add_child.call_deferred(node)   # the root is still setting up its children when main.gd boots
	var rows: Array = Rules.SIM[m]
	var mat2 := (node.get_node("Filter") as ColorRect).material as ShaderMaterial
	mat2.set_shader_parameter("r0", rows[0])
	mat2.set_shader_parameter("r1", rows[1])
	mat2.set_shader_parameter("r2", rows[2])
	mat2.set_shader_parameter("shift", Rules.SHIFT)

static func subtitles_on() -> bool:
	return bool(Store.get_value("subtitles"))

static func subtitle_size() -> int:
	return Rules.sub_size(String(Store.get_value("subtitle_size")))
