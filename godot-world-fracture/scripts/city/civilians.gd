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
const Reactions := preload("res://scripts/npc/reactions.gd")
const Lines := preload("res://scripts/cinema/lines.gd")
const Sound := preload("res://scripts/audio/sound.gd")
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
	# reacting to the street (reactions.gd): what they shout, in which of the street voices, and the look / stagger
	var body := "male"
	var voice := ""
	var bubble: Label3D
	var bubble_t := 0.0
	var say_in := -1.0           # seconds until they say `say_kind` (a beat after it happens, not all at once)
	var say_kind := ""
	var say_cool := 0.0
	var said_n := 0
	var stare_t := 0.0           # stopped, looking at `stare_at` (a crash, a blast further off)
	var stare_at := Vector3.ZERO
	var bump_cool := 0.0
	var bump_last := -100.0      # street seconds of the last bump (a second one soon after is the angry one)

var walkers: Array[Walker] = []
var span_lo := -100.0
var span_hi := 100.0
var walk_x := 11.5               # sidewalk centre line from the road's middle
var player: Node3D
var _rng := RandomNumberGenerator.new()
var _bounds: Rect2
var _ground: Callable
var _boxes: Array[AABB]
var _clock := 0.0
var _miss_cool := 0.0
## what was shouted, [kind, text] (the tests read it)
var said: Array = []
const BUMP_R := 0.62          # the operator this close and moving: a bump
const BUMP_AGAIN_S := 25.0    # a second bump inside this is the angry one
const BUBBLE_R := 18.0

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
	# every walker is one of the owner's Meshy people (catalog.gd person_model): the built bodies with scanned heads are
	# no longer used for the crowd (owner, Nov 28: "use the models i gave")
	look.model = Catalog.person_model(body, oid, str(_rng.randi()))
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
	w.body = String(lk.get("body", "male"))
	w.voice = Reactions.street_voice(w.body, _rng.randi() % 7)
	w.said_n = _rng.randi() % 6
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

## something happened on the street (reactions.gd KINDS): the ones near enough react. Gunfire and a close blast send
## them running (a blast this close staggers them first); a crash, or a blast further off, stops them to stare at it.
## Up to `talkers` of the nearest say so out loud, each a beat after the last.
func react(kind: String, at: Vector3, talkers := 3) -> void:
	var reach := float(Reactions.REACH.get(kind, 20.0))
	var near: Array = []
	for w in walkers:
		if not w.mover.visible:
			continue
		var d := Vector2(w.mover.position.x - at.x, w.mover.position.z - at.z).length()
		if d > reach:
			continue
		near.append([d, w])
		match kind:
			"gunfire":
				w.scare = 4.0
				w.stare_t = 0.0
				w.dir = 1.0 if w.mover.position.z > at.z else -1.0
			"explosion":
				if d < 14.0:
					w.scare = 5.0
					w.stare_t = 0.0
					w.dir = 1.0 if w.mover.position.z > at.z else -1.0
					if d < 9.0:
						var away := w.mover.position - at
						away.y = 0.0
						w.mover.knock(away.normalized() * (9.0 - d) * 0.9)
						if w.mover.rig and w.mover.rig.has_method("act"):
							w.mover.rig.act("stagger")
				else:
					_stare(w, at, 2.5)
			"crash":
				if w.scare <= 0.0:
					_stare(w, at, _rng.randf_range(1.6, 3.0))
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var beat := _rng.randf_range(0.1, 0.35)
	var n := 0
	for e in near:
		if n >= talkers:
			break
		var w: Walker = e[1]
		if w.say_cool > 0.0 or w.say_in >= 0.0:
			continue
		w.say_in = beat
		w.say_kind = kind
		beat += _rng.randf_range(0.45, 0.9)
		n += 1

func _stare(w: Walker, at: Vector3, secs: float) -> void:
	w.stare_t = secs
	w.stare_at = at
	w.pause = maxf(w.pause, secs)

## a car coming at speed (the driven car, police): walkers in its path ahead jump clear to the side, hurrying; the one it
## comes nearest to yells after it (near_miss)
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
			if w.swerve <= 0.0 and _miss_cool <= 0.0 and across.length() < 1.8 and ahead < 2.0 + sp * 0.6 and w.say_in < 0.0:
				_miss_cool = 1.5
				w.say_in = 0.5
				w.say_kind = "near_miss"
			w.swerve = 1.4
			w.scare = maxf(w.scare, 2.0)
			var away := across.normalized() if across.length() > 0.2 else Vector3(-fwd.z, 0, fwd.x)
			w.swerve_x = signf(away.x if absf(away.x) > 0.1 else w.side)

