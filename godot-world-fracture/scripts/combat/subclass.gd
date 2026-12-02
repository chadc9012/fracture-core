extends RefCounted
## Destiny's subclasses (owner, Dec 1: "make more like destiny" → Subclass screen). Any operator can run any of the four
## lights; each sets the SUPER, the powered MELEE and the GRENADE family (grenades.gd FRAME_GRENADES, by the subclass's
## frame), and the CLASS ABILITY is picked from all three (it isn't tied to a light, like Destiny's barricade / dodge /
## rift). The pick is saved in user://subclass.json by the operator's class; with nothing saved a class runs its own light
## (goliath Solar, nyx Void, cipher Arc — the old fixed kits); FROST (owner, Dec 1: "add another light") belongs to no frame and is open to all. abilities.gd builds its kit from `kit_ids`:
## [class ability, melee, super]; the grenade pick is grenades.gd's own saved choice for the subclass's frame. The menu is
## character_menu.gd's SUBCLASS sheet.

const SAVE := "user://subclass.json"

const SUBCLASSES := {
	"solar": { "name": "SOLAR", "color": Color(1.0, 0.56, 0.16), "frame": "goliath", "super": "juggernaut", "melee": "slam",
		"text": "Light as fire: stand your ground and burn through it." },
	"void": { "name": "VOID", "color": Color(0.72, 0.42, 1.0), "frame": "nyx", "super": "blade_dance", "melee": "blades",
		"text": "Light as emptiness: vanish, then strike from nowhere." },
	"arc": { "name": "ARC", "color": Color(0.42, 0.88, 1.0), "frame": "cipher", "super": "resonance", "melee": "arc_surge",
		"text": "Light as lightning: chain it through a crowd and stun them." },
	"frost": { "name": "FROST", "color": Color(0.45, 0.58, 1.0), "frame": "frost", "super": "glacial_tempest", "melee": "frost_shard",
		"text": "Light as ice: freeze them where they stand, then shatter them." },
}
const ORDER := ["solar", "void", "arc", "frost"]
const CLASS_ABILITIES := ["bulwark", "shadow_step", "gravity_well"]
const FOR_CLASS := { "goliath": "solar", "nyx": "void", "cipher": "arc" }
const CLASS_DEFAULT := { "goliath": "bulwark", "nyx": "shadow_step", "cipher": "gravity_well" }
## what each ability does, for the sheet (abilities.gd's header, in words)
const TEXT := {
	"bulwark": "A hard-light wall in front of you: cover for 8 s.",
	"shadow_step": "Blink 8 m ahead and stay unseen for 3 s.",
	"gravity_well": "A field at the crosshair holds foes for 5 s.",
	"slam": "Leap and slam: knocks down everything round you.",
	"blades": "Three blades seek three foes.",
	"arc_surge": "Lightning chains through four foes and stuns them.",
	"juggernaut": "12 s: 70% less damage taken, melee ×2, shield refilled.",
	"blade_dance": "Six dashes through the nearest foes, untouchable throughout.",
	"resonance": "Charge, then a 10 m blast that knocks everything down.",
	"frost_shard": "Three shards seek the nearest foes in front and freeze them for 2.5 s.",
	"glacial_tempest": "A 9 m ring of ice: everything inside frozen for 4 s, then shattered.",
}

static func _read() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var v: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return v if v is Dictionary else {}

## the class's pick: {id, class_ability, aspects, fragments} — the aspects and fragments are the current light's (each light
## keeps its own build, Destiny's way), filled with defaults (the light's first two aspects, no fragments)
static func load_choice(cls: String) -> Dictionary:
	var c: Variant = _read().get(cls, {})
	var d: Dictionary = c if c is Dictionary else {}
	var id := String(d.get("id", FOR_CLASS.get(cls, "solar")))
	if not SUBCLASSES.has(id):
		id = String(FOR_CLASS.get(cls, "solar"))
	var ca := String(d.get("class_ability", CLASS_DEFAULT.get(cls, "bulwark")))
	if ca not in CLASS_ABILITIES:
		ca = String(CLASS_DEFAULT.get(cls, "bulwark"))
	var lights: Variant = d.get("lights", {})
	var lb: Variant = (lights as Dictionary).get(id, {}) if lights is Dictionary else {}
	var build: Dictionary = lb if lb is Dictionary else {}
	var asp: Array = []
	for a in build.get("aspects", []):
		if String(a) in aspects_of(id) and String(a) not in asp and asp.size() < 2:
			asp.append(String(a))
	if not build.has("aspects"):
		asp = aspects_of(id).slice(0, 2)
	var frs: Array = []
	var room := slots_for(asp)
	for f in build.get("fragments", []):
		if String(f) in fragments_of(id) and String(f) not in frs and frs.size() < room:
			frs.append(String(f))
	return { "id": id, "class_ability": ca, "aspects": asp, "fragments": frs }

