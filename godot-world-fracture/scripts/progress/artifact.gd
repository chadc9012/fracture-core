extends RefCounted
## The SEASONAL ARTIFACT (owner, Jan 1 20:18 "next": Destiny's seasonal artifact, in our own words): the Fracture Lens,
## one per season. It levels on the season pass's XP (season.gd): every 4 ranks earns a perk point (to MAX_POINTS), and
## every rank past the last point adds one to the operator's power (to MAX_POWER). The points buy perks from five
## columns of five; a column opens once COLUMN_GATE × its index perks are picked in the columns before it. Picks are
## free to undo (RESET), so a build is a choice you can change between fights.
## Effects fold into gunplay.feats (apply, called where the armour's mods are):
##   frame_damage {frame: ×}   a weapon type's damage (gunplay.gd _fire)    frame_reload {frame: ×}  its reload time
##   the usual feats (grenade_rate, melee, super, dodge_cool, shield_delay, taken, head, speed, dodge, finisher_heal)
##   set_perks [ids]           the same triggered perks the armour sets give (gunplay.gd _set_perk_kill)
## Saved on the profile: season.artifact = [perk ids].
const Season := preload("res://scripts/progress/season.gd")

const NAME := "THE FRACTURE LENS"
const RANKS_PER_POINT := 4
const MAX_POINTS := 12
const MAX_POWER := 20
const COLUMN_GATE := 2

## five columns of five: id → { name, text, col, fx }
const PERKS := {
	# 1 · weapons
	"rifle_tuning":   { "col": 0, "name": "Rifle Tuning", "text": "Auto and pulse rifles hit 10% harder", "fx": { "frame_damage": { "AUTO": 1.1, "PULSE": 1.1 } } },
	"close_work":     { "col": 0, "name": "Close Work", "text": "SMGs and sidearms hit 10% harder", "fx": { "frame_damage": { "SMG": 1.1, "SIDEARM": 1.1, "PISTOL": 1.1 } } },
	"far_sight":      { "col": 0, "name": "Far Sight", "text": "Scout rifles and bows hit 12% harder", "fx": { "frame_damage": { "MARKSMAN": 1.12, "BOW": 1.12 } } },
	"quick_cylinder": { "col": 0, "name": "Quick Cylinder", "text": "Hand cannons reload 25% faster", "fx": { "frame_reload": { "SIDEARM": 0.75 } } },
	"breach_rounds":  { "col": 0, "name": "Breach Rounds", "text": "Shotguns and fusion rifles hit 10% harder", "fx": { "frame_damage": { "SHOTGUN": 1.1, "COMBAT_SHOTGUN": 1.1, "AUTO_SHOTGUN": 1.1, "FUSION": 1.1 } } },
	# 2 · weapons
	"long_eye":       { "col": 1, "name": "Long Eye", "text": "Sniper rifles hit 10% harder", "fx": { "frame_damage": { "SNIPER": 1.1, "HEAVY_SNIPER": 1.1 } } },
	"blast_loader":   { "col": 1, "name": "Blast Loader", "text": "Grenade and rocket launchers reload 20% faster", "fx": { "frame_reload": { "GL": 0.8, "ROCKET": 0.8 } } },
	"heavy_hands":    { "col": 1, "name": "Heavy Hands", "text": "Machine guns and heavy cannons reload 20% faster", "fx": { "frame_reload": { "LMG": 0.8, "HEAVY": 0.8, "MINIGUN": 0.8, "RAILGUN": 0.8 } } },
	"blade_sync":     { "col": 1, "name": "Blade Sync", "text": "Glaives and swords hit 15% harder", "fx": { "frame_damage": { "GLAIVE": 1.15, "HEAVY_SWORD": 1.15 } } },
	"beam_focus":     { "col": 1, "name": "Beam Focus", "text": "Trace rifles hit 12% harder", "fx": { "frame_damage": { "TRACE": 1.12 } } },
	# 3 · abilities
	"spark_plug":     { "col": 2, "name": "Spark Plug", "text": "Grenades recharge 15% faster", "fx": { "grenade_rate": 1.15 } },
	"iron_fist":      { "col": 2, "name": "Iron Fist", "text": "Melee hits 20% harder", "fx": { "melee": 1.2 } },
	"overflow":       { "col": 2, "name": "Overflow", "text": "The super charges 12% faster", "fx": { "super": 1.12 } },
	"light_feet":     { "col": 2, "name": "Light Feet", "text": "Dodges come back 15% sooner", "fx": { "dodge_cool": 0.85 } },
	"fast_mend":      { "col": 2, "name": "Fast Mend", "text": "The shield starts back 20% sooner", "fx": { "shield_delay": 0.8 } },
	# 4 · survival
	"hard_shell":     { "col": 3, "name": "Hard Shell", "text": "Take 8% less damage", "fx": { "taken": 0.92 } },
	"dead_centre":    { "col": 3, "name": "Dead Centre", "text": "Precision hits 10% harder", "fx": { "head": 1.1 } },
	"harvest":        { "col": 3, "name": "Harvest", "text": "Finishers mend 30 hull", "fx": { "finisher_heal": 30.0 } },
	"stride":         { "col": 3, "name": "Long Stride", "text": "Run 5% faster", "fx": { "speed": 1.05 } },
	"second_step":    { "col": 3, "name": "Second Step", "text": "One more dodge", "fx": { "dodge": 1 } },
	# 5 · the big ones (the armour sets' triggered perks, from the artifact instead)
	"lens_momentum":  { "col": 4, "name": "Momentum", "text": "Kills raise weapon damage 15% for 4 seconds", "fx": { "set_perks": ["momentum"] } },
	"lens_chain":     { "col": 4, "name": "Chain Load", "text": "Kills put a third of a magazine back", "fx": { "set_perks": ["chain_reload"] } },
	"lens_skin":      { "col": 4, "name": "Second Skin", "text": "A kill under 30% hull brings the shield back", "fx": { "set_perks": ["second_skin"] } },
	"lens_slide":     { "col": 4, "name": "Slide Load", "text": "Sliding reloads the gun in hand", "fx": { "set_perks": ["slide_reload"] } },
	"lens_phase":     { "col": 4, "name": "Phase Guard", "text": "40% less damage for 2 s after a dodge", "fx": { "set_perks": ["phase_guard"] } },
}
const ADD := ["dodge", "finisher_heal"]

