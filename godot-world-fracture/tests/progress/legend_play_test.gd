extends SceneTree
## The hidden classes, techniques and the forge in the real combat stack and the LEGEND page (owner, Nov 29), headless:
##   godot --headless --path godot-world-fracture --script res://tests/progress/legend_play_test.gd
## A worn Bulwark changes the operator's pace, dodge, guard and hull; its parry hits back; a grenade kill and a parry run are
## counted by the live notes; Siegebreaker / Deadeye reach the grenades and the gun; the LEGEND page wears a class, strikes a
## blueprint into the bag and names a Legendary. The real profile, gear and look are backed up first and put back after.
const Player = preload("res://scripts/player/operator_player.gd")
const Gunplay = preload("res://scripts/combat/gunplay.gd")
const Enemies = preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Feats := preload("res://scripts/progress/feats.gd")
const Forge := preload("res://scripts/progress/forge.gd")
const LegendView := preload("res://scripts/progress/legend_view.gd")
const CloseCombat := preload("res://scripts/combat/close_combat.gd")

var failed := 0
var _keep := {}

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _back_up(path: String) -> void:
	_keep[path] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else null

func _put_back() -> void:
	for path in _keep:
		if _keep[path] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(_keep[path])

func _run() -> void:
	for path in [Gear.PROFILE, Gear.PATH]:
		_back_up(path)
	await _bulwark()
	await _siege_and_eye()
	await _legend_page()
	Feats.reset_live()
	_put_back()
	print("legend play test: %d failed" % failed)
	quit(0 if failed == 0 else 1)

## a fresh stack (operator, gunplay, enemies) over a profile with these feats
func _stack(feats: Dictionary) -> Array:
	Feats.reset_live()
	var p := Gear.profile_load()
	p["feats"] = feats
	Gear.profile_save(p)
	var pl = Player.new()
	root.add_child(pl)
	pl.bounds = Rect2(-60, -60, 120, 120)
	pl.ground_at = func(_x: float, _z: float) -> float: return 0.0
	var g = Gunplay.new()
	root.add_child(g)
	g.setup(pl, pl.obstacles)
	g.grenades.persist = false
	var en = Enemies.new()
	root.add_child(en)
	en.setup(pl, g)
	en.respawn_enabled = false
	await process_frame
	return [pl, g, en]

func _free(stack: Array) -> void:
	for n in stack:
		n.queue_free()

## the worn armour's own stats move the same numbers (gear_store.gd apply_stats: Mobility, Discipline …): the classes are
## checked against a stack with no class, worn in the same gear
var _base := {}

func _bulwark() -> void:
	var b := await _stack({ "classes": [], "techs": [], "cls": "", "counts": {} })
	_base = { "speed": float(b[0].speed_mult), "reach": float(b[1].grenades.reach_mult), "rate": float(b[1].grenades.recharge_rate), "head": float(b[1].feats.get("head", 1.0)) }
	_free(b)
	await process_frame
	var s := await _stack({ "classes": ["bulwark"], "techs": ["iron-counter"], "cls": "bulwark", "counts": {} })
	var pl = s[0]
	var g = s[1]
	var en = s[2]
	var close = g.close
	var kit: Dictionary = CloseCombat.KITS[close.cls]
	ok(absf(float(pl.speed_mult) - 0.85 * float(_base.speed)) < 1e-3, "the Bulwark walks 15%% slower (%.2f against %.2f)" % [float(pl.speed_mult), float(_base.speed)])
	ok(close.max_charges == 0 and close.charges == 0, "and has no dodge at all")
	ok(absf(close.guard_max - float(kit.block.guard) * 2.0) < 1e-3, "twice the guard (%d → %d)" % [int(kit.block.guard), int(close.guard_max)])
	ok(absf(float(g.feats.hull) - 1.5) < 1e-4, "half again the hull (the views multiply enemies.hull_max by it)")
	# a parry: the Bulwark's window is half again as long, and it strikes back
	var brute = en.spawn("elite", Vector3(1.2, 0, -0.6))
	brute.target.shield = 0.0
	var hp0: float = brute.target.hp
	pl.guard = true
	close._block_t = float(kit.block.parry) * 1.4     # past the frame's own window, inside the Bulwark's
	var got: float = close.incoming(30.0, pl.position + close._fwd() * 1.5, true, brute)
	ok(got == 0.0 and close.parries == 1, "a parry late in the Bulwark's longer window still turns the blow")
	ok(brute.target.hp < hp0 - 30.0, "and it hits back (%d → %d)" % [int(hp0), int(brute.target.hp)])
	ok(int(Feats.live.parry_run) == 1, "the live notes count the parry run")
	en._hit_operator(10.0, Vector3(5, 0, 5), false, null)
	ok(int(Feats.live.parry_run) == 0, "a hit taken breaks the run")
	# Iron Counter: the counter after a parry is ×2.5
	ok(float(close.feats.counter) == 2.5, "Iron Counter makes the counter ×2.5")
	# a grenade kill is counted
	var before := Feats.count(Feats.profile(), "grenade_kills")
	var scout = en.spawn("scout", Vector3(6, 0, 0))
	g.grenade_hit(scout.target, 99999.0, scout.target.box.get_center())
	ok(Feats.count(Feats.profile(), "grenade_kills") == before + 1.0, "a grenade kill goes on the Siegebreaker's count")
	# the Bulwark's weight: everything it deals grows with the hull it carries
	en.hull_max = 300.0
	en.hull = 300.0
	ok(absf(g.feat_out() - 1.18) < 1e-3, "300 hull carried: everything hits ×1.18 (%.2f)" % g.feat_out())
	_free(s)
	await process_frame

