extends SceneTree
## Tidewater Park's boardable rides (ride_interiors.gd), headless: each cabin builds, the ticket costs its fare, the ride runs
## (the sky moves, the tower's horizon climbs and drops) and ends by itself.
##   godot --headless --path godot-world-fracture --script res://tests/city/rides_test.gd
## Prints "rides: N failed".

const Rides := preload("res://scripts/city/ride_interiors.gd")
const InteriorView := preload("res://scripts/city/interior_view.gd")
var failed := 0

func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for kind in Rides.RIDES.keys():
		var v = InteriorView.new()
		v.kind = String(kind)
		v.style = "thalassia"
		root.add_child(v)
		for i in 3:
			await process_frame
		ok(v.title == Rides.title_of(kind), "%s: titled" % kind)
		var nex0: int = int(v.profile.get("nex", 0))
		v.profile["nex"] = maxi(nex0, 500)
		var before: int = int(v.profile.nex)
		v.use("ticket")
		ok(int(v.profile.nex) == before - int(Rides.RIDES[kind].fare), "%s: the fare is %d Nex" % [kind, int(Rides.RIDES[kind].fare)])
		ok(float(v.data.get("t", -1.0)) >= 0.0, "%s: the ride starts" % kind)
		ok(int((v.profile.get("daily", {}).get("progress", {}) as Dictionary).get("ride", 0)) >= 1, "%s: the day's ride counter moves" % kind)
		v.use("ticket")
		ok(int(v.profile.nex) == before - int(Rides.RIDES[kind].fare), "%s: no second charge while it runs" % kind)
		# fast-forward the ride through the cabin's own tick
		var peak := 0.0
		for i in 600:
			for f in v.animate:
				f.call(0.05)
			peak = maxf(peak, float(v.data.get("power", 0.0)))
			if float(v.data.get("t", -1.0)) < 0.0:
				break
		ok(peak > 0.9, "%s: the ride reaches full swing (%.2f)" % [kind, peak])
		ok(float(v.data.get("t", -1.0)) < 0.0, "%s: and ends by itself" % kind)
		v.profile["nex"] = nex0
		v.queue_free()
		await process_frame
	print("rides: %d failed" % failed)
	quit(1 if failed > 0 else 0)
