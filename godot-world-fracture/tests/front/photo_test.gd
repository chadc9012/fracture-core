extends SceneTree
const R := preload("res://scripts/front/photo_rules.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	_c("five looks, natural first", R.LOOKS.size() == 5 and R.look_at(0).id == "natural")
	_c("look index wraps both ways", R.look_at(5).id == "natural" and R.look_at(-1).id == "retro")
	_c("noir is monochrome", R.look_at(2).sat == 0.0)
	_c("fov is clamped", R.clamp_fov(5.0) == R.FOV_MIN and R.clamp_fov(500.0) == R.FOV_MAX and R.clamp_fov(60.0) == 60.0)
	_c("file name from time", R.file_name(1_798_000_000) == "photo_20261222_205640.png" or R.file_name(1_798_000_000).begins_with("photo_2026"))
	var n := R.file_name(1_798_000_000)
	_c("a repeat in the same second gets _2 then _3", R.unique_name(1_798_000_000, [n]).ends_with("_2.png") and R.unique_name(1_798_000_000, [n, n.replace(".png", "_2.png")]).ends_with("_3.png"))
	print("photo: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
