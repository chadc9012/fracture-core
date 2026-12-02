extends Node
## (Their tops are worn — a corner broken away, rubble heaped in a corner: the run takes the middle line, as a player would.)
## The traversal courses (owner, Dec 1: "climbing mantle jumping to get around … falls and hidden paths that lead to extra
## loot or dead-end, no direct route to the dungeon bosses"). Every dungeon's course is crossed by the real mover —
## operator_player.gd's own step(), with only the stick, sprint and jump a player has: walk back for a run-up, run or
## sprint at the gap, jump at the edge, jump at a ledge's face to mantle it. Every main step is checked to land, every
## hidden side path is walked out to its end and back, the caches pay, a dead end says so, a fall puts you back on the
## last checkpoint, and the far gate clears the stage — the only way on to the boss.
const View := preload("res://scripts/dungeon/dungeon_view.gd")
const DT := 1.0 / 60.0
var v: Control
var ok := true
var o: Node3D

func _check(name: String, cond: bool, detail := "") -> void:
	ok = ok and cond
	print(name, ": ", cond, ("  " + detail) if detail != "" else "")

func _tick(move: Vector2, jump := false, sprint := false) -> void:
	o.step(DT, move, Vector2.ZERO, jump, sprint)
	v._step_stage(DT)
	await get_tree().process_frame

func _on(q: Dictionary) -> bool:
	var c: Vector3 = q.c
	var h: Vector2 = q.h
	return o.grounded and not o.traversing() and o.position.y > c.y - 0.12 and o.position.y < c.y + 0.4 and absf(o.position.x - c.x) <= h.x + 0.15 and absf(o.position.z - c.z) <= h.y + 0.15

## the stick toward a point on the ground: the camera turned to face it, the stick forward
func _face(at: Vector3) -> void:
	var d := Vector3(at.x - o.position.x, 0, at.z - o.position.z)
	if d.length() > 0.01:
		o.cam_yaw = atan2(-d.x, -d.z)

func _flat_speed() -> float:
	return Vector2(o.velocity.x, o.velocity.z).length()

## walk (not run) to a point on the platform underfoot and stop there
func _walk_to(at: Vector3, limit := 6.0) -> bool:
	var t := 0.0
	while t < limit:
		var dist := Vector2(at.x - o.position.x, at.z - o.position.z).length()
		if dist < 0.25 and _flat_speed() < 0.3:
			return true
		_face(at)
		await _tick(Vector2(0, 0.5 if dist > 0.25 else 0.0))
		t += DT
	return false

