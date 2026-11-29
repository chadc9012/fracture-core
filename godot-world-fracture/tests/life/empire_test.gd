extends SceneTree
## Businesses, crews and factions (scripts/life/empire.gd, owner Nov 28): buying and upgrading a business, its till
## filling to three days, off-the-books heat and the police raid, founding a crew, hiring, turf wars and tribute,
## joining a faction (Mission 5's head start), rising, the perks, founding your own, and the influence it all adds.
const Empire := preload("res://scripts/life/empire.gd")
const Influence := preload("res://scripts/progress/influence.gd")
const DAY := 86400.0
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var T := 1_800_000_000.0
	var p := { "nex": 10000 }
	ok(Empire.BUSINESSES.size() >= 15, "businesses across the world")
	ok(Empire.cant_buy(p, "nightclub", 0).begins_with("The owner only sells"), "the nightclub wants influence")
	ok(Empire.buy(p, "noodle-bar", T, 0).ends_with("−◆ 6000") and int(p.nex) == 4000, "buy the noodle bar")
	ok(Empire.till(p, "noodle-bar", T + DAY) == 230, "a day's takings in the till")
	ok(Empire.till(p, "noodle-bar", T + 10 * DAY) == 690, "the till holds three days")
	ok(Empire.collect(p, "noodle-bar", T + 10 * DAY) == "+◆ 690 from Lantern Noodle Bar." and int(p.nex) == 4690, "collect")
	ok(Empire.upgrade_cost(p, "noodle-bar") == 3000 and Empire.upgrade(p, "noodle-bar", T + 10 * DAY).contains("level 2"), "expand to level 2")
	ok(Empire.income(p, "noodle-bar") == 345, "level 2 pays half again")
	# off the books
	p.nex = 30000
	ok(Empire.buy(p, "chop-shop", T, 999).begins_with("Underglow"), "a chop shop")
	ok(is_equal_approx(Empire.heat_rate(p, "chop-shop"), 18.0) and Empire.heat_rate(p, "noodle-bar") == 0.0, "it draws heat; the noodle bar doesn't")
	ok(Empire.collect(p, "chop-shop", T + 2 * DAY).begins_with("+◆ 1900"), "two days of chop-shop money")
	ok(Empire.collect(p, "chop-shop", T + 7 * DAY).begins_with("Police raid") and float(Empire.state(p).biz["chop-shop"].heat) == 0.0, "at 100 heat a collection is a raid; the heat clears")
	# crew
	p.nex = 3000
	ok(Empire.cant_found_crew(p, 0).begins_with("Nobody follows"), "a crew needs a name on the street")
	ok(Empire.cant_found_crew(p, 200).begins_with("◆ 5000"), "and the money")
	p.nex = 20000
	ok(Empire.found_crew(p, "Night Saints", "violet", 200).begins_with("Night Saints is on the street"), "found the Night Saints")
	ok(Empire.hire(p).ends_with("to 3.") and Empire.hire(p).ends_with("to 4.") and Empire.hire(p).begins_with("4 is all"), "hire up to four without turf")
	ok(Empire.take_turf(p, "neon-rooftops", 100.0).contains("held. You lost two"), "the Rooftops are too strong (48+16 vs 90)")
	ok(int(Empire.crew(p).muscle) == 2, "…and it cost two")
	ok(Empire.take_turf(p, "neon-slums", 100.0).contains("takes A-Slums"), "the Slums fall (24+16 vs 30)")
	ok(Empire.holds_in(p, "Neon City") and is_equal_approx(Empire.heat_rate(p, "chop-shop"), 9.0), "turf in Neon City halves the chop shop's heat")
	ok(Empire.muscle_cap(p) == 6, "turf makes room for more muscle")
	Empire.crew(p).tribute_at = T
	var n0 := int(p.nex)
	ok(Empire.collect_tribute(p, T + DAY) == "+◆ 180 tribute from the turf." and int(p.nex) == n0 + 180, "a day's tribute")
	# factions
	p.a05_choice = "ascendancy"
	ok(Empire.join(p, "breakers", T).contains("remember whose side") and int(Empire.state(p).standing) == 100, "the Breakers remember Mission 5")
	ok(Empire.income(p, "chop-shop") == int(round(950 * 1.25)), "Breakers: off-the-books pays 25% more")
	Empire.accrue_standing(p, T + 4 * DAY)
	ok(int(Empire.state(p).standing) == 160 and Empire.rank_name(p) == "Splinter", "standing grows by the day; a rank")
	p.nex = 5000
	ok(Empire.join(p, "controllers", T) != "" and int(Empire.state(p).standing) == 0, "switch to the Controllers: start over")
	ok(is_equal_approx(Empire.heat_rate(p, "chop-shop"), 4.5), "Controllers: heat halved again")
	ok(Empire.tithe(p).ends_with("notes your contribution.") and int(Empire.state(p).standing) == 25, "tithe for standing")
	# your own
	ok(Empire.cant_found_faction(p, 2000).begins_with("Hold 3 turf"), "your own faction needs the map")
	(Empire.crew(p).turf as Array).append_array(["neon-market", "nexus-warrens"])
	ok(Empire.cant_found_faction(p, 900).begins_with("The powers only answer"), "and FEARED influence")
	p.nex = 60000
	ok(Empire.found_faction(p, "The Ninth Signal", 2000).begins_with("The Ninth Signal stands beside") and Empire.faction_name(p) == "The Ninth Signal", "found The Ninth Signal")
	ok(Empire.tribute_of(p, "neon-slums") == 270 and Empire.join(p, "resonants").begins_with("You lead"), "tribute rises by half; you lead it")
	# influence
	var parts := Empire.influence_parts(p)
	ok(int(parts[2][1]) == 300 and int(parts[1][1]) == 40 + 150 + 5 * int(Empire.crew(p).muscle) and int(parts[0][1]) > 0, "BUSINESSES, CREW, FACTION count toward influence")
	print("empire: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)