static func save_choice(cls: String, choice: Dictionary) -> void:
	var all := _read()
	var was: Variant = all.get(cls, {})
	var lights: Dictionary = {}
	if was is Dictionary and (was as Dictionary).get("lights") is Dictionary:
		lights = (was as Dictionary).lights
	var id := String(choice.get("id", "solar"))
	if choice.has("aspects") or choice.has("fragments"):
		lights[id] = { "aspects": (choice.get("aspects", []) as Array).duplicate(), "fragments": (choice.get("fragments", []) as Array).duplicate() }
	all[cls] = { "id": id, "class_ability": String(choice.get("class_ability", "bulwark")), "lights": lights }
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all))

# ------------------------------------------------------------------------------------- aspects and fragments
## (owner, Dec 1: "next" → Aspects & Fragments). Each light has three ASPECTS; two are equipped, each changes the light's
## super, melee or survival and opens fragment SLOTS. FRAGMENTS (six a light) fill those slots: a small effect, some with an
## armour-stat bonus or cost (`stat`, added to the worn armour's totals in gear_store.gd stat_totals). The effects:
##   kit keys (abilities.gd refresh_kit bakes them into the kit): super_time / super_dmg / super_radius (×), super_count
##   (+), melee_dmg / melee_cool (×), melee_count (+), class_cool (×)
##   feats keys (gear_store.gd apply_mods → `apply_feats`): taken, shield_delay, speed, dodge_cool, super, melee,
##   grenade_rate, head (×)
const KIT_KEYS := ["super_time", "super_dmg", "super_radius", "super_count", "melee_dmg", "melee_cool", "melee_count", "class_cool"]
const ADD_KEYS := ["super_count", "melee_count"]
const ASPECTS := {
	"everburn": { "light": "solar", "name": "Everburn", "slots": 2, "text": "Juggernaut lasts 50% longer.", "fx": { "super_time": 1.5 } },
	"kindling": { "light": "solar", "name": "Kindling Fist", "slots": 1, "text": "Seismic Slam hits 40% harder and comes back 20% sooner.", "fx": { "melee_dmg": 1.4, "melee_cool": 0.8 } },
	"sunwell": { "light": "solar", "name": "Sunwell", "slots": 2, "text": "The shield starts back 30% sooner and you take 8% less damage.", "fx": { "shield_delay": 0.7, "taken": 0.92 } },
	"veilwalk": { "light": "void", "name": "Veilwalk", "slots": 2, "text": "Blade Dance: two more dashes, each 25% harder.", "fx": { "super_count": 2, "super_dmg": 1.25 } },
	"nightblades": { "light": "void", "name": "Nightblades", "slots": 1, "text": "Phantom Blades: two more blades.", "fx": { "melee_count": 2 } },
	"unseen": { "light": "void", "name": "Unseen Hunger", "slots": 2, "text": "The dodge comes back 25% sooner; you run 6% faster.", "fx": { "dodge_cool": 0.75, "speed": 1.06 } },
	"overcharge": { "light": "arc", "name": "Overcharge", "slots": 2, "text": "Resonance Blast: 40% wider and 25% harder.", "fx": { "super_radius": 1.4, "super_dmg": 1.25 } },
	"forked": { "light": "arc", "name": "Forked Current", "slots": 1, "text": "Arc Surge chains through three more foes.", "fx": { "melee_count": 3 } },
	"shatterpoint": { "light": "frost", "name": "Shatterpoint", "slots": 2, "text": "Glacial Tempest: 25% wider and 30% harder.", "fx": { "super_radius": 1.25, "super_dmg": 1.3 } },
	"rimefang": { "light": "frost", "name": "Rimefang", "slots": 1, "text": "Frost Shard: two more shards, back 15% sooner.", "fx": { "melee_count": 2, "melee_cool": 0.85 } },
	"cold_blood": { "light": "frost", "name": "Cold Blood", "slots": 2, "text": "You take 10% less damage; grenades recharge 15% faster.", "fx": { "taken": 0.9, "grenade_rate": 1.15 } },
	"livewire": { "light": "arc", "name": "Livewire", "slots": 2, "text": "The super charges 15% faster; melee hits 15% harder.", "fx": { "super": 1.15, "melee": 1.15 } },
}
const FRAGMENTS := {
	"ember_resolve": { "light": "solar", "name": "Ember of Resolve", "text": "+10 Resilience.", "fx": {}, "stat": { "resilience": 10 } },
	"ember_char": { "light": "solar", "name": "Ember of Char", "text": "Grenades recharge 15% faster.", "fx": { "grenade_rate": 1.15 }, "stat": { "mobility": -10 } },
	"ember_torches": { "light": "solar", "name": "Ember of Torches", "text": "Melee hits 15% harder.", "fx": { "melee": 1.15 }, "stat": {} },
	"ember_walls": { "light": "solar", "name": "Ember of Walls", "text": "The class ability comes back 20% sooner.", "fx": { "class_cool": 0.8 }, "stat": {} },
	"ember_ash": { "light": "solar", "name": "Ember of Ash", "text": "+10 Strength.", "fx": {}, "stat": { "strength": 10 } },
	"ember_blaze": { "light": "solar", "name": "Ember of Blaze", "text": "The super charges 10% faster.", "fx": { "super": 1.1 }, "stat": { "recovery": -10 } },
	"echo_shadow": { "light": "void", "name": "Echo of Shadow", "text": "+10 Mobility.", "fx": {}, "stat": { "mobility": 10 } },
	"echo_hunger": { "light": "void", "name": "Echo of Hunger", "text": "The melee ability comes back 20% sooner.", "fx": { "melee_cool": 0.8 }, "stat": {} },
	"echo_stillness": { "light": "void", "name": "Echo of Stillness", "text": "Headshots hit 8% harder.", "fx": { "head": 1.08 }, "stat": {} },
	"echo_remnants": { "light": "void", "name": "Echo of Remnants", "text": "The dodge comes back 15% sooner.", "fx": { "dodge_cool": 0.85 }, "stat": {} },
	"echo_undermining": { "light": "void", "name": "Echo of Undermining", "text": "Grenades recharge 15% faster.", "fx": { "grenade_rate": 1.15 }, "stat": { "resilience": -10 } },
	"echo_expulsion": { "light": "void", "name": "Echo of Expulsion", "text": "+10 Intellect.", "fx": {}, "stat": { "intellect": 10 } },
	"spark_shock": { "light": "arc", "name": "Spark of Shock", "text": "+10 Discipline.", "fx": {}, "stat": { "discipline": 10 } },
	"spark_haste": { "light": "arc", "name": "Spark of Haste", "text": "You run 5% faster.", "fx": { "speed": 1.05 }, "stat": {} },
	"spark_focus": { "light": "arc", "name": "Spark of Focus", "text": "The super charges 10% faster.", "fx": { "super": 1.1 }, "stat": { "strength": -10 } },
	"spark_recharge": { "light": "arc", "name": "Spark of Recharge", "text": "The shield starts back 15% sooner.", "fx": { "shield_delay": 0.85 }, "stat": {} },
	"spark_magnitude": { "light": "arc", "name": "Spark of Magnitude", "text": "+10 Recovery.", "fx": {}, "stat": { "recovery": 10 } },
	"whisper_chains": { "light": "frost", "name": "Whisper of Chains", "text": "+10 Resilience.", "fx": {}, "stat": { "resilience": 10 } },
	"whisper_rime": { "light": "frost", "name": "Whisper of Rime", "text": "The shield starts back 15% sooner.", "fx": { "shield_delay": 0.85 }, "stat": {} },
	"whisper_bonds": { "light": "frost", "name": "Whisper of Bonds", "text": "The super charges 10% faster.", "fx": { "super": 1.1 }, "stat": { "mobility": -10 } },
	"whisper_shards": { "light": "frost", "name": "Whisper of Shards", "text": "Grenades recharge 15% faster.", "fx": { "grenade_rate": 1.15 }, "stat": { "intellect": -10 } },
	"whisper_hedrons": { "light": "frost", "name": "Whisper of Hedrons", "text": "+10 Discipline.", "fx": {}, "stat": { "discipline": 10 } },
	"whisper_fissures": { "light": "frost", "name": "Whisper of Fissures", "text": "Melee hits 15% harder.", "fx": { "melee": 1.15 }, "stat": {} },
	"spark_ions": { "light": "arc", "name": "Spark of Ions", "text": "The melee ability comes back 20% sooner.", "fx": { "melee_cool": 0.8 }, "stat": {} },
}

