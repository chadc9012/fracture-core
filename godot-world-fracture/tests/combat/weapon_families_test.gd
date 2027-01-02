extends SceneTree
## Weapon families (owner, Dec 5: "create more weapons use destiny's weapons list as a reference"): weapons.gd
## ARCHETYPES — Destiny's frame families inside each type (Rapid-Fire / Adaptive / Precision / High-Impact / Aggressive /
## Lightweight, a burst sidearm, a linear fusion rifle and a drum launcher on heavy ammo) — and the named guns in
## data/weapon_lines.json that gear_store.gd merges into the catalogue.
const Weapons = preload("res://scripts/combat/weapons.gd")
const Gear = preload("res://scripts/gear/gear_store.gd")

var ok := true

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

## sustained damage a second of a gun's table (a burst's bolts over its cycle; reloads left out)
func _dps(f: Dictionary) -> float:
	var bolts := float(f.get("burst", 1)) * float(f.get("pellets", 1))
	var cycle := float(f.fire_rate) + float(f.get("charge", 0.0)) + float(f.get("draw", 0.0))
	return Weapons.BASE_DAMAGE * float(f.damage) * bolts / maxf(cycle, 0.01)

func _init() -> void:
	# --- every family is a whole, sane gun
	var families := 0
	var bad: Array = []
	var dps_bad: Array = []
	var base_before: Dictionary = (Weapons.FRAMES["AUTO"] as Dictionary).duplicate(true)
	for frame in Weapons.ARCHETYPES:
		_check_frame_known(frame, bad)
		for arch in Weapons.families(frame):
			families += 1
			var f: Dictionary = Weapons.spec(frame, arch)
			if float(f.fire_rate) <= 0.0 or int(f.mag) < 1 or float(f.damage) <= 0.0 or String(f.get("label", "")) == "" or String(f.get("family", "")) == "" or f.get("arch") != arch:
				bad.append("%s:%s" % [frame, arch])
			# balance: no family more than 1.6× or less than 0.55× its type's sustained damage (a heavy-ammo family aside)
			if not f.has("ammo"):
				var r := _dps(f) / _dps(Weapons.FRAMES[frame])
				if r > 1.6 or r < 0.55:
					dps_bad.append("%s:%s %.2f×" % [frame, arch, r])
	_check("every family is a whole gun (%d families)" % families, bad.is_empty() and families >= 40, str(bad))
	_check("no family breaks its type's damage band", dps_bad.is_empty(), str(dps_bad))
	_check("a family never changes the type's own table", Weapons.FRAMES["AUTO"] == base_before and not (Weapons.FRAMES["AUTO"] as Dictionary).has("arch"))
	_check("no family (or an unknown one) is the type as it was", Weapons.spec("AUTO") == Weapons.FRAMES["AUTO"] and Weapons.spec("AUTO", "nonsense") == Weapons.FRAMES["AUTO"])

	# --- Destiny's shape: auto rifles from 720 down to 360 rpm, each slower one hitting harder
	var order := ["rapid", "adaptive", "precision", "high_impact"]
	var rpm_down := true
	var hit_up := true
	for i in range(1, order.size()):
		var a: Dictionary = Weapons.spec("AUTO", order[i - 1])
		var b: Dictionary = Weapons.spec("AUTO", order[i])
		rpm_down = rpm_down and float(b.fire_rate) > float(a.fire_rate)
		hit_up = hit_up and float(b.damage) > float(a.damage)
	_check("auto rifles: 720 → 600 → 450 → 360 rpm, each hitting harder", rpm_down and hit_up)
	_check("an Aggressive hand cannon hits harder and slower than a Precision one",
		float(Weapons.spec("SIDEARM", "aggressive").damage) > float(Weapons.spec("SIDEARM", "precision").damage) and float(Weapons.spec("SIDEARM", "aggressive").fire_rate) > float(Weapons.spec("SIDEARM", "precision").fire_rate))
	_check("the card names the family", String(Weapons.stats("SIDEARM", 1.0, "BALLISTIC", [], "aggressive").category).contains("Aggressive") and Weapons.stats("AUTO", 1.0, "BALLISTIC", [], "rapid").fire_rate > Weapons.stats("AUTO").fire_rate)
	_check("damage and recoil follow the family", Weapons.damage("AUTO", 10.0, false, "high_impact") > Weapons.damage("AUTO", 10.0, false, "rapid") and Weapons.recoil_kick("AUTO", 0, false, 0.0, "high_impact").y > Weapons.recoil_kick("AUTO", 0, false, 0.0, "rapid").y)

	# --- the families that are new guns: a burst sidearm, a linear fusion rifle and a drum launcher on heavy
	var burst := Weapons.Gun.new("PISTOL", "burst")
	burst.drawing = 0.0
	var bolts := 0
	for i in 30:
		bolts += burst.step(1.0 / 60.0, i == 0)
	_check("a burst sidearm fires three rounds a pull", bolts == 3, "%d bolts" % bolts)
	var lin := Weapons.Gun.new("FUSION", "linear")
	_check("a linear fusion rifle: one charged bolt, heavy ammo, the heavy slot", lin.ammo == "heavy" and int(lin.def().burst) == 1 and lin.def().has("charge") and Gear.slot_for_frame("FUSION", "linear") == "heavy" and String(lin.def().name) == "Linear Fusion Rifle")
	var drum := Weapons.Gun.new("GL", "drum")
	_check("a drum launcher: six shells on heavy ammo, the heavy slot", drum.ammo == "heavy" and drum.mag == 6 and Gear.slot_for_frame("GL", "drum") == "heavy" and Gear.slot_for_frame("GL", "wave") == "secondary")
	_check("a heavy family starts with heavy's reserve and bricks", Weapons.start_reserve("GL", "drum") == 6 and Weapons.brick_rounds("FUSION", "linear") == 6)
	_check("a plain fusion stays special", Weapons.Gun.new("FUSION").ammo == "special" and Weapons.Gun.new("FUSION", "rapid").ammo == "special")

	# --- the catalogue: the named lines merged, each firing as its type with its family, in the right slot
	var data := Gear.data()
	var lines: Array = (data.weapons as Array).filter(func(w): return String(w.id).begins_with("line-"))
	var wrong: Array = []
	var fams_named := {}
	for w in lines:
		var f := Weapons.frame_for(w)
		if f != String(w.frame) or Weapons.arch_for(w) != String(w.arch):
			wrong.append("%s → %s:%s" % [w.name, f, Weapons.arch_for(w)])
		if Gear.slot_for_frame(f, String(w.arch)) != String(w.slot):
			wrong.append("%s slot %s" % [w.name, w.slot])
		fams_named["%s:%s" % [w.frame, w.arch]] = true
	_check("the named lines are in the catalogue (%d)" % lines.size(), lines.size() >= 45)
	_check("each line fires as its type and family, in its slot", wrong.is_empty(), str(wrong))
	var missing: Array = []
	for frame in Weapons.ARCHETYPES:
		for arch in Weapons.families(frame):
			if not fams_named.has("%s:%s" % [frame, arch]):
				missing.append("%s:%s" % [frame, arch])
	_check("every family has at least one named gun", missing.is_empty(), str(missing))
	# (the web catalogue already holds one twin of its own — "Final Verdict" — which is not this file's to rename)
	var others := {}
	for w in data.weapons:
		if not String(w.id).begins_with("line-"):
			others[String(w.name).to_lower()] = true
	var dup: Array = []
	var seen := {}
	for w in lines:
		var n := String(w.name).to_lower()
		if others.has(n) or seen.has(n):
			dup.append(w.name)
		seen[n] = true
	_check("no named line shares a name with any other gun", dup.is_empty(), str(dup))
	_check("the new classes have labels", data.classLabel.has("handcannon") and data.classLabel.has("scout") and data.classLabel.has("linear"))

	# --- the catalogue's older guns get a family by their id: fixed, spread, never a heavy-ammo one
	var autos: Array = (data.weapons as Array).filter(func(w): return Weapons.frame_for(w) == "AUTO" and not String(w.id).begins_with("line-"))
	var spread := {}
	var stable := true
	for w in autos:
		var a := Weapons.arch_for(w)
		spread[a] = int(spread.get(a, 0)) + 1
		stable = stable and Weapons.arch_for(w) == a
	_check("the catalogue's %d auto rifles spread over the families" % autos.size(), spread.size() == 4 and not spread.has(""), str(spread))
	_check("a gun's family never changes", stable)
	var fus: Array = (data.weapons as Array).filter(func(w): return Weapons.frame_for(w) in ["FUSION", "GL"] and not w.has("arch"))
	_check("no unnamed gun is moved to heavy by its family (save a launcher carried in the heavy slot: a drum)",
		fus.all(func(w): return Weapons.arch_for(w) != "linear" and (Weapons.arch_for(w) != "drum" or String(w.slot) == "heavy")))

	# --- Jan 1 (owner "Start" on the Destiny gaps): the four types filled out, the heavy launchers fixed, each type's model
	var count := {}
	for w in data.weapons:
		if String(w.get("slot", "")) == "melee":
			continue
		var f := Weapons.frame_for(w)
		var k := f if f != "GL" else ("GL:heavy" if Weapons.arch_for(w) == "drum" else "GL:special")
		count[k] = int(count.get(k, 0)) + 1
	_check("hand cannons, scouts, pulses and both grenade launchers have at least eight guns each",
		int(count.get("SIDEARM", 0)) >= 8 and int(count.get("MARKSMAN", 0)) >= 8 and int(count.get("PULSE", 0)) >= 8 and int(count.get("GL:special", 0)) >= 6 and int(count.get("GL:heavy", 0)) >= 8, str(count))
	var rockets: Array = []
	var heavy_wrong: Array = []
	for w in data.weapons:
		if String(w.get("cls", "")) == "launcher" and String(w.get("slot", "")) == "heavy":
			var f := Weapons.frame_for(w)
			var g := Weapons.Gun.new(f, Weapons.arch_for(w))
			if f == "ROCKET":
				rockets.append(w.name)
			if g.ammo != "heavy":
				heavy_wrong.append("%s %s:%s %s" % [w.name, f, Weapons.arch_for(w), g.ammo])
	_check("the rockets fire rockets", rockets.has("Cataclysm") and rockets.has("World Ender") and rockets.has("Tankbuster RL") and rockets.has("Swarm Pod"), str(rockets))
	_check("every launcher in the heavy slot fires heavy ammo", heavy_wrong.is_empty(), str(heavy_wrong))
	_check("a glaive is not a grenade launcher", Weapons.frame_for({"name": "Arc Glaive", "cls": "polearm", "slot": "melee", "frame": "AUTO"}) != "GL")
	_check("the two new special families fly their own way", float(Weapons.spec("GL", "breach").projectile.gravity) < float(Weapons.spec("GL").projectile.gravity) and float(Weapons.spec("GL", "compact").projectile.radius) < float(Weapons.spec("GL").projectile.radius))
	var hc := Gear.model_for({"name": "Brass Verdict", "cls": "handcannon", "frame": "SIDEARM", "slot": "primary", "rarity": "common"})
	var pi := Gear.model_for({"name": "Plain Nine", "cls": "pistol", "frame": "SIDEARM", "slot": "primary", "rarity": "common"})
	var sc := Gear.model_for({"name": "Far Lantern", "cls": "scout", "frame": "MARKSMAN", "slot": "primary", "rarity": "rare"})
	var gl := Gear.model_for({"name": "Storm Drain GL", "cls": "launcher", "frame": "GL", "slot": "secondary", "rarity": "rare"})
	var rk := Gear.model_for({"name": "Cataclysm", "cls": "launcher", "frame": "HEAVY", "slot": "heavy", "rarity": "epic"})
	_check("each type shows its own model", hc == "revolver.glb" and pi == "pistol.glb" and sc in ["rifle-sniper.glb", "bullpup.glb"] and gl == "grenade-launcher.glb" and rk in ["rocket-launcher.glb", "launcher.glb"], "%s %s %s %s %s" % [hc, pi, sc, gl, rk])
	# --- Jan 1 19:13 (owner "Next"): linear fusions, trace rifles, glaives, heavy swords
	var c2 := {}
	for w in data.weapons:
		if String(w.get("slot", "")) == "melee":
			continue
		var f := Weapons.frame_for(w)
		var k := "LINEAR" if (f == "FUSION" and Weapons.arch_for(w) == "linear") else f
		c2[k] = int(c2.get(k, 0)) + 1
	_check("six or more linear fusions, trace rifles, glaives and heavy swords",
		int(c2.get("LINEAR", 0)) >= 6 and int(c2.get("TRACE", 0)) >= 6 and int(c2.get("GLAIVE", 0)) >= 6 and int(c2.get("HEAVY_SWORD", 0)) >= 6, str(c2))
	_check("a glaive is special ammo in the special slot, a sword heavy in the heavy slot",
		Weapons.ammo_for("GLAIVE") == "special" and Gear.slot_for_frame("GLAIVE") == "secondary" and Weapons.ammo_for("HEAVY_SWORD") == "heavy" and Gear.slot_for_frame("HEAVY_SWORD") == "heavy")
	_check("a glaive fires bolts and strikes harder up close", Weapons.spec("GLAIVE").has("projectile") and float(Weapons.spec("GLAIVE").melee_mult) > 1.0)
	_check("trace rifles have families", Weapons.spec("TRACE", "focused").damage > Weapons.spec("TRACE").damage and Weapons.spec("TRACE", "rapid").damage < Weapons.spec("TRACE").damage)
	_check("the glaive and sword show their own models", Gear.model_for({"name": "Harbor Pike", "frame": "GLAIVE", "slot": "secondary", "rarity": "common"}) == "spear.glb"
		and Gear.model_for({"name": "Iron Tithe", "frame": "HEAVY_SWORD", "slot": "heavy", "rarity": "common"}) in ["sword.glb", "energy-sword.glb"])
	var gp = load("res://scripts/combat/gunplay.gd").new()
	var sw := Weapons.Gun.new("HEAVY_SWORD")
	sw.mag = 2
	sw.reserve = 8
	gp.guns = [sw]
	gp.current = 0
	var fake := FakeClose.new()
	gp.close = fake
	gp._sword_step(true)
	gp._sword_step(true)      # held: no second swing
	gp._sword_step(false)
	gp._sword_step(true)
	_check("each pull of a sword's trigger is one swing at three times the damage (%d swings, %d left)" % [fake.swings, sw.mag], fake.swings == 2 and sw.mag == 0 and is_equal_approx(fake.mult, 3.0))
	gp._sword_step(false)
	_check("an empty blade takes eight swings from the reserve", sw.mag == 8 and sw.reserve == 0)
	gp.close = null
	gp.free()

	print("Weapon families test: ", ok)
	quit(0 if ok else 1)

func _check_frame_known(frame: String, bad: Array) -> void:
	if not Weapons.FRAMES.has(frame):
		bad.append("no type " + frame)


class FakeClose extends Node3D:
	var swings := 0
	var mult := 0.0
	var hold_mult := 1.0
	var hold_reach := 0.0
	func sword_swing(m: float, _r: float) -> bool:
		swings += 1
		mult = m
		return true
	func busy() -> bool:
		return false
