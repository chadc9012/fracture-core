extends RefCounted
## Emblems, transmat effects and consumables (owner, Jan 2: "Lets add everything" — the last of the Destiny items we
## lacked). Our own names. Kept in the profile (Gear.profile_load / profile_save):
##   emblems      profile.emblems (owned ids), profile.emblem (worn) — the banner on the operator plate (board_hud.gd)
##                and the character screen. Some are bought with Nex, some come with an Honors emblem (triumphs.gd seal),
##                some with a level.
##   transmats    profile.transmats, profile.transmat — the light a summoned ride comes in by (vehicle_requests.gd,
##                land_ride.gd): its colour and its shape (a column, rings, a spiral of shards, a flare of sparks)
##   consumables  profile.consumables {id: count} — bought with Nex, used from the character screen: ammo synthesis
##                (Special / Heavy rounds into the guns in hand, at once if you're in a fight, else the next one) and
##                boosts (more XP or Nex from every payment for a while: profile.boosts {kind: unix until})
const Triumphs := preload("res://scripts/progress/triumphs.gd")

## how = "nex" (bought), "seal:<id>" (an Honors emblem done), "level:<n>", "start" (everyone has it)
const EMBLEMS := {
	"fracture-line": { "name": "Fracture Line", "bg": Color(0.12, 0.14, 0.2), "fg": Color(0.55, 0.85, 1.0), "glyph": "chevron", "how": "start" },
	"ember-crown": { "name": "Ember Crown", "bg": Color(0.28, 0.08, 0.04), "fg": Color(1.0, 0.55, 0.2), "glyph": "crown", "how": "nex", "cost": 600 },
	"tidewall": { "name": "Tidewall", "bg": Color(0.03, 0.16, 0.24), "fg": Color(0.35, 0.9, 0.95), "glyph": "wave", "how": "nex", "cost": 600 },
	"null-eye": { "name": "Null Eye", "bg": Color(0.1, 0.04, 0.2), "fg": Color(0.72, 0.45, 1.0), "glyph": "eye", "how": "nex", "cost": 900 },
	"iron-oath": { "name": "Iron Oath", "bg": Color(0.16, 0.16, 0.16), "fg": Color(0.86, 0.86, 0.8), "glyph": "shield", "how": "nex", "cost": 900 },
	"sunbreak": { "name": "Sunbreak", "bg": Color(0.3, 0.2, 0.04), "fg": Color(1.0, 0.86, 0.35), "glyph": "sun", "how": "nex", "cost": 1400 },
	"stormglass": { "name": "Stormglass", "bg": Color(0.06, 0.1, 0.26), "fg": Color(0.6, 0.8, 1.0), "glyph": "bolt", "how": "nex", "cost": 1400 },
	"greenwake": { "name": "Greenwake", "bg": Color(0.04, 0.18, 0.1), "fg": Color(0.45, 0.95, 0.6), "glyph": "leaf", "how": "nex", "cost": 1400 },
	"rookie-stripe": { "name": "Rookie Stripe", "bg": Color(0.2, 0.2, 0.24), "fg": Color(1.0, 1.0, 1.0), "glyph": "bar", "how": "level:5" },
	"veteran-star": { "name": "Veteran Star", "bg": Color(0.14, 0.1, 0.06), "fg": Color(0.95, 0.75, 0.4), "glyph": "star", "how": "level:20" },
	"spearhead-seal": { "name": "Spearhead Seal", "bg": Color(0.3, 0.1, 0.04), "fg": Color(1.0, 0.55, 0.25), "glyph": "spear", "how": "seal:vanguard" },
	"pathfinder-seal": { "name": "Pathfinder Seal", "bg": Color(0.04, 0.2, 0.12), "fg": Color(0.4, 0.9, 0.6), "glyph": "compass", "how": "seal:pathfinder" },
	"curator-seal": { "name": "Curator Seal", "bg": Color(0.14, 0.06, 0.26), "fg": Color(0.72, 0.45, 1.0), "glyph": "gem", "how": "seal:curator" },
	"trials-gold": { "name": "Trials · Gold", "bg": Color(0.22, 0.16, 0.04), "fg": Color(1.0, 0.8, 0.3), "glyph": "shield", "how": "trials:2" },
	"trials-diamond": { "name": "Trials · Diamond", "bg": Color(0.04, 0.1, 0.24), "fg": Color(0.45, 0.7, 1.0), "glyph": "gem", "how": "trials:4" },
	"trials-crimson": { "name": "Trials · Crimson", "bg": Color(0.22, 0.02, 0.06), "fg": Color(0.95, 0.2, 0.3), "glyph": "star", "how": "trials:5" },
	"trials-iridescent": { "name": "Trials · Iridescent", "bg": Color(0.14, 0.06, 0.24), "fg": Color(0.85, 0.6, 1.0), "glyph": "crown", "how": "trials:6" },
	"conqueror-seal": { "name": "Conqueror Seal", "bg": Color(0.26, 0.2, 0.04), "fg": Color(1.0, 0.82, 0.3), "glyph": "crown", "how": "seal:conqueror" },
}

