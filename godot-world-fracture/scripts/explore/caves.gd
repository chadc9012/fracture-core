extends RefCounted
## EXPLORATION (owner's list, Dec 5 19:34: "caves, underground tunnels, underwater caves to search … when you thought you
## seen it all your really just getting started"): the places under the world, and the secrets layered through them.
##
## Every site is a run of CHAMBERS. The first is always open. The ones past it are sealed: a KEY you find in another site
## (the keys chain the sites together, so one cave sends you to the next), your LEVEL, or how far the STORY has gone. In
## the chambers: CACHES (Nex and XP), RELICS (a gear drop), LORE (a carved tablet, a log, a note — the hidden history of the
## Fracture) and KEYS. Read every tablet and the last place opens: THE UNDERVAULT, under everything, the reveal that the
## world goes deeper than you thought.
##
## Pure rules (profile in, results out); the places are built by cave_build.gd and entered from the avenues' storm drains
## (street_slice.gd) and the lands' cave mouths (arrival_view.gd). Profile: `caves_found` [site ids], `caves_taken`
## [secret ids], `cave_keys` [key ids].

const Progression := preload("res://scripts/progress/progression.gd")

## kinds: "tunnel" (under a city), "cave" (in a land), "sea" (flooded, under Thalassia), "vault" (the Undervault)
## gate: {} open · {key: id} · {level: n} · {story: n} (story missions done) · {lore: "all"}
const SITES := {
	"underline": { "name": "THE UNDERLINE", "kind": "tunnel", "land": "nexus", "line": "Storm drains and a metro spur they bricked up before the Fracture.",
		"chambers": [
			{ "name": "STORM DRAIN", "gate": {}, "secrets": [
				{ "id": "ul-cache", "kind": "cache", "nex": 400, "xp": 150, "text": "A smuggler's bag wedged in a grate" },
				{ "id": "ul-lore", "kind": "lore", "text": "MAINTENANCE LOG 7 — \"Pumps 3 and 4 keep filling with something that isn't water. It hums.\"" },
				{ "id": "ul-key", "kind": "key", "key": "valve-wheel", "text": "A brass valve wheel, stamped SUNSCAR PUMPING STATION" }] },
			{ "name": "BRICKED SPUR", "gate": { "key": "glass-fuse" }, "secrets": [
				{ "id": "ul-relic", "kind": "relic", "text": "A transit cop's locker, still locked" },
				{ "id": "ul-lore2", "kind": "lore", "text": "A route map with a station no map shows: CENTRAL DEEP, three levels under Central." }] },
			{ "name": "CENTRAL DEEP", "gate": { "level": 15 }, "secrets": [
				{ "id": "ul-cache2", "kind": "cache", "nex": 2500, "xp": 800, "text": "A pallet of pre-Fracture Nex chips" },
				{ "id": "ul-lore3", "kind": "lore", "text": "Platform sign, half melted: \"ALL TRAINS TERMINATE — DO NOT DESCEND\". Someone carved under it: WE DID." }] },
		] },
	"neon-sewers": { "name": "THE NEON UNDERCITY", "kind": "tunnel", "land": "neon", "line": "Under the strip: old casino vaults, sewer mains and a speakeasy nobody closed.",
		"chambers": [
			{ "name": "SEWER MAIN", "gate": {}, "secrets": [
				{ "id": "nu-cache", "kind": "cache", "nex": 400, "xp": 150, "text": "Chips in a drowned slot machine" },
				{ "id": "nu-lore", "kind": "lore", "text": "A croupier's diary — \"The house always wins. The house is under the house.\"" },
				{ "id": "nu-key", "kind": "key", "key": "pressure-seal", "text": "A diving-bell pressure seal, THALASSIA PORT on its rim" }] },
			{ "name": "DEAD VAULT", "gate": { "key": "rime-lens" }, "secrets": [
				{ "id": "nu-relic", "kind": "relic", "text": "The high-roller safe" },
				{ "id": "nu-lore2", "kind": "lore", "text": "Blueprints: the casino was built over a shaft. The shaft was there first." }] },
			{ "name": "THE LAST TABLE", "gate": { "story": 10 }, "secrets": [
				{ "id": "nu-cache2", "kind": "cache", "nex": 2500, "xp": 800, "text": "A pot nobody came back for" },
				{ "id": "nu-lore3", "kind": "lore", "text": "A dealer's card, every face the same: an eye in a cracked ring." }] },
		] },
	"sunscar": { "name": "SUNSCAR HOLLOW", "kind": "cave", "land": "solara", "line": "A cavern under the dunes; an old pumping station built into it.",
		"chambers": [
			{ "name": "THE MOUTH", "gate": {}, "secrets": [
				{ "id": "ss-cache", "kind": "cache", "nex": 500, "xp": 200, "text": "A nomad's buried strongbox" },
				{ "id": "ss-lore", "kind": "lore", "text": "Wall paintings: people walking down into the sand, and coming up different." }] },
			{ "name": "PUMPING STATION", "gate": { "key": "valve-wheel" }, "secrets": [
				{ "id": "ss-key", "kind": "key", "key": "glass-fuse", "text": "A fused-glass breaker, labelled CENTRAL DEEP SPUR" },
				{ "id": "ss-relic", "kind": "relic", "text": "The station chief's rifle case" }] },
			{ "name": "THE GLASS SEA", "gate": { "level": 20 }, "secrets": [
				{ "id": "ss-lore2", "kind": "lore", "text": "Sand fused to glass for a kilometre, and under it, a light that pulses with your heartbeat." },
				{ "id": "ss-cache2", "kind": "cache", "nex": 3000, "xp": 1000, "text": "An expedition's abandoned pay chest" }] },
		] },
	"rimedeep": { "name": "RIMEDEEP GROTTO", "kind": "cave", "land": "frostspire", "line": "Ice caves under the glacier, blue all the way down.",
		"chambers": [
			{ "name": "ICE GALLERY", "gate": {}, "secrets": [
				{ "id": "rd-cache", "kind": "cache", "nex": 500, "xp": 200, "text": "A climber's frozen pack" },
				{ "id": "rd-key", "kind": "key", "key": "rime-lens", "text": "A lens of black ice that never melts, a dealer's chip frozen inside" }] },
			{ "name": "FROZEN FALLS", "gate": { "level": 12 }, "secrets": [
				{ "id": "rd-lore", "kind": "lore", "text": "A survey team's last recording: \"The ice is younger than the thing in it.\"" },
				{ "id": "rd-relic", "kind": "relic", "text": "A sealed cryo-crate" }] },
			{ "name": "THE HEART OF THE GLACIER", "gate": { "key": "root-sigil" }, "secrets": [
				{ "id": "rd-lore2", "kind": "lore", "text": "Something frozen mid-step, taller than three men, its face turned down — toward the Undervault." },
				{ "id": "rd-cache2", "kind": "cache", "nex": 3000, "xp": 1000, "text": "Pre-Fracture alloy, enough to sell" }] },
		] },
	"mirelight": { "name": "MIRELIGHT SINKS", "kind": "cave", "land": "swamps", "line": "Sinkholes into flooded caves lit by glowing fungus.",
		"chambers": [
			{ "name": "THE SINK", "gate": {}, "secrets": [
				{ "id": "ml-cache", "kind": "cache", "nex": 450, "xp": 180, "text": "A poacher's stash" },
				{ "id": "ml-lore", "kind": "lore", "text": "A shaman's carving: the swamp is a lid." }] },
			{ "name": "FUNGUS HALLS", "gate": { "story": 5 }, "secrets": [
				{ "id": "ml-key", "kind": "key", "key": "root-sigil", "text": "A sigil grown from living root, warm to the touch" },
				{ "id": "ml-relic", "kind": "relic", "text": "A swamp witch's reliquary" }] },
			{ "name": "THE DROWNED SHRINE", "gate": { "key": "ember-core" }, "secrets": [
				{ "id": "ml-lore2", "kind": "lore", "text": "The shrine's bell rings by itself at the same time each night. The same time the Fracture began." },
				{ "id": "ml-cache2", "kind": "cache", "nex": 3000, "xp": 1000, "text": "Offerings in gold" }] },
		] },
	"rootdark": { "name": "ROOTDARK CAVERN", "kind": "cave", "land": "veridan", "line": "Under the forest, the roots hold up a cave as big as a cathedral.",
		"chambers": [
			{ "name": "ROOT GATE", "gate": {}, "secrets": [
				{ "id": "rt-cache", "kind": "cache", "nex": 450, "xp": 180, "text": "A ranger's cache" },
				{ "id": "rt-lore", "kind": "lore", "text": "Field notes: \"The roots all grow toward one point. Down.\"" }] },
			{ "name": "CATHEDRAL", "gate": { "level": 10 }, "secrets": [
				{ "id": "rt-relic", "kind": "relic", "text": "A hunter's bow case in the roots" },
				{ "id": "rt-key", "kind": "key", "key": "ember-core", "text": "A core of cooling magma, held in a cage of root" }] },
			{ "name": "THE FIRST TREE", "gate": { "story": 20 }, "secrets": [
				{ "id": "rt-lore2", "kind": "lore", "text": "A tree of stone at the cave's root, its rings counting backward." },
				{ "id": "rt-cache2", "kind": "cache", "nex": 3000, "xp": 1000, "text": "Amber with things in it" }] },
		] },
	"cinderwell": { "name": "CINDERWELL VENTS", "kind": "cave", "land": "ember", "line": "Lava tubes under the volcano, still warm.",
		"chambers": [
			{ "name": "LAVA TUBE", "gate": {}, "secrets": [
				{ "id": "cw-cache", "kind": "cache", "nex": 500, "xp": 200, "text": "A miner's ore sack" },
				{ "id": "cw-lore", "kind": "lore", "text": "A furnace-priest's hymn: \"Feed the deep and it sleeps.\"" }] },
			{ "name": "MAGMA CHAMBER", "gate": { "level": 18 }, "secrets": [
				{ "id": "cw-relic", "kind": "relic", "text": "A forge-hammer left in the rock" },
				{ "id": "cw-lore2", "kind": "lore", "text": "A carved count: the deep was fed every year. The year of the Fracture, nobody came." }] },
			{ "name": "THE CINDER THRONE", "gate": { "key": "pressure-seal" }, "secrets": [
				{ "id": "cw-cache2", "kind": "cache", "nex": 3500, "xp": 1200, "text": "Tribute in obsidian and gold" }] },
		] },
	"drowned-grotto": { "name": "THE DROWNED GROTTO", "kind": "sea", "land": "thalassia", "line": "Flooded caves under Thalassia's reef: suit up and swim.",
		"chambers": [
			{ "name": "REEF CAVE", "gate": {}, "secrets": [
				{ "id": "dg-cache", "kind": "cache", "nex": 500, "xp": 200, "text": "A diver's lost catch bag" },
				{ "id": "dg-lore", "kind": "lore", "text": "A dome engineer's note: \"We didn't build Thalassia here because of the reef.\"" }] },
			{ "name": "WRECK PASSAGE", "gate": { "key": "pressure-seal" }, "secrets": [
				{ "id": "dg-relic", "kind": "relic", "text": "A sunken courier's case" },
				{ "id": "dg-lore2", "kind": "lore", "text": "The wreck's log: the ship didn't sink. It was pulled." }] },
			{ "name": "THE TRENCH MOUTH", "gate": { "level": 25 }, "secrets": [
				{ "id": "dg-cache2", "kind": "cache", "nex": 4000, "xp": 1400, "text": "Salvage from the first dome" },
				{ "id": "dg-lore3", "kind": "lore", "text": "At the trench's lip, the same eye in a cracked ring, a hundred metres across." }] },
		] },
	"undervault": { "name": "THE UNDERVAULT", "kind": "vault", "land": "", "line": "Under everything. Every cave was pointing here.",
		"chambers": [
			{ "name": "THE DESCENT", "gate": { "lore": "all" }, "secrets": [
				{ "id": "uv-lore", "kind": "lore", "text": "The eye opens. The world above was the lid. You're just getting started." },
				{ "id": "uv-relic", "kind": "relic", "text": "The Undervault's offering" },
				{ "id": "uv-cache", "kind": "cache", "nex": 10000, "xp": 4000, "text": "The vault's hoard" }] },
		] },
}

