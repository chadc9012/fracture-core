extends Node
## A Vanguard strike (scripts/mission/strike.gd) in the Verdant Forest, headless: it opens on its banner as one
## mission-layer job; the first position is cleared, the zone held (a champion comes with it), the boss comes in warded,
## and its fall ends the strike — the strike's pay (source "strike", which a held bounty counts), the report and the chest.
##   godot --headless --path godot-world-fracture res://tests/mission/strike_play.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const Strike := preload("res://scripts/mission/strike.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Bounties := preload("res://scripts/progress/bounties.gd")
var v: Control
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	# hold the strike bounty if today's board has it (the count is checked at the end)
	var p0 := Gear.profile_load()
	p0.erase("bounties")
	var has_bounty := Bounties.pick_up(p0, "b-strike")
	Gear.profile_save(p0)
	v = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "veridan"
	v.strike_id = "spire-hive"
	add_child(v)
	await _frames(10)
	var s: Node = v.strike
	ok(s != null and s.points.size() == 3, "THE SPIRE HIVE runs: three positions on the route")
	ok(v.armed, "guns out")
	ok(v.ops.hud.banner_text().contains("VANGUARD STRIKE"), "it opens on its banner: %s" % v.ops.hud.banner_text())
	ok(String(v.ops.job.get("type", "")) == "assassination", "as one mission-layer job (%s)" % v.ops.job.get("type", ""))
	# 1 · CLEAR
	v.operator.position = s.points[0] + Vector3(0, 0, 30)
	await _frames(3)
	ok(s.started and s.foes.size() >= 7, "at the first position: two squads and a major (%d)" % s.foes.size())
	for e in s.foes:
		e.target.take(1e7)
		e.state = Enemies.State.DOWN
	await _frames(3)
	ok(s.step_i == 1, "position clear: on to the hold")
	# 2 · HOLD
	v.operator.position = s.points[1]
	await _frames(3)
	ok(s.started and v.ops.champions.size() >= 1, "holding the zone: a champion comes with them")
	s.hold = Strike.HOLD_SECS - 0.01
	for i in 200:
		await get_tree().process_frame
		if s.step_i == 2:
			break
	ok(s.step_i == 2, "zone held: on to the boss")
	# 3 · BOSS
	v.operator.position = s.points[2] + Vector3(0, 0, 25)
	await _frames(6)
	ok(v.boss != null and String(v.boss.rules.id) == "fracture-commander", "the strike boss comes in (%s)" % (v.boss.rules.id if v.boss else "none"))
	ok(v.boss != null and v.boss.rules.warded, "warded, Destiny-style")
	var nex0 := int(Gear.profile_load().get("nex", 0))
	v.boss.rules.hit(1e9)
	await _frames(10)
	ok(s.done, "the boss down: STRIKE COMPLETE")
	ok(int(Gear.profile_load().get("nex", 0)) >= nex0 + int(Strike.STRIKES["spire-hive"].nex), "the strike pays")
	ok(v.ops.report_panel != null, "with the report and its chest")
	if has_bounty:
		ok((Gear.profile_load().bounties.done as Array).has("b-strike"), "the held strike bounty finished")
	print("strike play: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