## one step of the course, S to T, the way a player would take it
func _cross(S: Dictionary, T: Dictionary) -> String:
	var sc: Vector3 = S.c
	var sh: Vector2 = S.h
	var tc: Vector3 = T.c
	var th: Vector2 = T.h
	var dx := tc.x - sc.x
	var dz := tc.z - sc.z
	var ax := 0 if absf(dx) > absf(dz) else 2
	var sg := signf(dx if ax == 0 else dz)
	var s_al := sh.x if ax == 0 else sh.y
	var t_al := th.x if ax == 0 else th.y
	var s_lat := sh.y if ax == 0 else sh.x
	var t_lat := th.y if ax == 0 else th.x
	var s_c := sc.x if ax == 0 else sc.z
	var t_c := tc.x if ax == 0 else tc.z
	var s_cl := sc.z if ax == 0 else sc.x
	var t_cl := tc.z if ax == 0 else tc.x
	var gap := absf(t_c - s_c) - s_al - t_al
	var rise := tc.y - sc.y
	var edge := s_c + sg * s_al            # S's edge facing T
	# the line across: a lateral line inside both tops
	var lo := maxf(s_cl - s_lat, t_cl - t_lat) + 0.45
	var hi := minf(s_cl + s_lat, t_cl + t_lat) - 0.45
	# the middle line across (the corners may be broken away or heaped with rubble)
	var lat := clampf(t_cl, lo, hi) if lo <= hi else (t_cl if absf(t_cl - s_cl) < s_lat else s_cl)
	# a vault slab's wall runs along this line: keep to the side of it we're on
	if S.has("wall"):
		var w: Vector3 = S.wall
		var thin_lat := (w.z < w.x) if ax == 0 else (w.x < w.z)
		if thin_lat and absf(lat - s_cl) < 0.9:
			var side := signf((o.position.z if ax == 0 else o.position.x) - s_cl)
			lat = s_cl + (side if side != 0.0 else 1.0) * 0.95
	var mk := func(along: float, lateral: float, y: float) -> Vector3:
		return Vector3(along, y, lateral) if ax == 0 else Vector3(lateral, y, along)
	# a run-up: back to the far side of S unless the step is a flush climb or we're already running at it
	var run_on := _flat_speed() > 2.5 and Vector3(o.velocity.x, 0, o.velocity.z).normalized().dot(mk.call(sg, 0.0, 0.0)) > 0.8
	if not (rise > 0.4 and gap < 0.3) and not run_on:
		var back: Vector3 = mk.call(s_c - sg * maxf(s_al - 0.55, 0.0), lat, sc.y)
		if not await _walk_to(back):
			return "could not reach the run-up %s from %s (S %s %s notch %s rubble %d)" % [str(back), str(o.position), str(sc), str(sh), str(S.get("notch", "")), (S.get("rubble", []) as Array).size()]
	var aim: Vector3 = mk.call(t_c + sg * t_al * 0.3, lat, tc.y)
	# a low wall on the way (a vault slab, this step's or the last's) is taken at a sprint, over the top
	var sprint := gap > 1.35 or String(T.get("seg", "")) == "vault" or String(S.get("seg", "")) == "vault"
	var t := 0.0
	var jumped := false
	while t < 8.0:
		if _on(T) and not o.traversing():
			# settle (a landing at speed, a vault's carry) before the next step: pull back toward the middle of the top
			var k := 0
			while k < 90 and _flat_speed() > 0.3:
				var mid := Vector2(tc.x - o.position.x, tc.z - o.position.z).length()
				_face(tc)
				await _tick(Vector2(0, 0.3 if mid > 0.6 else 0.0))
				k += 1
			return "" if _on(T) else "slid off after landing at %s v %s (T %s %s)" % [str(o.position), str(o.velocity), str(tc), str(th)]
		if o.position.y < minf(sc.y, tc.y) - 3.0:
			return "fell (gap %.2f rise %.2f)" % [gap, rise]
		_face(aim)
		var along := o.position.x if ax == 0 else o.position.z
		var jump := false
		if o.grounded and not o.traversing() and not jumped:
			if rise > 0.4 and gap < 0.3:
				jump = absf(edge - along) < 0.6       # at the face: mantle
			elif gap >= 0.3:
				jump = sg * (along + sg * 0.45 - edge) > 0.0 and o.position.y > sc.y - 0.1 and o.position.y < sc.y + 0.4    # at the edge
		if jump:
			jumped = true
		if OS.get_environment("DBG") != "" and int(t * 60) % 15 == 0:
			print("      t %.2f p %s v %s g %s tr %s j %s" % [t, str(o.position), str(o.velocity), o.grounded, o.traverse, jump])
		# over a vault slab's wall at a sprint, then back to a run for a short jump (a sprinting jump overshoots a column top)
		var spr := sprint
		if String(S.get("seg", "")) == "vault" and gap <= 1.35 and String(T.get("seg", "")) != "vault" and sg * (along - s_c) > 0.5:
			spr = false
		await _tick(Vector2(0, 1), jump, spr)
		if o.grounded and jumped and not o.traversing() and absf(o.position.y - sc.y) < 0.05 and t > 0.2:
			jumped = false
		t += DT
	return "timed out (gap %.2f rise %.2f) at %s grounded %s, S %s T %s" % [gap, rise, str(o.position), o.grounded, str(sc), str(tc)]

func _ready() -> void:
	_run()

