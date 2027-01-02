extends RefCounted
## Weapon ranks and Mastery Rank (owner, Jan 2 11:24 "Warframe": Warframe's affinity, mastery and Forma, our names).
##   RANK      a weapon (gun or melee) ranks 0 → RANK_MAX from the kills it makes (it.rxp, KILL_XP a kill), every
##             rank a little more damage (RANK_DAMAGE)
##   REFORGE   at rank 30 it can be reforged (Warframe's Forma): back to rank 0 to climb again, one reforge more
##             (it.reforged, up to REFORGE_MAX), each REFORGE_DAMAGE more damage for good. Costs a Reforge Core (the
##             foundry builds them) or REFORGE_NEX Nex
##   MASTERY   every weapon's best rank, once per weapon name, is mastery (MASTERY_PER_RANK each): Mastery Rank from the
##             total (mastery_rank), shown on the character sheet; a reforged weapon climbing again gives nothing new
## Kills reach the save through gunplay.gd (like a catalyst's).
const RANK_MAX := 30
const KILL_XP := 20
const RANK_DAMAGE := 0.005       # +0.5% a rank: +15% at rank 30
const REFORGE_MAX := 5
const REFORGE_DAMAGE := 0.03     # +3% a reforge, for good
const REFORGE_NEX := 5000
const MASTERY_PER_RANK := 100

static func xp_for(r: int) -> int:
	return 15 * r * r              # rank 30 at 13,500 (675 kills)

static func rank_of(rxp: int) -> int:
	var r := 0
	while r < RANK_MAX and rxp >= xp_for(r + 1):
		r += 1
	return r

static func rank(it: Dictionary) -> int:
	return rank_of(int(it.get("rxp", 0)))

static func ranks(it: Dictionary) -> bool:
	return String(it.get("slot", "")) in ["primary", "secondary", "heavy", "melee"]

## the damage a weapon's ranks and reforges add, as a factor
static func damage_mult(it: Dictionary) -> float:
	return (1.0 + RANK_DAMAGE * rank(it)) * (1.0 + REFORGE_DAMAGE * int(it.get("reforged", 0)))

## kills into a weapon: {rank_before, rank, maxed} ({} if it isn't in the save). Its mastery is kept in `profile`
static func add_kills(d: Dictionary, profile: Dictionary, id: String, n: int) -> Dictionary:
	var at := _find(d, id)
	if at.is_empty() or not ranks(at):
		return {}
	var before := rank(at)
	at.rxp = mini(xp_for(RANK_MAX), int(at.get("rxp", 0)) + KILL_XP * n)
	var now := rank(at)
	note_mastery(profile, at)
	return { "rank_before": before, "rank": now, "maxed": now == RANK_MAX and before < RANK_MAX, "name": String(at.get("name", "")) }

static func _find(d: Dictionary, id: String) -> Dictionary:
	for k in ["items", "vault", "postmaster"]:
		for it in d.get(k, []):
			if String(it.get("id", "")) == id:
				return it
	return {}

## the weapon's rank into the profile's mastery (its best rank, by name)
static func note_mastery(profile: Dictionary, it: Dictionary) -> void:
	if not ranks(it):
		return
	if not (profile.get("mastery") is Dictionary):
		profile.mastery = {}
	var n := String(it.get("name", ""))
	var best := maxi(int((profile.mastery as Dictionary).get(n, 0)), rank(it))
	if int(it.get("reforged", 0)) > 0:
		best = RANK_MAX
	profile.mastery[n] = best

static func mastery_points(profile: Dictionary) -> int:
	var t := 0
	for n in profile.get("mastery", {}):
		t += int(profile.mastery[n]) * MASTERY_PER_RANK
	return t

static func points_for(mr: int) -> int:
	return 2500 * mr * mr            # MR 1 at 2,500 (25 ranks), MR 5 at 62,500, MR 10 at 250,000

static func mastery_rank(profile: Dictionary) -> int:
	var pts := mastery_points(profile)
	var mr := 0
	while pts >= points_for(mr + 1):
		mr += 1
	return mr

## reforges a rank-30 weapon: "" or why not. A Reforge Core from the gear save's parts is spent first, else Nex
static func reforge(d: Dictionary, profile: Dictionary, id: String) -> String:
	var it := _find(d, id)
	if it.is_empty() or not ranks(it):
		return "Only a weapon can be reforged."
	if rank(it) < RANK_MAX:
		return "%s reforges at rank %d (it's %d)." % [it.get("name", "It"), RANK_MAX, rank(it)]
	if int(it.get("reforged", 0)) >= REFORGE_MAX:
		return "%s is reforged %d times, the most." % [it.get("name", "It"), REFORGE_MAX]
	var parts: Dictionary = d.get("parts", {})
	if int(parts.get("reforge_core", 0)) > 0:
		parts.reforge_core = int(parts.reforge_core) - 1
		d.parts = parts
	elif int(profile.get("nex", 0)) >= REFORGE_NEX:
		profile.nex = int(profile.nex) - REFORGE_NEX
	else:
		return "A reforge takes a Reforge Core or %d Nex." % REFORGE_NEX
	note_mastery(profile, it)
	it.reforged = int(it.get("reforged", 0)) + 1
	it.rxp = 0
	return ""

## "RANK 12 / 30" with its bar's share and the reforges, for the sheet
static func line(it: Dictionary) -> String:
	var r := rank(it)
	var f := int(it.get("reforged", 0))
	return "RANK %d / %d%s   ·   +%d%% damage" % [r, RANK_MAX, ("   ·   REFORGED ×%d" % f) if f > 0 else "", roundi((damage_mult(it) - 1.0) * 100.0)]

static func share(it: Dictionary) -> float:
	var r := rank(it)
	if r >= RANK_MAX:
		return 1.0
	var lo := xp_for(r)
	return float(int(it.get("rxp", 0)) - lo) / float(xp_for(r + 1) - lo)
