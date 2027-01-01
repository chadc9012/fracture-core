extends RefCounted
## Mission 146 — The Origin's Memory: the rules of its own mechanics, with no scene in them (the owner's script, conv-11;
## owner Jan 1: "Yes" to making Mission 146 a real, playable mission — its place, a boss of its own, its puzzles, its
## rewards). memory_slice.gd plays them in the Memory Vault (memory_vault.gd); tests/mission/m146_rules_test.gd checks them.
##
##   Objective 1 — the three dormant memory conduits: one at a time (NOVA establishes access through each), the operator
##     stands in its ring while it charges; stepping out pauses it, and the Memory Defenders come while it charges.
##   Objective 3 — the three memory chambers (A, B, C): walked into, each plays its recording once; all three, in any order.
##   Objective 5 — the three independent memory anchors ("Do not activate them simultaneously. The system is designed to
##     verify each record separately"): one at a time; each is held until it is ready to verify, then shows two versions
##     of its record, the original and the archive's reconstruction. The original agrees with the Six Channels evidence
##     (Objective 2); the reconstruction contradicts it. Picking the reconstruction corrupts the anchor and sends a
##     redaction squad; a second wrong pick loses that anchor's memory for good (the mission goes on; what NOVA can
##     preserve, and what the later missions hear, changes).
##   The Memory Eater — three phases, each the script's:
##     I   Reconstructed Identity: the boss and two duplicates; only the real one has the inconsistent (flickering) core
##         and only it takes damage. It holds at 66% until the phase is over.
##     II  False History: twelve markers on the six platforms — six originals (the six-channel sigil of the Six Channels
##         evidence) and six reconstructions (a sealed ring, or a seventh point). The boss takes no damage until the six
##         originals are activated; activating a reconstruction heals it.
##     III The Original Breach: the core is sealed until the three external command relays are destroyed and the
##         independent verification platform is held; then it opens in windows, and expanding memory distortions roll
##         out from it. Contained at zero.

# --------------------------------------------------------------------------------------------- objective 1: conduits
const CONDUITS := 3
const CONDUIT_CHARGE := 20.0      # seconds in the ring to establish access through one conduit
const CONDUIT_RING := 4.5         # metres: standing in the ring
var conduit := 0                  # the conduit charging now (0..2); 3 when all are open
var conduit_charge := 0.0

## one frame at the conduits: `inside` — the operator stands in the current conduit's ring. Returns "" or an event:
## "conduit" (one opened), "open" (the third opened: the central archive lights)
func conduits_step(dt: float, inside: bool) -> String:
	if conduit >= CONDUITS:
		return ""
	if inside:
		conduit_charge += dt
	if conduit_charge >= CONDUIT_CHARGE:
		conduit_charge = 0.0
		conduit += 1
		return "open" if conduit >= CONDUITS else "conduit"
	return ""

func conduit_fraction() -> float:
	return clampf(conduit_charge / CONDUIT_CHARGE, 0.0, 1.0)

# --------------------------------------------------------------------------------------------- objective 3: chambers
const CHAMBERS := ["A", "B", "C"]
var chambers_seen: Array = []

## the operator walked into chamber `c`: true the first time (its recording plays)
func enter_chamber(c: String) -> bool:
	if not CHAMBERS.has(c) or chambers_seen.has(c):
		return false
	chambers_seen.append(c)
	return true

func chambers_done() -> bool:
	return chambers_seen.size() >= CHAMBERS.size()

# --------------------------------------------------------------------------------------------- objective 5: anchors
const ANCHORS := 3
const ANCHOR_HOLD := 8.0          # seconds held in the anchor's ring before its record can be verified
const ANCHOR_RING := 4.0
const WRONG_TO_LOSE := 2          # wrong picks that lose an anchor's memory
## each anchor's record: the original (agrees with the Six Channels evidence) and the reconstruction (contradicts it).
## `fact` is the evidence line (1..5) the original rests on.
const RECORDS := [
	{ "title": "ANCHOR I · THE SHARED STRUCTURE",
	  "original": "The six fragments were one connected structure before the separation.",
	  "false": "The six fragments were always separate; the structure never connected them.", "fact": 1 },
	{ "title": "ANCHOR II · THE INTERFERENCE",
	  "original": "The custodians isolated each channel, and the interference continued after isolation.",
	  "false": "Isolating the channels ended the interference; the separation came after it was gone.", "fact": 4 },
	{ "title": "ANCHOR III · THE AUTHORIZATION",
	  "original": "The separation was authorized as a protective measure, not a permanent solution.",
	  "false": "One authority ordered the separation as the permanent and final solution.", "fact": 5 },
]
enum Anchor { DORMANT, HOLDING, VERIFY, RESTORED, LOST }
var anchor := 0                   # the anchor in play (0..2); 3 when all are settled
var anchor_state: Array = [Anchor.DORMANT, Anchor.DORMANT, Anchor.DORMANT]
var anchor_hold := 0.0
var anchor_wrong: Array = [0, 0, 0]
## the order the two versions are shown in, per anchor: true when the original is shown first. The archive puts its
## reconstruction first on two of the three ("don't trust the first version of anything you see" — Dr Voss)
var original_first: Array = [false, true, false]