## style: column (the classic beam), rings (stacked rings rising), spiral (shards circling up), sparks (a burst flare)
const TRANSMATS := {
	"standard": { "name": "Standard Transmat", "color": Color(0.55, 0.85, 1.0), "style": "column", "how": "start" },
	"ember-fall": { "name": "Ember Fall", "color": Color(1.0, 0.5, 0.18), "style": "sparks", "how": "nex", "cost": 800 },
	"halo-stack": { "name": "Halo Stack", "color": Color(1.0, 0.85, 0.4), "style": "rings", "how": "nex", "cost": 800 },
	"void-spiral": { "name": "Void Spiral", "color": Color(0.7, 0.4, 1.0), "style": "spiral", "how": "nex", "cost": 1200 },
	"tide-column": { "name": "Tide Column", "color": Color(0.3, 0.95, 0.9), "style": "column", "how": "nex", "cost": 500 },
	"verdant-rings": { "name": "Verdant Rings", "color": Color(0.45, 1.0, 0.55), "style": "rings", "how": "level:10" },
	"crimson-shards": { "name": "Crimson Shards", "color": Color(1.0, 0.25, 0.3), "style": "spiral", "how": "seal:conqueror" },
	"storm-flare": { "name": "Storm Flare", "color": Color(0.6, 0.75, 1.0), "style": "sparks", "how": "seal:vanguard" },
}

## kind: synth (an ammo type's rounds into the carried guns), boost (xp / nex ×mult for `mins` of real time)
const CONSUMABLES := {
	"special-synth": { "name": "Special Ammo Synth", "kind": "synth", "ammo": "special", "cost": 120, "max": 20,
		"text": "Fills the Special (green) guns you carry with a brick's rounds." },
	"heavy-synth": { "name": "Heavy Ammo Synth", "kind": "synth", "ammo": "heavy", "cost": 220, "max": 20,
		"text": "Fills the Heavy (purple) guns you carry with a brick's rounds." },
	"field-ration": { "name": "Field Ration", "kind": "boost", "boost": "xp", "mult": 1.5, "mins": 30, "cost": 300, "max": 10,
		"text": "+50% XP from everything for 30 minutes." },
	"salvage-kit": { "name": "Salvage Kit", "kind": "boost", "boost": "nex", "mult": 1.25, "mins": 30, "cost": 400, "max": 10,
		"text": "+25% Nex from everything for 30 minutes." },
}

## the ammo synthesised while no fight was running (or from the menu mid-fight): gunplay.gd takes these on its next step
static var pending: Array = []

static func _now() -> int:
	return int(Time.get_unix_time_from_system())

static func _level(p: Dictionary) -> int:
	return int(load("res://scripts/progress/progression.gd").level_for(int(p.get("xp", 0))))

## true when `how` is met without buying (start, a level, a seal)
static func _earned(p: Dictionary, how: String) -> bool:
	if how == "start":
		return true
	if how.begins_with("level:"):
		return _level(p) >= int(how.trim_prefix("level:"))
	if how.begins_with("seal:"):
		return Triumphs.seal_done(p, how.trim_prefix("seal:"))
	if how.begins_with("trials:"):
		# the best Trials division ever reached (killbox/trials.gd): 0 Bronze … 6 Iridescent
		var tr: Dictionary = p.get("trials", {})
		return maxi(int(tr.get("ever", -1)), _trials_div(int(tr.get("best", -1)))) >= int(how.trim_prefix("trials:"))
	return false

static func _trials_div(sr: int) -> int:
	return -1 if sr < 0 else int(load("res://scripts/killbox/trials.gd").division_index(sr))

static func _table(kind: String) -> Dictionary:
	return EMBLEMS if kind == "emblem" else TRANSMATS

static func _owned_key(kind: String) -> String:
	return "emblems" if kind == "emblem" else "transmats"

static func owns(p: Dictionary, kind: String, id: String) -> bool:
	var t := _table(kind)
	if not t.has(id):
		return false
	return id in (p.get(_owned_key(kind), []) as Array) or _earned(p, String(t[id].how))

