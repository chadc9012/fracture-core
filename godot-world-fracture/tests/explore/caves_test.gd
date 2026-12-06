extends SceneTree
## Exploration (owner's list, Dec 5: "caves, underground tunnels, underwater caves … when you thought you seen it all
## your really just getting started"; explore/caves.gd, cave_build.gd):
## the rules — a new profile gets into every first chamber and no further; keys chain the sites (each key opens a seal in
## another place, and every key can be reached); level and story seals; each secret pays once; reading every tablet opens
## the Undervault; a player who keeps going can take every secret in the world.
## the places — each site builds (tunnel, caves, the flooded grotto, the Undervault) as long as its chambers, its seals
## shut on a new profile and open on a full one, every secret a spot that answers, and the drain on both avenues.
##   godot --path godot-world-fracture --script res://tests/explore/caves_test.gd   (needs a display: xvfb-run)
## Prints "caves: N failed".

const Caves := preload("res://scripts/explore/caves.gd")
const InteriorView := preload("res://scripts/city/interior_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# --- the rules
	var p := { "nex": 0, "xp": 0 }
	for id in Caves.SITES:
		if id == "undervault":
			ok(not Caves.is_open(p, id, 0), "a new operator can't get into the Undervault")
			continue
		ok(Caves.is_open(p, id, 0), "%s: the first chamber is open to anyone" % id)
		for ci in range(1, (Caves.SITES[id].chambers as Array).size()):
			ok(not Caves.is_open(p, id, ci), "%s: chamber %d is sealed at first (%s)" % [id, ci, Caves.why_sealed(p, id, ci)])
	# every key is found somewhere, and opens somewhere else
	var keys := {}
	for id in Caves.SITES:
		for c in Caves.SITES[id].chambers:
			if (c.gate as Dictionary).has("key"):
				keys[String(c.gate.key)] = id
	for k in keys:
		var at := Caves.key_site(k)
		ok(at != "" and at != keys[k], "the %s is found in %s and opens a seal in %s" % [k, at, keys[k]])
	# a cache pays once
	var r := Caves.take(p, "underline", "ul-cache")
	ok(bool(r.ok) and int(p.nex) == 400, "the Underline's cache pays: " + String(r.line))
	ok(not bool(Caves.take(p, "underline", "ul-cache").ok) and int(p.nex) == 400, "searched once, it's empty")
	ok(not bool(Caves.take(p, "underline", "ul-relic").ok), "a secret behind a seal can't be taken")
	# the valve wheel opens Sunscar's pumping station
	Caves.take(p, "underline", "ul-key")
	ok(Caves.is_open(p, "sunscar", 1), "the valve wheel from under Nexus opens Sunscar's pumping station")
	# keep going: take whatever is open until nothing more opens — a player who levels and plays the story gets all of it
	p.xp = preload("res://scripts/progress/progression.gd").total_for_level(30)
	var sd: Array = []
	for k in 30:
		sd.append("%02d" % (k + 1))
	p["aftershock_done"] = sd
	var lore_before_vault := -1
	for pass_n in 12:
		for id in Caves.SITES:
			for c in Caves.SITES[id].chambers:
				for sc in c.secrets:
					Caves.take(p, id, String(sc.id))
		if lore_before_vault < 0 and Caves.is_open(p, "undervault", 0):
			lore_before_vault = Caves.lore_read(p)
	var all := 0
	for id in Caves.SITES:
		for c in Caves.SITES[id].chambers:
			all += (c.secrets as Array).size()
	ok(Caves.taken(p).size() == all, "kept going, everything under the world is found (%d of %d)" % [Caves.taken(p).size(), all])
	ok(lore_before_vault == Caves.all_lore().size(), "the Undervault opened only once every tablet was read (%d)" % lore_before_vault)
	# --- the places
	for site in ["underline", "neon-sewers", "sunscar", "rimedeep", "drowned-grotto", "undervault"]:
		for full in [false, true]:
			var prof := Gear.profile_load()
			prof.erase("caves_taken")
			prof.erase("caves_found")
			prof["cave_keys"] = [] if not full else keys.keys()
			prof.xp = 0 if not full else p.xp
			prof["aftershock_done"] = [] if not full else sd
			if site == "undervault" and full:
				prof["caves_taken"] = Caves.all_lore()
			Gear.profile_save(prof)
			if site == "undervault" and not full:
				continue
			var v = InteriorView.new()
			v.kind = "cave"
			v.style = site
			root.add_child(v)
			for i in 3:
				await process_frame
			var n: int = (Caves.SITES[site].chambers as Array).size()
			var tag := "%s (%s)" % [site, "full" if full else "new"]
			ok(v.room.size.y >= n * 40.0, "%s: %d chambers deep (%.0f m)" % [tag, n, v.room.size.y])
			var seals := 0
			var secrets := 0
			for s in v.spots:
				if String(s.id).begins_with("seal:"):
					seals += 1
				if String(s.id).begins_with("sec:"):
					secrets += 1
			ok(seals == (0 if full else n - 1) or site == "undervault", "%s: %d seals shut" % [tag, seals])
			var want := 0
			for c in Caves.SITES[site].chambers:
				want += (c.secrets as Array).size()
			ok(secrets == want, "%s: every secret has its spot (%d)" % [tag, secrets])
			ok(Gear.profile_load().get("caves_found", []).has(site), "%s: going in finds it" % tag)
			if full:
				var before := int(v.profile.get("nex", 0))
				for s in v.spots.duplicate():
					if String(s.id).begins_with("sec:"):
						v.use(String(s.id))
				ok(int(v.profile.get("nex", 0)) > before, "%s: searching pays (%d → %d Nex)" % [tag, before, int(v.profile.get("nex", 0))])
			v.queue_free()
			await process_frame
	# the drain on both avenues (read from the source: the street needs the game's autoloads)
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	ok(src.contains('"id": "drain", "label": "STORM DRAIN · THE UNDERLINE"') and src.contains('"id": "drain", "label": "STORM DRAIN · THE NEON UNDERCITY"'), "a storm drain on both avenues")
	print("caves: %d failed" % failed)
	quit(1 if failed else 0)
