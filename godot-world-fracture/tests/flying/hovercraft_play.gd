extends Node
## The hovercraft in Skyways (skyways_view.gd CRAFT "skirmisher-hovercraft", handling HOVERCRAFT), headless with the
## frame stepped by hand: its model loads, it starts on its cushion over the water at the seaport, it runs out across
## the harbour, then turned for the nearest shore it goes straight up the beach and on over the land on its cushion —
## where a boat stops aground — and it will not let you out over deep water.
## Run: godot --headless --path . res://tests/flying/hovercraft_play.tscn

const SkywaysView := preload("res://scripts/flying/skyways_view.gd")
const Handling := preload("res://scripts/driving/vehicle_handling.gd")

var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _ready() -> void:
	var v := SkywaysView.new()
	v.craft_id = "skirmisher-hovercraft"
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	var meshes := v.hull.find_children("*", "MeshInstance3D", true, false).size() if v.hull else 0
	var water: float = v.region.water_level()
	check("model loaded (%d meshes), on its cushion over the water at the seaport (%.2f m)" % [meshes, v.hull.position.y - water], meshes > 0 and absf(v.hull.position.y - water - Handling.HOVER_RIDE) < 0.5)
	check("over deep water it won't let you out", not bool(Handling.can_exit(v.profile, v.state, true).ok))
	v.controls.scripted = true
	v.controls.move = Vector2(0.0, 1.0)
	var start: Vector3 = v.hull.position
	for i in 100:   # 5 s out
		v._process(0.05)
	check("under way across the harbour (%.0f m, %.0f m/s)" % [Vector2(v.hull.position.x - start.x, v.hull.position.z - start.z).length(), v.state.speed], v.state.speed > 15.0)
	# the nearest shore: turn the nose (and its course) at it and open the throttle
	var p: Vector3 = v.hull.position
	# a beach, not a quay: the first land on a line from the hull whose next 30 m inland climbs no steeper than the
	# cushion takes (Handling.HOVER_MAX_SLOPE, in 3 m steps) and stays land
	var best := Vector3.ZERO
	var best_d := INF
	var half: float = v.airspace_half() - 10.0
	for k in 72:
		var a := TAU * k / 72.0
		var dir := Vector3(cos(a), 0, sin(a))
		for r in range(10, 460, 5):
			var q := p + dir * r
			if absf(q.x) > half or absf(q.z) > half:
				break
			if v.region.over_water(q.x, q.z):
				continue
			var ok := true
			var prev: float = maxf(water, v.region.ground(q.x, q.z))
			for e in range(1, 11):
				var w: Vector3 = q + dir * (3.0 * e)
				var g: float = v.region.ground(w.x, w.z)
				if v.region.over_water(w.x, w.z) or (g - prev) / 3.0 > Handling.HOVER_MAX_SLOPE * 0.8 or absf(w.x) > half or absf(w.z) > half:
					ok = false
					break
				prev = g
			if ok and r < best_d:
				best = q + dir * 25.0
				best_d = r
			break
	check("a beach within reach (%.0f m)" % best_d, best_d < INF)
	var to := best - p
	v.state.speed = 0.0
	v.state.yaw = atan2(-to.x, -to.z)
	v.state.course = v.state.yaw
	var landed := 0
	var ride_err := 0.0
	for i in 400:   # up to 20 s
		v._process(0.05)
		var h: Vector3 = v.hull.position
		if not v.region.over_water(h.x, h.z):
			landed += 1
			if landed > 20:
				ride_err = maxf(ride_err, absf(h.y - (v.region.ground(h.x, h.z) + Handling.HOVER_RIDE)))
		if landed > 60:
			break
		if OS.get_environment("DEBUG") != "" and i % 10 == 0:
			print("  ", i, " ", h, " water ", v.region.over_water(h.x, h.z), " ground ", v.region.ground(h.x, h.z), " spd ", v.state.speed, " half ", v.airspace_half())
	var inland: Vector3 = v.hull.position
	check("up the beach and on over the land (%d frames ashore, %.1f m above the sea), never aground" % [landed, inland.y - water], landed > 40 and not v.state.blocked and not v.region.over_water(inland.x, inland.z))
	check("rides its cushion over the ground (worst %.2f m off)" % ride_err, ride_err < 1.5)
	print("hovercraft: %d failed" % fails)
	get_tree().quit(0 if fails == 0 else 1)