## one frame at the anchors: `inside` — in the current anchor's ring; `near_other` — in another anchor's ring while this
## one is held (activating two at once: the check resets). Returns "" or "verify" (the record is up for the pick) or
## "interrupted".
func anchors_step(dt: float, inside: bool, near_other := false) -> String:
	if anchor >= ANCHORS:
		return ""
	var st: int = anchor_state[anchor]
	if st == Anchor.VERIFY:
		return ""
	if near_other and st == Anchor.HOLDING:
		anchor_hold = 0.0
		anchor_state[anchor] = Anchor.DORMANT
		return "interrupted"
	if inside:
		anchor_state[anchor] = Anchor.HOLDING
		anchor_hold += dt
		if anchor_hold >= ANCHOR_HOLD:
			anchor_hold = 0.0
			anchor_state[anchor] = Anchor.VERIFY
			return "verify"
	return ""

## the two versions in the order they are shown: [[key, text], [key, text]], keys "original" / "false"
func anchor_options(i: int) -> Array:
	var r: Dictionary = RECORDS[i]
	var o := ["original", String(r.original)]
	var f := ["false", String(r["false"])]
	return [o, f] if bool(original_first[i]) else [f, o]

## the pick at the current anchor: "restored", "corrupted" (wrong, try again: a redaction squad comes) or "lost"
func anchor_pick(key: String) -> String:
	if anchor >= ANCHORS or anchor_state[anchor] != Anchor.VERIFY:
		return ""
	if key == "original":
		anchor_state[anchor] = Anchor.RESTORED
		anchor += 1
		return "restored"
	anchor_wrong[anchor] = int(anchor_wrong[anchor]) + 1
	if int(anchor_wrong[anchor]) >= WRONG_TO_LOSE:
		anchor_state[anchor] = Anchor.LOST
		anchor += 1
		return "lost"
	anchor_state[anchor] = Anchor.DORMANT   # held again before the next pick
	return "corrupted"

func anchors_done() -> bool:
	return anchor >= ANCHORS

func anchors_restored() -> int:
	return anchor_state.count(Anchor.RESTORED)

# --------------------------------------------------------------------------------------------- the Memory Eater
const P1_FLOOR := 0.66
const P2_FLOOR := 0.33
const DUPLICATES := 2
const SHUFFLE_EVERY := 7.0        # phase I: the three bodies trade places
const MARKERS := 6
const MARKER_HOLD := 1.5          # seconds standing on a marker to activate it
const MARKER_RING := 2.2
const FALSE_HEAL := 0.08          # of the hull, per reconstruction activated
const RELAYS := 3
const RELAY_HP := 240.0
const PLATFORM_HOLD := 4.0
const PLATFORM_RING := 3.0
const WINDOW_OPEN := 9.0          # phase III: seconds the core is open
const WINDOW_SHUT := 6.0          # and shut between openings
const WINDOW_MULT := 1.5          # damage into the open core
const DISTORT_EVERY := 5.0
const DISTORT_SPEED := 9.0        # m/s the ring rolls out
const DISTORT_WIDTH := 1.4
const DISTORT_DAMAGE := 18.0
const DISTORT_MAX := 30.0

var phase := 0                    # 0 I, 1 II, 2 III, 3 contained
var real_slot := 0                # phase I: which of the three bodies is real (0..2)
var shuffle_t := SHUFFLE_EVERY
## phase II: the twelve markers — { "platform": 0..5, "original": bool, "on": bool, "hold": float }
var markers: Array = []
var originals_on := 0
var heals := 0
## phase III
var relay_hp: Array = [RELAY_HP, RELAY_HP, RELAY_HP]
var platform_hold := 0.0
var verified := false
var window_t := 0.0
var core_open := false
var distortions: Array = []       # radii of the rings rolling out
var distort_t := DISTORT_EVERY
var _rng := RandomNumberGenerator.new()

func _init(seed := 146) -> void:
	_rng.seed = seed
	for p in MARKERS:
		# one original and one reconstruction on each platform, the side they stand on mixed
		var orig_left := _rng.randf() < 0.5
		markers.append({ "platform": p, "original": orig_left, "side": 0, "on": false, "hold": 0.0 })
		markers.append({ "platform": p, "original": not orig_left, "side": 1, "on": false, "hold": 0.0 })

## the floor the boss's hull cannot go under now (boss.gd `floor_frac`), and whether it takes damage at all
func boss_floor() -> float:
	match phase:
		0:
			return P1_FLOOR
		1:
			return P2_FLOOR if originals_on >= MARKERS else 1.0   # sealed until the six originals are on
		2:
			return 0.0 if core_open else 1.0
	return 0.0

