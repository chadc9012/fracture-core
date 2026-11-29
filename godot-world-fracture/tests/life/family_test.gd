extends SceneTree
## Homes and family (scripts/life/family.gd, owner Nov 28: "a family anywhere"): buying homes, moving the family, a
## partner who's a close friend, adopting, a child after a week together, pets (a horse needs land), upkeep and
## happiness, and what it adds to influence.
const Family := preload("res://scripts/life/family.gd")
const Influence := preload("res://scripts/progress/influence.gd")
var fails := 0
const X := { "level": 1, "raid_clears": 0, "street_rep": 0, "cars": 0, "army_rank": 0, "triumph_score": 0 }

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _init() -> void:
	var D := 20000
	var p := { "nex": 15000 }
	ok(Family.owns(p, "apt-1204") and String(Family.life(p).family_home) == "apt-1204", "everyone starts with Apartment 12-04")
	ok(Family.HOMES.size() >= 12 and Family.HOMES.map(func(h): return String(h.region)).has("Thalassia"), "homes all over the world")
	ok(Family.cant_buy(p, "neon-loft", 0).begins_with("They'll only sell"), "the loft wants influence")
	ok(Family.cant_buy(p, "gold-farm", 0).begins_with("◆"), "the farm wants more Nex than you have")
	ok(Family.buy_home(p, "vrd-cabin", 0).begins_with("The keys") and int(p.nex) == 6000 and Family.owns(p, "vrd-cabin"), "buy the forest cabin")
	ok(Family.move_family(p, "vrd-cabin").contains("home now") and Family.rooms(p) == 4, "make it home")
	# a partner
	var stranger := { "id": "zahra", "name": "Zahra Haddad", "age": 35, "job": "trader" }
	ok(Family.cant_ask(p, stranger, 20).begins_with("You'd need to be close"), "not with an acquaintance")
	ok(Family.cant_ask(p, { "id": "x", "name": "X", "age": 16 }, 90) == "No.", "never with someone under 18")
	ok(Family.ask_to_move_in(p, stranger, 70, D).contains("moves into Eldergrove Cabin"), "a close friend moves in")
	ok(Family.cant_ask(p, { "id": "idris", "name": "Idris", "age": 31 }, 90).begins_with("You already share"), "one partner")
	# children
	ok(Family.cant_have_child(p, D + 2).begins_with("You and Zahra have been together 2 days"), "a week together first")
	ok(Family.have_child(p, D + 8).ends_with("You and Zahra are parents."), "then a child")
	ok(Family.cant_have_child(p, D + 10).begins_with("Mira is only 2 days old"), "not two in a week")
	p.nex = 5000
	ok(Family.adopt(p, 6, D + 8).ends_with("Age 6.") and int(p.nex) == 2500, "adopt a six-year-old")
	ok(Family.age_of(Family.members(p, "child")[1], D + 8 + 14) == 8, "children grow a year a week")
	ok(Family.room_used(p) == 3 and Family.has_room(p), "three of four rooms")
	ok(Family.move_family(p, "apt-1204").begins_with("Apartment 12-04 has 2 rooms"), "too many for the apartment")
	# pets
	p.nex = 3500
	ok(Family.adopt_pet(p, "horse", D + 8).ends_with("comes home.") and int(p.nex) == 1000, "a horse at the cabin (it has land)")
	ok(Family.adopt_pet(p, "dog", D + 8).contains("the dog comes home"), "and a dog")
	ok(Family.upkeep(p) == 2 * Family.CHILD_UPKEEP + 30 + 10, "upkeep: two children, a horse, a dog")
	# days
	Family.life(p).day = D + 8
	Family.visit(p, D + 9)
	var h0 := int(Family.life(p).happy)
	var lines := Family.settle(p, D + 10)
	ok(int(p.nex) == 700 - 2 * 90 and lines.size() == 1 and int(Family.life(p).happy) == mini(100, h0 + 4), "two paid days, happier (nex %d)" % int(p.nex))
	p.nex = 0
	Family.life(p).happy = 20
	lines = Family.settle(p, D + 30)
	ok(Family.partner(p).is_empty() and lines.back().contains("Zahra has moved out") and Family.members(p, "child").size() == 2, "neglect long enough and a partner leaves; the children stay")
	# influence
	var parts := Family.influence_parts(p)
	ok(int(parts[0][1]) == 9000 / 400 and int(parts[1][1]) == 50, "PROPERTY and FAMILY count toward influence")
	ok(Influence.score(p, X) >= 15 + 22 + 50, "…and show up in the score")
	print("family: %d fail(s)" % fails)
	quit(1 if fails > 0 else 0)