## how to get it, for the menu: "600 NEX", "LEVEL 20", "SPEARHEAD honors", "" when owned
static func how_to_get(p: Dictionary, kind: String, id: String) -> String:
	if owns(p, kind, id):
		return ""
	var d: Dictionary = _table(kind)[id]
	var how := String(d.how)
	if how == "nex":
		return "%d NEX" % int(d.cost)
	if how.begins_with("level:"):
		return "LEVEL " + how.trim_prefix("level:")
	if how.begins_with("seal:"):
		return "%s honors" % String(Triumphs.seal(how.trim_prefix("seal:")).get("name", how))
	if how.begins_with("trials:"):
		return "reach %s in Trials" % String(load("res://scripts/killbox/trials.gd").DIVISIONS[int(how.trim_prefix("trials:"))][0])
	return ""

## buys one with Nex: "" or why not
static func buy(p: Dictionary, kind: String, id: String) -> String:
	var t := _table(kind)
	if not t.has(id):
		return "No such thing."
	if owns(p, kind, id):
		return ""
	var d: Dictionary = t[id]
	if String(d.how) != "nex":
		return "Earned, not bought: " + how_to_get(p, kind, id)
	if int(p.get("nex", 0)) < int(d.cost):
		return "%s costs %d Nex." % [d.name, int(d.cost)]
	p.nex = int(p.get("nex", 0)) - int(d.cost)
	var k := _owned_key(kind)
	if not (p.get(k) is Array):
		p[k] = []
	(p[k] as Array).append(id)
	return ""

## wears one: "" or why not
static func wear(p: Dictionary, kind: String, id: String) -> String:
	if not owns(p, kind, id):
		return "Not yours yet: " + how_to_get(p, kind, id)
	p[kind] = id
	return ""

static func worn_id(p: Dictionary, kind: String) -> String:
	var id := String(p.get(kind, ""))
	return id if owns(p, kind, id) else ("fracture-line" if kind == "emblem" else "standard")

static func emblem(p: Dictionary) -> Dictionary:
	return EMBLEMS[worn_id(p, "emblem")]

static func transmat(p: Dictionary) -> Dictionary:
	return TRANSMATS[worn_id(p, "transmat")]

# ------------------------------------------------------------------------------------------------ consumables
static func count(p: Dictionary, id: String) -> int:
	return int((p.get("consumables", {}) as Dictionary).get(id, 0))

static func buy_consumable(p: Dictionary, id: String, n := 1) -> String:
	if not CONSUMABLES.has(id):
		return "No such thing."
	var c: Dictionary = CONSUMABLES[id]
	if count(p, id) + n > int(c.max):
		return "You can carry %d." % int(c.max)
	if int(p.get("nex", 0)) < int(c.cost) * n:
		return "%s costs %d Nex." % [c.name, int(c.cost)]
	p.nex = int(p.get("nex", 0)) - int(c.cost) * n
	if not (p.get("consumables") is Dictionary):
		p.consumables = {}
	p.consumables[id] = count(p, id) + n
	return ""

## uses one: returns the line to show (starting with "!" when nothing happened)
static func use(p: Dictionary, id: String, now := -1) -> String:
	if not CONSUMABLES.has(id) or count(p, id) <= 0:
		return "!None left."
	var c: Dictionary = CONSUMABLES[id]
	var t := _now() if now < 0 else now
	if String(c.kind) == "synth":
		pending.append(String(c.ammo))
	else:
		if not (p.get("boosts") is Dictionary):
			p.boosts = {}
		var k := String(c.boost)
		var from := maxi(t, int((p.boosts as Dictionary).get(k, 0)))
		p.boosts[k] = from + int(c.mins) * 60       # a second one adds its time
	p.consumables[id] = count(p, id) - 1
	if String(c.kind) == "synth":
		return "%s used — %s rounds go into your guns." % [c.name, String(c.ammo).capitalize()]
	return "%s used — %s ×%.2f for %d min." % [c.name, String(c.boost).to_upper(), float(c.mult), boost_left(p, String(c.boost), t) / 60]

## seconds left on a boost
static func boost_left(p: Dictionary, kind: String, now := -1) -> int:
	var t := _now() if now < 0 else now
	return maxi(0, int((p.get("boosts", {}) as Dictionary).get(kind, 0)) - t)

## the multiplier a payment's xp / nex gets now
static func mult(p: Dictionary, kind: String, now := -1) -> float:
	if boost_left(p, kind, now) <= 0:
		return 1.0
	for id in CONSUMABLES:
		var c: Dictionary = CONSUMABLES[id]
		if String(c.kind) == "boost" and String(c.boost) == kind:
			return float(c.mult)
	return 1.0
