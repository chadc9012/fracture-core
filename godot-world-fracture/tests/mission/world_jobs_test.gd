extends Node
## Missions out in the world (owner, Dec 29: "Make sure main storyline connects to the world"; 20:01 "Yes" to mission
## givers standing in the world and story markers on the map), mission/world_jobs.gd:
##  - each land knows which missions begin on it: the story's next one, the side missions open now — at their places
##  - a job done or not yet open is not offered; the underworld's first job waits in Neon City from the first night
##  - the land's map shows them (STORY / SIDE MISSION nodes, LAUNCH)
##  - out in the land the giver stands at the place with a marker; walking up offers TALK, and taking it starts the job
##   godot --headless --path godot-world-fracture res://tests/mission/world_jobs.tscn
const WorldJobs := preload("res://scripts/mission/world_jobs.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var saved := Gear.profile_load()
	var p := saved.duplicate(true)
	p.side_done = []
	p.aftershock_done = []
	p.m1_drop = true
	Gear.profile_save(p)
	# 1 · the story's next mission, in its own land only
	var th := WorldJobs.jobs("thalassia", p, "22")
	var st := th.filter(func(j): return j.kind == "story")
	ok(st.size() == 1 and String(st[0].id) == "22" and String(st[0].poi) == "th-port", "Mission 22 waits at Thalassia's port (%s)" % [st.map(func(j): return j.title)])
	ok(WorldJobs.jobs("veridan", p, "22").filter(func(j): return j.kind == "story").is_empty(), "and not in another land")
	ok(WorldJobs.jobs("thalassia", p, "").filter(func(j): return j.kind == "story").is_empty(), "the story done: no story marker")
	# 2 · the side missions open now
	var neon := WorldJobs.jobs("neon-city", p, "")
	var v01 := neon.filter(func(j): return j.id == "V01")
	ok(v01.size() == 1 and String(v01[0].giver) != "", "the underworld's first job waits in Neon City from the first night (giver %s)" % [v01.map(func(j): return j.giver)])
	ok(neon.filter(func(j): return j.id == "V02").is_empty(), "its second waits until the first is done")
	ok(WorldJobs.jobs("nexus", p, "").filter(func(j): return j.id == "C01").is_empty(), "a side mission behind the story (C01, after Mission 06) is not offered yet")
	var p2 := p.duplicate(true)
	p2.side_done = ["V01"]
	p2.aftershock_done = ["02", "03", "04", "05", "06"]
	Gear.profile_save(p2)
	var neon2 := WorldJobs.jobs("neon-city", p2, "")
	ok(neon2.filter(func(j): return j.id == "V01").is_empty() and neon2.filter(func(j): return j.id == "V02").size() == 1, "V01 done: it goes, V02 comes")
	ok(WorldJobs.jobs("nexus", p2, "").filter(func(j): return j.id == "C01").size() == 1, "the story past Mission 06: Daniel waits in Nexus")
	# no two givers on the same spot
	var spots := {}
	var stacked := 0
	for j in WorldJobs.jobs("nexus", p2, "07"):
		var k := "%d,%d" % [roundi((j.map as Vector2).x), roundi((j.map as Vector2).y)]
		if spots.has(k):
			stacked += 1
		spots[k] = true
	ok(stacked == 0, "jobs at one place stand apart (%d stacked)" % stacked)
	# every land with missions gets them
	var lands_with := 0
	for land in ["nexus", "neon-city", "wastelands", "thalassia", "eldergrove", "frostveil", "veridan", "swamps", "azure-isles", "goldenreach"]:
		var all := []
		var pa := p2.duplicate(true)
		pa.aftershock_done = []
		for i in range(2, 160):
			pa.aftershock_done.append("%02d" % i)
		Gear.profile_save(pa)
		if not WorldJobs.jobs(land, pa, "").is_empty():
			lands_with += 1
	ok(lands_with >= 9, "with the story through, %d of 10 lands have jobs waiting" % lands_with)
	Gear.profile_save(p)
	# the story reaches the lands it never went to (Dec 30: 40 of the late missions moved out of the Reefs' and the
	# Wastelands' long runs): each has its mission waiting when the story gets there. The Canon Bible (Jan 2 2027) keeps
	# two on the main story (116, 130), moves five to the SIDE MISSIONS board (they wait there once the story is past the
	# main mission before them) and keeps Azure Isles' 93 and Horizon Gate's 157 for the space DLC.
	var reached: Array = []
	for pair in [["crystal-badlands", "116"], ["frostspire", "130"]]:
		if WorldJobs.jobs(pair[0], p, pair[1]).filter(func(j): return j.kind == "story" and j.id == pair[1]).size() == 1:
			reached.append(pair[0])
	var pd := p.duplicate(true)
	pd.aftershock_done = []
	for i in range(2, 160):
		pd.aftershock_done.append("%02d" % i)
	for pair in [["storm", "73"], ["veridan", "78"], ["riverdale", "83"], ["swamps", "84"], ["goldenreach", "104"]]:
		if WorldJobs.jobs(pair[0], pd, "").filter(func(j): return j.kind == "side" and j.id == "A" + pair[1]).size() == 1:
			reached.append(pair[0])
	ok(reached.size() == 7, "the story reaches the seven lands it never visited, on the main story or the side board (%s)" % [reached])
	# 3 · the land's map
	var acts := RegionMap.activities("neon-city", Data.map("neon-city"))
	var side := acts.filter(func(a): return a.act == "side" and a.arg == "V01")
	ok(side.size() == 1 and String(side[0].action) == "side_one", "Neon City's map shows the job as a SIDE MISSION node that launches it")
	ok(RegionMap.ACT_KINDS.has("side"), "the map knows the kind")
	# 4 · the giver in the land
	var v: Control = ArrivalView.new()
	v.dest = "NXC"
	v.region_id = "neon-city"
	v.spawn_poi = "neon-dealer"
	add_child(v)
	await _frames(20)
	var g: Array = v.givers.filter(func(x): return String(x.job.id) == "V01")
	ok(g.size() == 1, "the giver stands in Neon City (%d givers)" % v.givers.size())
	if g.size() == 1:
		var n: Node3D = g[0].node
		ok(n.is_in_group("nav_markers") or n.has_meta("nav_label"), "with a marker over them (%s)" % String(n.get_meta("nav_label", "")))
		ok(n.get_node_or_null("JobBeam") != null, "and a column of light")
		ok(n.get("rig") != null, "a person, in their look")
		var called := []
		v.job_called.connect(func(k, id): called.append([k, id]))
		v.operator.position = n.position + Vector3(1.2, 0, 0)
		await _frames(3)
		ok(String(v._job_prompt).begins_with("TALK"), "walking up offers TALK (%s)" % v._job_prompt)
		v.controls._enter = true
		await get_tree().create_timer(0.8).timeout
		ok(called.size() == 1 and called[0][1] == "V01", "taking it starts the job, after the fade (%s)" % [called])
		ok(v._job_fade != null and v._job_fade.color.a > 0.9, "the screen went to black first")
		# GTA's circle: stand in it a moment and the job begins, no key
		ok(n.get_node_or_null("JobCircle") != null, "a circle on the ground round the giver")
		ok(String(n.get_meta("nav_letter", "")) == "F", "the GPS shows the contact's letter (%s)" % String(n.get_meta("nav_letter", "")))
		v.refresh_mark()
		await _frames(3)
		var g2: Array = v.givers.filter(func(x): return String(x.job.id) == "V01")
		var n2: Node3D = g2[0].node if g2.size() == 1 else n
		called.clear()
		v.operator.position = n2.position + Vector3(0.6, 0, 0)
		await get_tree().create_timer(1.2).timeout
		ok(called.is_empty(), "back from a job in the circle: nothing starts until you step out (%s)" % [called])
		v.operator.position = n2.position + Vector3(8.0, 0, 0)
		await _frames(4)
		var p_in := n2.position + Vector3(0.9, 0, 0.5)
		v.operator.position = p_in
		await get_tree().create_timer(0.3).timeout
		v.operator.position = p_in
		ok(called.is_empty(), "running through it does nothing")
		await get_tree().create_timer(1.0).timeout
		ok(called.size() == 1 and called[0][1] == "V01", "standing in it starts the job (%s)" % [called])
	v.queue_free()
	Gear.profile_save(saved)
	print("world jobs: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
