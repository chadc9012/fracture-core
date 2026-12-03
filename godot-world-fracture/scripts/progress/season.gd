extends RefCounted
## The SEASON PASS (owner, Dec 1: "start paid season pass and free season pass"): Destiny's season — 100 ranks earned with
## the XP every payment already gives (progression.gd `grant` → `add_xp`), and two reward tracks on them:
##   FREE     for everyone: Nex on odd ranks, an Upgrade Module every 5th, a Legendary engram every 10th, an Exotic at 100
##   PREMIUM  for pass owners: something every rank — Nex, mods, Enhancement Cores, Legendary engrams every 10th, Exotics at
##            50 and 100, and the season's titles at 1 and 100
## A rank's reward is claimed on the season sheet (character menu); premium rewards are claimable once the pass is owned,
## for every rank already reached. The profile shape: season = { id, xp, free: [ranks claimed], paid: [ranks], owned }.
## Buying the premium pass goes through iap.gd (Google Play) with its price in store_catalog.gd; nothing here takes money.
## PREMIUM+ (owner, Dec 3: the second tier the big games sell): the pass, PLUS_RANKS ranks skipped at once and the title
## PLUS_TITLE; a pass owner can upgrade to it. `plus` in the season state.

const Gear := preload("res://scripts/gear/gear_store.gd")

const SEASON := { "id": "s1", "name": "SEASON 1 · THE FRACTURE", "start": "2026-12-01", "end": "2027-03-01",
	"titles": { 1: "Pioneer", 100: "Fractured" } }
const RANKS := 100
const XP_PER_RANK := 1000
const PLUS_RANKS := 20
const PLUS_TITLE := "Trailblazer"

static func state(p: Dictionary) -> Dictionary:
	var s: Variant = p.get("season")
	if not (s is Dictionary) or String((s as Dictionary).get("id", "")) != String(SEASON.id):
		s = { "id": SEASON.id, "xp": 0, "free": [], "paid": [], "owned": false }      # a new season, a new pass
		p.season = s
	var sd: Dictionary = s
	for k in ["free", "paid"]:
		if not (sd.get(k) is Array):
			sd[k] = []
		elif (sd[k] as Array).any(func(v: Variant) -> bool: return not (v is int)):
			sd[k] = (sd[k] as Array).map(func(v: Variant) -> int: return int(v))     # a JSON round trip makes them floats
	if not sd.has("owned"):
		sd.owned = false
	if not sd.has("plus"):
		sd.plus = false
	return sd

## progression.gd grant: every XP a payment gives moves the season too
static func add_xp(p: Dictionary, xp: int) -> Array:
	if xp <= 0:
		return []
	var s := state(p)
	var before := rank(p)
	s.xp = int(s.get("xp", 0)) + xp
	var after := rank(p)
	return ["SEASON RANK %d — rewards to claim in the SEASON PASS (character menu)" % after] if after > before else []

static func rank(p: Dictionary) -> int:
	return mini(RANKS, int(state(p).xp) / XP_PER_RANK)

## XP into the current rank, and per rank
static func rank_progress(p: Dictionary) -> Vector2i:
	if rank(p) >= RANKS:
		return Vector2i(XP_PER_RANK, XP_PER_RANK)
	return Vector2i(int(state(p).xp) % XP_PER_RANK, XP_PER_RANK)

static func owned(p: Dictionary) -> bool:
	return bool(state(p).owned)

## the premium pass bought (store_catalog.gd grant, after Google Play confirmed the purchase)
static func grant_pass(p: Dictionary) -> void:
	state(p).owned = true

static func has_plus(p: Dictionary) -> bool:
	return bool(state(p).plus)

## PREMIUM+ bought (or the upgrade to it): the pass, PLUS_RANKS ranks of XP at once (never past rank 100) and the title —
## once a season, however it's granted again
static func grant_plus(p: Dictionary) -> void:
	var s := state(p)
	s.owned = true
	if bool(s.plus):
		return
	s.plus = true
	s.xp = mini(RANKS * XP_PER_RANK, int(s.xp) + PLUS_RANKS * XP_PER_RANK)
	var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
	if PLUS_TITLE not in titles:
		titles.append(PLUS_TITLE)
	p["titles"] = titles

