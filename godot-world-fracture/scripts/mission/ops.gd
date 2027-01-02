extends RefCounted
## The mission layer every open-world chapter plays under (owner, Nov 29: "i want my missions to feel like destiny and
## cyberpunk and war frame" — all of them: the main story, the Fracture Descent, side missions, the journal encounters
## and the Unique Scenarios). Pure rules, no nodes: ops_layer.gd is the scene side.
##
## A combat chapter (kills / survive / core / trace / hack / reach / boss) becomes a JOB:
##   - a CONTRACT (Cyberpunk): the region's fixer briefs it — who's paying, what the intel says — and offers the
##     APPROACHES: GHOST (they start on patrol, an unaware target takes ×2.5, stay unseen for the bonus), NETRUN (jack the
##     uplink first: their shields are gone and they take more for the job), LOUD (half as many again, and pays more).
##     Two BONUS objectives ride every job (no deaths, precision kills, par time, melee kills, elemental kills, iron will).
##   - a MISSION TYPE (Warframe) from the chapter's kind: EXTERMINATE, SURVIVAL (life support drains, capsules refill it),
##     INTERCEPTION (hold the three towers), DEFENSE (the core's integrity), MOBILE DEFENSE (each relay uploads under
##     fire), SPY (the vault: undetected is the jackpot), SABOTAGE (a reactor cell en route), ASSASSINATION (the boss).
##     Timed types pay ROTATIONS A-A-B-C, one a minute.
##   - an ENCOUNTER (Destiny): CHAMPIONS (Barrier — pierce it aimed down sights; Overload — a melee blow; Unstoppable — a
##     grenade or a heavy frame) and, on a boss, the WARD: it shrugs off ×0.1 until the PLATES are held in order, then the
##     DAMAGE PHASE. A mission carries one MODIFIER (element burns, Brawler, Precision).
##   - a MISSION REPORT at the end: time, kills, precision, the bonuses, a RANK (S/A/B/C) and the CHEST it opens.

