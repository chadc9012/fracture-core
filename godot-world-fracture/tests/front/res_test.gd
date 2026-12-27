extends SceneTree
const R := preload("res://scripts/front/res_rules.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	_c("auto leaves the tier alone", R.scale("auto", 1080) == 0.0 and R.scale("nonsense", 1080) == 0.0)
	_c("a 540-px window asked for 1080p draws 2x", R.scale("1080p", 540) == 2.0 and R.render_short("1080p", 540) == 1080)
	_c("a 1080 screen at 1080p is native", R.scale("1080p", 1080) == 1.0)
	_c("a 1440-px phone is never lowered", R.scale("1080p", 1440) == 1.0)
	_c("4K on a 1080 screen supersamples 2x", R.scale("4k", 1080) == 2.0 and R.render_short("4k", 1080) == 2160)
	_c("4K on a 2160 screen is native", R.scale("4k", 2160) == 1.0)
	_c("1440p on a 1080 screen is 1.33x", absf(R.scale("1440p", 1080) - 1.3333) < 0.01)
	_c("capped at 2x whatever the window", R.scale("4k", 300) == 2.0)
	print("res: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
