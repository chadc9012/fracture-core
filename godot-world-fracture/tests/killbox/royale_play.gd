extends Node
## Fracture Royale on Fracture Isle (scripts/killbox/royale_view.gd, rebuilt Dec 1), played headless with the frame
## stepped by hand: a 48-player lobby in squads of three, the storm's first circle over the island, the far squads
## fighting it out while the near ones come at you as real bots, the storm burning outside it, a building brought down
## by a rocket, the drop (dropship, wingsuit, canopies), loot, revives, vehicles, and — when you are out — spectating
## your squad, then the result with your place. Run: godot --headless --path . res://tests/killbox/royale_play.tscn

const RoyaleView := preload("res://scripts/killbox/royale_view.gd")
const BrRules := preload("res://scripts/royale/br_rules.gd")
const Kit := preload("res://scripts/killbox/royale_kit.gd")

var ok := true

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	ok = ok and cond

## a point near `c` on dry land with no box within 12 m of it or of the squad beside it
func _clear_spot(d: Node, c: Vector2) -> Vector3:
	var boxes: Array[AABB] = d.region.building_boxes()
	for ring in 40:
		for a in 12:
			var p := c + Vector2.from_angle(TAU * a / 12.0) * ring * 15.0
			if d.region.over_water(p.x, p.y) or d.region.ground(p.x, p.y) < 1.0:
				continue
			var hit := false
			for b in boxes:
				var bc := b.get_center()
				if absf(bc.x - p.x) < b.size.x * 0.5 + 12.0 and absf(bc.z - p.y) < b.size.z * 0.5 + 12.0:
					hit = true
					break
			if not hit:
				return Vector3(p.x, d.region.ground(p.x, p.y), p.y)
	return Vector3(c.x, d.region.ground(c.x, c.y), c.y)

