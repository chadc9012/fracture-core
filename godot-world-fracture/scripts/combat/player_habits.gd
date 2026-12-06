extends RefCounted
## What the boss has learned about how the operator fights (owner list Dec 5: "bosses ... learn the player's patterns — track
## dodge side, cover use, range, weapon — and counter them"). Pure counters with slow decay, fed by boss_view.gd:
##   observe(dt, dist, covered)  every frame    note_dodge(side)  note_jump()  note_parry()  note_damage(kind, amount)
## and read as: favoured_side() (-1 / 0 / +1, with confidence), mean_range(), cover_share(), jumps/parries per minute,
## weapon_share(kind). `counters(def_range)` turns them into the tags boss.gd acts on.

const MIN_SECONDS := 8.0          # no conclusions before this much fight has been watched
const DECAY := 0.015              # per second: a changed habit is noticed within a minute
const SIDE_MIN := 3.0             # dodges before a side is called a habit
const SIDE_BIAS := 0.68           # share of dodges to one side that counts
const CAMP_COVER := 0.4           # share of time behind cover
const CAMP_RANGE := 1.15          # mean range / the boss's own range
const BRAWL_RANGE := 0.55
const JUMP_PM := 5.0              # jumps a minute
const PARRY_PM := 3.0             # parries a minute
const WEAPON_SHARE := 0.65

var seconds := 0.0
var _range_sum := 0.0
var _range_w := 0.0
var _cover := 0.0
var _side := { -1: 0.0, 1: 0.0 }
var _jumps := 0.0
var _parries := 0.0
var _kinds := {}                  # element -> damage

func observe(dt: float, dist: float, covered: bool) -> void:
	seconds += dt
	var k := exp(-DECAY * dt)
	_range_sum = _range_sum * k + dist * dt
	_range_w = _range_w * k + dt
	_cover = _cover * k + (dt if covered else 0.0)
	for s in _side:
		_side[s] = float(_side[s]) * k
	_jumps *= k
	_parries *= k
	for e in _kinds:
		_kinds[e] = float(_kinds[e]) * k

## `side`: +1 the operator dodged to the boss's right, -1 to its left (as the boss faces the operator)
func note_dodge(side: int) -> void:
	if side != 0:
		_side[1 if side > 0 else -1] = float(_side[1 if side > 0 else -1]) + 1.0

func note_jump() -> void:
	_jumps += 1.0

func note_parry() -> void:
	_parries += 1.0

func note_damage(kind: String, amount: float) -> void:
	if kind != "":
		_kinds[kind] = float(_kinds.get(kind, 0.0)) + amount

func ready() -> bool:
	return seconds >= MIN_SECONDS

func mean_range() -> float:
	return _range_sum / maxf(_range_w, 0.001)

func cover_share() -> float:
	return _cover / maxf(_range_w, 0.001)

## -1 / +1 when one side holds SIDE_BIAS of at least SIDE_MIN dodges, else 0
func favoured_side() -> int:
	var l := float(_side[-1])
	var r := float(_side[1])
	if l + r < SIDE_MIN:
		return 0
	if r / (l + r) >= SIDE_BIAS:
		return 1
	if l / (l + r) >= SIDE_BIAS:
		return -1
	return 0

func per_minute(count: float) -> float:
	return count / maxf(_range_w, 0.001) * 60.0

func jumps_pm() -> float:
	return per_minute(_jumps)

func parries_pm() -> float:
	return per_minute(_parries)

func weapon_share(kind: String) -> float:
	var total := 0.0
	for e in _kinds:
		total += float(_kinds[e])
	return float(_kinds.get(kind, 0.0)) / total if total > 0.0 else 0.0

func dominant_weapon() -> String:
	var best := ""
	var top := 0.0
	for e in _kinds:
		if float(_kinds[e]) > top:
			top = float(_kinds[e])
			best = String(e)
	return best

## the tags the boss acts on, strongest habit first; empty until the fight has been watched for MIN_SECONDS
func counters(boss_range: float) -> Array:
	var out := []
	if not ready():
		return out
	if cover_share() >= CAMP_COVER or mean_range() >= boss_range * CAMP_RANGE:
		out.append("camper")
	elif mean_range() <= boss_range * BRAWL_RANGE:
		out.append("brawler")
	if favoured_side() != 0:
		out.append("side")
	if jumps_pm() >= JUMP_PM:
		out.append("jumper")
	if parries_pm() >= PARRY_PM:
		out.append("parrier")
	var w := dominant_weapon()
	if w != "" and weapon_share(w) >= WEAPON_SHARE:
		out.append("weapon")
	return out
