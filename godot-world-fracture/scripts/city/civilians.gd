extends Node3D
## Civilians on the street slices (asset catalog: Characters & NPCs → Civilian; Everyday civilian life). A pooled budget
## of walkers on both sidewalks, each an operator_player.gd mover wearing a random authored face from the character
## catalog (male / female frames, never robot) and a casual tint, walking the block at a stroll, turning back at the
## district's active span or when they bump a box, and stepping round the operator. They are not obstacles (the operator
## walks past them, the budget stays cheap) and they are not targets: shooting a civilian does nothing but scatter them.
## Pure enough to test headless: give it the ground, the bounds and the shared boxes.

const Player := preload("res://scripts/player/operator_player.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const STROLL := 1.35
const HURRY := 3.4
## who walks the Nexus (the owner's NPC lineup board, Nov 11: docs/reference/npc-lineup-full-body.png): mostly everyday
## people, then workers, the gangs, the police and the support crews — each dressed from outfits.gd's NPC wardrobe
const MIX := [
	[0.5, ["npc-tee-jeans", "npc-crop-jeans", "npc-beige-suit", "npc-business", "npc-hoodie-backpack", "npc-summer", "npc-jersey-shorts", "npc-elder",
		"street-hoodie", "sand-hoodie", "bomber", "denim", "varsity", "tracksuit", "pastel-set", "heather-hoodie"]],
	[0.17, ["npc-apron", "npc-chef", "npc-mechanic", "npc-doctor", "npc-construction", "npc-delivery"]],
	[0.15, ["npc-tank-cargo", "npc-crop-cargo", "npc-jersey-23", "npc-all-black", "npc-leather", "npc-shirtless", "heather-hoodie"]],
	[0.1, ["npc-police", "npc-security", "npc-hivis", "npc-swat"]],
	[0.08, ["npc-paramedic", "npc-firefighter", "npc-engineer", "npc-hunter", "npc-fisherman"]],
]
const Outfits := preload("res://scripts/character/outfits.gd")
const CASUAL := [Color(0.35, 0.4, 0.5), Color(0.6, 0.25, 0.25), Color(0.25, 0.45, 0.3), Color(0.5, 0.5, 0.55), Color(0.7, 0.6, 0.35), Color(0.2, 0.2, 0.25), Color(0.75, 0.75, 0.78)]

class Walker:
	var mover: Node3D
	var dir := 1.0               # +1 walks +z
	var side := 1.0              # which sidewalk
	var speed := STROLL
	var pause := 0.0
	var scare := 0.0
	var going := 0.0             # seconds since the last turn (a stalled walker turns back)
	var dodge := 0.0             # a sidestep round a box ahead (metres across, toward the kerb or the wall)
	var look_t := 0.0            # when the path ahead is checked next
	var swerve := 0.0            # seconds left jumping clear of a car
	var swerve_x := 0.0

var walkers: Array[Walker] = []
var span_lo := -100.0
var span_hi := 100.0
var walk_x := 11.5               # sidewalk centre line from the road's middle
var player: Node3D
var _rng := RandomNumberGenerator.new()
var _bounds: Rect2
var _ground: Callable
var _boxes: Array[AABB]

func setup(operator: Node3D, boxes: Array[AABB], b: Rect2, ground: Callable, lo: float, hi: float, budget := 10, seed := 9) -> void:
	player = operator
	_boxes = boxes
	_bounds = b
	_ground = ground
	span_lo = lo
	span_hi = hi
	_rng.seed = seed
	for i in budget:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := lerpf(lo + 10.0, hi - 10.0, (i + 0.5) / budget)
		_spawn(side, z, 1.0 if i % 3 == 0 else -1.0)

## a random civilian look: a male or female frame, one of the catalog faces for that body
func random_look() -> Dictionary:
	var body := "female" if _rng.randf() < 0.5 else "male"
	var frames: Array = Catalog.frames().filter(func(f: Dictionary) -> bool: return String(f.id) != "robot")
	var frame: String = String(frames[_rng.randi() % frames.size()].id) if not frames.is_empty() else "goliath"
	var look := CharacterStore.clean({ "frame": frame, "body": body })
	var faces: Array = Catalog.faces(body)
	if not faces.is_empty():
		look = CharacterStore.apply_face(look, String(faces[_rng.randi() % faces.size()].id))
	# dressed for who they are
	var r := _rng.randf()
	var pool: Array = MIX[0][1]
	for g: Array in MIX:
		if r < float(g[0]):
			pool = g[1]
			break
		r -= float(g[0])
	var oid := String(pool[_rng.randi() % pool.size()])
	var o := Outfits.find(oid)
	look.outfit = oid
	look.hat = String(o.get("hat", "cap" if _rng.randf() < 0.12 else "none"))
	look.eyes = "shades" if _rng.randf() < 0.1 else "none"
	look.wear = (o.get("wear", []) as Array).duplicate()
	# the Meshy-made people from the NPC lineup board (catalog.gd PEOPLE): the beat cops, and a share of the everyday crowd
	if oid == "npc-police" and body == "male":
		look.model = "police"
	elif pool == MIX[0][1] and _rng.randf() < 0.6:
		var ids: Array = Catalog.PEOPLE.get(body, [])
		if not ids.is_empty():
			look.model = String(ids[_rng.randi() % ids.size()])
	return look

func _spawn(side: float, z: float, dir: float) -> Walker:
	var w := Walker.new()
	w.side = side
	w.dir = dir
	w.speed = STROLL * _rng.randf_range(0.8, 1.25)
	w.mover = Player.new()
	add_child(w.mover)
	w.mover.bounds = _bounds
	w.mover.ground_at = _ground
	w.mover.obstacles = _boxes
	w.mover.position = Vector3(side * walk_x + _rng.randf_range(-1.5, 1.5), 0.18, z)
	w.mover.cam_yaw = 0.0
	var lk := random_look()
	# what they carry (asset catalog "Everyday civilian life"): about half carry something
	var roll := _rng.randf()
	var carry := ""
	if roll < 0.14:
		carry = "bag"
	elif roll < 0.26:
		carry = "phone"
	elif roll < 0.34:
		carry = "coffee"
	elif roll < 0.40:
		carry = "package"
	elif roll < 0.44:
		carry = "stroller"
	elif roll < 0.47:
		carry = "umbrella"
	if carry != "":
		var wear: Array = lk.get("wear", []).duplicate()
		wear.append(carry)
		lk.wear = wear
	w.mover.build(lk)
	walkers.append(w)
	return w

func _tint(m: Node3D, c: Color) -> void:
	var rig: Node3D = m.rig
	if not rig or not rig.body_root:
		return
	for n in rig.body_root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == rig.head_mesh or mi == rig.hair_mesh or not mi.mesh:
			continue
		for i in mi.mesh.get_surface_count():
			var base: Material = mi.mesh.surface_get_material(i)
			if base is StandardMaterial3D:
				var mat := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.albedo_color = Color(1, 1, 1).lerp(c * 1.5, 0.7)
				mi.set_surface_override_material(i, mat)

## the district moved: walkers keep to lo..hi and are drawn only inside it
func set_span(lo: float, hi: float) -> void:
	span_lo = lo
	span_hi = hi

## gunfire near a walker sends them running the other way for a while
func scatter(at: Vector3, radius := 12.0) -> void:
	for w in walkers:
		if w.mover.position.distance_to(at) < radius:
			w.scare = 4.0
			w.dir = 1.0 if w.mover.position.z > at.z else -1.0

## a car coming at speed (the driven car, police): walkers in its path ahead jump clear to the side, hurrying
func danger(at: Vector3, vel: Vector3) -> void:
	var sp := Vector2(vel.x, vel.z).length()
	if sp < 4.0:
		return
	var fwd := Vector3(vel.x, 0, vel.z) / sp
	for w in walkers:
		var d := w.mover.position - at
		d.y = 0.0
		var ahead := d.dot(fwd)
		var across := d - fwd * ahead
		if ahead > -1.0 and ahead < 2.0 + sp * 1.2 and across.length() < 3.0:
			w.swerve = 1.4
			w.scare = maxf(w.scare, 2.0)
			var away := across.normalized() if across.length() > 0.2 else Vector3(-fwd.z, 0, fwd.x)
			w.swerve_x = signf(away.x if absf(away.x) > 0.1 else w.side)

## The street's walkers, one step. On the sidewalk they keep right of whoever comes the other way (a lane each way),
## give each other room and slow behind someone slower, see a box (a bench, a lamp, a planter) coming and step round it
## instead of walking into it and turning back, and jump clear of a car (danger). Before the pass (operators and NPCs,
## Nov 28) they walked through each other and turned round at every lamp post.
func step(dt: float) -> void:
	for w in walkers:
		var m: Node3D = w.mover
		w.scare = maxf(0.0, w.scare - dt)
		w.swerve = maxf(0.0, w.swerve - dt)
		if w.pause > 0.0:
			w.pause -= dt
			m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
			continue
		# turn back at the span's ends
		if (w.dir > 0 and m.position.z > span_hi - 6.0) or (w.dir < 0 and m.position.z < span_lo + 6.0):
			w.dir = -w.dir
			w.going = 0.0
			w.dodge = 0.0
			w.pause = _rng.randf_range(0.3, 1.2)
		var speed := HURRY if w.scare > 0.0 else w.speed
		# keep right: facing +z the right hand is -x, so each way has its own half of the sidewalk
		var lane := w.side * walk_x - w.dir * 0.7
		w.look_t -= dt
		if w.look_t <= 0.0:
			w.look_t = 0.25 + _rng.randf() * 0.1
			w.dodge = _sidestep(w, lane)
		var target_x := lane + w.dodge
		if w.swerve > 0.0:
			target_x = m.position.x + w.swerve_x * 2.0
		var toward_line := (target_x - m.position.x) * 0.6
		# the others: room to the side, and no walking up the back of someone slower
		for o in walkers:
			if o == w:
				continue
			var d: Vector3 = m.position - o.mover.position
			if absf(d.z) > 1.6 or absf(d.x) > 1.2:
				continue
			var ahead := -d.z * w.dir         # > 0: they are in front of me
			if ahead > 0.0 and absf(d.x) < 0.6:
				if o.dir == w.dir:
					speed = minf(speed, maxf(o.speed * 0.95, 0.6)) if ahead < 1.2 else speed
				else:
					toward_line += signf(d.x if absf(d.x) > 0.05 else -w.dir) * 0.9
			elif absf(d.z) < 0.7:
				toward_line += signf(d.x if absf(d.x) > 0.05 else w.side) * 0.5 * (1.2 - absf(d.x))
		# give the operator room
		if player:
			var d := m.position - player.position
			d.y = 0.0
			if d.length() < 1.6:
				toward_line += signf(d.x if absf(d.x) > 0.05 else w.side) * 1.0
		var want := Vector2(clampf(toward_line, -0.8, 0.8), -w.dir)   # cam_yaw 0: stick y walks -z
		# the mover's stick bands: under 0.6 it walks at WALK × stick, above it runs at RUN × stick
		var mag := speed / Player.WALK if speed <= Player.WALK * 0.6 else speed / Player.RUN
		m.step(dt, want.normalized() * mag, Vector2.ZERO, false, false)
		w.going += dt
		if w.going > 1.2 and Vector2(m.velocity.x, m.velocity.z).length() < 0.15:
			# boxed in all the same: turn round after a moment
			w.pause = 0.4
			w.dir = -w.dir
			w.going = 0.0
			w.dodge = 0.0
		m.visible = m.position.z >= span_lo and m.position.z <= span_hi

## the way round the nearest box ahead in this walker's lane (0 when the way is clear): across to whichever side of
## it is nearer, staying on the sidewalk
func _sidestep(w: Walker, lane: float) -> float:
	var p: Vector3 = w.mover.position
	var x := lane + w.dodge
	var best := INF
	var out := 0.0
	var walk_lo := w.side * walk_x - 2.6
	var walk_hi := w.side * walk_x + 2.6
	for b in _boxes:
		if b.size.y < 0.25 or b.position.y > 1.6:
			continue
		# ahead within 2.5 m, across within the body's width of the lane
		var dz := (b.position.z + b.size.z * 0.5 - p.z) * w.dir
		var depth := b.size.z * 0.5 + 2.5
		if dz < -b.size.z * 0.5 or dz > depth:
			continue
		if b.position.x > maxf(x, p.x) + 0.45 or b.end.x < minf(x, p.x) - 0.45:
			continue
		if dz >= best:
			continue
		var left := b.position.x - 0.5
		var right := b.end.x + 0.5
		var ok_l := left > walk_lo
		var ok_r := right < walk_hi
		if not ok_l and not ok_r:
			continue      # it fills the sidewalk: the stall check turns them round
		var go := left if (ok_l and (not ok_r or absf(left - x) < absf(right - x))) else right
		best = dz
		out = go - lane
	return out
