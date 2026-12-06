extends SceneTree
## Destiny's weapon loadout (owner, Dec 3: "gun load out should be like destiny"): every gun sorted into PRIMARY /
## SPECIAL / HEAVY by its frame (the catalogue and old saves), the three ammo types (primary never runs dry, special and
## heavy from the bricks foes drop), SWAP tapped goes primary ↔ special and held draws the heavy, the HUD's list.
## Run: godot --headless --path . --script res://tests/combat/loadout_test.gd

const Gear := preload("res://scripts/gear/gear_store.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Player := preload("res://scripts/player/operator_player.gd")

var fails := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# the slots by frame, the same split as the ammo
	for f in Weapons.ALL:
		var slot := Gear.slot_for_frame(f)
		var want: String = { "primary": "primary", "secondary": "special", "heavy": "heavy" }.get(slot, "")
		ok(slot != "" and Weapons.ammo_of(f) == want, "%s goes in %s and fires %s ammo" % [f, slot, Weapons.ammo_of(f)])
	var wrong: Array = []
	for w in Gear.data().get("weapons", []):
		# a frame family can move a gun to another ammo's slot (a linear fusion, a drum launcher: heavy; weapons.gd ARCHETYPES)
		if String(w.slot) in Gear.SLOT_FRAMES and Gear.slot_for_frame(String(w.frame), String(w.get("arch", ""))) != String(w.slot):
			wrong.append(w.name)
	ok(wrong.is_empty(), "every catalogue gun sits in its frame's slot %s" % str(wrong.slice(0, 5)))
	ok(Gear.SLOT_NAME.secondary == "Special", "the second slot reads SPECIAL")
	var fresh := Gear.fresh()
	var lo := Gear.loadout(fresh)
	ok(lo.size() == 3 and lo[0].frame == "AUTO" and lo[1].frame == "SHOTGUN" and lo[2].frame == "LMG", "a new operator carries all three: a primary, a special (the Scrap-Slugger as a slug shotgun) and a heavy (the Field LMG) %s" % str(lo.map(func(x): return x.frame)))
	# an old save: the slugger was a sidearm in the secondary, a sniper sat in the primary
	var old := { "items": [
		{ "id": "vanguard-mk4", "name": "Spearpoint MK-IV", "slot": "primary", "power": 135, "frame": "AUTO", "cls": "ar", "element": "BALLISTIC" },
		{ "id": "scrap-slugger", "name": "Scrap-Slugger", "slot": "secondary", "power": 90, "frame": "SIDEARM", "cls": "pistol", "element": "BALLISTIC" },
		{ "id": "drop-1", "name": "Long Shot", "slot": "primary", "power": 140, "frame": "SNIPER", "cls": "sniper", "element": "BALLISTIC" },
		{ "id": "drop-2", "name": "Big Iron", "slot": "secondary", "power": 120, "frame": "SIDEARM", "cls": "pistol", "element": "BALLISTIC" },
		{ "id": "drop-3", "name": "Hammer", "slot": "heavy", "power": 110, "frame": "LMG", "cls": "lmg", "element": "BALLISTIC" },
	], "equipped": { "primary": "drop-1", "secondary": "drop-2" } }
	var c := Gear.clean(old)
	ok(String(Gear.item(c, "drop-1").slot) == "secondary" and String(Gear.item(c, "drop-2").slot) == "primary", "an old save: the sniper moves to SPECIAL, the hand cannon to PRIMARY")
	ok(String(Gear.item(c, "scrap-slugger").frame) == "SHOTGUN", "the old Scrap-Slugger becomes the slug shotgun")
	var old2 := { "items": [{ "id": "vanguard-mk4", "name": "Spearpoint MK-IV", "slot": "primary", "power": 135, "frame": "AUTO", "cls": "ar", "element": "BALLISTIC" }], "equipped": { "primary": "vanguard-mk4" } }
	var c2 := Gear.clean(old2)
	ok(c2.equipped.get("heavy", "") == "field-lmg", "an old save with no heavy gets the starter Field LMG, worn %s" % str(c2.equipped))
	ok(c.equipped.get("secondary", "") == "drop-1" and c.equipped.get("primary", "") == "drop-2" and c.equipped.get("heavy", "") == "drop-3", "the worn guns follow to their new slots, the empty heavy takes the bag's best %s" % str(c.equipped))
	# ammo on the way out
	ok(Weapons.start_reserve("AUTO") == int(Weapons.FRAMES.AUTO.reserve), "a primary goes out with its full bag")
	ok(Weapons.start_reserve("SNIPER") == 10 and Weapons.start_reserve("ROCKET") == 2, "a sniper two magazines, a rocket launcher two rockets")

	# in hand
	var w := Node3D.new()
	root.add_child(w)
	var p := Player.new()
	w.add_child(p)
	p.bounds = Rect2(-60, -60, 120, 120)
	p.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var boxes: Array[AABB] = [AABB(Vector3(-200, 0, 200), Vector3(1, 1, 1))]
	p.obstacles = boxes
	p.build({})
	var gp = Gunplay.new()
	w.add_child(gp)
	gp.setup(p, p.obstacles)
	gp.set_loadout([
		{ "slot": "primary", "id": "a", "name": "Spearpoint", "frame": "AUTO", "mult": 1.0 },
		{ "slot": "secondary", "id": "b", "name": "Long Shot", "frame": "SNIPER", "mult": 1.0 },
		{ "slot": "heavy", "id": "c", "name": "Hammer", "frame": "LMG", "mult": 1.0 },
	])
	await process_frame
	ok(gp.guns.size() == 3 and gp.gun().ammo == "primary", "three guns, the primary in hand")
	gp.next_weapon()
	ok(gp.gun().frame == "SNIPER", "SWAP tapped: the special")
	gp.next_weapon()
	ok(gp.gun().frame == "AUTO", "tapped again: back to the primary")
	gp.next_weapon()
	gp.draw_heavy()
	ok(gp.gun().frame == "LMG", "SWAP held: the heavy")
	gp.next_weapon()
	ok(gp.gun().frame == "SNIPER", "a tap from the heavy goes back to the gun held before it")
	var hw: Array = gp.hud_weapons()
	ok(hw.size() == 3 and hw[0].ammo == "primary" and hw[1].ammo == "special" and hw[2].ammo == "heavy" and bool(hw[1].current), "the HUD's three in slot order, the one in hand lit")
	# primary never runs dry
	gp.guns[0].reserve = 0
	gp.step(0.016, null, false, false, 0.0)
	ok(gp.guns[0].reserve >= gp.guns[0].mag_max(), "the primary's bag never runs dry")
	# special and heavy: a kill feeds only the primary; bricks feed them
	var sn = gp.guns[1]
	sn.reserve = 0
	gp.guns[0].reserve = 50
	var t: Gunplay.Target = gp.add_dummy(Vector3(0, 0, -4), 70.0)
	gp.scavenge(t)
	ok(sn.reserve == 0 and gp.guns[0].reserve > 50, "a kill puts rounds back in the primary, not the special")
	gp.brick_roll = 0.0
	gp.drop_bricks(t, Vector3(0, 0, -4))
	ok(gp.bricks.size() == 2, "a lucky kill drops a green and a purple brick")
	gp.brick_roll = 1.0
	gp.drop_bricks(t, Vector3(10, 0, -4))
	ok(gp.bricks.size() == 2, "an unlucky one drops none")
	p.global_position = Vector3(0, 0, -4)
	gp.step(0.016, null, false, false, 0.0)
	ok(sn.reserve == Weapons.brick_rounds(sn.frame, sn.arch) and gp.bricks.is_empty(), "walking over them: the special's brick into the sniper (%d), both taken" % sn.reserve)
	sn.reserve = int(Weapons.FRAMES.SNIPER.reserve)
	ok(not gp.take_brick("special"), "a full special leaves a brick on the ground")
	print("loadout test: %d failed" % fails)
	quit(1 if fails > 0 else 0)