static func aspects_of(light: String) -> Array:
	return ASPECTS.keys().filter(func(a: String) -> bool: return String(ASPECTS[a].light) == light)

static func fragments_of(light: String) -> Array:
	return FRAGMENTS.keys().filter(func(f: String) -> bool: return String(FRAGMENTS[f].light) == light)

## the fragment slots two aspects open
static func slots_for(aspects: Array) -> int:
	var n := 0
	for a in aspects:
		n += int(ASPECTS.get(String(a), {}).get("slots", 0))
	return n

## equips an aspect in place of the earlier-picked one (two at a time); the fragments past the new slot count come off
static func pick_aspect(choice: Dictionary, aspect: String) -> String:
	if aspect not in aspects_of(String(choice.id)):
		return "That aspect isn't this light's."
	var asp: Array = choice.get("aspects", [])
	if aspect in asp:
		return ""
	if asp.size() >= 2:
		asp.remove_at(0)
	asp.append(aspect)
	choice.aspects = asp
	var frs: Array = choice.get("fragments", [])
	choice.fragments = frs.slice(0, slots_for(asp))
	return ""

## puts a fragment in a free slot, or takes it out; "" or why not
static func toggle_fragment(choice: Dictionary, frag: String) -> String:
	if frag not in fragments_of(String(choice.id)):
		return "That fragment isn't this light's."
	var frs: Array = choice.get("fragments", [])
	if frag in frs:
		frs.erase(frag)
	elif frs.size() >= slots_for(choice.get("aspects", [])):
		return "No free slot: take a fragment out, or pick an aspect with more slots."
	else:
		frs.append(frag)
	choice.fragments = frs
	return ""

