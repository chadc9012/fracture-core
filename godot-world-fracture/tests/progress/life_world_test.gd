extends SceneTree
## LIFE in the street (scripts/progress/life_world.gd): each street shows only its own city's owned businesses, and every
## LIFE spot stands clear of the hub's doors on its side of the avenue (so ENTER never picks the wrong one).
## Run: godot --headless --path . --script res://tests/progress/life_world_test.gd

const LW := preload("res://scripts/progress/life_world.gd")
const Life := preload("res://scripts/progress/life.gd")
const Street := preload("res://scripts/city/street_slice.gd")

var fails := 0

func check(name: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + name)
	if not ok:
		fails += 1

func _init() -> void:
	var t := 86400 * 20000
	var p := { "xp": 200000, "nex": 10000000 }
	for b in ["food-truck", "cafe", "car-wash", "nightclub"]:
		Life.buy(p, b, t)
	var nexus: Array = LW.here(p, "nexus").map(func(b): return String(b.id))
	var neon: Array = LW.here(p, "neon").map(func(b): return String(b.id))
	check("Nexus shows its café and car wash (%s)" % [nexus], nexus == ["cafe", "car-wash"])
	check("Neon shows its truck and club (%s)" % [neon], neon == ["food-truck", "nightclub"])
	check("the coast shows none", LW.here(p, "coast").is_empty())
	check("every business has a slot", Life.BUSINESSES.all(func(b): return LW.SLOTS.has(String(b.id))))
	var spots: Array = LW.SLOTS.values() + [LW.CREW_AT, LW.FAMILY_AT]
	for s in spots:
		var near := ""
		for d in Street.DOORS:
			if signf(float(d.x)) == signf(float(s[0])) and absf(float(d.z) - float(s[1])) < 8.0:
				near = String(d.id)
		check("spot %s clear of the doors%s" % [str(s), (" (near " + near + ")") if near != "" else ""], near == "")
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			if signf(float(spots[i][0])) == signf(float(spots[j][0])):
				check("spots %s and %s apart" % [str(spots[i]), str(spots[j])], absf(float(spots[i][1]) - float(spots[j][1])) >= 8.0)
	print("life world test: %d failed" % fails)
	quit(1 if fails > 0 else 0)
