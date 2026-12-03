extends Node
## Homes you can buy and walk through (owner, Dec 2: "a spa and more condos and penthouses in the casino and also more
## condos in game in nexus and Neon city"): life.gd HOMES lists the towers' units; Skyline Residences (Nexus) and Neon
## Heights (Neon) each show a lobby and three furnished units you can buy and move into; the Grand Casino has the Golden
## Lotus spa (a SPA DAY buff) and its residence floors for sale; the avenue doors lead to the towers.
##   godot --headless --path godot-world-fracture res://tests/city/residences.tscn
const Life := preload("res://scripts/progress/life.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const Street := preload("res://scripts/city/street_slice.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func _ready() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	# the homes
	for t in ["skyline", "heights", "casino"]:
		var hs := Life.homes_in(t)
		ok(hs.size() == 3, "%s tower: %d homes (%s)" % [t, hs.size(), ", ".join(PackedStringArray(hs.map(func(h): return String(h.name))))])
	ok(Life.homes_in("skyline").all(func(h): return int(h.cost) > 0 and String(h.place).begins_with("Nexus City")), "Skyline Residences is in Nexus City and every unit has a price")
	ok(Life.homes_in("heights").all(func(h): return String(h.place).begins_with("Neon City")), "Neon Heights is in Neon City")
	# the avenue doors
	var doors: Array = Street.DOORS.filter(func(d): return String(d.id) == "condos")
	ok(doors.size() == 2 and doors.any(func(d): return String(d.style) == "nexus") and doors.any(func(d): return String(d.style) == "neon"), "a condo tower door on each avenue")
	# walking through and buying: Skyline Residences, then Neon Heights
	for t in ["skyline", "heights"]:
		var v = load("res://scripts/city/condo_view.gd").new()
		v.tower = t
		v.persist = false
		v.profile = { "nex": 60000 }
		add_child(v)
		await _frames(3)
		ok(v._views.size() >= 2 + 3 * 2, "%s: the lobby and three units to walk through (%d views)" % [v.tower_name(), v._views.size()])
		var meshes: int = v.world.find_children("*", "MeshInstance3D", true, false).size()
		ok(meshes > 300, "%s is furnished (%d meshes)" % [v.tower_name(), meshes])
		var hid := String(Life.homes_in(t)[0].id)
		v.show_view(int(v._jump[hid]))
		ok(v.current_home() == hid and v._buy.visible and not v._buy.disabled, "%s: the panel offers %s" % [v.tower_name(), v._buy.text])
		v._buy_pressed()
		ok(Life.home_now(v.profile) == hid and int(v.profile.nex) == 60000 - int(Life.home(hid).cost) and v._buy.text == "YOUR HOME", "%s: bought and moved in (%d Nex left)" % [v.tower_name(), int(v.profile.nex)])
		var ph := String(Life.homes_in(t)[2].id)
		v.show_view(int(v._jump[ph]))
		ok(v._buy.disabled, "%s: the penthouse is out of reach on what's left (%s)" % [v.tower_name(), v._buy.text])
		v.queue_free()
		await _frames(2)
	# the casino: the spa and the residence floors
	var c = load("res://scripts/city/casino_interior.gd").new()
	c.persist = false
	c.profile = { "nex": 100000 }
	add_child(c)
	await _frames(3)
	var spa := -1
	var res := -1
	for i in c._views.size():
		var vw: Array = c._views[i]
		if vw.size() > 3 and String(vw[3]) == "spa" and spa < 0:
			spa = i
		if vw.size() > 3 and String(vw[3]) == "casino-condo" and res < 0:
			res = i
	ok(spa >= 0, "the Golden Lotus spa is a level of the casino")
	ok(res >= 0, "and so are the residence floors")
	c.show_view(spa)
	await get_tree().process_frame
	ok(c._sale.visible and c._sale_btn.text.begins_with("SPA DAY"), "at the spa: %s" % c._sale_btn.text)
	c._sale_pressed()
	var buffs := Merchants.active(c.profile, int(Time.get_unix_time_from_system()))
	ok(int(c.profile.nex) == 100000 - c.SPA_COST and float(buffs.max_hp) >= 25.0 and float(buffs.run) > 1.0, "a spa day: %d Nex, and you're %s" % [c.SPA_COST, str(buffs.labels)])
	c.show_view(res)
	await get_tree().process_frame
	ok(c._sale_btn.text.begins_with("BUY & MOVE IN"), "residence 41-A for sale: %s" % c._sale_btn.text)
	c._sale_pressed()
	ok(Life.home_now(c.profile) == "casino-condo", "bought residence 41-A and moved in")
	c.queue_free()
	await _frames(2)
	print("residences: %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
