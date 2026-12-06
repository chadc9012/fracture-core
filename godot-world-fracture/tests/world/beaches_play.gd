extends Node
## The beaches (owner, Dec 3: "how do the beaches look" → fix them, "think aruba Miami beach California Jamaica"):
## scripts/world/beaches.gd on a warm land (Azure Isles) and a temperate one with bluffs (Veridan). On each: the sand
## mask is baked; there is sand above the water that rises gently (a beach, not a bank) and a shallow shelf in front of
## it; footsteps on it are sand; no forest stands on the sand; the beach has its towers (and, warm, palms, umbrellas,
## loungers). Run: godot --headless --path . res://tests/world/beaches_play.tscn
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
const Beaches := preload("res://scripts/world/beaches.gd")

var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _ready() -> void:
	for id in ["azure-isles", "veridan"]:
		var v: Control = ArrivalView.new()
		v.dest = "NXC"
		v.region_id = id
		add_child(v)
		for i in 6:
			await get_tree().process_frame
		var r: Node = v.region
		check("%s: the sand mask is baked" % id, r.shore_n > 0 and r.shore_tex != null)
		var water: float = r.water_level()
		var span: float = r.span()
		# the beaches: sand a little above the water with the sea within 30 m down the slope
		var found := 0
		var gentle := 0
		var shelf := 0
		var steps := 0
		for gi in 90:
			for gj in 90:
				var x := -span * 0.5 + (gi + 0.5) * span / 90.0
				var z := -span * 0.5 + (gj + 0.5) * span / 90.0
				if Beaches.sand_at(r, x, z) < 0.8 or r.over_water(x, z):
					continue
				var y: float = r.ground(x, z)
				if y > water + 1.0 or y < water + 0.2:
					continue
				var gx: float = r.ground(x + 2.0, z) - r.ground(x - 2.0, z)
				var gz: float = r.ground(x, z + 2.0) - r.ground(x, z - 2.0)
				var down := Vector2(-gx, -gz)
				if down.length() < 0.001:
					continue
				down = down.normalized()
				found += 1
				# 8 m down toward the water the ground falls under a metre and a half (a beach, not a bank)
				var q := Vector2(x, z) + down * 8.0
				if y - r.ground(q.x, q.y) < 1.5:
					gentle += 1
				# 15 m past the waterline (walked down to it, the berm and the swash slope between), the bed is still
				# shallow (the turquoise shelf)
				var o := Vector2(x, z)
				for step in 30:
					if r.over_water(o.x, o.y):
						break
					o += down * 2.0
				o += down * 15.0
				if r.over_water(o.x, o.y) and r.ground(o.x, o.y) > water - 3.0:
					shelf += 1
				if r.surface(x, z) == "step_sand":
					steps += 1
		print("  %s: %d beach points, %d gentle, %d with a shelf, %d sand steps" % [id, found, gentle, shelf, steps])
		check("%s: there are beaches" % id, found >= 20)
		check("%s: they slope gently into the sea" % id, gentle >= found * 0.8)
		check("%s: a shallow shelf lies off them" % id, shelf >= found * 0.4)
		check("%s: footsteps on the sand are sand" % id, steps == found)
		var on_sand := 0
		for p: Vector2 in r._tree_pts:
			if Beaches.sand_at(r, p.x, p.y) > 0.4:
				on_sand += 1
		check("%s: no forest on the sand" % id, on_sand == 0)
		var t: Dictionary = r.beach_things
		print("  ", t)
		check("%s: lifeguard towers along the water" % id, int(t.get("tower", 0)) >= 2)
		if Beaches.kind(id) == "warm":
			check("%s: palms, umbrellas and loungers" % id, int(t.palm) + int(t.divi) >= 20 and int(t.umbrella) >= 5 and int(t.lounger) >= 10)
		v.queue_free()
		await get_tree().process_frame
	print("beaches play: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
