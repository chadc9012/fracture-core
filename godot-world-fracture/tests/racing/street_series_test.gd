extends SceneTree
## The World Street Championship (owner, Dec 5: "use this link to design races in game"; docs/racing-championship-design.md),
## headless: the six tracks load at the design's lengths with its named checkpoints, the sprints run from their own start
## line to a finish line elsewhere (progress, the finish, the road's ends), each venue builds with what its route passes
## (tunnels, bridges, the pit lane, stands, the mountain's ground...), a round lines up its field and gets away, the season
## scores rounds in order (points, standings, the champion's bonus and title, saved), and the Races page lists the rounds.
##   godot --headless --path godot-world-fracture --script res://tests/racing/street_series_test.gd
## Prints "street series: N failed".

const Track := preload("res://scripts/racing/track.gd")
const TrackPack := preload("res://scripts/racing/track_pack.gd")
const PackVenue := preload("res://scripts/racing/pack_venue.gd")
const Race := preload("res://scripts/racing/race.gd")
const RaceView := preload("res://scripts/racing/race_view.gd")
const Champ := preload("res://scripts/racing/street_championship.gd")
const SeriesDress := preload("res://scripts/racing/series_dress.gd")
const SessionStore := preload("res://scripts/driving/drive_session_store.gd")
var failed := 0

