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
	## seconds of its own step put off while it is far from the player (the owner's AI distance tick, Dec 26)
	var lag := 0.0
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
	# street life (owner, Dec 1: "more realistic pedestrians like GTA"): what they stop to do between walking
	var activity := ""           # "" walking; phone, text, browse, sit, chat, cross, film, cower (see _act_step)
	var act_t := 0.0             # seconds left of it
	var act_at := Vector3.ZERO   # where it happens (a bench seat, the kerb, the far kerb)
	var act_face := Vector3.ZERO # what they face while at it
	var stage := 0               # within it: walking there / at it (sit, cross: to the kerb, waiting, crossing)
	var partner: Walker          # the one they're chatting with
	var next_act := 10.0         # seconds until they might stop for something
	var jogger := false
	var spooked := false         # scared by gunfire or a blast: once they've stopped running, they may film it or call it in
	var crossed_z := INF         # the crossing they last used (not straight back over it)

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
## the street around them (street_slice.gd sets these): the benches, the crossings, and the walk signal at a crossing
var benches: Callable          # () -> Array of [seat Vector3, side]
var crossings: Callable        # () -> Array of crossing z (world)
var walk_signal: Callable      # (z) -> seconds of WALK left at the crossing there (< 0: don't walk)
## someone called the police on you (street_slice.gd: notoriety)
signal called_police(at: Vector3)
## how often each thing is picked when a walker stops for something (the ones that need a place are skipped without one)
const ACTS := { "phone": 0.16, "text": 0.18, "browse": 0.12, "sit": 0.16, "chat": 0.14, "cross": 0.24 }
const JOGGERS := 0.12
## over the road at a brisk walk (the mover walks up to WALK × 0.6 = 1.38 m/s and runs from RUN × 0.6 = 3.24; between
## the two it walks slower, so a jogger goes at 3.3 and up). The light can change on them: the cars wait for anyone on it.
const CROSS_SPEED := 1.35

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
func random_look(outfit := "") -> Dictionary:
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
	var oid := outfit if outfit != "" else String(pool[_rng.randi() % pool.size()])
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
	# about one in eight is out for a run (sportswear, at a jog, no stopping for much); the older ones go slowly
	w.jogger = _rng.randf() < JOGGERS
	var lk := random_look(["tracksuit", "npc-jersey-shorts", "heather-hoodie"][_rng.randi() % 3] if w.jogger else "")
	if w.jogger:
		w.speed = _rng.randf_range(3.3, 3.9)
	elif String(lk.get("outfit", "")) == "npc-elder":
		w.speed = STROLL * _rng.randf_range(0.6, 0.75)
	w.next_act = _rng.randf_range(4.0, 22.0)
	w.body = String(lk.get("body", "male"))
	w.voice = Reactions.street_voice(w.body, _rng.randi() % 7)
	w.said_n = _rng.randi() % 6
	# what they carry (asset catalog "Everyday civilian life"): about half carry something
	var roll := _rng.randf()
	var carry := ""
	if w.jogger:
		roll = 1.0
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
				_end_act(w)
				w.spooked = true
				w.stare_t = 0.0
				w.dir = 1.0 if w.mover.position.z > at.z else -1.0
				if d < 10.0 and _rng.randf() < 0.4:
					# down where they stand, arms over the head, then up and running
					w.activity = "cower"
					w.act_t = _rng.randf_range(2.0, 3.6)
					w.act_face = at
				else:
					w.scare = 4.0
			"explosion":
				if d < 14.0:
					_end_act(w)
					w.spooked = true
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
## the owner's AI distance tick (Dec 26: "run pathfinding every frame only for pedestrians within 40m of the player;
## 40m-150m every 5-10 physics frames"): a walker past NEAR_M steps on one frame in FAR_EVERY (its own turn, so the
## work spreads over the frames) with the time it skipped, so it keeps the same pace
const NEAR_M := 40.0
const FAR_EVERY := 5
var focus := Vector3(0, -10000, 0)     # the player (on foot or in the car); the street sets it before each step
var _tick := 0
func step(dt_frame: float) -> void:
	_clock += dt_frame
	_miss_cool = maxf(0.0, _miss_cool - dt_frame)
	_tick += 1
	var idx := -1
	for w in walkers:
		idx += 1
		var m: Node3D = w.mover
		var dt := dt_frame
		if focus.y > -9000.0 and w.scare <= 0.0 and m.position.distance_to(focus) > NEAR_M:
			w.lag += dt_frame
			if (_tick + idx) % FAR_EVERY != 0:
				continue
			dt = minf(w.lag, 0.25)
		w.lag = 0.0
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
		if _act_step(w, dt):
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