## the last power bonus worked out (gear_store.gd operator_power adds it; set by apply and the menu)
static var cached_power := 0

static func picks(p: Dictionary) -> Array:
	var s := Season.state(p)
	if not (s.get("artifact") is Array):
		s.artifact = []
	# cleaned in place (a caller may be holding the array: pick appends to it)
	var a: Array = s.artifact
	for i in range(a.size() - 1, -1, -1):
		if not PERKS.has(String(a[i])):
			a.remove_at(i)
		elif not (a[i] is String):
			a[i] = String(a[i])
	return a

static func points(p: Dictionary) -> int:
	return mini(MAX_POINTS, Season.rank(p) / RANKS_PER_POINT)

static func points_free(p: Dictionary) -> int:
	return points(p) - picks(p).size()

static func power_bonus(p: Dictionary) -> int:
	return clampi(Season.rank(p) - MAX_POINTS * RANKS_PER_POINT, 0, MAX_POWER)

## perks picked in the columns before `col`
static func picked_before(p: Dictionary, col: int) -> int:
	return picks(p).filter(func(x: String) -> bool: return int(PERKS[x].col) < col).size()

static func column_open(p: Dictionary, col: int) -> bool:
	return picked_before(p, col) >= COLUMN_GATE * col

## "" or why not
static func pick(p: Dictionary, id: String) -> String:
	if not PERKS.has(id):
		return "No such perk."
	var ps := picks(p)
	if id in ps:
		return "Already picked."
	if points_free(p) <= 0:
		return "No perk points left — the Lens earns one every %d season ranks." % RANKS_PER_POINT
	var col := int(PERKS[id].col)
	if not column_open(p, col):
		return "Pick %d more in the columns before to open this one." % (COLUMN_GATE * col - picked_before(p, col))
	ps.append(id)
	return ""

## takes a perk back (and any in later columns it was holding open)
static func unpick(p: Dictionary, id: String) -> void:
	var ps := picks(p)
	ps.erase(id)
	var changed := true
	while changed:
		changed = false
		for x in ps.duplicate():
			if not column_open(p, int(PERKS[x].col)):
				ps.erase(x)
				changed = true

static func reset(p: Dictionary) -> void:
	Season.state(p).artifact = []

## the picked perks into a feats dictionary (in place)
static func apply(feats: Dictionary, p: Dictionary) -> void:
	cached_power = power_bonus(p)
	for id in picks(p):
		var fx: Dictionary = PERKS[id].fx
		for k in fx:
			var v: Variant = fx[k]
			if k == "frame_damage" or k == "frame_reload":
				var m: Dictionary = feats.get(k, {})
				for f in v:
					m[f] = float(m.get(f, 1.0)) * float(v[f])
				feats[k] = m
			elif k == "set_perks":
				var sp: Array = feats.get("set_perks", [])
				for x in v:
					if x not in sp:
						sp.append(x)
				feats["set_perks"] = sp
			elif k in ADD:
				feats[k] = float(feats.get(k, 0.0)) + float(v)
			else:
				feats[k] = float(feats.get(k, 1.0)) * float(v)