## a rank's reward on a track: {kind, n, text}; {} when the free track has nothing there
static func reward(r: int, track: String) -> Dictionary:
	if track == "free":
		if r == RANKS:
			return { "kind": "engram", "rarity": "exotic", "n": 1, "text": "Relic cipher" }
		if r % 10 == 0:
			return { "kind": "engram", "rarity": "legendary", "n": 1, "text": "Legendary cipher" }
		if r % 5 == 0:
			return { "kind": "modules", "n": 1, "text": "Tuning Kit" }
		if r % 2 == 1:
			return { "kind": "nex", "n": 200, "text": "200 Nex" }
		return {}
	if SEASON.titles.has(r):
		var t := String(SEASON.titles[r])
		if r == RANKS:
			return { "kind": "title", "title": t, "also": "exotic", "n": 1, "text": "Title %s + Relic cipher" % t.to_upper() }
		return { "kind": "title", "title": t, "n": 1, "text": "Title %s" % t.to_upper() }
	if r == 50:
		return { "kind": "engram", "rarity": "exotic", "n": 1, "text": "Relic cipher" }
	if r % 10 == 0:
		return { "kind": "engram", "rarity": "legendary", "n": 1, "text": "Legendary cipher" }
	if r % 5 == 0:
		return { "kind": "cores", "n": 1, "text": "Alloy Core" }
	if r % 3 == 0:
		return { "kind": "mod", "n": 1, "text": "A mod you don't have" }
	return { "kind": "nex", "n": 400, "text": "400 Nex" }

static func claimed(p: Dictionary, r: int, track: String) -> bool:
	return r in (state(p)[track] as Array)

static func can_claim(p: Dictionary, r: int, track: String) -> bool:
	if r < 1 or r > rank(p) or reward(r, track).is_empty() or claimed(p, r, track):
		return false
	return track == "free" or owned(p)

## claims a rank's reward into the profile / the gear save; "" or why not. `power` sets an engram's power band.
static func claim(p: Dictionary, gear: Dictionary, r: int, track: String, power: float, rng_seed: int) -> String:
	if r > rank(p):
		return "Reach rank %d first." % r
	if track == "paid" and not owned(p):
		return "That's on the premium track."
	if claimed(p, r, track):
		return "Already claimed."
	var rw := reward(r, track)
	if rw.is_empty():
		return "Nothing on this rank."
	match String(rw.kind):
		"nex":
			p.nex = int(p.get("nex", 0)) + int(rw.n)
		"modules", "cores":
			Gear.add_material(gear, String(rw.kind), int(rw.n))
		"engram":
			if Gear.engram_of(gear, String(rw.rarity), power, rng_seed).is_empty():
				p.nex = int(p.get("nex", 0)) + 1000
		"mod":
			var left: Array = Gear.MODS.keys().filter(func(m: String) -> bool: return not Gear.owns_mod(gear, m))
			if left.is_empty():
				p.nex = int(p.get("nex", 0)) + 1000      # every mod already yours: Nex instead
			else:
				Gear.unlock_mod(gear, String(left[rng_seed % left.size()]))
		"title":
			var titles: Array = p.get("titles", []) if p.get("titles") is Array else []
			if String(rw.title) not in titles:
				titles.append(String(rw.title))
			p["titles"] = titles
			if String(rw.get("also", "")) != "":
				Gear.engram_of(gear, String(rw.also), power, rng_seed)
	(state(p)[track] as Array).append(r)
	return ""

## every reward reached and not yet claimed, both tracks; how many
static func claim_all(p: Dictionary, gear: Dictionary, power: float, rng_seed: int) -> int:
	var n := 0
	for r in range(1, rank(p) + 1):
		for track in ["free", "paid"]:
			if can_claim(p, r, track) and claim(p, gear, r, track, power, rng_seed + r * 7 + (1 if track == "paid" else 0)) == "":
				n += 1
	return n

static func waiting(p: Dictionary) -> int:
	var n := 0
	for r in range(1, rank(p) + 1):
		for track in ["free", "paid"]:
			if can_claim(p, r, track):
				n += 1
	return n

## days left in the season (0 once it's over)
static func days_left(now_unix: int = -1) -> int:
	var now := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var end := Time.get_unix_time_from_datetime_string(String(SEASON.end) + "T00:00:00")
	return maxi(0, int(ceil(float(end - now) / 86400.0)))