## where each site's way in is: the avenues' storm drains, the lands' cave mouths, the reef
static func sites_in(land: String) -> Array:
	var out: Array = []
	for id in SITES:
		if String(SITES[id].land) == land:
			out.append(id)
	return out

static func site(id: String) -> Dictionary:
	return SITES.get(id, {})

# ------------------------------------------------------------------------------------------------ the profile
static func found(p: Dictionary) -> Array:
	return p.get("caves_found", [])

static func taken(p: Dictionary) -> Array:
	return p.get("caves_taken", [])

static func keys(p: Dictionary) -> Array:
	return p.get("cave_keys", [])

## the first time in: remembered (the map shows it from then on); true if new
static func discover(p: Dictionary, id: String) -> bool:
	var f: Array = found(p)
	if f.has(id):
		return false
	f.append(id)
	p["caves_found"] = f
	return true

static func all_lore() -> Array:
	var out: Array = []
	for id in SITES:
		if id == "undervault":
			continue
		for c in SITES[id].chambers:
			for s in c.secrets:
				if String(s.kind) == "lore":
					out.append(String(s.id))
	return out

static func lore_read(p: Dictionary) -> int:
	var t: Array = taken(p)
	return all_lore().filter(func(x): return t.has(x)).size()

static func level(p: Dictionary) -> int:
	return Progression.level_for(int(p.get("xp", 0)))