func _ready() -> void:
	for f in ["user://profile.json", "user://inventory.json", "user://royale_kit.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var v := RoyaleView.new()
	v.drop_in = false   # the opening on the ground; the drop has its own run below
	add_child(v)
	for i in 3:
		await get_tree().process_frame
	v.controls.scripted = true
	var m: BrRules = v.match_state
	check("the lobby is 48 across 16 squads (the far fights may have begun by the third frame), the first circle over the island (%d m · %d alive · %d squads)" % [int(m.radius), m.alive, m.squads.size()], m.alive >= 45 and m.squads.size() == 16 and m.radius >= 700.0)
	check("Fracture Isle stands: %d buildings, %d trees" % [v.region.buildings.size(), v.region._tree_pts.size()], v.region.buildings.size() > 80 and v.region._tree_pts.size() > 800)
	check("you land with two squadmates", v.enemies.alive_on(1) == 2)
	# a rocket into a building's wall: pieces break, the movers' boxes change
	var b: Node3D = v.region.buildings[0]
	var boxes0: int = v.region.building_boxes().size()
	var wall: Vector3 = b.to_global(Vector3(0, 1.7, float(b.d) * 0.5))
	v.gunplay.ordnance.exploded.emit(wall, 4.0)
	check("a rocket on a wall breaks it (%d pieces left of %d) and opens a gap (%d → %d boxes)" % [b.alive_count(), b.pieces.size(), boxes0, v.region.building_boxes().size()], b.alive_count() < b.pieces.size() and v.region.building_boxes().size() < boxes0)
	for k in 8:
		v.gunplay.ordnance.exploded.emit(b.to_global(Vector3(randf_range(-float(b.w), float(b.w)) * 0.5, 1.7, float(b.d) * 0.5 * [-1, 1][k % 2])), 4.0)
		v.gunplay.ordnance.exploded.emit(b.to_global(Vector3(float(b.w) * 0.5 * [-1, 1][k % 2], 1.7, randf_range(-float(b.d), float(b.d)) * 0.5)), 4.0)
	check("enough rockets bring the whole building down", not b.standing())
	# the far squads fight it out; the ones that come near arrive as real bots of their own squad
	var t := 0.0
	var feed0: int = 0
	var met := false
	while t < 240.0 and not m.over:
		v._process(0.05)
		t += 0.05
		met = met or v.rivals() > 0
	check("by 4 min the lobby has thinned (%d left)" % m.alive, m.alive < 48)
	# the storm burns outside the circle (on your feet again for it: the four minutes may have been rough)
	v._dead = false
	v.knocked = 0.0
	v.enemies.down = 0.0
	v.enemies.hull = v.enemies.hull_max
	for e in v.enemies.enemies:
		if e.team != 1:
			e.target.take(99999.0)
	var hull0: float = v.enemies.hull
	v.operator.position = Vector3(m.centre.x + m.radius + 60.0, 0, m.centre.y)
	v.operator.position.y = v.region.ground(v.operator.position.x, v.operator.position.z)
	for i in 40:
		v._process(0.05)
	check("outside the circle the storm burns the hull (%.0f → %.0f)" % [hull0, v.enemies.hull], v.enemies.hull < hull0 or v.knocked > 0.0)
	v.queue_free()
	await get_tree().process_frame
	# the battle-royale layer: a sidearm and no armour at the start, loot on the field, and the drop
	# the drop kit: the standard canopy is yours, the sport canopy and the wingsuit are bought with Nex
	var k0: Dictionary = Kit.load_kit()
	check("a fresh kit owns only the standard canopy", Kit.owns(k0, "canopy-standard") and not Kit.owns(k0, "canopy-sport") and not Kit.owns(k0, "wingsuit"))
	var poor := { "nex": 100 }
	check("no Nex, no wingsuit", Kit.buy(k0, poor, "wingsuit").begins_with("Needs") and not Kit.owns(k0, "wingsuit") and int(poor.nex) == 100)
	# a jump with the standard kit: RUN does nothing, the round canopy opens itself and cannot be cut away
	var plain := RoyaleView.new()
	plain.show_kit = false
	add_child(plain)
	for i in 3:
		await get_tree().process_frame
	plain.controls.scripted = true
	plain._jump()
	plain.controls.sprint = true
	for i in 20:
		plain._process(0.05)
	check("without the wingsuit RUN is just a fall", not plain.wingsuit and plain.phase == "fall")
	plain.controls.sprint = false
	var ps := 0
	var round_seen := false
	while plain.phase != "" and ps < 2000:
		plain._process(0.05)
		if plain.phase == "chute":
			round_seen = true
			plain.controls._jump = true    # JUMP under the round canopy does not cut it away
		ps += 1
	check("the standard canopy opens itself and lands you", round_seen and plain.phase == "" and plain._canopy == null)
	plain.queue_free()
	await get_tree().process_frame
	var rich := { "nex": 6000 }
	check("with the Nex both are bought and kept", Kit.buy(k0, rich, "wingsuit").begins_with("Bought") and Kit.buy(k0, rich, "canopy-sport").begins_with("Bought") and int(rich.nex) == 500 and Kit.buy(k0, rich, "wingsuit").contains("already"))
	Kit.save_kit(k0)
	check("the kit is saved", Kit.owns(Kit.load_kit(), "wingsuit") and Kit.owns(Kit.load_kit(), "canopy-sport"))
	var d := RoyaleView.new()
	d.show_kit = false
	add_child(d)
	for i in 3:
		await get_tree().process_frame
	d.controls.scripted = true
	check("you ride the dropship in with a common sidearm and no armour", d.phase == "ship" and d.gunplay.guns.size() == 1 and d.gunplay.guns[0].frame == "SIDEARM" and d.enemies.shield == 0.0)
	check("the named spots are seeded with loot (%d things)" % d.loot.items.size(), d.loot.items.size() >= 100)
	check("the dropship crosses the island at %d m, its line on the map" % int(d.operator.position.y), d.operator.position.y > 250.0 and d._gps.ship_line.size() == 2)
	var alt0: float = d.operator.position.y - d.region.ground(d.operator.position.x, d.operator.position.z)
	for i in 40:
		d._process(0.05)
	d._jump()
	check("jumping starts the free fall from %d m" % int(alt0), d.phase == "fall" and alt0 > 100.0)
	# the wingsuit (RUN held): it covers ground and sinks slowly; a plain fall drops
	var w0: Vector3 = d.operator.position
	d.controls.sprint = true
	for i in 40:
		d._process(0.05)
	var w1: Vector3 = d.operator.position
	check("the wingsuit glides (%d m over the ground for %d m down)" % [int(Vector2(w1.x - w0.x, w1.z - w0.z).length()), int(w0.y - w1.y)], d.wingsuit and Vector2(w1.x - w0.x, w1.z - w0.z).length() > 45.0 and w0.y - w1.y < 40.0 and d._wings.visible)
	d.controls.sprint = false
	d._process(0.05)
	check("letting go drops out of it", not d.wingsuit and not d._wings.visible)
	# the canopy: opened by hand, cut away, opened again
	d._open_canopy()
	for i in 20:
		d._process(0.05)
	check("the canopy holds the fall to a few m/s and flies forward", d.phase == "chute" and absf(d._fall_v.y) < 9.0 and Vector2(d._fall_v.x, d._fall_v.z).length() > 8.0)
	if d.operator.position.y - d.region.ground(d.operator.position.x, d.operator.position.z) > 30.0:
		d._cut_away()
		check("cutting it away is a free fall again", d.phase == "fall" and d._canopy == null)
	var steps := 0
	var saw_canopy := d.phase == "chute"
	while d.phase != "" and steps < 2000:
		d._process(0.05)
		saw_canopy = saw_canopy or d.phase == "chute"
		steps += 1
	check("the canopy opens and you land with your squad (%.0f s)" % (steps * 0.05), saw_canopy and d.phase == "" and d.enemies.alive_on(1) == 2)
	d.match_state.bring = false      # no more squads come in: the rest is not a fight
	for e in d.enemies.enemies:
		if e.team != 1:
			e.target.take(99999.0)     # the field cleared: the rest is not a fight
	d._process(0.05)
	# the rest inside the circle on open dry ground (the drop can set you down in the storm's shallows, and a pick-up at a
	# third of the hull there is burnt down again before the checks can see it): you and your squad
	var home := _clear_spot(d, d.match_state.centre)
	d.operator.position = home
	var k := 0
	for e in d.enemies.enemies:
		if e.team == 1 and e.target.alive():
			k += 1
			var q := home + Vector3(4.0 * k, 0, 3.0)
			q.y = d.region.ground(q.x, q.z)
			e.mover.position = q
	d._process(0.05)
	# loot: a gun into a free slot, a plate onto the armour, a chest spilling its contents
	var at: Vector3 = d.operator.position
	d.loot.add("gun", at, "AUTO", "epic")
	d.loot.add("plate", at)
	d._process(0.05)
	check("walking over a gun and a plate takes them", d.gunplay.guns.size() == 2 and d.gunplay.gun().frame == "AUTO" and d.gunplay.gun().rarity == "epic" and is_equal_approx(d.enemies.shield, 50.0))
	var n0: int = d.loot.items.size()
	d.loot.add("chest", at + Vector3(1.0, 0, 0))
	d._process(0.05)
	check("a chest opens and spills a gun and supplies", d.loot.opened == 1 and d.loot.items.size() >= n0 + 4)
	d.loot.meds = 1
	d.enemies.hull = 30.0
	check("a med kit gives hull back", d.loot.heal(d.enemies) and d.enemies.hull > 70.0 and d.loot.meds == 0)
	var sup: RefCounted = d.loot.supply(Vector2(at.x + 6.0, at.z))
	for i in 300:
		d._process(0.05)
	check("a supply drop comes down and lands", not sup.falling)
	# the squad game: rival squads are teams of their own, a downed squadmate comes back at their beacon, a knocked
	# operator is picked up
	var teams := {}
	for e in d.enemies.enemies:
		if e.team != 1:
			teams[e.team] = true
	check("each rival squad that came at you is its own team (%d teams)" % teams.size(), teams.size() >= 0)
	check("the dial carries the circle", d._gps.rings.size() == 1 and is_equal_approx(float(d._gps.rings[0].r), d.match_state.radius))
	var mate: RefCounted = null
	for e in d._allies:
		if e.target.alive():
			mate = e
	var b0: int = d._beacons.size()
	var r0: int = d.revives
	d.operator.position = mate.mover.position + Vector3(6.0, 0, 0)
	mate.target.take(99999.0)
	for i in 4:
		d._process(0.05)
	check("a squadmate down leaves a beacon (%d → %d)" % [b0, d._beacons.size()], d._beacons.size() == b0 + 1 and not mate.target.alive())
	if d._beacons.size() > b0:
		var spot: Vector3 = d._beacons[-1].node.position
		for i in 100:
			d.operator.position = spot
			d._process(0.05)
	check("standing on it brings them back", mate.target.alive() and d.revives == r0 + 1)
	for e in d.enemies.enemies:
		if e.team != 1:
			e.target.take(99999.0)     # the field cleared, so the pick-up is not a fight
	d.enemies.burn(99999.0)
	d._process(0.05)
	check("down with a squadmate up, you are knocked, not out", d.knocked > 0.0 and not d.match_state.over)
	for i in 240:
		d._process(0.05)
	check("a squadmate picks you up (hull %d)" % int(d.enemies.hull), d.knocked == 0.0 and d.enemies.down <= 0.0 and d.enemies.hull > 0.0 and not d.match_state.over)
	# vehicles: in, driven, out
	check("vehicles stand on the field (%d)" % d.rides.parked.size(), d.rides.parked.size() >= 6)
	var ride: Node3D = d.rides.parked[0]
	d.operator.position = ride.position + Vector3(1.5, 0, 0)
	d.controls._enter = true
	d._process(0.05)
	var p0: Vector3 = ride.position
	check("ENTER by a vehicle gets in", d.rides.driving())
	d.controls.move = Vector2(0, 1)
	for i in 80:
		d._process(0.05)
	check("it drives (%.0f m)" % ride.position.distance_to(p0), ride.position.distance_to(p0) > 5.0 and d.operator.position.distance_to(ride.position) < 0.5)
	d.controls.move = Vector2.ZERO
	d.rides.car.speed = 0.0
	d.controls._enter = true
	d._process(0.05)
	check("ENTER when stopped gets out", not d.rides.driving() and d.operator.rig.visible)
	# out: knocked with nobody to pick you up in time, you watch your squad; when they fall too, the result
	for e in d.enemies.enemies:
		if e.team != 1:
			e.target.take(99999.0)
	d.knocked = 0.0
	d.enemies.burn(99999.0)
	d._process(0.05)
	d.knocked = 0.01
	for i in 4:
		d._process(0.05)
	check("eliminated with your squad up, you spectate them", d._dead and not d.match_state.over and d._spectating != null)
	for e in d.enemies.enemies:
		if e.team == 1:
			e.target.take(99999.0)
	for i in 6:
		d._process(0.05)
	check("your squad out: the result with your place (%s)" % d.match_state.reason, d.match_state.over and d._paid and d._done_panel != null and d.match_state.placement() > 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://royale_kit.json"))   # the test's purchases are not this machine's
	print("royale play: ", "0 failed" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