## The street's walkers, one step. On the sidewalk they keep right of whoever comes the other way (a lane each way),
## give each other room and slow behind someone slower, see a box (a bench, a lamp, a planter) coming and step round it
## instead of walking into it and turning back, and jump clear of a car (danger). Before the pass (operators and NPCs,
## Nov 28) they walked through each other and turned round at every lamp post.
func step(dt: float) -> void:
	_clock += dt
	_miss_cool = maxf(0.0, _miss_cool - dt)
	for w in walkers:
		var m: Node3D = w.mover
		w.scare = maxf(0.0, w.scare - dt)
		w.swerve = maxf(0.0, w.swerve - dt)
		_voice_step(w, dt)
		_bump_check(w, dt)
		if w.pause > 0.0:
			w.pause -= dt
			if w.stare_t > 0.0:
				w.stare_t -= dt
				m.heading = lerp_angle(m.heading, atan2(w.stare_at.x - m.position.x, w.stare_at.z - m.position.z), minf(1.0, 6.0 * dt))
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

# ------------------------------------------------------------------------------------------------- out loud
## the operator walking into a walker: a flinch (a stagger at a run), a look, and a word — the angry one if it's the
## second time in a while
func _bump_check(w: Walker, dt: float) -> void:
	w.bump_cool = maxf(0.0, w.bump_cool - dt)
	if not player or w.bump_cool > 0.0 or not w.mover.visible:
		return
	var d: Vector3 = w.mover.position - player.position
	d.y = 0.0
	if d.length() > BUMP_R:
		return
	var v: Vector3 = player.velocity if "velocity" in player else Vector3.ZERO
	var sp := Vector2(v.x, v.z).length()
	if sp < 0.8:
		return
	bump(w, d, sp)

## a bump (also for the tests): `d` from the operator to the walker, `sp` how fast the operator was going
func bump(w: Walker, d: Vector3, sp: float) -> void:
	w.bump_cool = 1.5
	var again := _clock - w.bump_last < BUMP_AGAIN_S
	w.bump_last = _clock
	var away := d.normalized() if d.length() > 0.01 else Vector3(w.side, 0, 0)
	w.mover.knock(away * (1.2 + sp * 0.5))
	if w.mover.rig and w.mover.rig.has_method("act"):
		w.mover.rig.act("stagger" if sp > 4.0 else "hit")
	w.pause = maxf(w.pause, 0.9 if not again else 1.6)
	w.stare_t = w.pause
	w.stare_at = player.position if player else w.mover.position - away
	w.say_cool = 0.0
	w.say_in = 0.25
	w.say_kind = "bump_again" if again else "bump"

func _voice_step(w: Walker, dt: float) -> void:
	w.say_cool = maxf(0.0, w.say_cool - dt)
	if w.bubble_t > 0.0:
		w.bubble_t -= dt
		if w.bubble_t <= 0.0 and w.bubble:
			w.bubble.visible = false
	if w.say_in >= 0.0:
		w.say_in -= dt
		if w.say_in < 0.0:
			say(w, w.say_kind)

## a walker says their piece for a kind: a bubble over them, and the line in their street voice if you're near enough
func say(w: Walker, kind: String) -> String:
	if w.say_cool > 0.0:
		return ""
	w.say_cool = 3.0
	var rough := Reactions.strong()
	var text := Reactions.street_line(kind, w.said_n, rough)
	w.said_n += 1 + _rng.randi() % 2
	said.append([kind, text])
	if not w.bubble:
		w.bubble = Label3D.new()
		w.bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		w.bubble.font_size = 40
		w.bubble.pixel_size = 0.0034
		w.bubble.outline_size = 16
		w.bubble.no_depth_test = true
		w.bubble.render_priority = 10
		w.bubble.outline_modulate = Color(0.02, 0.03, 0.06, 0.95)
		w.bubble.modulate = Color(1.0, 0.93, 0.8)
		w.bubble.width = 520.0
		w.bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.bubble.position = Vector3(0, 2.15, 0)
		w.mover.add_child(w.bubble)
	w.bubble.text = text
	w.bubble_t = 2.6
	w.bubble.visible = player == null or w.mover.position.distance_to(player.position) < BUBBLE_R
	var at: Vector3 = w.mover.position
	var ears: Vector3 = player.position if player else at
	var lid := Lines.find(w.voice, text)
	if lid != "":
		Sound.bark(Lines.path(lid), at, ears)
	return text
