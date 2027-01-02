extends Node
## TRIALS from the Killbox page (owner, Jan 2 12:21: "trials … like ranked in call of duty"), headless:
##   godot --headless --path . res://tests/killbox/trials_play.tscn
## The page's TRIALS tile (shut below the level, then the division, SR and next mode), the SR panel; a ranked match
## hosted from it: 4 v 4, the rotation's mode, the ranked ruleset (no heavy, no strikes, companion or Skywing, no relic
## perks); a win pays SR; the next match, left half-way, is a forfeit. The profile is put back.
const ModesHub := preload("res://scripts/modes/modes_hub.gd")
const Trials := preload("res://scripts/killbox/trials.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Weapons := preload("res://scripts/combat/weapons.gd")
var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return out

func _frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load().duplicate(true)
	var p := Gear.profile_load()
	p.xp = 0
	p.erase("trials")
	Gear.profile_save(p)
	var hub := ModesHub.new()
	hub.direct = "pvp"
	hub.pvp_bots = true
	add_child(hub)
	await _frames(2)
	hub.open_mode("pvp")
	await _frames(2)
	var t := _texts(hub.page)
	check("the TRIALS tile is on the Killbox page, shut below level %d" % Trials.LEVEL_GATE, t.has("TRIALS") and t.any(func(s): return String(s).begins_with("Opens at level")))
	hub._queue("trials")
	await _frames(2)
	check("below the level it won't queue", hub.view == null)
	p = Gear.profile_load()
	p.xp = Progression.total_for_level(Trials.LEVEL_GATE + 2)
	Gear.profile_save(p)
	hub.open_mode("pvp")
	await _frames(2)
	t = _texts(hub.page)
	check("open: it shows Bronze I and the next mode", t.any(func(s): return String(s).begins_with("Bronze I · 0 SR · next:")))
	check("the panel shows TRIALS · BRONZE I · 0 SR and the season", t.any(func(s): return String(s).begins_with("TRIALS  ·  BRONZE I")) and t.any(func(s): return String(s).begins_with("Season ")))
	hub._queue("trials")
	await _frames(30)
	var v: Control = hub.view
	check("a ranked match from it (%s · %s)" % [v.get("arena_id") if v else "", v.get("mode_id") if v else ""], v != null and String(v.playlist) == "trials" and String(v.mode_id) == Trials.next_mode(Gear.profile_load(), int(Time.get_unix_time_from_system())))
	if v == null:
		get_tree().quit(1)
		return
	check("4 v 4", v.match_state.team_size() == 4)
	var gp = v.gunplay
	check("the ranked ruleset: no call-down strikes, companion or Skywing", gp.ranked_rules and gp.strikes == null and gp.companion == null and gp.skywing == null)
	var heavy := false
	var relic := false
	for g in gp.guns:
		if g.frame in ["HEAVY", "LMG", "ROCKET", "MINIGUN", "RAILGUN", "HEAVY_SNIPER", "HEAVY_SWORD"]:
			heavy = true
		for pk in g.perks:
			if bool(Weapons.PERKS.get(pk, {}).get("exotic", false)):
				relic = true
	check("no heavy weapon in hand, no relic perks (%d guns)" % gp.guns.size(), not heavy and not relic and gp.guns.size() >= 1)
	# a win
	v.match_state.player_kills = 9
	v.match_state.player_deaths = 4
	v.match_state.winner = "us"
	v.match_state.over = true
	await _frames(10)
	var sr := int(Trials.state(Gear.profile_load(), int(Time.get_unix_time_from_system())).sr)
	check("a win pays SR: %s" % ", ".join(v.trials_result.get("lines", [])), sr > Trials.WIN_SR and int(v.trials_result.get("delta", 0)) == sr)
	var mode1 := String(v.mode_id)
	v.closed.emit()
	await _frames(5)
	hub.open_mode("pvp")
	await _frames(2)
	hub._queue("trials")
	await _frames(30)
	var v2: Control = hub.view
	check("the rotation moves on: the next match is %s" % (v2.mode_id if v2 else ""), v2 != null and String(v2.mode_id) != mode1)
	# left half-way: a forfeit
	if v2:
		v2._forfeit()
		v2.closed.emit()
		await _frames(5)
	var sr2 := int(Trials.state(Gear.profile_load(), int(Time.get_unix_time_from_system())).sr)
	check("leaving half-way is a forfeit: %d → %d SR" % [sr, sr2], sr2 <= maxi(0, sr - Trials.FORFEIT_SR))
	Gear.profile_save(saved)
	print("trials play: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
