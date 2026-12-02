extends SceneTree
## The Tower's vendors (progress/vendors.gd), headless and pure: a payment's source moves its vendor's reputation, ranks
## leave packages that pay a Legendary engram and Nex, the day's stock is the same all day and differs by vendor and day,
## the last piece asks for a rank, buying pays and lands the piece (the Postmaster when the slot's full), once a day;
## the Postmaster hands over what fits.
##   godot --headless --path godot-world-fracture --script res://tests/progress/vendors_test.gd
const Vendors := preload("res://scripts/progress/vendors.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Progression := preload("res://scripts/progress/progression.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var p := { "nex": 0, "xp": 0 }
	ok(Vendors.rank_name(p, "vanguard") == "GUARDIAN I", "everyone starts at GUARDIAN I")
	Vendors.reputation(p, "strike")
	ok(Vendors.rep(p, "vanguard") == 120 and Vendors.rep(p, "crucible") == 0, "a strike moves the Vanguard, not the Crucible")
	var lines: Array = []
	for i in 4:
		lines.append_array(Vendors.reputation(p, "strike"))
	ok(Vendors.rank(p, "vanguard") == 1 and Vendors.packages(p, "vanguard") == 1, "500 points: GUARDIAN II and a package")
	ok(lines.size() == 1 and String(lines[0]).contains("GUARDIAN II"), "and a line says so: %s" % str(lines))
	var res := Progression.grant(p, "killbox_win", 100, 50)
	ok(Vendors.rep(p, "crucible") >= 120, "progression.gd grant moves the vendor of its source (%d)" % Vendors.rep(p, "crucible"))
	var g := Gear.fresh()
	var nex0 := int(p.nex)
	var col := Vendors.collect(p, g, "vanguard", 120.0, 7)
	ok(int(col.n) == 1 and int(p.nex) == nex0 + Vendors.PACKAGE_NEX and (col.engrams as Array).size() == 1, "COLLECT: a Legendary engram and %d Nex" % Vendors.PACKAGE_NEX)
	ok(Vendors.packages(p, "vanguard") == 0, "the package is gone")
	var day := 20000 * 86400 + 3600
	var a := Vendors.stock("vanguard", 120.0, day)
	var b := Vendors.stock("vanguard", 120.0, day + 7200)
	var c := Vendors.stock("crucible", 120.0, day)
	var d := Vendors.stock("vanguard", 120.0, day + 86400)
	ok(a.size() == Vendors.STOCK, "three pieces a day")
	ok(str(a.map(func(r): return r.name)) == str(b.map(func(r): return r.name)), "the same all day")
	ok(str(a.map(func(r): return r.name)) != str(c.map(func(r): return r.name)) or str(a.map(func(r): return r.name)) != str(d.map(func(r): return r.name)), "different by vendor or by day")
	ok(int(a[-1].rank) == Vendors.RANK_FOR_LAST and int(a[0].rank) == -1, "the last asks for a rank")
	var q := { "nex": 10000, "xp": 0 }
	var why := Vendors.buy(q, g, "vanguard", a[-1], day)
	ok(why.begins_with("Needs"), "locked behind its rank: %s" % why)
	var items0 := (g.items as Array).size() + (g.get("postmaster", []) as Array).size()
	why = Vendors.buy(q, g, "vanguard", a[0], day)
	ok(why == "" and int(q.nex) == 10000 - int(a[0].price), "BUY pays %d Nex" % int(a[0].price))
	ok((g.items as Array).size() + (g.get("postmaster", []) as Array).size() == items0 + 1, "and the piece lands")
	ok(Vendors.buy(q, g, "vanguard", a[0], day) != "" and Vendors.bought(q, "vanguard", String(a[0].key), day), "once a day")
	ok(not Vendors.bought(q, "vanguard", String(a[0].key), day + 86400), "a new day, a new stock")
	var poor := { "nex": 10 }
	ok(Vendors.buy(poor, g, "vanguard", a[1], day).begins_with("Not enough"), "no Nex, no sale")
	# the Postmaster: fill a slot past the bag, then collect after making room
	var slot := String(a[0].slot)
	for i in Gear.BAG_CAP + 2:
		g.items.append({ "id": "fill-%d" % i, "name": "Filler", "slot": slot, "power": 90, "level": 1 })
	Gear.settle(g)
	var waiting := (g.postmaster as Array).size()
	ok(waiting >= 1, "a full slot sends pieces to the Postmaster (%d)" % waiting)
	ok(Vendors.postmaster_collect(g) == 0, "the Postmaster keeps them while the bag's full")
	for i in 3:
		g.items = (g.items as Array).filter(func(it): return String(it.id) != "fill-%d" % i)
	var n := Vendors.postmaster_collect(g)
	ok(n >= 1 and n <= 3, "room made: the Postmaster hands %d over" % n)
	print("vendors: %d failed" % failed)
	quit(1 if failed else 0)
