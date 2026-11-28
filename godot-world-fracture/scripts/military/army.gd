extends RefCounted
## Joining the army (owner, Nov 28: "Make it so you can join the army if you want as a side mission"): the operator can
## enlist in the Frontier Defense Initiative — the FDI, Voss's army, the garrison of Fort Kessler — through the ARMY side
## missions (tools/campaign/side/army.py, R01-R06). Optional: R01 ends on a choice, and saying no leaves it open to come
## back to. Pure rules over the profile's `army` = {"rank": int, "since": mission}, node-free so tests run headless.
##   rank 0 civilian · 1 Recruit (R01) · 2 Private (R02) · 3 Corporal (R03) · 4 Sergeant (R04) · 5 Lieutenant (R05)
##   · 6 Captain (R06)
## What it changes: Fort Kessler (fort_view.gd) lets a soldier through the gate and onto the range without stars, and
## signs out its vehicles by rank (`cleared`): trucks and Humvees for anyone enlisted, the tank from Sergeant, the jets
## from Lieutenant. Each promotion pays (Progression.grant, source "army"). DISCHARGE on the board takes you out (rank 0);
## enlisting again starts over at Recruit.

const Progression := preload("res://scripts/progress/progression.gd")
const RANKS := ["Civilian", "Recruit", "Private", "Corporal", "Sergeant", "Lieutenant", "Captain"]
const TANK_RANK := 4
const JET_RANK := 5
## pay on reaching each rank (Nex, XP)
const PAY := { 1: [250, 100], 2: [500, 250], 3: [750, 400], 4: [1000, 550], 5: [1400, 700], 6: [2000, 1000] }

static func rank(p: Dictionary) -> int:
	var a: Variant = p.get("army", {})
	return int((a as Dictionary).get("rank", 0)) if a is Dictionary else 0

static func enlisted(p: Dictionary) -> bool:
	return rank(p) >= 1

static func title(p: Dictionary) -> String:
	return RANKS[clampi(rank(p), 0, RANKS.size() - 1)]

## the rank a side mission's clear gives (data: mission `army` = {"needs": n, "rank": m})
static func promote(p: Dictionary, to: int, mission := "") -> Array:
	to = clampi(to, 0, RANKS.size() - 1)
	if to <= rank(p):
		return []
	p["army"] = { "rank": to, "since": mission }
	var pay: Array = PAY.get(to, [0, 0])
	var res: Dictionary = Progression.grant(p, "army", int(pay[0]), int(pay[1]), "Frontier Defense · " + RANKS[to])
	var lines: Array = ["FRONTIER DEFENSE · %s" % ("ENLISTED AS RECRUIT" if to == 1 else "PROMOTED TO " + RANKS[to].to_upper())]
	lines.append_array(res.get("lines", []))
	if to == TANK_RANK:
		lines.append("Fort Kessler will sign out its tank to you")
	elif to == JET_RANK:
		lines.append("Fort Kessler will sign out its jets to you")
	return lines

static func discharge(p: Dictionary) -> void:
	p["army"] = { "rank": 0, "since": "" }

## Fort Kessler's vehicles by rank: "jet", "tank", anything else (trucks, Humvees)
static func cleared(p: Dictionary, kind: String) -> bool:
	match kind:
		"jet":
			return rank(p) >= JET_RANK
		"tank":
			return rank(p) >= TANK_RANK
	return enlisted(p)

## a side mission of the army line is open: the rank it needs (a Recruit for the first drills, and so on); R01 is open
## only to someone not enlisted
static func mission_open(m: Dictionary, p: Dictionary) -> bool:
	var a: Dictionary = m.get("army", {})
	if a.is_empty():
		return true
	if a.has("enlist"):
		return not enlisted(p)
	return rank(p) >= int(a.get("needs", 1))
