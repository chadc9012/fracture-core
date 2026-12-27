extends SceneTree
## the render-resolution floor reaches a real SubViewport through Phone.fit_viewport and Data.tune_viewport. "res apply: N failed"
const Phone := preload("res://scripts/phone.gd")
const Store := preload("res://scripts/front/settings_store.gd")
func _initialize() -> void:
	var f := 0
	var old := String(Store.get_value("render_res"))
	var vp := SubViewport.new()
	root.add_child(vp)
	Store.set_value("render_res", "auto")
	Phone.fit_viewport(vp)
	var auto_scale := vp.scaling_3d_scale
	Store.set_value("render_res", "4k")
	Phone.fit_viewport(vp)
	var short := Phone._short_side()
	print("window short side ", short, "  auto scale ", auto_scale, "  4k scale ", vp.scaling_3d_scale)
	if short < 2160 and vp.scaling_3d_scale <= auto_scale:
		f += 1
	if vp.scaling_3d_scale > 2.0 or vp.scaling_3d_scale < 1.0:
		f += 1
	Store.set_value("render_res", "auto")
	Phone.fit_viewport(vp)
	if vp.scaling_3d_scale != auto_scale:
		f += 1
	Store.set_value("render_res", old)
	print("res apply: %d failed" % f)
	quit(f)