# --------------------------------------------------------------------------------------------- the fixers
## who briefs a job, by world (an original cast: fixers, brokers, quartermasters — none of the story's protected roster)
const FIXERS := {
	"nexus": { "name": "Delphine Arce", "handle": "STATIC", "faction": "ex-Syndicate fixer, Nexus Midtown",
		"hello": ["Static here. Got a job that pays and a client who doesn't want a name.", "You're on my board again, choom. Good — I need someone who doesn't flinch.", "Listen fast. The window on this one closes when the Syndicate notices it's open."],
		"bye": ["Clean work gets you the next job. Messy work gets you my voicemail.", "Eddies on delivery. Don't make me chase you.", "Static out."] },
	"neon-city": { "name": "Rook Takahara", "handle": "ROOK", "faction": "Neon underground broker",
		"hello": ["Rook. Neon's buzzing tonight and somebody wants it quiet.", "Pull up a stool. This one's off every board but mine.", "You hear the drones? That's the sound of my client's budget."],
		"bye": ["Glow safe.", "Make it pretty or make it fast. Both, if you're showing off.", "Rook out — and don't use the front door."] },
	"veridan": { "name": "Hesper Lowe", "handle": "OLD HESPER", "faction": "Verdant Forest ranger, contracts on the side",
		"hello": ["Hesper. The forest's talking again, and I don't like what it says.", "Pack light. Trees out here have opinions now.", "Rangers can't touch this one. You can."],
		"bye": ["Mind the roots.", "Come back with all your fingers.", "The forest remembers who helped it."] },
	"solara": { "name": "Cass Mbeki", "handle": "DUSTLINE", "faction": "salvage broker, the Solara flats",
		"hello": ["Dustline. Heat's bad, pay's good.", "Salvage crews went quiet out past the mesas. Somebody's paying to find out why.", "Water, ammo, and a reason. I'm giving you the reason."],
		"bye": ["Shade's for the dead. Move.", "Bring back the salvage tags — the families want them.", "Dustline out."] },
	"thalassia": { "name": "Ilse Marrow", "handle": "CAPTAIN MARROW", "faction": "Harbor Union smuggler",
		"hello": ["Marrow. Tide's turning and so's the job.", "The Harbor Union doesn't hire outsiders. I'm not the Harbor Union.", "Something's sitting in my shipping lane. I want it gone."],
		"bye": ["Fair winds, operator.", "The sea keeps what you drop. Don't drop anything.", "Marrow out."] },
	"frostveil": { "name": "Teodor Wren", "handle": "WREN", "faction": "quartermaster, Frostveil ice station",
		"hello": ["Wren, Frostveil station. The cold's the second-worst thing out here.", "Our relay's been talking to someone that isn't us.", "Gear check. Then the brief. Then the bad news."],
		"bye": ["Keep your core temp up.", "Station's got coffee when you're done. Real coffee.", "Wren out."] },
	"skyhaven": { "name": "Juno Halcyon", "handle": "HALCYON", "faction": "sky-lane courier boss",
		"hello": ["Halcyon. My couriers stopped coming home.", "Long drop, short fuse. Here's the job.", "The lanes are clear except for the part that isn't."],
		"bye": ["Don't look down unless you're shooting.", "Lanes stay open because of people like you.", "Halcyon out."] },
	"default": { "name": "The Broker", "handle": "BROKER", "faction": "a voice on an encrypted line",
		"hello": ["You don't know me. You know my money.", "A job. A target. A fee. Questions cost extra.", "The line's clean for ninety seconds. Listen."],
		"bye": ["The fee lands when the job does.", "We'll speak again. You won't know when.", "Line closed."] },
}
const FIXER_FOR := {
	"nexus": "nexus", "neon-city": "neon-city",
	"veridan": "veridan", "eldergrove": "veridan", "riverdale": "veridan", "swamps": "veridan", "goldenreach": "veridan",
	"solara": "solara", "ember": "solara", "wastelands": "solara", "crystal-badlands": "solara", "horizon-gate": "solara",
	"thalassia": "thalassia", "shattered-reefs": "thalassia", "azure-isles": "thalassia",
	"frostveil": "frostveil", "frostspire": "frostveil", "aurora-gate": "frostveil",
	"skyhaven": "skyhaven", "storm": "skyhaven",
}
const CLIENTS := ["a Continuum defector who wants a clean slate", "the FDI quartermaster, off the books", "a Syndicate auditor with a grudge",
	"an Eldergrove warden out of options", "the Harbor Union's dock council", "someone who paid extra not to be named",
	"a Resonance cult that swears it's reformed", "a med-clinic that lost a shipment", "an insurance desk cleaning up its own mess",
	"three salvage families pooling what they have"]

# --------------------------------------------------------------------------------------------- mission types
## the chapter's kind → the type it plays as (survive alternates survival / interception, reach sabotage / recon)
const TYPES := {
	"exterminate": { "name": "EXTERMINATE", "blurb": "Clear the area. Every hostile counts.", "timed": false },
	"survival": { "name": "SURVIVAL", "blurb": "Life support drains. Grab the capsules, outlast them — a reward every minute.", "timed": true },
	"interception": { "name": "INTERCEPTION", "blurb": "Three towers. Hold them to own the signal — a reward every minute.", "timed": true },
	"defense": { "name": "DEFENSE", "blurb": "Keep the objective standing. Its integrity is your rank.", "timed": false },
	"mobile_defense": { "name": "MOBILE DEFENSE", "blurb": "Each relay uploads under fire. Stand on it till it's done.", "timed": false },
	"spy": { "name": "SPY · DATA VAULT", "blurb": "Crack the vault. Undetected, it opens the jackpot.", "timed": true },
	"sabotage": { "name": "SABOTAGE", "blurb": "A reactor cell sits on your route. Blow it on the way through.", "timed": false },
	"recon": { "name": "RECON", "blurb": "Move fast. A cache is hidden on the way — find it.", "timed": false },
	"assassination": { "name": "ASSASSINATION", "blurb": "One target. It's warded — hold the plates to break the ward.", "timed": false },
}
static func type_for(kind: String, salt: int) -> String:
	match kind:
		"kills": return "exterminate"
		"survive": return "survival" if salt % 2 == 0 else "interception"
		"core": return "defense"
		"trace": return "mobile_defense"
		"hack": return "spy"
		"reach": return "sabotage" if salt % 2 == 0 else "recon"
		"boss": return "assassination"
	return ""