# ------------------------------------------------------------------------------------------------- street life
## what a walker is doing other than walking, one step (true: the step is taken care of). Every so often a calm walker
## stops for something, as people on a city street do: takes a call, checks their phone, looks in a shop window, sits on
## a bench for a while, stops to talk with someone coming the other way, or crosses the avenue at the crossing on the
## WALK signal (the cars wait for them). Gunfire close by puts some down in a cower; once the running stops, a few film
## it on their phone and a few call the police.
func _act_step(w: Walker, dt: float) -> bool:
	var m: Node3D = w.mover
	if w.activity == "":
		if w.scare > 0.0:
			return false
		if w.spooked:
			w.spooked = false
			_aftermath(w)
			return w.activity != ""
		w.next_act -= dt
		if w.next_act > 0.0 or not m.visible:
			return false
		w.next_act = _rng.randf_range(10.0, 26.0)
		_pick_act(w)
		if w.activity == "":
			return false
	if w.scare > 0.0 and w.activity not in ["cower", "cross", "hands_up"]:
		_end_act(w)
		return false
	match w.activity:
		"phone", "text", "browse", "film", "chat":
			_stand(w, dt, {"phone": "wait", "text": "text", "browse": "browse", "film": "film", "chat": "chat"}[w.activity])
			if w.activity == "chat" and w.partner and w.partner.activity == "chat":
				# turn and turn about: one talks, the other listens, and a word now and then you can hear
				var talking := int(_clock / 3.0 + (0.0 if w.dir > 0.0 else 1.0)) % 2 == 0
				m.idle_clip = "chat" if talking else "idle"
				if talking and w.say_cool <= 0.0 and w.say_in < 0.0 and _rng.randf() < dt * 0.12:
					w.say_in = 0.0
					w.say_kind = "chatter"
			w.act_t -= dt
			if w.act_t <= 0.0 or (w.activity == "chat" and (w.partner == null or w.partner.activity != "chat")):
				_end_act(w)
		"hands_up":
			_stand(w, dt, "hands_up")
			w.act_t -= dt
			if w.act_t <= 0.0:
				# the gun's off them: they run for it
				_end_act(w)
				w.scare = 4.0
				w.spooked = true
				w.dir = 1.0 if w.mover.position.z > w.act_face.z else -1.0
		"cower":
			_stand(w, dt, "cower")
			w.act_t -= dt
			if w.act_t <= 0.0:
				_end_act(w)
				w.scare = 3.5
		"sit":
			if w.stage == 0:
				if _go(w, w.act_at, 1.0, dt) < 0.6:
					w.stage = 1
					m.position = Vector3(w.act_at.x, m.position.y, w.act_at.z)
			else:
				_stand(w, dt, "sit")
			w.act_t -= dt
			if w.act_t <= 0.0:
				_end_act(w)
		"cross":
			_cross(w, dt)
		_:
			_end_act(w)
	return true

func _pick_act(w: Walker) -> void:
	var r := _rng.randf()
	var acts: Array = ACTS.keys()
	if w.jogger:
		acts = ["cross"]
		r = _rng.randf() * float(ACTS.cross)
	for a in acts:
		var p := float(ACTS[a])
		if r > p:
			r -= p
			continue
		begin_act(w, a)
		return