func _run() -> void:
	var first := true
	var gate_ys := []
	var only := OS.get_environment("ONLY")
	for id in View.ORDER:
		if only != "" and id != only:
			continue
		var d: Dictionary = View.dungeon(id)
		var si := -1
		for i in d.stages.size():
			if String(d.stages[i].kind) == "traverse":
				si = i
		_check("%s has a course before its boss" % d.name, si >= 0 and si + 1 < d.stages.size() and String(d.stages[si + 1].kind) == "boss" and String(d.stages[d.stages.size() - 1].kind) == "boss")
		if si < 0:
			continue
		if v:
			v.queue_free()
			await get_tree().process_frame
		v = View.new()
		v.dungeon_id = id
		v.stage = si
		v.autopilot = true
		v.course_foes = false      # the climb alone here; the fights are checked in _fights()
		add_child(v)
		await get_tree().process_frame
		v.set_process(false)       # the test holds the stick
		o = v.operator
		var sd: Dictionary = v.set_d
		var plats: Array = sd.plats
		var main: Array = sd.main
		var start: Vector3 = plats[main[0]].c
		var end: Vector3 = sd.end
		# the straight line from the start to the gate runs over open fall: no walking it
		var open_m := 0
		for q in 40:
			var pt := start.lerp(end, q / 39.0)
			var under := false
			for pl in plats:
				if absf(pt.x - pl.c.x) <= pl.h.x and absf(pt.z - pl.c.z) <= pl.h.y:
					under = true
			if not under:
				open_m += 1
		_check("  %s: the boss gate is far across the fall, no way round" % d.name, Vector2(end.x - start.x, end.z - start.z).length() > 20.0 and sd.steps >= 20 and open_m >= 6, "%d steps, %d of 40 points over the fall" % [sd.steps, open_m])
		var kinds := {}
		for i in main:
			kinds[String(plats[i].get("seg", "start"))] = true
		_check("  %s: jumps, mantles and drops on the way" % d.name, kinds.has("gap") or kinds.has("pillars"), str(kinds.keys()))
		_check("  %s: two caches and a dead end off the path" % d.name, v.caches.filter(func(c): return c.kind == "loot").size() >= 2 and v.caches.filter(func(c): return c.kind == "dead_end").size() >= 1)
		o.position = start
		o.velocity = Vector3.ZERO
		for k in 10:
			await _tick(Vector2.ZERO)
		if first:
			# walk off the start into the fall: back on the start landing
			first = false
			var off := start + Vector3(0, 0, 8.0)
			var t := 0.0
			while v.falls == 0 and t < 6.0:
				_face(off)
				await _tick(Vector2(0, 1))
				t += DT
				if OS.get_environment("DBG") != "" and int(t * 60) % 30 == 0:
					print("      fall-walk ", o.position, " v ", o.velocity, " g ", o.grounded)
			for k in 10:
				await _tick(Vector2.ZERO)
			_check("  a fall puts you back on the last checkpoint", v.falls >= 1 and Vector2(o.position.x - start.x, o.position.z - start.z).length() < 1.0 and absf(o.position.y - start.y) < 0.2, "%s falls %d kill %.1f" % [str(o.position), v.falls, float(sd.kill_y)])
		var nex0 := int(v.Gear.profile_load().get("nex", 0))
		var bad := 0
		for k in range(1, main.size()):
			var S: Dictionary = plats[main[k - 1]]
			var T: Dictionary = plats[main[k]]
			var why: String = await _cross(S, T)
			if why != "":
				bad += 1
				print("    step %d (%s): %s" % [k, String(T.get("seg", "")), why])
				o.position = T.c
				o.velocity = Vector3.ZERO
				await _tick(Vector2.ZERO)
			# a hidden path off this step: out to its end and back
			for c in v.caches:
				if int(c.from) != main[k]:
					continue
				var chain: Array = [main[k]] + c.chain
				var bway := ""
				for j in range(1, chain.size()):
					bway = await _cross(plats[chain[j - 1]], plats[chain[j]])
					if bway != "":
						bway = "out %d: %s" % [j, bway]
						break
				if bway == "":
					await _walk_to(c.at)
					for q in 80:
						await _tick(Vector2.ZERO)
					var got: bool = c.taken if c.kind == "loot" else bool(c.get("seen", false))
					_check("    %s: the %s at the end of the side path" % [d.name, "cache opens" if c.kind == "loot" else "dead end says so"], got)
					for j in range(chain.size() - 1, 0, -1):
						bway = await _cross(plats[chain[j]], plats[chain[j - 1]])
						if bway != "":
							bway = "back %d: %s" % [j, bway]
							break
				_check("    %s: side path out and back on foot" % d.name, bway == "", bway)
				if bway != "":
					o.position = plats[main[k]].c
					o.velocity = Vector3.ZERO
		_check("  %s: every step of the course crossed on foot" % d.name, bad == 0, "%d of %d missed" % [bad, main.size() - 1])
		await _walk_to(end)
		for k in 10:
			await _tick(Vector2.ZERO)
		_check("  %s: the far gate clears the course" % d.name, v.cleared)
		_check("  %s: the caches paid" % d.name, v.loot_found >= 2 and int(v.Gear.profile_load().get("nex", 0)) > nex0, "%d found" % v.loot_found)
	await _fights()
	print("Dungeon traverse play: ", ok)
	get_tree().quit(0 if ok else 1)