static func story(p: Dictionary) -> int:
	return (p.get("aftershock_done", []) as Array).size()

# ------------------------------------------------------------------------------------------------ the seals
## is the chamber open to this profile
static func is_open(p: Dictionary, site_id: String, chamber: int) -> bool:
	return why_sealed(p, site_id, chamber) == ""

## what the seal says ("" when open)
static func why_sealed(p: Dictionary, site_id: String, chamber: int) -> String:
	var s := site(site_id)
	if s.is_empty() or chamber < 0 or chamber >= (s.chambers as Array).size():
		return "nothing there"
	var g: Dictionary = s.chambers[chamber].gate
	if g.has("key") and not keys(p).has(String(g.key)):
		return "SEALED · it needs %s" % key_name(String(g.key))
	if g.has("level") and level(p) < int(g.level):
		return "SEALED · LEVEL %d (you're %d)" % [int(g.level), level(p)]
	if g.has("story") and story(p) < int(g.story):
		return "SEALED · after story mission %d" % int(g.story)
	if g.has("lore") and lore_read(p) < all_lore().size():
		return "SEALED · read every tablet under the world (%d of %d)" % [lore_read(p), all_lore().size()]
	return ""

## a key's name, from the secret that holds it
static func key_name(key: String) -> String:
	for id in SITES:
		for c in SITES[id].chambers:
			for s in c.secrets:
				if String(s.kind) == "key" and String(s.key) == key:
					return key.replace("-", " ").to_upper()
	return key.to_upper()