# --------------------------------------------------------------------------------------------- approaches
const APPROACHES := {
	"ghost": { "name": "GHOST", "blurb": "Start unseen. Shots on an unaware target land ×2.5. Stay undetected for +25%.", "spawn": 1.0, "pay": 1.0, "ghost_pay": 1.25 },
	"netrun": { "name": "NETRUN", "blurb": "Jack the uplink first: their shields drop and they take +20% for the job. +15%.", "spawn": 1.0, "pay": 1.15 },
	"loud": { "name": "LOUD", "blurb": "Kick the door. Half as many again — and +40%.", "spawn": 1.5, "pay": 1.4 },
}
const AMBUSH := 2.5            # a shot on a target still on patrol, GHOST only
const NETRUN_TAKEN := 1.2      # damage hostiles take after the uplink is jacked
const UPLINK_SECS := 4.0       # standing at the uplink
const UPLINK_DIST := 24.0      # how far off the start it stands
## which approaches a type offers (a boss is never a stealth job; recon / sabotage are runs, not raids)
static func approaches_for(type: String) -> Array:
	match type:
		"assassination": return ["netrun", "loud"]
		"": return []
	return ["ghost", "netrun", "loud"]

# --------------------------------------------------------------------------------------------- bonus objectives
const BONUSES := {
	"no_deaths": { "name": "Untouchable", "say": "Don't go down", "nex": 60 },
	"precision": { "name": "Deadeye", "say": "5 precision kills", "nex": 70, "n": 5 },
	"par": { "name": "On the Clock", "say": "Finish inside par", "nex": 80 },
	"melee": { "name": "Up Close", "say": "2 melee kills", "nex": 70, "n": 2 },
	"element": { "name": "Elemental", "say": "4 elemental kills", "nex": 60, "n": 4 },
	"iron": { "name": "Iron Will", "say": "Take less than one hull's worth of damage", "nex": 70 },
}
const PAR := { "exterminate": 180.0, "survival": 0.0, "interception": 0.0, "defense": 300.0, "mobile_defense": 360.0, "spy": 240.0, "sabotage": 240.0, "recon": 200.0, "assassination": 300.0 }
static func bonuses_for(type: String, salt: int) -> Array:
	var pool: Array = ["no_deaths", "precision", "melee", "element", "iron"]
	if float(PAR.get(type, 0.0)) > 0.0:
		pool.append("par")
	var a := String(pool[salt % pool.size()])
	var b := String(pool[(salt / 7 + 3) % pool.size()])
	if b == a:
		b = String(pool[(pool.find(a) + 1) % pool.size()])
	return [a, b]

## did the job meet a bonus? `s` is the job's stats (ops_layer tallies them)
static func bonus_met(id: String, s: Dictionary, type: String, hull_max: float) -> bool:
	match id:
		"no_deaths": return int(s.get("deaths", 0)) == 0
		"precision": return int(s.get("heads", 0)) >= int(BONUSES.precision.n)
		"par": return float(s.get("time", 0.0)) <= float(PAR.get(type, 0.0))
		"melee": return int(s.get("melee", 0)) >= int(BONUSES.melee.n)
		"element": return int(s.get("element", 0)) >= int(BONUSES.element.n)
		"iron": return float(s.get("taken", 0.0)) < hull_max
	return false

# --------------------------------------------------------------------------------------------- champions and modifiers
const CHAMPIONS := {
	"barrier": { "name": "AEGIS PRIME", "counter": "aim down sights to pierce its barrier", "color": Color(0.35, 0.8, 1.0) },
	"overload": { "name": "SURGE PRIME", "counter": "a melee blow shorts it out", "color": Color(0.55, 0.45, 1.0) },
	"unstoppable": { "name": "IRONHIDE PRIME", "counter": "a grenade or a heavy frame breaks its charge", "color": Color(1.0, 0.6, 0.15) },
}
const CHAMPION_HULL := 3.0     # × the type's hull
const CHAMPION_REFUND := 0.6   # what an uncountered hit gives back (killable the long way; the counter is the fast way)
const CHAMPION_STUN := 5.0     # seconds open after its counter lands
const HEAVY_FRAMES := ["SNIPER", "HEAVY", "SHOTGUN", "ROCKET", "GL", "FUSION", "LMG"]
## does this hit counter that champion? `hit` = {ads, kind (MELEE / GRENADE / element), frame}
static func counters(champ: String, hit: Dictionary) -> bool:
	match champ:
		"barrier": return float(hit.get("ads", 0.0)) > 0.5
		"overload": return String(hit.get("kind", "")) == "MELEE"
		"unstoppable": return String(hit.get("kind", "")) == "GRENADE" or String(hit.get("frame", "")) in HEAVY_FRAMES
	return true