func _siege_and_eye() -> void:
	var s := await _stack({ "classes": ["siegebreaker", "deadeye"], "techs": ["crown-shot"], "cls": "siegebreaker", "counts": {} })
	var g = s[1]
	ok(absf(g.grenades.reach_mult - 1.3 * float(_base.reach)) < 1e-3 and absf(g.grenades.recharge_rate - 1.3 * float(_base.rate)) < 1e-3, "the Siegebreaker's grenades reach wider and recharge faster (×%.2f, ×%.2f)" % [g.grenades.reach_mult, g.grenades.recharge_rate])
	ok(absf(float(g.feats.head) - 1.15) < 1e-4, "Crown Shot alone: headshots ×1.15")
	_free(s)
	await process_frame
	s = await _stack({ "classes": ["siegebreaker", "deadeye"], "techs": ["crown-shot"], "cls": "deadeye", "counts": {} })
	g = s[1]
	ok(absf(float(g.feats.head) - 1.3 * 1.15 * float(_base.head)) < 1e-3 and absf(g.grenades.reach_mult - float(_base.reach)) < 1e-3, "switched to the Deadeye: ×1.3 × 1.15 on the head, the grenades back to normal")
	_free(s)
	await process_frame

func _legend_page() -> void:
	Feats.reset_live()
	var p := Gear.profile_load()
	p["feats"] = { "classes": ["bulwark", "riftwalker"], "techs": ["last-stand"], "cls": "bulwark", "counts": {} }
	p.erase("forge")
	Forge.state(p)
	for m in Forge.MATERIALS:
		Forge.give(p, m, 40)
	Gear.profile_save(p)
	Gear.save(Gear.fresh())
	var v = LegendView.new()
	v.online = false
	v.page = "classes"
	root.add_child(v)
	await process_frame
	var labels := _text(v)
	ok(labels.contains("BULWARK") and labels.contains("RIFTWALKER") and labels.contains("???"), "the classes page: found ones by name, the rest ???")
	ok(not labels.contains("Block 1,500"), "and it never prints a locked class's condition")
	var wear: Button = null
	for b in v.find_children("*", "Button", true, false):
		if (b as Button).text == "WEAR":
			wear = b
	ok(wear != null, "an unlocked class you don't wear has WEAR")
	if wear:
		wear.pressed.emit()
		await process_frame
	ok(Feats.worn(Gear.profile_load()) == "riftwalker", "WEAR puts it on (saved)")
	v.show_page("techs")
	await process_frame
	labels = _text(v)
	ok(labels.contains("LAST STAND") and labels.contains("1 of 8"), "the techniques page: what you found, of how many")
	v.show_page("story")
	await process_frame
	ok(_text(v).contains("The Silence After"), "the World Story page shows the world's page")
	v.show_page("forge")
	await process_frame
	var bp := String(Forge.known(Gear.profile_load())[1].id)
	var res: Dictionary = v.strike(bp, 0.0)
	await process_frame
	var gear := Gear.load_save()
	var made: Array = (gear.items as Array).filter(func(it): return String(it.get("source", "")) == "Forged")
	ok(String(res.get("grade", "")) == "legendary" and made.size() == 1 and String(made[0].id) == String(res.item.id), "STRIKE: a Legendary in the bag")
	ok(_text(v).contains("WORLD FIRST") and _text(v).contains("HIDDEN CLASS UNLOCKED · FORGEMASTER"), "with its WORLD FIRST banner, and the Forgemaster opens")
	v.rename(String(res.item.id), "Dawnsplitter")
	gear = Gear.load_save()
	made = (gear.items as Array).filter(func(it): return String(it.get("source", "")) == "Forged")
	ok(String(made[0].name) == "Dawnsplitter" and String((Forge.state(Gear.profile_load()).firsts as Dictionary)[bp].name) == "Dawnsplitter", "naming it renames the item and the world-first stamp")
	v.strike(bp, 0.99)
	ok((Gear.load_save().items as Array).filter(func(it): return String(it.get("source", "")) == "Forged").size() == 2 and Forge.mats(Gear.profile_load(), "alloy") < 40, "a second strike spends again")
	v.queue_free()
	await process_frame

func _text(n: Node) -> String:
	var out := ""
	for l in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out
