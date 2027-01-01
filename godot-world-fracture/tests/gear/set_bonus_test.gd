extends SceneTree
## The armour sets' bonuses in play (owner, Jan 1 15:19 "Yes"): 2 pieces of a set turn on its "two", 4 its "four" too,
## and their effects reach gunplay.feats (gear_store.gd apply_sets), the player's slide and the hull's regeneration.
const Gear = preload("res://scripts/gear/gear_store.gd")

var failed := 0
var checks := 0

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		failed += 1
		print("FAIL ", what)

func _wear(d: Dictionary, set_id: String, n: int) -> void:
	var st := Gear.armor_set(set_id)
	for i in n:
		var slot: String = Gear.ARMOR_SLOTS[i]
		var it := { "name": st.pieces[slot], "slot": slot, "element": st.element, "set": st.id, "frame": "", "cls": "",
			"rarity": "epic", "power": 150, "level": 1, "id": "s-%d" % int(d.next_id) }
		d.next_id = int(d.next_id) + 1
		(d.items as Array).append(it)
		Gear.equip(d, String(it.id))

func _feats(d: Dictionary) -> Dictionary:
	var f := {}
	Gear.apply_sets(f, d)
	return f

func _init() -> void:
	# Cinder Bastion: two = weapon damage +8%, four = +14% more and resist 4%
	var d := Gear.fresh()
	_wear(d, "cinder-vanguard", 1)
	ok(_feats(d).is_empty(), "one piece: no bonus")
	d = Gear.fresh()
	_wear(d, "cinder-vanguard", 2)
	var f := _feats(d)
	ok(is_equal_approx(float(f.get("weapon_damage", 1.0)), 1.08) and not f.has("taken"), "two pieces: weapon damage +8% %s" % f)
	d = Gear.fresh()
	_wear(d, "cinder-vanguard", 4)
	f = _feats(d)
	ok(is_equal_approx(float(f.weapon_damage), 1.22) and is_equal_approx(float(f.taken), 0.96), "four pieces: +22% and 4% less damage taken %s" % f)
	# Scrapborn Raider: move faster, slide further
	d = Gear.fresh()
	_wear(d, "scrapborn-raider", 4)
	f = _feats(d)
	ok(is_equal_approx(float(f.speed), 1.12) and is_equal_approx(float(f.slide), 1.15), "the Raider's four: 12% faster, 15% further slides %s" % f)
	# every effect the sets name reaches a feat
	var keys := {}
	for st in Gear.data().armorSets:
		for k in ["two", "four"]:
			for e in st.get(k, {}).get("effects", {}):
				keys[e] = true
	for e in keys:
		ok(e in ["weaponDamage", "resist", "moveSpeed", "slideBoost", "abilityRecharge", "regen"], "the %s effect is applied in play" % e)
	var regen_set := ""
	var ability_set := ""
	for st in Gear.data().armorSets:
		var fx: Dictionary = st.get("two", {}).get("effects", {})
		if regen_set == "" and fx.has("regen"):
			regen_set = st.id
		if ability_set == "" and fx.has("abilityRecharge"):
			ability_set = st.id
	d = Gear.fresh()
	_wear(d, regen_set, 2)
	ok(float(_feats(d).get("hull_regen", 0.0)) > 0.0, "a regen set's two pieces regenerate hull (%s)" % regen_set)
	d = Gear.fresh()
	_wear(d, ability_set, 2)
	f = _feats(d)
	ok(float(f.get("grenade_rate", 1.0)) > 1.0 and float(f.get("dodge_cool", 1.0)) < 1.0, "an ability set's two pieces recharge grenades and dodges sooner %s" % f)
	# apply_mods (what gunplay calls) carries them
	d = Gear.fresh()
	_wear(d, "cinder-vanguard", 2)
	var all := {}
	Gear.apply_mods(all, d)
	ok(float(all.get("weapon_damage", 1.0)) > 1.07, "gunplay's feats carry the set bonus")
	# the player and the hull
	var P = load("res://scripts/player/operator_player.gd")
	ok("slide_mult" in P.new(), "the player has a slide multiplier")
	print("set bonuses: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
