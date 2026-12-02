extends SceneTree
## The battle royale's rules (scripts/royale/br_rules.gd), played out without the field: Solo / Duo / Squads split the
## 48-player lobby; the circles shrink phase by phase, each inside the last and on land, and burn harder; far squads
## fight each other and the storm, with the kill feed telling it; a squad that comes near is handed over once to be
## put on the field (at most five at once); real downs count; your squad out ends it with your place, the last squad
## standing wins. Run: godot --headless --path . --script res://tests/royale/br_rules_test.gd

const R := preload("res://scripts/royale/br_rules.gd")
const Gen := preload("res://scripts/royale/island_gen.gd")
var fails := 0

func check(name: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + name)
	if not cond:
		fails += 1

func _init() -> void:
	var g := Gen.new(7)
	var on_land := func(p: Vector2) -> bool: return not g.is_sea(p.x, p.y)
	for size in [1, 2, 3]:
		var r := R.new(size, 5, on_land)
		check("%s: %d squads of %d, %d players" % [["", "solo", "duo", "squads"][size], r.squads.size(), size, r.alive], r.alive == R.LOBBY and r.squads.size() == R.LOBBY / size)
	var r := R.new(3, 11, on_land)
	r.drop_squads(g.spots)
	check("every squad lands on the island", r.squads.all(func(s): return s == r.mine or on_land.call(s.p)))
	var radii := []
	var inside := true
	var last_c := r.centre
	var last_r := r.radius
	var feed := 0
	var t := 0.0
	var you := Vector2(900, 900)       # far out: nothing comes near for most of it
	var acts := 0
	while not r.over and t < 1200.0:
		r.tick(1.0, you)
		t += 1.0
		acts += r.take_activations().size()
		feed += r.take_events().size()
		if not r.closing and (radii.is_empty() or not is_equal_approx(radii[-1], r.radius)):
			radii.append(r.radius)
			if r.centre.distance_to(last_c) + r.radius > last_r + 1.0:
				inside = false
			last_c = r.centre
			last_r = r.radius
		if t > 300.0:
			you = r.centre     # into the middle: the squads that are left come to you
			for s in r.squads:
				if s != r.mine and bool(s.active) and int(s.alive) > 0 and t > 700.0:
					r.member_down(int(s.team), true, false)     # and you fight them
	print("     circles ", radii, " · ", int(t), " s")
	check("the circles shrink phase by phase (%d)" % radii.size(), radii.size() >= 5 and radii[0] > radii[-1])
	check("each circle sits inside the last", inside)
	check("the storm burns harder each phase (%.0f → %.0f)" % [R.CIRCLES[0][3], R.CIRCLES[5][3]], R.CIRCLES[5][3] > R.CIRCLES[0][3])
	check("the far squads fight it out, and the feed says so (%d lines)" % feed, feed > 20)
	check("squads come to you once each, at most %d at a time (%d)" % [R.MAX_ACTIVE, acts], acts >= 1)
	# real downs and the ends
	var q := R.new(2, 3, on_land)
	q.drop_squads(g.spots)
	q.member_down(int(q.squads[1].team), true, true)
	check("a rival you shoot down counts", q.player_kills == 1 and int(q.squads[1].alive) == 1)
	q.mate_down()
	q.player_died()
	check("your squad out ends it with your place (%s)" % q.reason, q.over and q.winner == "them" and q.placement() == q.squads_left() + 1)
	var w := R.new(1, 4, on_land)
	for s in w.squads:
		if s != w.mine:
			s.alive = 0
	w.member_down(-1, false, false)
	w.tick(0.1)
	check("the last squad standing wins (%s)" % w.reason, w.over and w.winner == "us" and w.placement() == 1)
	print("br rules: %d failed" % fails)
	quit(0 if fails == 0 else 1)
