extends SceneTree
## The gunsmith (gear/gunsmith.gd): a weapon evolves stage by stage (paid in Nex, modules and cores; power and a socket
## each), rarity caps it, runes are bought (three a day per smith), bound into free sockets (conflicts refused), released
## back; in a fight the runes fire on their counts; the loadout carries them to the gun; the shops and Highwatch open the
## bench; a unique encounter's first clear pays a rune.

const Smith := preload("res://scripts/gear/gunsmith.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
var fails := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)

func _initialize() -> void:
	var d := Gear.fresh()
	var p := { "nex": 100000, "level": 30 }
	var gun := { "id": "t-epic", "name": "Test Epic", "slot": "primary", "frame": "AUTO", "element": "BALLISTIC", "rarity": "epic", "power": 300 }
	var com := { "id": "t-com", "name": "Test Common", "slot": "secondary", "frame": "PISTOL", "element": "BALLISTIC", "rarity": "common", "power": 300 }
	(d.items as Array).append(gun)
	(d.items as Array).append(com)
	ok(Smith.stage(gun) == 0 and Smith.sockets(gun) == 0, "a gun starts Stock, no sockets")
	ok(Smith.evolve(d, p, "t-epic").begins_with("Needs 2 modules"), "evolving asks for modules")
	Gear.add_material(d, "modules", 40)
	Gear.add_material(d, "cores", 20)
	var msg := Smith.evolve(d, p, "t-epic")
	ok(msg.contains("TUNED") and Smith.stage(gun) == 1 and int(gun.power) == 305 and int(p.nex) == 98500 and Gear.material(d, "modules") == 38, "Tuned: +5 power, paid (%s)" % msg)
	# runes: today's three at this smith
	var today := Smith.daily_runes("rusty", 100)
	ok(today.size() == 3 and today == Smith.daily_runes("rusty", 100) and today != Smith.daily_runes("rusty", 101) or today != Smith.daily_runes("apex", 100), "three a day, the same all day, varies")
	var notday := ""
	for r in Smith.ORDER:
		if not today.has(r):
			notday = r
			break
	ok(Smith.buy_rune(d, p, "rusty", notday, 100) == "Not on the bench today.", "only today's runes")
	var r0: String = today[0]
	ok(Smith.buy_rune(d, p, "rusty", r0, 100).begins_with("Bought") and Smith.have(d, r0) == 1, "buying a rune")
	ok(Smith.socket(d, "t-epic", r0).contains("bound") and Smith.runes_of(gun) == [r0] and Smith.have(d, r0) == 0, "binding uses it up")
	Smith.give_rune(d, "STORM")
	Smith.give_rune(d, "RIFT")
	ok(Smith.socket(d, "t-epic", "RIFT" if r0 != "RIFT" else "STORM").begins_with("No free socket"), "one socket at Tuned")
	var before_rel := Smith.have(d, r0)
	ok(Smith.unsocket(d, "t-epic", r0).contains("released") and Smith.have(d, r0) == before_rel + 1 and Smith.runes_of(gun).is_empty(), "releasing gives it back")
	for i in 3:
		Smith.evolve(d, p, "t-epic")
	ok(Smith.stage(gun) == 4 and Smith.stage_name(gun) == "Mythic" and int(gun.power) == 350 and Smith.sockets(gun) == 4, "epic reaches Mythic, +50 power, 4 sockets")
	ok(Smith.evolve(d, p, "t-epic").contains("Mythic"), "nothing past Mythic")
	Smith.give_rune(d, "EMBER")
	Smith.give_rune(d, "FROST")
	ok(Smith.socket(d, "t-epic", "EMBER").contains("bound"), "ember binds")
	ok(Smith.socket(d, "t-epic", "FROST").contains("rejects"), "frost rejects ember")
	ok(Smith.socket(d, "t-epic", "EMBER").contains("already"), "no doubles")
	# rarity caps a common at Runed
	Smith.evolve(d, p, "t-com")
	Smith.evolve(d, p, "t-com")
	ok(Smith.stage(com) == 2 and Smith.next_cost(com).is_empty() and Smith.evolve(d, p, "t-com").contains("as far as"), "a common stops at Runed")
	ok(Smith.evolve(d, { "nex": 10 }, "t-epic") != "" and Smith.evolve(Gear.fresh(), p, "nope") == "Bring a weapon to the bench.", "bad input is refused")
	# in a fight
	var h := Smith.hit(["STORM", "DEVOUR", "RIFT"], 8, false, true)
	ok(int(h.chain) == 2 and is_equal_approx(float(h.mult), 2.5 * 1.25), "8th hit: storm chains, devour releases, rift on a boss (%s)" % str(h))
	ok(float(Smith.hit(["STORM"], 3, false, false).mult) == 1.0 and int(Smith.hit(["STORM"], 3, false, false).chain) == 0, "storm waits for the 4th")
	ok(is_equal_approx(float(Smith.hit(["FROST"], 1, true, false).mult), 1.3) and bool(Smith.hit(["FROST"], 6, false, false).freeze), "frost: chilled +30%, 6th freezes")
	ok(bool(Smith.hit(["EMBER"], 5, false, false).burst) and bool(Smith.hit(["BLOOM"], 4, false, false).bloom) and bool(Smith.hit(["SUN"], 6, false, false).stun), "ember / bloom / sun fire on count")
	ok(float(Smith.hit([], 8, true, true).mult) == 1.0, "no runes, nothing")
	# the loadout carries them to the gun
	d.equipped.primary = "t-epic"
	var lo := Gear.loadout(d)
	var w: Dictionary = lo.filter(func(x): return x.slot == "primary")[0]
	ok((w.runes as Array).has("EMBER") and int(w.evo) == 4, "loadout carries runes and stage")
	var gp: Node3D = Gunplay.new()
	root.add_child(gp)
	await process_frame
	gp.set_loadout(lo)
	var g = gp.guns.filter(func(x): return x.label == "Test Epic")[0]
	ok(g.runes.has("EMBER") and g.evo == 4, "the gun in hand has its runes")
	var t := Gunplay.Target.new(AABB(Vector3(-0.4, 0, 9.6), Vector3(0.8, 1.8, 0.8)), 500.0)
	t.slow = 1.0
	g.runes = ["FROST"]
	g.rune_hits = 0
	ok(is_equal_approx(gp._runes(t, g, Vector3(0, 1, 10)), 1.3), "gunplay applies frost on a slowed target")
	for i in 5:
		gp._runes(t, g, Vector3(0, 1, 10))
	ok(t.stun >= 1.2, "the 6th hit freezes it")
	# the benches
	var SV := load("res://scripts/gear/shop_view.gd")
	var sv: Control = SV.new()
	sv.shop = "rusty"
	sv.gear = d
	sv.profile = p
	root.add_child(sv)
	await process_frame
	var bench: Control = sv.open_gunsmith()
	await process_frame
	ok(bench.smith == "rusty" and bench._list.get_child_count() >= 5, "Rusty Trigger opens its gunsmith (%d rows)" % bench._list.get_child_count())
	bench._sel = "t-epic"
	bench.refresh()
	await process_frame
	ok(bench._list.get_child_count() >= 6, "a weapon on the bench shows evolve, sockets, runes")
	sv.queue_free()
	var VS := load("res://scripts/front/vendor_screen.gd")
	var vs = VS.open(self, "gunsmith")
	await process_frame
	var hv: Control = vs.open_gunsmith()
	await process_frame
	ok(hv.smith == "highwatch", "Highwatch's Weaponsmith opens the rune bench")
	vs.queue_free()
	print("gunsmith_test: %d checks, %d fails" % [checks, fails])
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails else 0)
