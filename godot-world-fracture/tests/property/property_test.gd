extends SceneTree
## property.gd (owner, Dec 5: "Allow buying business, bunkers, Hangers garages"): buying with Nex, income that builds
## while away only while supplied, supplies running out and bought back, the cap, upgrades, raids on unguarded stock,
## hangars through the airports, garage spaces.
## Run: godot --headless --path . --script res://tests/property/property_test.gd
const Property = preload("res://scripts/property/property.gd")

var ok := true

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _init() -> void:
	var p := { "nex": 20000 }
	var t := 1_000_000.0
	var H := 3600.0
	check("too poor for the car wash: " + Property.buy(p, "wash-sudline", t), not Property.owns(p, "wash-sudline") and int(p.nex) == 20000)
	p.nex = 200000
	print("     " + Property.buy(p, "wash-sudline", t))
	check("bought: owned, the price paid", Property.owns(p, "wash-sudline") and int(p.nex) == 174000)
	check("a fresh business: nothing to collect, full supplies", Property.ready(p, "wash-sudline", t) == 0 and Property.supplies(p, "wash-sudline", t) >= 0.99)
	var r3 := Property.ready(p, "wash-sudline", t + 3.0 * H)
	check("three hours away: 3 × 1100 made (%d), supplies half gone" % r3, r3 == 3300 and absf(Property.supplies(p, "wash-sudline", t + 3.0 * H) - 0.5) < 0.01)
	var r12 := Property.ready(p, "wash-sudline", t + 12.0 * H)
	check("twelve hours: it stopped when the supplies ran out at six (%d)" % r12, r12 == 6600 and Property.supplies(p, "wash-sudline", t + 12.0 * H) <= 0.0)
	var before := int(p.nex)
	print("     " + Property.collect(p, "wash-sudline", t + 12.0 * H, 0.99))
	check("collected into Nex", int(p.nex) == before + 6600 and Property.ready(p, "wash-sudline", t + 12.0 * H) == 0)
	check("empty supplies: nothing more builds", Property.ready(p, "wash-sudline", t + 20.0 * H) == 0)
	var rp := Property.resupply_price(p, "wash-sudline", t + 20.0 * H)
	print("     " + Property.resupply(p, "wash-sudline", t + 20.0 * H))
	check("resupplied for the full load (%d)" % rp, rp == 1400 and Property.supplies(p, "wash-sudline", t + 20.0 * H) >= 0.99)
	# upgrades
	print("     " + Property.buy_upgrade(p, "wash-sudline", "equipment", t + 20.0 * H))
	print("     " + Property.buy_upgrade(p, "wash-sudline", "staff", t + 20.0 * H))
	var up := Property.ready(p, "wash-sudline", t + 21.0 * H)
	check("equipment and staff: an hour now makes 1100 × 1.5 × 1.3 (%d)" % up, up == int(1100.0 * 1.5 * 1.3))
	check("staff: the load lasts nine hours, not six", absf(Property.supplies(p, "wash-sudline", t + 21.0 * H) - (1.0 - 1.0 / 9.0)) < 0.01)
	# the cap and a raid
	Property.buy(p, "club-afterglow", t)
	var capd := Property.ready(p, "club-afterglow", t + 30.0 * H)
	check("a business never holds more than its six-hour supply run, under the 10 h cap (%d)" % capd, capd == 6 * 4200)
	var raided_before := int(p.nex)
	var line := Property.collect(p, "club-afterglow", t + 30.0 * H, 0.0)
	print("     " + line)
	check("unguarded and full: a rival crew takes 40%", line.contains("rival crew") and int(p.nex) - raided_before == 25200 - int(25200 * 0.4))
	Property.resupply(p, "club-afterglow", t + 30.0 * H)
	Property.buy_upgrade(p, "club-afterglow", "security", t + 30.0 * H)
	Property.ready(p, "club-afterglow", t + 40.0 * H)
	var safe := Property.collect(p, "club-afterglow", t + 40.0 * H, 0.0)
	check("with security nobody gets the stock: " + safe, not safe.contains("rival crew"))
	# hangars come from the airports
	var hl := Property.buy(p, "hangar-NXC", t)
	print("     " + hl)
	check("a hangar bought here is the airport's hangar", Property.owned_ids(p).has("hangar-NXC") and preload("res://scripts/airport/airport.gd").owns_hangar(p, "NXC"))
	# garages
	p["cars_owned"] = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l"]
	Property.buy(p, "garage-midtown", t)
	var park := Property.parking(p)
	check("ten cars in the Midtown Garage, two on the street", park.size() == 2 and (park[0].cars as Array).size() == 10 and (park[1].cars as Array).size() == 2 and Property.spaces(p) == 10)
	check("every kind is on the market", ["business", "bunker", "hangar", "garage"].all(func(k): return Property.listings().any(func(l): return String(l.kind) == k)))
	# every business and garage stands on its city's avenue; the bunkers have their own places (fort_view.gd, overlook.gd)
	var Infra = load("res://scripts/city/infrastructure.gd")
	for id in Property.CATALOG:
		var kind := String(Property.CATALOG[id].kind)
		if kind in ["business", "garage"]:
			var style := "neon" if String(Property.CATALOG[id].city) == "Neon City" else "nexus"
			check("%s stands on %s's avenue" % [id, style], Infra.plot_door(id, style) != Vector3.INF)
	var doors := []
	var src := FileAccess.get_file_as_string("res://scripts/city/street_slice.gd")
	var rx := RegEx.create_from_string('\\{ "id": "(\\w+)", "label": "[^"]*", "x": (-?[\\d.]+), "z": (-?[\\d.]+),[^}]*?(?:"style": "(\\w+)")? \\}')
	for mt in rx.search_all(src.substr(0, src.find("var _door_spots"))):
		doors.append({ "id": mt.get_string(1), "x": float(mt.get_string(2)), "z": float(mt.get_string(3)), "style": mt.get_string(4) if mt.get_string(4) != "" else "nexus" })
	check("the street's doors read (%d)" % doors.size(), doors.size() >= 20)
	# between the North Gate and the docks (tiles ±3 close the avenue: the gate's canopy and the quay)
	for st in Infra.PLOTS:
		for l in Infra.PLOTS[st]:
			check("%s is on a walkable block (%d)" % [l[0], int(l[1])], absi(int(l[1])) <= 2)
			# and no other building's door (street_slice.gd DOORS: the fire station, the school…) stands in its lot (read
			# from the source: the street script needs the game's autoloads to compile)
			for d in doors:
				if String(d.style) in ["any", st]:
					var lz0 := int(l[1]) * 260.0 + float(l[3])
					var lz1 := int(l[1]) * 260.0 + float(l[4])
					check("%s's lot clear of the %s door" % [l[0], d.id], not (float(d.x) == float(l[2]) and float(d.z) > lz0 - 4.0 and float(d.z) < lz1 + 4.0))
	var placed := {}
	for st in Infra.PLOTS:
		for l in Infra.PLOTS[st]:
			for k in placed:
				if placed[k][0] == st and int(placed[k][1]) == int(l[1]) and float(placed[k][2]) == float(l[2]) and absf(float(placed[k][3]) - float(l[3])) < 1.0:
					check("%s and %s don't share a lot" % [k, l[0]], false)
			placed[String(l[0])] = [st, l[1], l[2], l[3]]
			for lot in Infra.LOTS:
				check("%s clear of the %s lot" % [l[0], lot[0]], not (int(lot[1]) == int(l[1]) and float(lot[2]) == float(l[2]) and float(lot[3]) < float(l[4]) and float(l[3]) < float(lot[4])))
	print("property: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
