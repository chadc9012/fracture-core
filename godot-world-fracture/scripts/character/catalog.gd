extends RefCounted
## The character-creation catalogue (data/character.json, exported from the web game by scripts/export-godot-character.ts):
## bodies, cut heads, the 40 named faces, sculpt sliders, skin tones, plating and optics, hairstyles, hair colours, beards,
## markings with their head-space shapes, accessories and headgear. Static lookups only.

const PATH := "res://data/character.json"
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var v: Variant = JSON.parse_string(f.get_as_text())
			if v is Dictionary:
				_data = v
	return _data

static func list(key: String) -> Array:
	return data().get(key, [])

static func find(key: String, id: String) -> Dictionary:
	for e: Dictionary in list(key):
		if e.get("id", "") == id:
			return e
	return {}

static func frames() -> Array: return list("frames")
static func heads(body: String) -> Array: return data().get("heads", {}).get(body, [])
static func faces(body: String) -> Array: return data().get("faces", {}).get(body, [])
static func face(body: String, id: String) -> Dictionary:
	for e: Dictionary in faces(body):
		if e.get("id", "") == id:
			return e
	return {}
static func head(body: String, id: String) -> Dictionary:
	for e: Dictionary in heads(body):
		if e.get("id", "") == id:
			return e
	var hs := heads(body)
	return hs[0] if hs.size() else {}

## hairstyles a body can wear (robots none)
static func hair_for(body: String) -> Array:
	var out: Array = []
	if body == "robot":
		return out
	for h: Dictionary in list("hair"):
		if body in h.get("bodies", []):
			out.append(h)
	return out

static func default_head(frame: String, body: String) -> String:
	var cls := "TITAN"
	for fr: Dictionary in frames():
		if fr.id == frame:
			cls = fr["class"]
	return data().get("defaultFace", {}).get(cls, {}).get(body, heads(body)[0].id if heads(body).size() else "")

## a swatch's colour, or null for "as modelled" (empty hex)
static func swatch(key: String, id: String) -> Variant:
	var s := find(key, id)
	var hex: String = s.get("hex", "")
	return Color(hex) if hex != "" else null

## Visible armour (owner, Nov 28: "i want more weapons and armor"): a worn chest set with its own Meshy body
## (models/operators/bodies/real-armour-<set>-<body>.glb, made headless and rigged in Meshy) is worn as that body with the
## operator's own head on it, in fights (operator_player.gd build)
const ARMOUR_FOR := ["male", "female"]

static func is_real_body(path: String) -> bool:
	return path.get_file().begins_with("real-")

## the Meshy armour body for a set and build, "" when that set has none yet
static func armour_body(set_id: String, body: String) -> String:
	var p := "res://models/operators/bodies/real-armour-%s-%s.glb" % [set_id, body]
	return p if set_id != "" and body in ARMOUR_FOR and ResourceLoader.exists(p) else ""

## armour sets whose bodies cover the hands and forearms (gloves, gauntlets, sleeves): the real-body skin tint learns
## the body's skin from those texels, and on these it took the sand fatigues and the gauntlets for skin and turned the
## armour the face's tone (Desert Viper came out pink, Nov 29). Their bodies keep their own colours
const ARMOUR_COVERED := ["cinder-vanguard", "desert-viper", "titan-bulwark", "ghost-recon", "solar-sentinel", "frostveil-knight", "neon-tactical", "wasteland-ranger"]

static func armour_covers_skin(set_id: String, path: String) -> bool:
	return set_id in ARMOUR_COVERED and path.get_file().begins_with("real-armour-")

static func body_path(frame: String, body: String, civ := false, armour := "") -> String:
	var worn := armour_body(armour, body)
	if worn != "":
		return worn
	# in regular clothes (the creator, home in Mission 01): the same build dressed in a sweater, jeans and trainers
	# (scripts/build-operator-civilian.py); a robot has no other clothes
	if civ and body != "robot":
		return "res://models/operators/bodies/civ-%s-%s.glb" % [frame, body]
	return "res://models/operators/bodies/%s-%s.glb" % [frame, body]

