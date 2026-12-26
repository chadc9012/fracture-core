extends SceneTree
const Rules := preload("res://scripts/front/coach_rules.gd")
var ok := true
func _check(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	_check("first lesson is MOVE", Rules.next([]).id == "move")
	_check("the combat lessons wait for the first shot", Rules.next(["move", "look", "jump", "sprint"]).id == "fire")
	_check("after the shot, aim comes next", Rules.next(["move", "look", "jump", "sprint", "fire"]).id == "ads")
	var all := Rules.all_ids()
	_check("eleven lessons, no repeats", all.size() == 11 and all.size() == Array(all).filter(func(x): return all.count(x) == 1).size())
	_check("all done -> nothing next", Rules.next(all).is_empty())
	var mv: Dictionary = Rules.LESSONS[0]
	_check("a still stick does not complete MOVE", not Rules.complete(mv, {"move": Vector2(0.05, 0.0)}))
	_check("a pushed stick completes MOVE", Rules.complete(mv, {"move": Vector2(0.0, -0.9)}))
	_check("a press completes JUMP", Rules.complete(Rules.LESSONS[2], {"jump": true}) and not Rules.complete(Rules.LESSONS[2], {}))
	_check("touch and desk wording differ", Rules.text(mv, true) != Rules.text(mv, false))
	print("coach: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