const DESIGN := {
	"wsc-neon-rush": [4.8, false, 6], "wsc-coastal-pursuit": [10.4, true, 6], "wsc-skyline-showdown": [7.2, true, 6],
	"wsc-midnight-run": [6.1, true, 7], "wsc-nexus-grand-prix": [5.6, false, 6], "wsc-mountain-king": [12.5, true, 7],
}
const FEATURES := {
	"wsc-neon-rush": ["tunnel", "plaza", "waterfront", "towers"],
	"wsc-coastal-pursuit": ["beach", "bridge", "lighthouse", "tunnel", "waterfront"],
	"wsc-skyline-showdown": ["interchange", "bridge", "construction", "airport", "towers"],
	"wsc-midnight-run": ["warehouses", "garage", "tunnel", "yard", "channel"],
	"wsc-nexus-grand-prix": ["pit", "stands", "towers", "waterfront"],
	"wsc-mountain-king": ["village", "forest", "tunnel", "bridge", "overlook"],
}

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ids := TrackPack.series_ids()
	ok(ids == ["wsc-neon-rush", "wsc-coastal-pursuit", "wsc-skyline-showdown", "wsc-midnight-run", "wsc-nexus-grand-prix", "wsc-mountain-king"], "the six rounds in season order")
	ok(not TrackPack.ids().has("wsc-neon-rush") and TrackPack.ids().size() == 11, "the Track Pack list keeps its eleven")

	# the tracks
	for id in ids:
		var t := Track.new(String(id))
		var want: Array = DESIGN[id]
		var span_km := t.length / 1000.0
		ok(absf(span_km - float(want[0])) / float(want[0]) < 0.02, "%s: %.2f km (design %.1f)" % [t.def.name, span_km, float(want[0])])
		ok(t.open() == bool(want[1]), "%s is a %s" % [t.def.name, "sprint" if want[1] else "circuit"])
		var cps: Array = t.checkpoint_alongs()
		var names: Array = t.def.checkpoint_names
		ok(cps.size() == int(want[2]) and names.size() == cps.size(), "%s: %d named checkpoints (%s ... %s)" % [t.def.name, cps.size(), names[0], names[names.size() - 1]])
		ok(t.tight() and t.def.has("series"), "%s drives its corners the city way" % t.def.name)
		if t.open():
			var s0 := float(t.def.start)
			ok(s0 > 30.0 and t.finish > s0 + t.span() * 0.5 and t.finish <= t.length, "%s: the grid's run-up %.0f m, the finish %.1f km on" % [t.def.name, s0, (t.finish - s0) / 1000.0])
			ok(t.progress(t.at(s0 * 0.5)) == 0.0 and absf(t.progress(t.at(t.finish)) - t.finish_frac()) < 0.01, "%s: no progress on the run-up; the finish line at %.2f" % [t.def.name, t.finish_frac()])
			ok(t.at(t.length + 500.0).distance_to(t.pts[t.pts.size() - 1]) < 0.01 and t.at(-50.0).distance_to(t.pts[0]) < 0.01, "%s: the road ends; it doesn't wrap" % t.def.name)
			var last: Vector3 = t.pts[t.pts.size() - 1]
			ok(float(t.nearest(t.pts[0])[1]) < 0.5 and float(t.nearest(last)[0]) > t.length - 2.0, "%s: no road joins the ends" % t.def.name)
			# no checkpoint sits on the run-up or past the finish
			ok(float(cps[0]) > s0 and float(cps[cps.size() - 1]) < t.finish, "%s: every checkpoint between the lines" % t.def.name)
		# the design's stretches all found on the road
		var kinds := {}
		for f in t.feature_ranges:
			kinds[f[0]] = true
			if float(f[2]) <= float(f[1]):
				kinds["bad"] = true
		var missing: Array = (FEATURES[id] as Array).filter(func(k): return not kinds.has(k))
		ok(missing.is_empty() and not kinds.has("bad"), "%s: its stretches laid along it %s" % [t.def.name, str(kinds.keys())])

	var mk := Track.new("wsc-mountain-king")
	var top := 0.0
	for p in mk.pts:
		top = maxf(top, p.y)
	ok(top > 500.0, "Mountain King climbs to %.0f m" % top)
	var on_road := true
	for i in 40:
		var d := mk.length * (i + 0.5) / 40.0
		if mk.in_feature(d, ["bridge"]):
			continue
		var p := mk.at(d)
		if absf(SeriesDress.terrain_y(mk, p) - (p.y - 0.6)) > 1.5:
			on_road = false
	ok(on_road, "the mountain's ground sits under its road")
	var off: Vector3 = mk.at(mk.length * 0.5)
	var side: Vector3 = Vector3(mk.dir_at(mk.length * 0.5).z, 0, -mk.dir_at(mk.length * 0.5).x)
	var far_p := off + side * 200.0
	ok(float(mk.nearest(far_p)[1]) < 150.0 or SeriesDress.terrain_y(mk, far_p) > off.y + 20.0, "and rises away from it into slopes")

	# a sprint race: cars driven along the road finish at the finish line, not the road's end
	var mr := Track.new("wsc-midnight-run")
	var race := Race.new(mr, 3)
	ok(race.laps_to_go == 1 and absf(race.finish_frac - mr.finish_frac()) < 0.0001, "a sprint is one run to its finish line")
	race.add("Kilo")
	race.add("You", true)
	race.start()
	var d := float(mr.def.start) - 20.0
	while d < mr.length and race.player().finished_at < 0.0:
		d += 30.0
		race.tick(1.0, [mr.at(d - 15.0), mr.at(d)])
	var me: Dictionary = race.player()
	ok(me.finished_at > 0.0 and absf(d - mr.finish) < 40.0 and race.position_of(me) == 1, "the sprint ends at its line (%.0f m from it), P1" % absf(d - mr.finish))

	# every venue builds, with its stretches
	for id in ids:
		var t := Track.new(String(id))
		var v := PackVenue.new()
		root.add_child(v)
		var t0 := Time.get_ticks_msec()
		v.build(t)
		var ms := Time.get_ticks_msec() - t0
		var b: Dictionary = v.dress.built if v.dress else {}
		var have: Array = (FEATURES[id] as Array).filter(func(k): return b.has(k))
		ok(v.chunks > 0 and v.arches == int(DESIGN[id][2]) and have.size() == (FEATURES[id] as Array).size(), "%s builds: %d road pieces, %d arches, %s (%d ms)" % [t.def.name, v.chunks, v.arches, str(have), ms])
		ok(ms < 20000, "%s builds in time" % t.def.name)
		if t.open():
			ok(b.has("finish_arch"), "%s has its finish arch" % t.def.name)
		if id == "wsc-mountain-king":
			ok(int(b.get("terrain_tiles", 0)) > 20 and not v.ground.visible, "the mountain stands on its own ground (%d tiles)" % int(b.get("terrain_tiles", 0)))
		if id == "wsc-nexus-grand-prix":
			ok(int(b.get("crowd", 0)) > 1000, "the Grand Prix stands are full (%d people)" % int(b.get("crowd", 0)))
		var labels: Array = v.find_children("*", "Label3D", true, false).map(func(l): return (l as Label3D).text)
		ok(labels.any(func(s): return String(s).contains(String(t.def.checkpoint_names[0]).to_upper())), "%s: the arches carry the checkpoints' names" % t.def.name)
		v.queue_free()
		await process_frame

	# the season
	var tmp := "user://street_championship_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var c = Champ.load_or_fresh(tmp)
	ok(c.next_round() == "wsc-neon-rush" and c.standings().is_empty(), "a new season starts at Neon Rush")
	var field := ["Ghost", "K. Voss", "You", "Vex", "Nightjar"]
	var r1: Dictionary = c.record("wsc-neon-rush", field)
	ok(r1.scored and r1.points == 15 and r1.round == 1 and c.next_round() == "wsc-coastal-pursuit", "round 1: P3 is 15 points")
	var again: Dictionary = c.record("wsc-neon-rush", ["You", "Ghost"])
	ok(not again.scored and int(c.points["You"]) == 15, "running it again is practice")
	var skip: Dictionary = c.record("wsc-mountain-king", ["You"])
	ok(not skip.scored, "a later round waits its turn")
	var career = load("res://scripts/racing/street_career.gd").new()
	var rep0: int = career.rep
	var last: Dictionary = {}
	for id in ids.slice(1):
		last = c.record(String(id), ["You", "Ghost", "K. Voss", "Vex", "Nightjar"], career)
	ok(c.finished() and last.done and last.champion == "You" and last.title == Champ.TITLE and last.bonus == Champ.BONUS[0], "five wins after a third: champion, %d Nex and the title" % int(last.bonus))
	ok(int(c.points["You"]) == 15 + 5 * 25 and c.position_of("You") == 1 and c.standings()[1][0] == "Ghost", "the standings: You %d, Ghost second" % int(c.points["You"]))
	ok(career.rep > rep0 and career.races == 5, "the rounds count on the street ladder (+%d rep)" % (career.rep - rep0))
	c.save()
	var c2 = Champ.load_or_fresh(tmp)
	ok(c2.finished() and c2.titles == 1 and int(c2.points["You"]) == 140, "the season is saved")
	c2.new_season()
	ok(c2.season == 2 and c2.next_round() == "wsc-neon-rush" and c2.titles == 1, "a new season keeps the title count")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

	# a round on the grid: the field, the season's drivers, away down the road; the sprint's HUD names what's next
	var keep_champ := FileAccess.get_file_as_string(Champ.SAVE_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Champ.SAVE_PATH))
	SessionStore.save("tuner", 0.0)
	for id in ["wsc-midnight-run", "wsc-neon-rush"]:
		var rv := RaceView.new()
		rv.track_id = id
		rv.season = true
		root.add_child(rv)
		await frames(3)
		var n := rv.rival_count()
		ok(rv.race.entries.size() == n + 1 and n >= 5, "%s: %d cars on the grid (design %d)" % [rv.track.def.name, n + 1, int(rv.track.def.field)])
		var drivers: Array = TrackPack.SERIES_DRIVERS
		ok(String(rv.race.entries[n - 1].name) == String(drivers[drivers.size() - 1]), "the season's drivers, the fastest on pole (%s)" % rv.race.entries[n - 1].name)
		rv.countdown = 0.05
		rv.controls.scripted = true
		rv.autopilot = true
		var t0 := Time.get_ticks_msec()
		while rv.race.time < 6.0 and Time.get_ticks_msec() - t0 < 120000:
			await process_frame
		var pme: Dictionary = rv.race.player()
		ok(float(pme.frac) > 0.0 and rv.player.speed > 10.0, "%s: away (%.0f m, %d km/h)" % [rv.track.def.name, float(pme.frac) * rv.track.span(), int(rv.player.speed * 3.6)])
		var slowest := INF
		for r in rv.rivals:
			slowest = minf(slowest, r.sc.speed)
		ok(slowest > 8.0, "%s: the whole field gets away (slowest %d km/h)" % [rv.track.def.name, int(slowest * 3.6)])
		ok(rv._hud_extra.contains("NEXT: ") and rv._hud_extra.contains("KM TO GO"), "%s: the HUD names the next checkpoint (%s)" % [rv.track.def.name, rv._hud_extra])
		if id == "wsc-neon-rush":
			# the finish scores the round
			for e in rv.race.entries:
				e.finished_at = 100.0 + rv.race.entries.find(e)
			rv.race.player().finished_at = 99.0
			rv._finish()
			ok(rv.season_result.get("scored", false) and int(rv.season_result.points) == 25, "a win in round 1 scores 25")
			var txt := ""
			for l in rv.finish_panel.find_children("*", "Label", true, false):
				txt += (l as Label).text
			ok(txt.contains("ROUND 1") and txt.contains("NEXT: ROUND 2 · Coastal Pursuit"), "the finish shows the standings and the next round")
		rv.queue_free()
		await frames(3)

	# the Races page
	var Hub = load("res://scripts/modes/modes_hub.gd")
	var hub = Hub.new()
	root.add_child(hub)
	await frames(2)
	hub.open_mode("races")
	await frames(2)
	var rounds: Array = []
	for b in hub.page.find_children("*", "Button", true, false):
		var bt := (b as Button).text
		if bt.begins_with("R") and bt.substr(1, 1).is_valid_int():
			rounds.append(b)
	ok(rounds.size() == 6, "the Races page lists the six rounds")
	ok(rounds.size() == 6 and not rounds[0].disabled and not rounds[1].disabled and rounds[2].disabled and String(rounds[1].text).contains("NEXT"), "round 1 scored, round 2 next, the rest locked")
	hub.queue_free()
	var f := FileAccess.open(Champ.SAVE_PATH, FileAccess.WRITE)
	if keep_champ != "":
		f.store_string(keep_champ)
	else:
		f = null
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Champ.SAVE_PATH))

	print("street series: %d failed" % failed)
	quit(1 if failed > 0 else 0)
