extends SceneTree
## LIFE (scripts/progress/life.gd): businesses fill a capped till and upgrade; a crew recruits, claims turf that pays and
## lapses without patrols; a family dates, marries, moves and has children; factions are joined, served, paid and founded;
## influence gates the bigger doors. Run: godot --headless --path . --script res://tests/progress/life_test.gd

const L := preload("res://scripts/progress/life.gd")

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok:
		fails += 1

func _init() -> void:
	var t := 86400 * 20000 + 3600 * 10
	var p := { "xp": 0, "nex": 3000 }
	check("influence starts at level 1 (2)", L.influence(p) == 2)
	check("too poor for the truck", not L.buy(p, "food-truck", t).ok)
	p.nex = 100000
	check("the café wants influence", not L.buy(p, "cafe", t).ok)
	check("buy the food truck", L.buy(p, "food-truck", t).ok and int(p.nex) == 96000)
	check("can't buy it twice", not L.buy(p, "food-truck", t).ok)
	check("two hours: 440 in the till", L.till(p, "food-truck", t + 7200) == 440)
	check("the till caps at 8 h", L.till(p, "food-truck", t + 3600 * 30) == 220 * 8)
	var r := L.collect(p, "food-truck", t + 7200)
	check("collect pays through the ledger", r.ok and int(p.nex) == 96440 and String(p.ledger[0].source) == "life")
	check("empty till after", not L.collect(p, "food-truck", t + 7200).ok)
	check("upgrade to level 2", L.upgrade(p, "food-truck", t + 7200).ok and int(p.life.biz["food-truck"].lvl) == 1)
	check("level 2 pays ×1.6", L.till(p, "food-truck", t + 7200 + 3600) == 352)
	check("level 2 till holds 12 h", L.till(p, "food-truck", t + 7200 + 3600 * 40) == int(12 * 220 * 1.6))
	check("influence counts the business (2 + 10)", L.influence(p) == 12)
	check("sell gives half back", L.sell(p, "food-truck", t + 7200).ok and not p.life.biz.has("food-truck"))

	# crew
	p.xp = 9000     # level 6 → 12 influence; plus a deed
	p.life.deeds = 3
	check("crew founded", L.found_crew(p, "Neon Jackals", "cyan", t).ok and L.has_crew(p))
	check("a second crew refused", not L.found_crew(p, "Other", "gold", t).ok)
	check("a district wants a member per district", L.claim(p, "Market Grid", t).ok)
	check("the second needs two members", not L.claim(p, "Industrial", t).ok)
	check("recruit", L.recruit(p, t).ok and int(p.life.crew.members) == 2 and L.recruit_cost(p) == 2000)
	check("second district", L.claim(p, "Industrial", t).ok and (p.life.crew.turf as Array).size() == 2)
	check("protection: 4 h of two districts and two members", L.protection(p, t + 4 * 3600) == 4 * (600 + 120))
	check("patrol holds it", L.patrol(p, t + 3600 * 40).ok and (p.life.crew.turf as Array).size() == 2)
	var lost := L.lapse(p, t + 3600 * 40 + 86400 * 2 + 60)
	check("two days unpatrolled loses the newest district", lost == ["Industrial"] and (p.life.crew.turf as Array) == ["Market Grid"])

	# family
	check("date someone", L.date(p, "rosa", t).ok and L.affinity(p, "rosa") == 12)
	check("dates are four hours apart", not L.date(p, "rosa", t + 60).ok)
	for i in 8:
		L.date(p, "rosa", t + (i + 1) * 4 * 3600)
	check("affinity tops out at 100", L.affinity(p, "rosa") == 100)
	check("propose", L.propose(p, "rosa", t + 2 * 86400).ok and String(p.life.family.spouse) == "rosa")
	check("no room in the apartment for a child", not L.child(p, t + 3 * 86400).ok)
	check("move to the townhouse", L.move(p, "townhouse").ok and String(p.life.family.home) == "townhouse")
	check("a child", L.child(p, t + 3 * 86400).ok and (p.life.family.kids as Array).size() == 1)
	check("a day between children", not L.child(p, t + 3 * 86400 + 60).ok)
	var xp0 := int(p.xp)
	check("family dinner: two heads", L.dinner(p, t + 4 * 86400).ok and int(p.xp) == xp0 + 300)
	check("once a day", not L.dinner(p, t + 4 * 86400 + 60).ok)

	# faction
	check("join the FDI", L.join(p, "fdi", t).ok and L.rank_of(p) == 1 and L.rank_name(p) == "Recruit")
	for i in 5:
		L.serve(p, t)
	check("five donations: Associate", L.rank_name(p) == "Associate")
	check("a stipend a day", L.stipend(p, t).ok and not L.stipend(p, t + 60).ok)
	check("story choice untouched", not p.has("a05_choice"))
	check("founding wants influence", not L.found_faction(p, "Too Early", t).ok or L.influence(p) >= 120)
	p.xp = 200000
	p.nex = 200000
	check("found your own", L.found_faction(p, "The Quiet Accord", t).ok and L.rank_name(p) == "Founder" and L.faction_name(p) == "The Quiet Accord")
	print("life test: %d failed" % fails)
	quit(1 if fails > 0 else 0)