## Meshy characters (owner, Nov 15: "fix all the models and npcs … use what ever you need"): whole people made in Meshy
## from the NPC lineup board, rigged there on the Mixamo skeleton and textured back by tools/meshy_bake_rig.py. The
## armoured operators wear the board's three suits — Titan on the heavy male frame, Hunter on the slim female frame,
## Warlock on the athletic female frame — and a look can name any of them with "model" (the city's people do).
const HEROES := { "goliath-male": "titan", "nyx-female": "hunter", "cipher-female": "warlock",
	# the other frames wear the nearest of the three suits rather than a built body (owner, Nov 28: "use the models i gave")
	"cipher-male": "titan", "nyx-male": "titan", "goliath-female": "warlock" }
const PEOPLE := { "male": ["civ-tee", "people-beige-suit", "people-hoodie-backpack", "people-grey-suit"], "female": ["civ-business", "people-crop-jeans", "people-sundress", "people-leather-jacket"], "police": ["police"] }
## named people who have a Meshy model of their own (people.gd id → models/characters/<id>.glb)
const NAMED := { "auren": "auren-thale", "ilyra": "ilyra-sen",
	# the main cast (Nov 28, whole Meshy characters, rigged with idle, walk and run)
	"seraphine": "seraphine-vale", "voss": "elias-voss", "kael": "kael-draven", "oda": "chief-oda", "crane": "crane",
	# LIFE's people (Nov 29): the ten you can spend time with and marry, on the street and at home
	"rosa": "rosa-delgado", "nina": "nina-petrova", "elena": "elena-cruz", "tasha": "tasha-greene", "hana": "hana-sato",
	"marcus": "marcus-okafor", "kai": "kai-tanaka", "dex": "dex-okoro", "lin": "lin-yue", "samuel": "samuel-adeyemi" }
const UNIFORMED := ["npc-police", "npc-security", "npc-swat"]
const MILITARY := ["npc-army", "npc-hunter"]

## The owner's whole Meshy person for anyone in the city (owner, Nov 28: "use the models i gave", after the built bodies
## and scanned heads kept coming out wrong): a named person's own model, the soldiers in camo, the beat cop, else the
## everyday man or woman. Never "" for a person body.
static func person_model(body: String, outfit := "", person_id := "") -> String:
	if NAMED.has(person_id) and ResourceLoader.exists(model_path(String(NAMED[person_id]))):
		return String(NAMED[person_id])
	if outfit in MILITARY:
		return "army" if body == "male" else "hunter"   # the camo soldier is a man; a woman in service wears the Hunter suit
	if outfit in UNIFORMED and body == "male":
		return "police"
	var ids: Array = PEOPLE.get(body, PEOPLE.male)
	return String(ids[absi(hash(person_id + outfit)) % ids.size()])

static func model_path(id: String) -> String:
	return "res://models/characters/%s.glb" % id

## the whole-character model this look wears, or "" for the frame's body with a catalog head
static func hero_model(look: Dictionary) -> String:
	var id := String(look.get("model", ""))
	if id == "" and bool(look.get("hero", false)) and not bool(look.get("civ", false)):
		id = String(HEROES.get("%s-%s" % [look.get("frame", ""), look.get("body", "")], ""))
	if id == "" or not ResourceLoader.exists(model_path(id)):
		return ""
	return model_path(id)

## the creator calls the three builds by the body they make, not by the armour that is fitted to them later
const BUILDS := { "nyx": ["SLIM", "Lean and light"], "cipher": ["ATHLETIC", "Average height, fit"], "goliath": ["HEAVY", "Broad, big frame"] }

static func head_path(id: String) -> String:
	return "res://models/operators/heads/%s.glb" % id
