extends Node
## the colour-blind layer: on adds one shader layer with the matrix, switching mode updates it, off removes it; subtitle settings read back.
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _ready() -> void:
	var Store := load("res://scripts/front/settings_store.gd")
	var Access := load("res://scripts/front/access.gd") as GDScript
	var kept: Dictionary = Store.load_all().duplicate()
	Store.set_value("colorblind", "deutan")
	Access.call("apply", get_tree())
	await get_tree().process_frame
	await get_tree().process_frame
	var layer := get_tree().root.get_node_or_null("AccessLayer")
	_c("deutan adds the layer", layer != null and layer.layer == 120)
	var mat := (layer.get_node("Filter") as ColorRect).material as ShaderMaterial
	_c("it carries the deutan matrix", (mat.get_shader_parameter("r0") as Vector3).is_equal_approx(Vector3(0.367322, 0.860646, -0.227968)))
	Store.set_value("colorblind", "tritan")
	Access.call("apply", get_tree())
	_c("switching mode updates the same layer", get_tree().root.get_node("AccessLayer") == layer and (mat.get_shader_parameter("r0") as Vector3).x > 1.0)
	Store.set_value("colorblind", "off")
	Access.call("apply", get_tree())
	await get_tree().process_frame
	_c("off removes the layer", get_tree().root.get_node_or_null("AccessLayer") == null)
	Store.set_value("subtitles", false)
	_c("subtitles can be turned off", not bool(Access.call("subtitles_on")))
	Store.set_value("subtitle_size", "xlarge")
	_c("the subtitle size reads back", int(Access.call("subtitle_size")) == 34)
	Store.save(kept)
	print("access_play: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