## the course's fights, in the Arcology's course with the view running as in play: the squad on the first checkpoint
## wakes at the start and holds its landing (standing on its top, never walking off), the gate stays shut while its guard
## stands, and opens once the guard is down
func _fights() -> void:
	if v:
		v.queue_free()
		await get_tree().process_frame
	var d: Dictionary = View.dungeon("arcology_vaults")
	var si := 0
	for i in d.stages.size():
		if String(d.stages[i].kind) == "traverse":
			si = i
	v = View.new()
	v.dungeon_id = "arcology_vaults"
	v.stage = si
	v.autopilot = true
	add_child(v)
	await get_tree().process_frame
	o = v.operator
	var ls: Array = v.set_d.landings
	_check("fights: a squad for every landing past the start, the last the gate's guard", v.squads.size() == ls.size() - 1 and v.squads[v.squads.size() - 1].gate)
	o.position = v.set_d.spawn
	o.velocity = Vector3.ZERO
	for k in 240:
		await get_tree().physics_frame
		await get_tree().process_frame
	var sq: Dictionary = v.squads[0]
	_check("fights: the first checkpoint's squad wakes as you stand at the start", sq.woke and (sq.spawned as Array).size() >= 2, "%d" % (sq.spawned as Array).size())
	var l: Dictionary = ls[sq.li]
	var r: Rect2 = (l.rect as Rect2).grow(0.05)
	var held := true
	for e in sq.spawned:
		var mp: Vector3 = e.mover.position
		held = held and r.has_point(Vector2(mp.x, mp.z)) and absf(mp.y - float(l.y)) < 0.45
	_check("fights: it stands on its landing's top and holds it", held, str(sq.spawned.map(func(e): return e.mover.position)))
	# the gate: held until its guard is down
	var gate_sq: Dictionary = v.squads[v.squads.size() - 1]
	var before: Dictionary = ls[gate_sq.li - 1]
	o.position = Vector3((before.rect as Rect2).get_center().x, float(before.y), (before.rect as Rect2).get_center().y)
	for k in 30:
		await get_tree().process_frame
	_check("fights: the gate's guard wakes from the landing before it", gate_sq.woke and (gate_sq.spawned as Array).size() == 4)
	for k in 10:
		o.position = v.set_d.end
		o.velocity = Vector3.ZERO
		await get_tree().process_frame
	_check("fights: the gate stays shut while its guard stands", not v.cleared and v.gate_held())
	for e in gate_sq.spawned:
		e.target.take(99999)
		e.target.down = INF
	for k in 20:
		o.position = v.set_d.end
		o.velocity = Vector3.ZERO
		await get_tree().process_frame
	_check("fights: the guard down, the gate opens", v.cleared)