## how many champions a type brings, by rank of the job (0 for the runs)
static func champions_for(type: String, salt: int) -> Array:
	var kinds: Array = CHAMPIONS.keys()
	var n := 0
	match type:
		"exterminate", "defense", "survival", "interception": n = 1 + (salt % 2)
		"mobile_defense", "spy", "assassination": n = 1
	var out: Array = []
	for i in n:
		out.append(String(kinds[(salt + i * 2) % kinds.size()]))
	return out

const MODIFIERS := {
	"THERMAL": { "name": "Thermal Burn", "say": "Thermal damage ×1.5" },
	"VOLT": { "name": "Volt Burn", "say": "Volt damage ×1.5" },
	"NULL": { "name": "Null Burn", "say": "Null damage ×1.5" },
	"CRYO": { "name": "Cryo Burn", "say": "Cryo damage ×1.5" },
	"PLASMA": { "name": "Plasma Burn", "say": "Plasma damage ×1.5" },
	"brawler": { "name": "Brawler", "say": "Melee damage ×2" },
	"precision": { "name": "Precision", "say": "Precision hits ×1.3" },
}
const BURN := 1.5
static func modifier_for(mission: String) -> String:
	var keys: Array = MODIFIERS.keys()
	return String(keys[_hash(mission) % keys.size()])
## the extra share a hit earns under the modifier (0 = none): added on top of what gunplay already dealt
static func modifier_extra(mod: String, hit: Dictionary) -> float:
	match mod:
		"brawler": return 1.0 if String(hit.get("kind", "")) == "MELEE" else 0.0
		"precision": return 0.3 if bool(hit.get("head", false)) else 0.0
		"THERMAL", "VOLT", "NULL", "CRYO", "PLASMA":
			return BURN - 1.0 if String(hit.get("element", "")) == mod else 0.0
	return 0.0

# --------------------------------------------------------------------------------------------- the boss ward and plates
const PLATES := 3
const PLATE_HOLD := 2.5
const PLATE_RING := 14.0      # metres from the boss's ground
const DAMAGE_PHASE := 25.0
const CRYSTALS := 3
const CRYSTAL_RING := 11.0    # metres from the boss, floating over the arena
const CRYSTAL_HP := 180.0
const WARD_FLOOR := 0.2       # under this hull fraction the ward stays down: the final stand
static func plates_for(approach: String) -> int:
	return PLATES - 1 if approach == "netrun" else PLATES

# --------------------------------------------------------------------------------------------- survival / interception / defense
const LIFE_DRAIN := 1.0       # % a second
const CAPSULE := 30.0         # % a capsule gives back
const CAPSULE_EVERY := 22.0
const STARVE_DPS := 6.0       # hull a second at 0 % life support
const TOWERS := 3
const TOWER_R := 5.0
const TOWER_HOLD := 3.0       # seconds to turn a tower
const CORE_HIT := 4.0         # integrity a second per hostile at the objective
const CORE_REACH := 7.0
const UPLOAD := 8.0           # mobile defense: seconds on each relay
const ROTATION := 60.0

const ROTATIONS := ["A", "A", "B", "C"]
const ROTATION_PAY := { "A": [60, 40, ""], "B": [120, 80, "enemy"], "C": [220, 140, "elite"] }
static func rotation(n: int) -> String:
	return String(ROTATIONS[(maxi(n, 1) - 1) % ROTATIONS.size()])

