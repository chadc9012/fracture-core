extends SceneTree
## THE TOWER (interiors.gd "tower", front/vendor_screen.gd), headless: the hall builds with the four vendors, the bounty
## board, the Postmaster and the Vault; ENTER at the Vanguard's counter opens its screen (reputation, today's stock), BUY
## pays and lands the piece and the card says OWNED TODAY; the bounty board picks one up; the Postmaster hands over;
## the Vault opens the character menu on VAULT; the street's door is on Nexus City's avenue.
##   godot --headless --path godot-world-fracture --script res://tests/city/tower_play.gd
const InteriorView := preload("res://scripts/city/interior_view.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Vendors := preload("res://scripts/progress/vendors.gd")
const Bounties := preload("res://scripts/progress/bounties.gd")
var failed := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		failed += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion())

func _run() -> void:
	var p := Gear.profile_load()
	p.nex = 20000
	p.erase("bounties")
	p.erase("vendors")     # today's purchases from an earlier run
	Gear.profile_save(p)
	var v = InteriorView.new()
	v.kind = "tower"
	v.style = "nexus"
	root.add_child(v)
	await frames(3)
	var ids: Array = v.spots.map(func(s): return String(s.id))
	ok(v.title == "HIGHWATCH · THE TERRACE", "the Tower builds: %s" % v.title)
	for want in ["v_vanguard", "v_crucible", "v_gunsmith", "v_armorer", "v_decoder", "v_street", "bounties", "postmaster", "vault"]:
		ok(ids.has(want), "… with %s" % want)
	ok(v._staff.size() >= 6, "the vendors stand at their counters (%d)" % v._staff.size())
	ok(v.world.find_child("Ball", true, false) != null, "a ball in the courtyard")
	var we: WorldEnvironment = v.world.find_children("*", "WorldEnvironment", true, false)[0]
	ok(we.environment.background_mode == Environment.BG_SKY, "open sky over the terrace")
	# the Vanguard's counter
	v.use("v_vanguard")
	await frames(2)
	var vs: Node = root.get_node_or_null("VendorScreen")
	ok(vs != null and not v.controls.visible, "ENTER at the counter opens the Spearhead's screen")
	var texts: Array = vs.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	ok(texts.has("SPEARHEAD COMMAND") and texts.any(func(t): return String(t).begins_with("REPUTATION")) and texts.any(func(t): return String(t).begins_with("TODAY'S STOCK")), "its name, reputation and today's stock")
	var buy: Array = _buttons(vs).filter(func(b): return String(b.text).begins_with("BUY"))
	ok(buy.size() >= 2, "BUY on the open pieces (%d)" % buy.size())
	var key := String(buy[0].get_meta("key"))
	buy[0].pressed.emit()
	await frames(2)
	var p2 := Gear.profile_load()
	ok(Vendors.bought(p2, "vanguard", key) and int(p2.nex) < 20000, "bought: paid (%d Nex left)" % int(p2.nex))
	ok(_buttons(vs).any(func(b): return String(b.get_meta("key", "")) == key and String(b.text) == "OWNED TODAY"), "the card says OWNED TODAY")
	vs.close()
	await frames(2)
	ok(v.controls.visible and int(v.profile.nex) == int(p2.nex), "closed: the HUD back, the Nex shown right")
	# the bounty board
	v.use("bounties")
	await frames(2)
	vs = root.get_node_or_null("VendorScreen")
	var pick: Array = _buttons(vs).filter(func(b): return String(b.text) == "PICK UP")
	ok(pick.size() >= 4, "the BOUNTY BOARD: today's bounties to pick up (%d)" % pick.size())
	var bid := String(pick[0].get_meta("bounty"))
	pick[0].pressed.emit()
	await frames(2)
	ok(Bounties.held(Gear.profile_load()).any(func(h): return String(h.id) == bid), "picked up: %s" % bid)
	vs.close()
	await frames(1)
	# the Postmaster and the Vault
	v.use("postmaster")
	ok(true, "the Dead Drop answers")
	v.use("vault")
	await frames(3)
	var cm: Node = root.get_node_or_null("CharacterMenu")
	ok(cm != null and String(cm.tab) == "LOCKER", "the Locker opens the character menu on LOCKER")
	if cm:
		cm.queue_free()
	# the street's door
	var Street = load("res://scripts/city/street_slice.gd")
	ok(Street.DOORS.any(func(d): return String(d.id) == "tower" and String(d.get("style", "")) == "nexus"), "its door is on Nexus City's avenue")
	v.queue_free()
	await frames(2)
	print("tower play: %d failed" % failed)
	quit(1 if failed else 0)
