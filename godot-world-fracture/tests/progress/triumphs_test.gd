extends SceneTree
## Triumphs & Seals (progress/triumphs.gd; owner, Dec 1: "Honors & Emblems"): the lifetime counters ride progression.gd
## `event` / `grant`, a finished triumph toasts once, claiming pays Nex and score, a seal's five claimed make its title
## yours, and the title can be worn.
##   godot --headless --path godot-world-fracture --script res://tests/progress/triumphs_test.gd
const T := preload("res://scripts/progress/triumphs.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var ok := true
func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _init() -> void:
	check("four seals of five", T.SEALS.size() == 4 and T.SEALS.all(func(s: Dictionary) -> bool: return (s.triumphs as Array).size() == 5))
	var every := true
	for s in T.SEALS:
		for id in s.triumphs:
			every = every and T.TRIUMPHS.has(id)
	check("every seal's triumph is defined", every and T.TRIUMPHS.size() == 20)
	var p := { "xp": 0, "nex": 0, "level": 1 }
	var g := Gear.fresh()
	# the counters ride progression.gd
	var toasts: Array = []
	for i in 499:
		toasts.append_array(Progression.event(p, "kill", 1).filter(func(r: Dictionary) -> bool: return bool(r.get("triumph", false))))
	check("499 kills: not yet (%d / 500)" % T.progress(p, g, "hundreds_fall"), not T.is_done(p, g, "hundreds_fall") and toasts.is_empty())
	toasts.append_array(Progression.event(p, "kill", 1).filter(func(r: Dictionary) -> bool: return bool(r.get("triumph", false))))
	check("the 500th finishes Hundreds Fall and toasts once", T.is_done(p, g, "hundreds_fall") and toasts.size() == 1 and Progression.toast_line(toasts[0]).begins_with("HONOR COMPLETE"))
	check("and never again", Progression.event(p, "kill", 1).filter(func(r: Dictionary) -> bool: return bool(r.get("triumph", false))).is_empty())
	var res := Progression.grant(p, "boss", 10, 10)
	check("grant counts too (bosses %d)" % T.progress(p, g, "giant_slayer"), T.progress(p, g, "giant_slayer") == 1)
	check("progress is capped at the target", T.progress(p, g, "hundreds_fall") == 500)
	# claiming
	var nex0 := int(p.nex)
	check("claiming pays Nex and score", T.claim(p, g, "hundreds_fall") == "" and int(p.nex) == nex0 + 1500 and T.score(p) == 30)
	check("not twice", T.claim(p, g, "hundreds_fall") != "")
	check("not before it's finished", T.claim(p, g, "steady_hand") != "")
	# the computed ones
	p.level = 20
	check("Power Climb reads the level", T.is_done(p, g, "power_climb"))
	for i in 10:
		Gear.unlock_mod(g, Gear.MODS.keys()[i])
	check("Modder reads the unlocked mods", T.is_done(p, g, "modder"))
	# a whole seal → its title
	for id in T.seal("vanguard").triumphs:
		var t: Dictionary = T.TRIUMPHS[id]
		T.records(p).counts[t.kind] = int(t.target)
		T.claim(p, g, String(id))
	check("five claimed: the Spearhead seal is done", T.seal_done(p, "vanguard") and T.seal_claimed(p, "vanguard") == 5)
	check("and its title is yours", "Spearhead" in (p.titles as Array))
	check("wearing it", T.wear_title(p, "Spearhead") and T.worn_title(p) == "Spearhead")
	check("a title you don't hold can't be worn", not T.wear_title(p, "Curator"))
	check("two finished and waiting: Power Climb, Modder (%d)" % T.claimable(p, g), T.claimable(p, g) == 2)
	var p2: Dictionary = JSON.parse_string(JSON.stringify(p))
	check("all of it survives a save (score %d)" % T.score(p2), T.score(p2) == T.score(p) and T.worn_title(p2) == "Spearhead")
	print("Honors test: ", ok)
	quit(0 if ok else 1)
