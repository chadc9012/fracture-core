extends RefCounted
## THE TURF WAR (owner, Dec 3: "open world" → "do all 4", part 4): the factions fight over each city's districts in real
## time, you can join the fight, and the map changes. Each city's street is split into its six DISTRICTS (along z); every
## one is held by a side — the three factions of LIFE (life.gd FACTIONS: fdi, free, ascendancy) or your own crew — with
## a HOLD of 0–100.
##   the war   `tick(p, style, now)`: every TICK_S of real time (caught up when you come back, MAX_TICKS at most) a side
##             attacks a district next to one it holds; the attack wears the hold down and marks it CONTESTED; at 0
##             the district changes hands. The lines it returns are the news.
##   battles   walk into a contested district and the fight is on (world/turf_war_view.gd): the holders and the
##             attackers in squads at each other; your side (`side_of`: your faction, or your crew) fights beside you,
##             the other against you. The side left standing takes it (`settle`): the hold is full again, and if it's
##             your side you're paid and your faction standing (or your crew's turf, life.gd) grows.
## Pure; the war's state lives on the profile under `turf_war` = {style: {districts: {name: {owner, hold, contested,
## attacker}}, last: unix}}.

const Life := preload("res://scripts/progress/life.gd")

const DISTRICTS := {
	"neon": ["The Slums", "Market Grid", "Industrial", "Corporate Row", "The Rooftops", "Transit Hub"],
	"nexus": ["Harbor District", "Riverside", "Tech Quarter", "The Spire", "University", "West End"],
}
## who holds what at the start
const START := {
	"neon": ["free", "free", "fdi", "ascendancy", "fdi", "ascendancy"],
	"nexus": ["fdi", "free", "ascendancy", "ascendancy", "fdi", "ascendancy"],
}
const SIDES := {
	"fdi": { "name": "Frontier Defense Initiative", "short": "FDI", "color": Color(0.3, 0.6, 1.0), "unit": "soldier" },
	"free": { "name": "Free Operators", "short": "FREE", "color": Color(0.35, 0.95, 0.45), "unit": "raider" },
	"ascendancy": { "name": "The Ascendancy", "short": "ASC", "color": Color(0.85, 0.3, 0.95), "unit": "scout" },
	"crew": { "name": "Your crew", "short": "CREW", "color": Color(1.0, 0.75, 0.2), "unit": "thug" },
}
const TICK_S := 600               # a move in the war every ten minutes
const MAX_TICKS := 12
const HIT := 45                   # how much hold an attack wears off
const WIN_NEX := 600
const WIN_STANDING := 15

static func districts(style: String) -> Array:
	return DISTRICTS.get(style, DISTRICTS.neon)

static func state(p: Dictionary, style: String, now := -1) -> Dictionary:
	var all: Variant = p.get("turf_war")
	if not (all is Dictionary):
		all = {}
		p.turf_war = all
	var w: Variant = (all as Dictionary).get(style)
	if not (w is Dictionary) or not ((w as Dictionary).get("districts") is Dictionary):
		var ds := {}
		var start: Array = START.get(style, START.neon)
		var names := districts(style)
		for i in names.size():
			ds[names[i]] = { "owner": String(start[i]), "hold": 100, "contested": false, "attacker": "" }
		w = { "districts": ds, "last": now if now >= 0 else int(Time.get_unix_time_from_system()) }
		all[style] = w
	return w

## which district `z` is in on a street spanning `span`
static func district_at(style: String, span: Vector2, z: float) -> String:
	var names := districts(style)
	var f := clampf((z - span.x) / maxf(1.0, span.y - span.x), 0.0, 0.9999)
	return String(names[int(f * names.size())])

## the z range of a district on the street
static func district_span(style: String, span: Vector2, name: String) -> Vector2:
	var names := districts(style)
	var i := names.find(name)
	var w := (span.y - span.x) / names.size()
	return Vector2(span.x + w * i, span.x + w * (i + 1))

static func owner_of(p: Dictionary, style: String, name: String) -> String:
	return String(state(p, style).districts.get(name, {}).get("owner", ""))

## the side the player fights for: their faction, else their crew, else none
static func side_of(p: Dictionary) -> String:
	var l := Life.state(p)
	var fid := String(l.faction.get("id", ""))
	if fid != "" and SIDES.has(fid):
		return fid
	if not l.crew.is_empty():
		return "crew"
	return ""

static func side_name(id: String) -> String:
	return String(SIDES.get(id, {}).get("short", id.to_upper()))

## the war moves on: the news lines
static func tick(p: Dictionary, style: String, now: int, seed := 0) -> Array:
	var w := state(p, style, now)
	var n := mini(MAX_TICKS, (now - int(w.last)) / TICK_S)
	if n <= 0:
		return []
	w.last = int(w.last) + n * TICK_S
	var r := RandomNumberGenerator.new()
	r.seed = hash(style) + int(w.last) + seed
	var names := districts(style)
	var news: Array = []
	for t in n:
		# a front: two neighbours held by different sides; the attacker is the neighbour's holder
		var fronts: Array = []
		for i in names.size() - 1:
			var a: Dictionary = w.districts[names[i]]
			var b: Dictionary = w.districts[names[i + 1]]
			if String(a.owner) != String(b.owner):
				fronts.append([names[i + 1], String(a.owner)])
				fronts.append([names[i], String(b.owner)])
		if fronts.is_empty():
			break
		var f: Array = fronts[r.randi() % fronts.size()]
		var d: Dictionary = w.districts[f[0]]
		d.contested = true
		d.attacker = String(f[1])
		d.hold = int(d.hold) - HIT
		if int(d.hold) <= 0:
			news.append("%s took %s from %s" % [side_name(String(f[1])), f[0], side_name(String(d.owner))])
			d.owner = String(f[1])
			d.hold = 100
			d.contested = false
			d.attacker = ""
		else:
			news.append("%s is attacking %s (held by %s)" % [side_name(String(f[1])), f[0], side_name(String(d.owner))])
	return news

## a battle in `name` ended with `winner` standing: the district settles; pays when it was the player's side
static func settle(p: Dictionary, style: String, name: String, winner: String, now := -1) -> Dictionary:
	var d: Dictionary = state(p, style).districts[name]
	var was := String(d.owner)
	d.owner = winner
	d.hold = 100
	d.contested = false
	d.attacker = ""
	var mine := side_of(p)
	var out := { "line": "%s holds %s" % [side_name(winner), name] if winner == was else "%s took %s from %s" % [side_name(winner), name, side_name(was)], "nex": 0 }
	if mine != "" and winner == mine:
		p.nex = int(p.get("nex", 0)) + WIN_NEX
		out.nex = WIN_NEX
		var l := Life.state(p)
		if mine == "crew":
			var turf: Array = l.crew.get("turf", [])
			if name not in turf and name in Life.TURF:
				turf.append(name)       # taken by force: the crew's turf (life.gd), protection and all
			l.crew.turf = turf
			l.crew.patrol = Life._now(now)
		else:
			l.faction.standing = int(l.faction.get("standing", 0)) + WIN_STANDING
		l.deeds = int(l.get("deeds", 0)) + 1
		out.line += "  +%d Nex%s" % [WIN_NEX, "" if mine == "crew" else ", +%d standing" % WIN_STANDING]
	return out
