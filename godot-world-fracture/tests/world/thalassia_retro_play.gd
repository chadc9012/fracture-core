extends Node
## Thalassia, retro-future (owner's list Dec 5: "the underwater city like Futurama with flying cars"; thalassia_retro.gd):
## on foot in the dome — the fin-and-bubble towers stand under the glass, the Loop's four stations stand apart on the
## street, ENTER at one rides you up, round the tube (above the street) and down at the next; the saucer kiosks are up;
## the flying cars still fly; every name is our own (none of the show's).
##   godot --path godot-world-fracture res://tests/world/thalassia_retro_play.tscn   (xvfb-run)
const Arrival := preload("res://scripts/airport/arrival_view.gd")
const Retro := preload("res://scripts/thalassia_retro.gd")
var ok := true

func _check(name: String, cond: bool) -> void:
	ok = ok and cond
	print(("ok   " if cond else "FAIL ") + name)

func _ready() -> void:
	var v := Arrival.new()
	v.region_id = "thalassia"
	add_child(v)
	for i in 6:
		await get_tree().process_frame
	# the counts the build kept
	var st: Array = Retro.stations
	_check("the Loop has four stations (%d)" % st.size(), st.size() == 4)
	var apart := true
	for i in st.size():
		for j in range(i + 1, st.size()):
			apart = apart and (st[i].at as Vector3).distance_to(st[j].at) > 25.0
	_check("its stations stand well apart round the city", apart)
	# the towers and kiosks: count what was built by their materials' names in the region's world
	var towers := 0
	var labels: Array = []
	for n in v.region.world().find_children("*", "Label3D", true, false):
		labels.append(String((n as Label3D).text))
	for nm in Retro.TOWER_SIGNS:
		if labels.has(nm):
			towers += 1
	_check("retro towers with their neon names stand in the dome (%d)" % towers, towers >= 5)
	var kiosks := 0
	for k in Retro.KIOSKS:
		if labels.has(String(k[0])):
			kiosks += 1
	_check("saucer kiosks on the plaza ring (%d)" % kiosks, kiosks >= 4)
	var banned := ["PLANET EXPRESS", "SLURM", "MOMCORP", "MOM'S", "NIXON", "BENDER", "FRY", "LEELA", "ZOIDBERG", "FUTURAMA", "NEW NEW YORK", "HEAD MUSEUM"]
	var clean := true
	for l in labels:
		for b in banned:
			if String(l).to_upper().contains(b):
				clean = false
	_check("no name from the show anywhere in the dome", clean)
	_check("the flying cars still fly over the streets", v.region.world().find_children("*", "Node3D", true, false).any(func(n): return n.get_script() == preload("res://scripts/vfx/orbit_cars.gd")))
	# ride from station 0
	var a: Vector3 = st[0].at
	for k in 6:
		v.operator.position = a
		v.operator.velocity = Vector3.ZERO
		await get_tree().process_frame
	_check("at a station it offers the ride to the next", v._tube_prompt.contains(String(st[1].name)))
	v.ride_tube(0)
	var top := -INF
	for k in 14:
		v._step_tube(0.5)
		top = maxf(top, v.operator.position.y)
	_check("the ride goes up into the tube (%.1f m over the street)" % (top - a.y), top - a.y > 8.0)
	_check("and lets you off at %s" % String(st[1].name), v.tube_ride.is_empty() and Vector2(v.operator.position.x - (st[1].at as Vector3).x, v.operator.position.z - (st[1].at as Vector3).z).length() < 1.0)
	print("thalassia retro: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