# --------------------------------------------------------------------------------------------- Destiny's combat read
## (owner, Nov 29: "make this more like destiny") — what a fight shows and drops, the way Destiny reads:
##   RANKS: minors (red bar), majors (yellow bar and name, an ELEMENTAL SHIELD), champions, the boss (the bar across the
##   bottom with its phase notches). A shield of an element pops ×3 to that element and bursts when it breaks, hurting
##   what stands near; anything else lands at half on it.
##   ENGRAMS drop and are picked up by walking over them; the report decrypts them (Legendary: the elite pool, Exotic:
##   the boss pool). Every job opens on a mission banner (destination, type, recommended Power) and ends on MISSION
##   COMPLETE.
##   A boss's ward breaks by one of two encounter mechanics: PLATES (stand on them in order) or MOTES (adds drop Light;
##   bank three at the well).
const MAJORS := ["elite", "executor", "brute"]     # the marksman is a minor: a sniper, as Destiny's Vandals
const SHIELD_ELEMENTS := ["VOLT", "THERMAL", "NULL"]
const SHIELD_SHARE := 0.4     # a major's shield, as a share of its hull
const SHIELD_MATCH := 3.0     # what the shield's own element does to it
const SHIELD_OFF := 0.75     # anything else, on the shield
const SHIELD_BURST := 60.0    # the burst when it breaks (damage)
const SHIELD_BURST_R := 6.0
static func tier(type: String, champion: bool) -> String:
	if champion:
		return "champion"
	return "major" if type in MAJORS else "minor"
static func shield_element(salt: int) -> String:
	return String(SHIELD_ELEMENTS[salt % SHIELD_ELEMENTS.size()])
## what a hit does to an elemental shield: the share of `dmg` it should have done (the hit already did 1×)
static func shield_mult(shield_el: String, hit_el: String) -> float:
	return SHIELD_MATCH if hit_el == shield_el else SHIELD_OFF

const ENGRAM_CHANCE := { "minor": 0.05, "major": 0.3, "champion": 1.0, "boss": 1.0 }
const EXOTIC_CHANCE := { "minor": 0.0, "major": 0.04, "champion": 0.15, "boss": 0.35 }
## an engram's rarity for a kill of that tier from one uniform roll: "" none, "legendary", "exotic"
static func engram(tier_name: String, roll: float) -> String:
	if roll >= float(ENGRAM_CHANCE.get(tier_name, 0.0)):
		return ""
	return "exotic" if roll < float(EXOTIC_CHANCE.get(tier_name, 0.0)) else "legendary"
const ENGRAM_COLORS := { "legendary": Color(0.62, 0.3, 1.0), "exotic": Color(1.0, 0.82, 0.25) }

## the recommended Power on the mission banner: rises with the story (a mission's number, a Descent chapter's)
static func recommended_power(mission: String) -> int:
	var digits := ""
	for ch in mission:
		if ch >= "0" and ch <= "9":
			digits += ch
	var n := int(digits) if digits != "" else 1
	return 100 + 5 * clampi(n, 1, 80)

## which encounter mechanic a boss's ward uses
const MOTES := 3
const MOTE_CHANCE := 0.6      # an add drops a mote of Light while the ward is up
## the boss ward's mechanic, fixed by the mission: PLATES (stand on them in order), MOTES (bank the adds' Spark) or
## CRYSTALS (shoot out the three crystals that feed it — Destiny's oldest; added Jan 2 2027 so the story's bosses
## don't all break the same way)
static func boss_mechanic(mission: String) -> String:
	return ["plates", "motes", "crystals"][_hash(mission + ":ward") % 3]

# --------------------------------------------------------------------------------------------- the job
## everything a chapter's job is, fixed by its ids so a reload plays the same job
static func plan(chapter: Dictionary, mission: String, world: String) -> Dictionary:
	var kind := String(chapter.get("kind_real", chapter.get("kind", "")))
	var salt := _hash(String(chapter.get("id", "")) + mission)
	var type := type_for(kind, salt)
	if type == "":
		return {}
	var fx: Dictionary = FIXERS[String(FIXER_FOR.get(world, "default"))]
	var job := {
		"id": String(chapter.get("id", "")), "mission": mission, "world": world, "type": type, "kind": kind,
		"fixer": String(fx.name), "handle": String(fx.handle), "faction": String(fx.faction),
		"client": String(CLIENTS[salt % CLIENTS.size()]),
		"approaches": approaches_for(type), "bonuses": bonuses_for(type, salt),
		"champions": champions_for(type, salt / 3), "modifier": modifier_for(mission),
	}
	job.brief = brief(job, chapter, salt)
	return job