## start a walker on something (also for the tests); false when there's no place for it here
func begin_act(w: Walker, a: String) -> bool:
	var m: Node3D = w.mover
	match a:
		"phone":
			_begin(w, "phone", _rng.randf_range(6.0, 14.0), m.position + Vector3(0, 0, w.dir * 3.0))
		"text":
			_begin(w, "text", _rng.randf_range(4.0, 9.0), m.position + Vector3(0, 0, w.dir * 3.0))
		"browse":
			# a look in the window: turned to the building line
			_begin(w, "browse", _rng.randf_range(4.0, 8.0), Vector3(w.side * 30.0, 0, m.position.z))
		"sit":
			var seat := _bench_for(w)
			if seat == Vector3.INF:
				return false
			_begin(w, "sit", _rng.randf_range(10.0, 22.0), Vector3(0, 0, m.position.z))
			w.act_at = seat
		"chat":
			var o := _chat_partner(w)
			if o == null:
				return false
			var dur := _rng.randf_range(8.0, 15.0)
			_begin(w, "chat", dur, o.mover.position)
			_begin(o, "chat", dur, m.position)
			w.partner = o
			o.partner = w
		"cross":
			var cz := _crossing_for(w)
			if cz == INF:
				return false
			w.activity = "cross"
			w.stage = 0
			w.act_t = 40.0
			w.act_at = Vector3(w.side * (ROAD_KERB + 0.4), 0, cz + _rng.randf_range(-1.4, 1.4))
		_:
			return false
	return true

## the edge of the road from the avenue's middle (street_slice ROAD_W / 2)
const ROAD_KERB := 8.0

func _begin(w: Walker, what: String, secs: float, face: Vector3) -> void:
	w.activity = what
	w.act_t = secs
	w.act_face = face
	w.stage = 0

func _end_act(w: Walker) -> void:
	if w.activity == "chat" and w.partner and w.partner.partner == w:
		w.partner.partner = null
	w.partner = null
	w.activity = ""
	w.stage = 0
	w.mover.idle_clip = "idle"

## stood still at it, turned to what they face, the activity's clip
func _stand(w: Walker, dt: float, clip: String) -> void:
	var m: Node3D = w.mover
	m.idle_clip = clip
	if w.activity == "sit":
		m.heading = lerp_angle(m.heading, atan2(-w.side, 0.0), minf(1.0, 6.0 * dt))
	else:
		m.heading = lerp_angle(m.heading, atan2(w.act_face.x - m.position.x, w.act_face.z - m.position.z), minf(1.0, 5.0 * dt))
	m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)

## walk toward `to` at `speed` m/s; returns how far is left
func _go(w: Walker, to: Vector3, speed: float, dt: float) -> float:
	var m: Node3D = w.mover
	var d := Vector2(to.x - m.position.x, to.z - m.position.z)
	if d.length() < 0.25:
		m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
		return d.length()
	var mag := speed / Player.WALK if speed <= Player.WALK * 0.6 else speed / Player.RUN
	m.idle_clip = "idle"
	m.step(dt, Vector2(d.x, -d.y).normalized() * mag * clampf(d.length() / 0.8, 0.35, 1.0), Vector2.ZERO, false, false)
	return d.length()

## over the avenue at the crossing: to the kerb, wait for WALK (with time enough to get over), cross, and walk on along
## the other side
func _cross(w: Walker, dt: float) -> void:
	var m: Node3D = w.mover
	match w.stage:
		0:
			if _go(w, w.act_at, minf(w.speed, 1.35), dt) < 0.35:
				w.stage = 1
		1:
			# at the kerb, facing over the road, waiting for the little white man
			m.idle_clip = "idle" if w.jogger else ("text" if int(w.act_at.z * 7.0) % 3 == 0 else "idle")
			m.heading = lerp_angle(m.heading, atan2(-w.side, 0.0), minf(1.0, 5.0 * dt))
			m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
			var left: float = walk_signal.call(w.act_at.z) if walk_signal.is_valid() else 10.0
			if left > 5.0 or w.scare > 0.0:
				w.stage = 2
				m.idle_clip = "idle"
		2:
			var far := Vector3(-w.side * (ROAD_KERB + 0.6), 0, w.act_at.z)
			if _go(w, far, w.speed if w.jogger else CROSS_SPEED, dt) < 0.4:
				w.side = -w.side
				w.crossed_z = w.act_at.z
				_end_act(w)
		_:
			_end_act(w)
	w.act_t -= dt
	if w.act_t <= 0.0 and w.stage < 2:
		_end_act(w)

