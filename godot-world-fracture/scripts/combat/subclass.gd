extends RefCounted
## Destiny's subclasses (owner, Dec 1: "make more like destiny" → Subclass screen). Any operator can run any of the three
## lights; each sets the SUPER, the powered MELEE and the GRENADE family (grenades.gd FRAME_GRENADES, by the subclass's
## frame), and the CLASS ABILITY is picked from all three (it isn't tied to a light, like Destiny's barricade / dodge /
## rift). The pick is saved in user://subclass.json by the operator's class; with nothing saved a class runs its own light
## (goliath Solar, nyx Void, cipher Arc — the old fixed kits). abilities.gd builds its kit from `kit_ids`:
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
}
const ORDER := ["solar", "void", "arc"]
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
}

static func _read() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var v: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return v if v is Dictionary else {}

## the class's pick: {id, class_ability}, filled with its defaults
static func load_choice(cls: String) -> Dictionary:
	var c: Variant = _read().get(cls, {})
	var d: Dictionary = c if c is Dictionary else {}
	var id := String(d.get("id", FOR_CLASS.get(cls, "solar")))
	if not SUBCLASSES.has(id):
		id = String(FOR_CLASS.get(cls, "solar"))
	var ca := String(d.get("class_ability", CLASS_DEFAULT.get(cls, "bulwark")))
	if ca not in CLASS_ABILITIES:
		ca = String(CLASS_DEFAULT.get(cls, "bulwark"))
	return { "id": id, "class_ability": ca }

static func save_choice(cls: String, choice: Dictionary) -> void:
	var all := _read()
	all[cls] = { "id": String(choice.get("id", "solar")), "class_ability": String(choice.get("class_ability", "bulwark")) }
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(all))

## the ability ids abilities.gd casts: [class ability, melee, super]
static func kit_ids(choice: Dictionary) -> Array:
	var sc: Dictionary = SUBCLASSES.get(String(choice.get("id", "solar")), SUBCLASSES.solar)
	return [String(choice.get("class_ability", "bulwark")), String(sc.melee), String(sc.super)]

## the grenade family (grenades.gd frame) the subclass throws
static func grenade_frame(choice: Dictionary) -> String:
	return String(SUBCLASSES.get(String(choice.get("id", "solar")), SUBCLASSES.solar).frame)
