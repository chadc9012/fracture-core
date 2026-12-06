extends Node
## Thalassia's districts, airlocks and sub-dock (owner's notes Dec 6 15:27; world/thalassia_habitat.gd):
## seven districts, each located from the nearest place, the Abyss outside the dome; the airlock flips the district and the
## water; the Sub-Dock offers the dive and ENTER asks for the Verdant Forest.
##   godot --path godot-world-fracture res://tests/world/thalassia_habitat_play.tscn   (xvfb-run)
const Arrival := preload("res://scripts/airport/arrival_view.gd")
var ok := true

func _check(name: String, cond: bool) -> void:
	ok = ok and cond
	print(("ok   " if cond else "FAIL ") + name)

func _ready() -> void:
	var v := Arrival.new()
	v.region_id = "thalassia"
	add_child(v)
	for i in 8:
		await get_tree().process_frame
	var h = v.habitat
	_check("the habitat layer is up", h != null)
	var m = h.manager
	_check("seven districts", m.districts.size() == 7)
	var ids := {}
	for k in m.sites:
		if not (m.sites[k] as Array).is_empty():
			ids[k] = true
	_check("six dome districts have places (%d)" % ids.size(), ids.size() == 6)
	var o: Vector2 = v.region.origin()
	var port := Vector2(1428.2, -115.8) - o
	var res := Vector2(1474.2, -181.8) - o
	_check("the port is Abyssal Harbor", m.locate(port) == "abyssal_harbor")
	_check("the labs are Deepwater Research", m.locate(res) == "deepwater_research")
	_check("outside the dome is The Abyss", m.locate(m.dome_c + Vector2(m.dome_r + 30.0, 0.0)) == "the_abyss")
	var seen := []
	m.district_changed.connect(func(id: String, p: bool, d: float): seen.append([id, p, d]))
	# the harbour airlock: standing in it flips to Abyssal Harbor, open water
	var t = h.tunnels[0]
	v.operator.position = t.position
	h._process(0.02)
	_check("the harbour airlock enters Abyssal Harbor", m.current_district_id == "abyssal_harbor")
	_check("and says it is open water (not pressurised)", not seen.is_empty() and seen[-1][1] == false)
	var t2 = h.tunnels[1]
	v.operator.position = t2.position
	h._process(0.02)
	_check("the plaza-side airlock returns to Thalassia Central, pressurised", m.current_district_id == "thalassia_central" and seen[-1][1] == true)
	# the dock and the dive
	var asked := []
	h.transit.connect(func(map: String): asked.append(map))
	h.dock.trigger_transit(v.operator)
	_check("the dock asks for the Verdant Forest", asked == ["verdant-forest"])
	_check("the district colours are the owner's code (amber harbour, cyan centre)", m.accent("abyssal_harbor").r > 0.9 and m.accent("thalassia_central").b > 0.9)
	print("thalassia habitat: %s" % ("0 failed" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)