## where a key is found (site id)
static func key_site(key: String) -> String:
	for id in SITES:
		for c in SITES[id].chambers:
			for s in c.secrets:
				if String(s.kind) == "key" and String(s.key) == key:
					return id
	return ""

static func secret(site_id: String, secret_id: String) -> Dictionary:
	for ci in (site(site_id).get("chambers", []) as Array).size():
		for s in site(site_id).chambers[ci].secrets:
			if String(s.id) == secret_id:
				var out: Dictionary = (s as Dictionary).duplicate()
				out["chamber"] = ci
				return out
	return {}

## searching a secret: once each. Returns {ok, line, kind, ...}: a cache pays Nex and XP (Progression.grant), a key goes
## on the ring, a lore tablet counts toward the Undervault, a relic asks the caller for a gear drop ("relic": true)
static func take(p: Dictionary, site_id: String, secret_id: String) -> Dictionary:
	var s := secret(site_id, secret_id)
	if s.is_empty():
		return { "ok": false, "line": "Nothing here." }
	if not is_open(p, site_id, int(s.chamber)):
		return { "ok": false, "line": why_sealed(p, site_id, int(s.chamber)) }
	var t: Array = taken(p)
	if t.has(secret_id):
		return { "ok": false, "line": "Already searched." }
	t.append(secret_id)
	p["caves_taken"] = t
	match String(s.kind):
		"cache":
			Progression.grant(p, "explore", int(s.nex), int(s.xp), String(s.text))
			return { "ok": true, "kind": "cache", "line": "%s — +%d Nex · +%d XP" % [String(s.text), int(s.nex), int(s.xp)] }
		"key":
			var k: Array = keys(p)
			if not k.has(String(s.key)):
				k.append(String(s.key))
			p["cave_keys"] = k
			Progression.grant(p, "explore", 0, 250, "a key")
			return { "ok": true, "kind": "key", "key": String(s.key), "line": "KEY · %s. It opens something, somewhere." % String(s.text) }
		"lore":
			Progression.grant(p, "explore", 0, 120, "lore")
			var n := lore_read(p)
			var tail := "   (%d of %d tablets)" % [n, all_lore().size()]
			if n == all_lore().size():
				tail = "   Every tablet read. Something far below has opened: THE UNDERVAULT."
			return { "ok": true, "kind": "lore", "line": String(s.text) + tail }
		"relic":
			Progression.grant(p, "explore", 0, 300, "relic")
			return { "ok": true, "kind": "relic", "relic": true, "line": String(s.text) }
	return { "ok": false, "line": "Nothing here." }

## a site's progress for the map and the picker: {secrets, taken, chambers_open}
static func progress(p: Dictionary, site_id: String) -> Dictionary:
	var s := site(site_id)
	var n := 0
	var got := 0
	var open := 0
	for ci in (s.get("chambers", []) as Array).size():
		if is_open(p, site_id, ci):
			open += 1
		for sc in s.chambers[ci].secrets:
			n += 1
			if taken(p).has(String(sc.id)):
				got += 1
	return { "secrets": n, "taken": got, "chambers_open": open, "chambers": (s.get("chambers", []) as Array).size() }