## the fixer's words: hello, the job in the chapter's own terms, the client, the type's catch, sign-off
static func brief(job: Dictionary, chapter: Dictionary, salt: int) -> Array:
	var fx: Dictionary = FIXERS[String(FIXER_FOR.get(String(job.world), "default"))]
	var label := String(chapter.get("label", chapter.get("title", "the job")))
	var what := label.substr(0, 1).to_lower() + label.substr(1) if label.length() > 1 else label
	var hello: Array = fx.hello
	var bye: Array = fx.bye
	var lines: Array = [String(hello[salt % hello.size()])]
	match String(job.type):
		"exterminate": lines.append("The job: %s. Nobody walks away from that site but you." % what)
		"survival": lines.append("The job: %s. Their life support's dead — yours runs on capsules. Grab them." % what)
		"interception": lines.append("The job: %s. Three towers out there carry their signal. Hold them and it's ours." % what)
		"defense": lines.append("The job: %s. The objective has to be standing when it's over." % what)
		"mobile_defense": lines.append("The job: %s. Each relay needs a full upload — you stand on it till it's done." % what)
		"spy": lines.append("The job: %s. There's a vault behind it. Go in quiet and the vault's yours too." % what)
		"sabotage": lines.append("The job: %s. On the way, there's a reactor cell of theirs. I want it slag." % what)
		"recon": lines.append("The job: %s. Somebody hid a cache on that route. Finders keepers." % what)
		"assassination": lines.append("The job: %s. It's warded. Find the plates, break the ward, then pour it on." % what)
	lines.append("Client's %s." % String(job.client))
	if not (job.champions as Array).is_empty():
		var c := String(job.champions[0])
		var cn := String(CHAMPIONS[c].name).to_lower()
		lines.append("Intel flags %s %s on site — %s." % ["an" if cn.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a", cn, String(CHAMPIONS[c].counter)])
	lines.append(String(bye[(salt / 5) % bye.size()]))
	return lines

# --------------------------------------------------------------------------------------------- the report
const RANKS := [[110, "S"], [90, "A"], [70, "B"], [0, "C"]]
## the score of a job from its stats; `ghosted` when a GHOST job ended undetected
static func score(job: Dictionary, s: Dictionary, hull_max: float) -> Dictionary:
	var pts := 60
	var met: Array = []
	for b in job.get("bonuses", []):
		if bonus_met(String(b), s, String(job.type), hull_max):
			met.append(String(b))
			pts += 20
	pts += 15 if bool(s.get("ghosted", false)) else 0
	pts += 10 if int(s.get("deaths", 0)) == 0 else -8 * int(s.get("deaths", 0))
	pts += mini(int(s.get("heads", 0)), 10)
	pts += 5 * int(s.get("champions", 0))
	if String(job.type) == "defense":
		pts += int(float(s.get("integrity", 100.0)) / 10.0) - 5
	var rank := "C"
	for r in RANKS:
		if pts >= int(r[0]):
			rank = String(r[1])
			break
	return { "points": pts, "met": met, "rank": rank }

## the fee: the approach's pay on the chapter's base, the bonuses on top, the rank's chest source
static func payout(job: Dictionary, s: Dictionary, base_nex: int, sc: Dictionary) -> Dictionary:
	# no approach picked: the job goes in as it stands, at its base
	var ap: Dictionary = APPROACHES.get(String(s.get("approach", "")), { "pay": 1.0 })
	var mult := float(ap.pay)
	if String(s.get("approach", "")) == "ghost" and bool(s.get("ghosted", false)):
		mult = float(ap.ghost_pay)
	var fee := int(round(base_nex * (mult - 1.0)))
	for b in sc.met:
		fee += int(BONUSES[String(b)].nex)
	var chest: String = { "S": "boss", "A": "elite", "B": "elite", "C": "enemy" }[String(sc.rank)]
	return { "fee": maxi(fee, 0), "xp": 20 * (sc.met as Array).size() + (40 if String(sc.rank) == "S" else 0), "chest": chest }

static func _hash(s: String) -> int:
	var h := 2166136261
	for i in s.length():
		h = ((h ^ s.unicode_at(i)) * 16777619) & 0x7fffffff
	return h
