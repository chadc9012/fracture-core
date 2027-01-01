extends RefCounted
## NOVA shells (owner, Jan 1 "Start your suggested order", from Destiny's inventory: "NOVA shells: looks for NOVA, each
## with a small perk"). NOVA is the light at your shoulder in the story's scenes (mission/stage.gd _make_nova); a shell is
## the form she wears there — her colour, and a figure of light or an orb in rings — and one small perk in play:
##   cipher    Cipherglass: ciphers drop a quarter more often (gear_store.gd roll_drop, `drop_bonus`)
##   salvage   Salvage Lattice: a quarter more Nex for dismantling (gear_store.gd dismantle, `dismantle_bonus`)
##   seeker    Seeker's Lantern: hidden clues sensed from half again as far (encounters.gd near, `sense_mult`)
##   wayfinder Wayfinder Prism: RIDE recharges in half the time (world/land_ride.gd)
## They open with your level; the Standard Interface is everyone's from the start. INVENTORY → FLAIR → NOVA SHELL picks one
## (a tap: the next you have). Saved as profile `nova_shell`; `apply` sets the perk's switch (main.gd at start, on a change).
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")

const SHELLS := [
	{ "id": "standard", "name": "Standard Interface", "level": 1, "color": Color(0.55, 0.85, 1.0), "form": "figure", "perk": "", "says": "no perk: NOVA as she began" },
	{ "id": "cipherglass", "name": "Cipherglass Shell", "level": 5, "color": Color(0.72, 0.45, 1.0), "form": "orb", "perk": "cipher", "says": "ciphers drop 25% more often" },
	{ "id": "salvage", "name": "Salvage Lattice", "level": 10, "color": Color(1.0, 0.7, 0.3), "form": "orb", "perk": "salvage", "says": "25% more Nex for dismantling" },
	{ "id": "seeker", "name": "Seeker's Lantern", "level": 15, "color": Color(0.45, 1.0, 0.6), "form": "figure", "perk": "seeker", "says": "hidden clues sensed from 50% further" },
	{ "id": "wayfinder", "name": "Wayfinder Prism", "level": 20, "color": Color(0.92, 0.96, 1.0), "form": "orb", "perk": "wayfinder", "says": "RIDE recharges in half the time" },
]

static func shell_def(id: String) -> Dictionary:
	for s in SHELLS:
		if String(s.id) == id:
			return s
	return SHELLS[0]

static func level_of(profile: Dictionary) -> int:
	return int(profile.get("level", Progression.level_for(int(profile.get("xp", 0)))))

## the shells you have (your level opens them), in order
static func owned(profile: Dictionary) -> Array:
	var lv := level_of(profile)
	var out: Array = []
	for s in SHELLS:
		if lv >= int(s.level):
			out.append(String(s.id))
	return out

static func current(profile: Dictionary) -> Dictionary:
	var id := String(profile.get("nova_shell", "standard"))
	return shell_def(id if owned(profile).has(id) else "standard")

static func equip(profile: Dictionary, id: String) -> String:
	var s := shell_def(id)
	if String(s.id) != id:
		return "No such shell"
	if not owned(profile).has(id):
		return "%s opens at level %d" % [String(s.name), int(s.level)]
	profile["nova_shell"] = id
	apply(profile)
	return "NOVA wears the %s — %s" % [String(s.name), String(s.says)]

static func perk(profile: Dictionary) -> String:
	return String(current(profile).perk)

## the perk's switch: the rules that read it (drops, dismantling, the clue sense)
static func apply(profile: Dictionary) -> void:
	var p := perk(profile)
	Gear.drop_bonus = 1.25 if p == "cipher" else 1.0
	Gear.dismantle_bonus = 1.25 if p == "salvage" else 1.0
	(load("res://scripts/mission/encounters.gd") as GDScript).sense_mult = 1.5 if p == "seeker" else 1.0