## everything the build's aspects and fragments do: {key: factor or sum}
static func build_fx(choice: Dictionary) -> Dictionary:
	var out := {}
	var parts: Array = []
	for a in choice.get("aspects", []):
		parts.append(ASPECTS.get(String(a), {}).get("fx", {}))
	for f in choice.get("fragments", []):
		parts.append(FRAGMENTS.get(String(f), {}).get("fx", {}))
	for fx: Dictionary in parts:
		for k in fx:
			if k in ADD_KEYS:
				out[k] = float(out.get(k, 0.0)) + float(fx[k])
			else:
				out[k] = float(out.get(k, 1.0)) * float(fx[k])
	return out

## the fragments' armour-stat bonuses and costs
static func stat_bonus(choice: Dictionary) -> Dictionary:
	var out := {}
	for f in choice.get("fragments", []):
		var st: Dictionary = FRAGMENTS.get(String(f), {}).get("stat", {})
		for k in st:
			out[k] = int(out.get(k, 0)) + int(st[k])
	return out

## folds the build's feats keys into a feats dictionary (in place; the kit keys stay for abilities.gd)
static func apply_feats(feats: Dictionary, choice: Dictionary) -> void:
	var fx := build_fx(choice)
	for k in fx:
		if k in KIT_KEYS:
			continue
		feats[k] = float(feats.get(k, 1.0)) * float(fx[k])

## the build of whoever is playing (the saved look's frame → the combat class), for places with no class to hand
static func current() -> Dictionary:
	var look: Dictionary = load("res://scripts/character/character_store.gd").load_look()
	var f := String(look.get("frame", "goliath"))
	return load_choice(f if FOR_CLASS.has(f) else "goliath")

## an ability with the build baked in: `role` is "super", "melee" or "class"
static func tuned(a: Dictionary, role: String, fx: Dictionary) -> Dictionary:
	var k := a.duplicate()
	match role:
		"super":
			if k.has("seconds"):
				k.seconds = float(k.seconds) * float(fx.get("super_time", 1.0))
			if k.has("dmg"):
				k.dmg = float(k.dmg) * float(fx.get("super_dmg", 1.0))
			if k.has("radius"):
				k.radius = float(k.radius) * float(fx.get("super_radius", 1.0))
			if k.has("count"):
				k.count = int(k.count) + int(fx.get("super_count", 0))
		"melee":
			if k.has("dmg"):
				k.dmg = float(k.dmg) * float(fx.get("melee_dmg", 1.0))
			if k.has("cool"):
				k.cool = float(k.cool) * float(fx.get("melee_cool", 1.0))
			if k.has("count"):
				k.count = int(k.count) + int(fx.get("melee_count", 0))
		_:
			if k.has("cool"):
				k.cool = float(k.cool) * float(fx.get("class_cool", 1.0))
	return k

## the ability ids abilities.gd casts: [class ability, melee, super]
static func kit_ids(choice: Dictionary) -> Array:
	var sc: Dictionary = SUBCLASSES.get(String(choice.get("id", "solar")), SUBCLASSES.solar)
	return [String(choice.get("class_ability", "bulwark")), String(sc.melee), String(sc.super)]

## the grenade family (grenades.gd frame) the subclass throws
static func grenade_frame(choice: Dictionary) -> String:
	return String(SUBCLASSES.get(String(choice.get("id", "solar")), SUBCLASSES.solar).frame)
