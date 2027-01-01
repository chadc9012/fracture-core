extends Node
## Flair (gear/flair.gd; owner Jan 1 "Start your suggested order"): the jumpship — the Horizon Dropship to start, any
## aircraft you own once bought — and the personal ride; the character menu's INVENTORY → FLAIR shows both and a tap moves
## to the next; the launch card's travel flies your ship and says you're aboard.
##   godot --headless --path godot-world-fracture res://tests/gear/flair.tscn
const Flair := preload("res://scripts/gear/flair.gd")
const Air := preload("res://scripts/airport/airport.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const LaunchCard := preload("res://scripts/front/launch_card.gd")
var fails := 0

func ok(c: bool, w: String) -> void:
	print(("ok   " if c else "FAIL ") + w)
	if not c:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	var p := {}
	ok(Flair.ship(p) == "horizon-dropship" and ResourceLoader.exists(Flair.ship_model("horizon-dropship")), "everyone starts with the Horizon Dropship, and it has its model")
	ok(Flair.set_ship(p, "riftwing").begins_with("Buy"), "an aircraft you don't own can't be your ship")
	Air.air(p).aircraft["NXA"] = ["riftwing", "leviathan"]
	var sh := Flair.ships(p)
	ok(sh.has("riftwing"), "a Riftwing bought at a hangar is yours to fly (%s)" % [sh])
	ok(not sh.has("leviathan") or ResourceLoader.exists(Flair.ship_model("leviathan")), "only ships with a model")
	ok(Flair.set_ship(p, "riftwing").ends_with("jumpship") and Flair.ship(p) == "riftwing", "set it")
	ok(Flair.next_of(sh, "riftwing") == sh[(sh.find("riftwing") + 1) % sh.size()], "a tap moves to the next")
	ok(Flair.rides(p).size() >= 1 and Flair.ride(p) != "", "a personal ride from your cars (%s)" % Flair.ride_name(Flair.ride(p)))
	# the menu
	var saved := Gear.profile_load()
	var prof := saved.duplicate(true)
	prof.erase("ship")
	Gear.profile_save(prof)
	await _frames(1)
	var cm = load("res://scripts/front/character_menu.gd").new()
	add_child(cm)
	await _frames(2)
	cm.show_tab("INVENTORY")
	await _frames(1)
	var rs: Node = cm.find_child("FlairShip", true, false)
	var rr: Node = cm.find_child("FlairRide", true, false)
	ok(rs != null and (rs as Button).text.contains("Horizon Dropship"), "INVENTORY → FLAIR: JUMPSHIP (%s)" % ((rs as Button).text if rs else "-"))
	ok(rr != null and (rr as Button).text.begins_with("PERSONAL RIDE"), "and PERSONAL RIDE (%s)" % ((rr as Button).text if rr else "-"))
	var before := Flair.ride(Gear.profile_load())
	if rr:
		(rr as Button).pressed.emit()
		await _frames(1)
	var after := Flair.ride(Gear.profile_load())
	ok(Flair.rides(Gear.profile_load()).size() < 2 or after != before, "a tap on it picks the next car, saved (%s → %s)" % [before, after])
	cm.queue_free()
	# the launch card's travel: your ship flies it
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	var went := []
	var card: Control = LaunchCard.open(host, { "name": "Small Hours", "desc": "A job." }, { "land": "Neon City", "ship": "horizon-dropship" }, func(): went.append(1))
	await _frames(2)
	card.launch()
	await _frames(3)
	ok(card.ship != null and card.find_child("ShipPass", true, false) != null, "the travel flies your jumpship")
	var aboard: Label = card.find_child("Aboard", true, false)
	ok(aboard != null and aboard.text == "ABOARD THE HORIZON DROPSHIP", "ABOARD THE HORIZON DROPSHIP (%s)" % (aboard.text if aboard else "-"))
	var z0: float = card.ship.position.z
	await get_tree().create_timer(0.8).timeout
	ok(card.ship.position.z < z0 - 3.0, "and it goes by (%.1f → %.1f)" % [z0, card.ship.position.z])
	await get_tree().create_timer(1.4).timeout
	ok(went.size() == 1, "then the mission")
	Gear.profile_save(saved)
	print("flair: %d failed" % fails)
	get_tree().quit(1 if fails else 0)
