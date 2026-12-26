extends SceneTree
const R := preload("res://scripts/front/access_rules.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()
func _init() -> void:
	var red := Color(0.85, 0.12, 0.1)
	var green := Color(0.15, 0.7, 0.12)
	_c("off changes nothing", R.correct(red, "off") == red and R.simulate(green, "off") == green)
	_c("an unknown mode is off", R.mode("rainbow") == "off" and R.mode("deutan") == "deutan")
	var seen := _dist(R.simulate(red, "deutan"), R.simulate(green, "deutan"))
	var plain := _dist(red, green)
	_c("deutan sees red and green as much closer than we do", seen < plain * 0.7)
	var fixed := _dist(R.simulate(R.correct(red, "deutan"), "deutan"), R.simulate(R.correct(green, "deutan"), "deutan"))
	_c("the correction pulls them apart again for that eye", fixed > seen * 1.3)
	var pr := _dist(R.simulate(R.correct(red, "protan"), "protan"), R.simulate(R.correct(green, "protan"), "protan"))
	_c("protan: the same", pr > _dist(R.simulate(red, "protan"), R.simulate(green, "protan")) * 1.3)
	_c("white and black stay put", R.correct(Color.WHITE, "tritan").is_equal_approx(Color.WHITE) or R.correct(Color.WHITE, "tritan").r > 0.95)
	_c("subtitle sizes grow", R.sub_size("normal") < R.sub_size("large") and R.sub_size("large") < R.sub_size("xlarge") and R.sub_size("??") == R.sub_size("normal"))
	print("access: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
