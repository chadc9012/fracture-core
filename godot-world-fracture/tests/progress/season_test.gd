extends SceneTree
## The season pass (progress/season.gd; owner, Dec 1: "start paid season pass and free season pass"): ranks on the XP
## every grant gives, the free track for everyone, the premium track only once the pass is owned (and then for every
## rank already reached), rewards into the profile and the gear save, and a new season starting fresh.
##   godot --headless --path godot-world-fracture --script res://tests/progress/season_test.gd
const S := preload("res://scripts/progress/season.gd")
const Catalog := preload("res://scripts/progress/store_catalog.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

var ok := true
func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _init() -> void:
	var p := { "xp": 0, "nex": 0, "level": 1 }
	var g := Gear.fresh()
	check("a new profile is rank 0", S.rank(p) == 0 and not S.owned(p))
	var res := Progression.grant(p, "mission", 0, 2500)
	check("a grant's XP moves the season (rank %d)" % S.rank(p), S.rank(p) == 2 and S.rank_progress(p) == Vector2i(500, 1000))
	check("and says so", res.lines.any(func(l: String) -> bool: return l.begins_with("SEASON RANK 2")))
	check("every rank has a premium reward; the free track has gaps", range(1, 101).all(func(r: int) -> bool: return not S.reward(r, "paid").is_empty()) and S.reward(2, "free").is_empty())
	check("rank 1 free: 200 Nex", S.claim(p, g, 1, "free", 150.0, 1) == "" and int(p.nex) == 200)
	check("not twice", S.claim(p, g, 1, "free", 150.0, 1) != "")
	check("not past your rank", S.claim(p, g, 3, "free", 150.0, 1) != "")
	check("premium locked without the pass", S.claim(p, g, 1, "paid", 150.0, 1) != "" and not S.can_claim(p, 1, "paid"))
	check("only a confirmed purchase unlocks it", not S.owned(p) and Catalog.grant(p, "season_pass_s1", "GPA.test") == "" and S.owned(p))
	check("the pass owned: rank 1 premium is the title PIONEER", S.claim(p, g, 1, "paid", 150.0, 1) == "" and "Pioneer" in (p.titles as Array))
	p.season.xp = 100 * S.XP_PER_RANK + 5000
	check("capped at rank 100", S.rank(p) == 100)
	var waiting := S.waiting(p)
	var n := S.claim_all(p, g, 150.0, 7)
	check("CLAIM ALL takes everything reached (%d of %d)" % [n, waiting], n == waiting and S.waiting(p) == 0)
	check("ciphers went in sealed (%d)" % (g.engrams as Array).size(), (g.engrams as Array).size() >= 10 and (g.engrams as Array).all(func(e: Dictionary) -> bool: return Gear.is_sealed(e)))
	check("exotics among them", (g.engrams as Array).any(func(e: Dictionary) -> bool: return Gear.rarity_of(e) == "exotic"))
	check("mods, modules and cores paid", (g.mods as Array).size() >= 10 and Gear.material(g, "modules") > 0 and Gear.material(g, "cores") > 0)
	check("rank 100's title FRACTURED", "Fractured" in (p.titles as Array))
	var p2: Dictionary = JSON.parse_string(JSON.stringify(p))
	check("claims survive a save", S.claimed(p2, 1, "free") and S.claimed(p2, 100, "paid") and S.owned(p2))
	p.season.id = "s0"
	check("a new season starts fresh (and the pass with it)", S.rank(p) == 0 and not S.owned(p))
	check("the season has days left on Dec 1 2026", S.days_left(int(Time.get_unix_time_from_datetime_string("2026-12-01T12:00:00"))) == 90)
	print("Season test: ", ok)
	quit(0 if ok else 1)