## the operator aiming a gun (from `eye` along `dir`): whoever it's pointed at, close, puts their hands up and begs,
## and runs once it's off them
func aimed(eye: Vector3, dir: Vector3) -> void:
	for w in walkers:
		if not w.mover.visible:
			continue
		var to: Vector3 = (w.mover.position + Vector3(0, 1.2, 0)) - eye
		var d := to.length()
		if d > 18.0 or d < 0.5 or to.normalized().dot(dir) < 0.985:
			continue
		if w.activity == "hands_up":
			w.act_t = maxf(w.act_t, 1.2)
			continue
		if w.activity == "cower":
			continue
		_end_act(w)
		w.pause = 0.0
		w.scare = 0.0
		_begin(w, "hands_up", 1.6, eye)
		w.say_cool = 0.0
		w.say_in = 0.2
		w.say_kind = "aimed_at"

## the walkers out on the road right now (on a crossing): the traffic waits for them (traffic.gd walker_boxes)
func on_road() -> Array:
	var out: Array = []
	for w in walkers:
		if w.activity == "cross" and w.stage == 2:
			var p: Vector3 = w.mover.position
			out.append(AABB(p - Vector3(0.6, 0, 0.6), Vector3(1.2, 1.9, 1.2)))
	return out

## a bench seat on this walker's side, ahead of them within 14 m, that nobody's sitting on
func _bench_for(w: Walker) -> Vector3:
	if not benches.is_valid():
		return Vector3.INF
	var m: Node3D = w.mover
	for b: Array in benches.call():
		var seat: Vector3 = b[0]
		if float(b[1]) != w.side:
			continue
		var ahead := (seat.z - m.position.z) * w.dir
		if ahead < 1.0 or ahead > 14.0 or seat.z < span_lo or seat.z > span_hi:
			continue
		var taken := 0
		for o in walkers:
			if o != w and o.activity == "sit" and o.act_at.distance_to(seat) < 1.5:
				taken += 1
		if taken >= 2:
			continue
		# two to a bench: the second sits along from the first
		return seat + Vector3(0, 0, 0.7 if taken == 1 else -0.35)
	return Vector3.INF

## someone coming the other way on this side, close, free: the two stop and talk
func _chat_partner(w: Walker) -> Walker:
	var m: Node3D = w.mover
	for o in walkers:
		if o == w or o.activity != "" or o.scare > 0.0 or o.jogger or w.jogger or o.side != w.side or o.dir == w.dir or o.pause > 0.0:
			continue
		var ahead := (o.mover.position.z - m.position.z) * w.dir
		if ahead > 0.8 and ahead < 2.6 and absf(o.mover.position.x - m.position.x) < 1.6:
			return o
	return null

## the crossing just ahead of this walker (not the one they've just used), or INF
func _crossing_for(w: Walker) -> float:
	if not crossings.is_valid():
		return INF
	var m: Node3D = w.mover
	for cz: float in crossings.call():
		var ahead := (cz - m.position.z) * w.dir
		if ahead > 0.5 and ahead < 12.0 and absf(cz - w.crossed_z) > 5.0 and cz > span_lo + 8.0 and cz < span_hi - 8.0:
			return cz
	return INF

## after the shooting: stopped running, some get their phone out — to film it, or to call it in
func _aftermath(w: Walker) -> void:
	var r := _rng.randf()
	var at: Vector3 = player.position if player else w.mover.position + Vector3(0, 0, -w.dir * 10.0)
	if w.mover.position.distance_to(at) > 32.0:
		return
	if r < 0.3:
		_begin(w, "film", _rng.randf_range(5.0, 9.0), at)
		w.say_in = 0.6
		w.say_kind = "film"
	elif r < 0.5:
		_begin(w, "phone", _rng.randf_range(6.0, 9.0), at)
		w.say_in = 0.8
		w.say_kind = "call_cops"
		called_police.emit(w.mover.position)