func boss_immune() -> bool:
	return (phase == 1 and originals_on < MARKERS) or (phase == 2 and not core_open)

func boss_mult() -> float:
	return WINDOW_MULT if phase == 2 and core_open else 1.0

## the boss's hull fraction this frame moves the fight on: "phase2" / "phase3" when a phase begins
func boss_hull(fraction: float) -> String:
	if phase == 0 and fraction <= P1_FLOOR + 0.001:
		phase = 1
		return "phase2"
	if phase == 1 and originals_on >= MARKERS and fraction <= P2_FLOOR + 0.001:
		phase = 2
		return "phase3"
	return ""

## phase I: the bodies trade places every SHUFFLE_EVERY seconds; returns true when they did
func shuffle_step(dt: float) -> bool:
	if phase != 0:
		return false
	shuffle_t -= dt
	if shuffle_t > 0.0:
		return false
	shuffle_t = SHUFFLE_EVERY
	real_slot = _rng.randi_range(0, DUPLICATES)
	return true

## phase II: the operator stands on marker `i` (-1: on none) for dt. Returns "" / "original" (one of the six lit) /
## "false" (a reconstruction: the boss heals; `heal` is the fraction) / "all" (the sixth original: the boss opens)
func marker_step(dt: float, i: int) -> String:
	if phase != 1:
		return ""
	for k in markers.size():
		if k != i and not bool(markers[k].on):
			markers[k].hold = 0.0
	if i < 0 or i >= markers.size() or bool(markers[i].on):
		return ""
	markers[i].hold = float(markers[i].hold) + dt
	if float(markers[i].hold) < MARKER_HOLD:
		return ""
	markers[i].on = true
	if not bool(markers[i].original):
		heals += 1
		# a reconstruction goes dark again after it has fed the boss: it can fool you twice
		markers[i].on = false
		markers[i].hold = 0.0
		return "false"
	originals_on += 1
	return "all" if originals_on >= MARKERS else "original"

## phase III: damage into relay `i`; true when it falls
func relay_hit(i: int, dmg: float) -> bool:
	if phase != 2 or i < 0 or i >= RELAYS or float(relay_hp[i]) <= 0.0:
		return false
	relay_hp[i] = maxf(0.0, float(relay_hp[i]) - dmg)
	return float(relay_hp[i]) <= 0.0

func relays_down() -> int:
	var n := 0
	for h in relay_hp:
		if float(h) <= 0.0:
			n += 1
	return n

## phase III, one frame: `on_platform` — standing on the verification platform; `op_dist` — the operator's distance from
## the core (for the distortions). Returns { "event": "" / "verified" / "open" / "shut", "hit": damage to the operator }
func breach_step(dt: float, on_platform: bool, op_dist: float, airborne := false) -> Dictionary:
	var out := { "event": "", "hit": 0.0 }
	if phase != 2:
		return out
	if not verified:
		if relays_down() >= RELAYS and on_platform:
			platform_hold += dt
			if platform_hold >= PLATFORM_HOLD:
				verified = true
				core_open = true
				window_t = WINDOW_OPEN
				out.event = "verified"
		elif not on_platform:
			platform_hold = maxf(0.0, platform_hold - dt)
	else:
		window_t -= dt
		if window_t <= 0.0:
			core_open = not core_open
			window_t = WINDOW_OPEN if core_open else WINDOW_SHUT
			out.event = "open" if core_open else "shut"
	# the distortions roll out from the core all phase long; jumping over the ring's edge clears it
	distort_t -= dt
	if distort_t <= 0.0:
		distort_t = DISTORT_EVERY
		distortions.append(0.0)
	var keep: Array = []
	for r in distortions:
		var r0 := float(r)
		var r1 := r0 + DISTORT_SPEED * dt
		if not airborne and op_dist >= r0 - DISTORT_WIDTH * 0.5 and op_dist <= r1 + DISTORT_WIDTH * 0.5:
			out.hit = float(out.hit) + DISTORT_DAMAGE
		if r1 < DISTORT_MAX:
			keep.append(r1)
	distortions = keep
	return out

## the boss went to zero in phase III: contained (not destroyed — its core stays, motionless)
func contain() -> void:
	phase = 3
	core_open = false
	distortions.clear()

# --------------------------------------------------------------------------------------------- what the mission leaves
## the profile lines the mission writes when it is done: how many of the anchors' records survived (the preserved copies
## NOVA can keep), the Memory Eater contained, the Witness Beyond designation, the codex entries it unlocked
func results() -> Dictionary:
	return {
		"m146_anchors_restored": anchors_restored(),
		"m146_anchors_lost": anchor_state.count(Anchor.LOST),
		"m146_memory_eater": "contained",
		"m146_reconstructions_trusted": heals,
		"m146_witness_beyond": true,
	}
