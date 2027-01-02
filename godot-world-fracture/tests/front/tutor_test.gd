extends SceneTree
## the tutorial missions' rules (front/tutor_rules.gd): every stage of missions 1-4 teaches, in order, and lets go
const Rules := preload("res://scripts/front/tutor_rules.gd")
var ok := true
func _check(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	# every stage's lessons exist, and no lesson is taught in two stages
	var seen := {}
	var all_known := true
	for st: String in Rules.STAGES:
		for id: String in Rules.STAGES[st]:
			all_known = all_known and Rules.LESSONS.has(id)
			seen[id] = int(seen.get(id, 0)) + 1
	_check("every stage's lesson is defined", all_known)
	_check("no lesson is taught twice", seen.values().all(func(n: int) -> bool: return n == 1))
	_check("missions 1-4 each have stages", ["m01:", "A02", "A03", "A04"].all(func(m: String) -> bool:
		return Rules.STAGES.keys().any(func(k: String) -> bool: return k.begins_with(m))))
	_check("no stage past mission 4", not Rules.STAGES.keys().any(func(k: String) -> bool: return k.begins_with("A05") or k.begins_with("A06")))
	_check("the stairwell teaches move first", Rules.next("A02B", []) == "move")
	_check("then in order", Rules.next("A02B", ["move", "look"]) == "sprint")
	_check("a stage with nothing left is clear", Rules.stage_clear("A02C", ["crouch", "slide"]))
	_check("a stage with a lesson up holds", not Rules.stage_clear("A02C", ["crouch"]))
	_check("there is no timeout: a lesson never lets go by itself", not (Rules as GDScript).get_script_constant_map().has("WAIT_MAX"))
	_check("a skipped lesson is not taught (no air jump)", Rules.next("A04C", ["dodge"], ["air_jump"]) == "")
	_check("an unknown stage teaches nothing", Rules.next("25A", []) == "" and Rules.stage_clear("25A", []))
	_check("a pushed stick completes MOVE", Rules.complete("move", {"move": Vector2(0, 0.9)}) and not Rules.complete("move", {"move": Vector2(0.05, 0)}))
	_check("a press completes SLIDE", Rules.complete("slide", {"slide": true}) and not Rules.complete("slide", {}))
	_check("Mission 01's blast reads its own key", Rules.complete("m01_blast", {"blast": true}))
	_check("touch and desk wording differ", Rules.text("crouch", true) != Rules.text("crouch", false))
	print("tutor: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
