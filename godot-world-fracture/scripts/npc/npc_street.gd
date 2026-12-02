extends Node3D
## Nexus City's named people on the avenue (tier 2 NPCs: people.gd, memory.gd, talk.gd). Whoever's schedule puts them
## out at this hour (the device clock) walks to their place and works, sits, busks, waits for a shuttle, runs a delivery
## route or walks the police beat. Each wears a body built through the same OperatorPlayer looks as everyone (so the
## realistic bodies, faces and outfits from the character work show on them), in their own outfits, with a name tag
## when you're close. Walk up and TALK: they greet you as well as they know you, remember what you did, chat about
## work, pass on rumours and ask for errands to each other. Gunfire on the avenue scares them and builds notoriety; an
## officer on shift comes over once it's high enough (a warning first, then a fine).
## street_slice.gd owns it: setup(), step(dt), near(pos), talk(id), gunfire(pos); `busy` while a conversation is open.

const WorkIdle := preload("res://scripts/character/work_idle.gd")
const People := preload("res://scripts/npc/people.gd")
const Memory := preload("res://scripts/npc/memory.gd")
const Talk := preload("res://scripts/npc/talk.gd")
const Lines := preload("res://scripts/cinema/lines.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const Phone := preload("res://scripts/phone.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const Pockets := preload("res://scripts/gear/pockets.gd")
const Life := preload("res://scripts/npc/street_life.gd")
const Reactions := preload("res://scripts/npc/reactions.gd")

const TALK_R := 2.4
const TAG_R := 12.0
const RESCHEDULE_S := 20.0

class Npc:
	var p: Dictionary
	var mover: Node3D
	var tag: Label3D
	var place := ""
	var activity := ""
	var goal := Vector3.ZERO
	var leg := 0               # route stop / beat end
	var wait := 0.0
	var scare := 0.0
	var leaving := false       # their shift ended: walk off down the avenue, then go
	var bubble: Label3D        # what they're saying out loud (to each other, or to you in passing)
	var bubble_t := 0.0
	var greet_cool := 0.0
	var chat: Dictionary = {}  # the conversation they're in with someone else (street_life.gd), shared by both
	var path: Array = []       # waypoints after `goal` (out to the sidewalk's walking line, along it, back in)
	var umbrella: Node3D       # carries one (about half the people who aren't behind a counter), opened in the rain
	var sheltering := false    # stood in under the awnings out of the rain
	var rain_cool := 0.0
	# reacting to the street (reactions.gd): a word a beat after it happens, a look at it, a bump's flinch
	var say_in := -1.0
	var say_kind := ""
	var say_cool := 0.0
	var said_n := 0
	var look_t := 0.0
	var look_at := Vector3.ZERO
	var bump_cool := 0.0
	var bump_last := -100.0

var npcs := {}                 # id -> Npc
var state: Dictionary
var operator: Node3D
var controls: Control
var ui: Control                # where the conversation panel goes (the street's Control)
var busy := false
var hour_override := -1.0      # tests and shots set an hour; -1 is the device clock
var city := "nexus"            # whose people (people.gd ROSTERS): "nexus" / "neon" on the avenue, an airport code, "VRD"
var origin := Vector3.ZERO     # added to `at` places (a region on foot: where you landed)
var profile: Dictionary        # the story gates tier 3 people (Captain Rourke after Mission 01's chapters 04-05)
var _boxes: Array[AABB]
var _bounds: Rect2
var _ground: Callable
var _walk_x := 11.5
var _span := Vector2(-130, 130)
var _resched := 0.0
var _scare_cool := 0.0
var _panel: Control
var _cop_coming := ""
# the people's lives with each other (street_life.gd): conversations going on, and when each tie last talked
var chats: Array = []
var _chat_cool := 4.0
var _tie_last := {}         # "a|b" -> seconds of street time when they last talked
var _tie_n := {}            # "a|b" -> which exchange next
var _clock := 0.0
var _me := ""               # the operator's name, as people call it out
## the weather (street_slice.gd sets it from region_weather.gd): () -> 0..1 how hard it's raining
var rain_amount: Callable
var gossip_always := false   # tests: every talk turns to you
var _rain := 0.0
var _rain_n := 0
const RAIN_ON := 0.3
const CHAT_GAP := 150.0     # a pair doesn't repeat themselves for this long
const OVERHEAR_R := 15.0

func setup(op: Node3D, ctl: Control, panel_parent: Control, boxes: Array[AABB], b: Rect2, ground: Callable, walk_x: float, span: Vector2, which := "nexus") -> void:
	if profile.is_empty():
		# the story's state (user://profile.json: Mission 01's choice, the campaign's done list) for what people say
		var f := FileAccess.open("user://profile.json", FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				profile = d
	city = which
	operator = op
	controls = ctl
	ui = panel_parent
	_boxes = boxes
	_bounds = b
	_ground = ground
	_walk_x = walk_x
	_span = span
	state = Memory.load_state()
	profile = Gear.profile_load()
	_schedule()

func hour() -> float:
	if hour_override >= 0.0:
		return hour_override
	var t := Time.get_time_dict_from_system()
	return float(t.hour) + float(t.minute) / 60.0

func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

func now() -> int:
	return int(Time.get_unix_time_from_system())

## who should be out: newcomers appear at the avenue's end nearest their place and walk in; those whose shift ended walk off
func _schedule() -> void:
	var want := {}
	for o in People.out_at(hour(), city, profile):
		want[String(o.person.id)] = o
	for id in npcs.keys():
		var n: Npc = npcs[id]
		if not want.has(id):
			if not n.leaving and operator and n.mover.position.distance_to(operator.position) < OVERHEAR_R:
				# packing up: they say so (street_life.gd CLOSE_LINES), in their own voice when you're near
				var cl := Life.close_line(String(n.p.get("personality", "warm")))
				_show_bubble(n, cl, maxf(3.0, _speak(id, cl, n.mover.position) + 0.4))
			n.leaving = true
			n.goal = Vector3(n.mover.position.x, 0, _span.y - 2.0 if n.mover.position.z > 0.0 else _span.x + 2.0)
			if not on_avenue():
				n.goal = n.mover.position   # off the avenue there's nowhere to walk off to: they simply go
		else:
			var o: Dictionary = want[id]
			if String(o.place) != n.place or String(o.activity) != n.activity:
				n.place = String(o.place)
				n.activity = String(o.activity)
				n.leaving = false
				n.goal = _spot(n.place, id)
	for id in want:
		if not npcs.has(id):
			_spawn(want[id])

func _spawn(o: Dictionary) -> void:
	var p: Dictionary = o.person
	var n := Npc.new()
	n.p = p
	n.place = String(o.place)
	n.activity = String(o.activity)
	n.goal = _spot(n.place, String(p.id))
	n.mover = Player.new()
	add_child(n.mover)
	n.mover.bounds = _bounds
	n.mover.ground_at = _ground
	n.mover.obstacles = _boxes
	n.mover.cam_yaw = 0.0
	# first time out today they're already at work (the street shouldn't open on an empty avenue); later arrivals walk in
	var start := n.goal + Vector3(0, 0, 3.0)
	n.mover.position = start
	n.mover.build(look_for(p))
	if Phone.tier() != "high":
		# a dozen people at the night market: their shadows were ~10 draws each on the phone tier, for a soft blob nobody reads
		for g in n.mover.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.tag = Label3D.new()
	n.tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.tag.font_size = 32
	n.tag.pixel_size = 0.004
	n.tag.outline_size = 10
	n.tag.position = Vector3(0, 2.15, 0)
	n.tag.no_depth_test = false
	n.tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.mover.add_child(n.tag)
	n.bubble = Label3D.new()
	n.bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.bubble.font_size = 40
	n.bubble.pixel_size = 0.0034
	n.bubble.outline_size = 16
	n.bubble.no_depth_test = true          # read over a tree or a parasol, like a speech bubble
	n.bubble.render_priority = 10
	n.bubble.outline_modulate = Color(0.02, 0.03, 0.06, 0.95)
	n.bubble.modulate = Color(1.0, 0.97, 0.86)
	n.bubble.width = 520.0
	n.bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.bubble.position = Vector3(0, 2.4, 0)
	n.bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.bubble.visible = false
	n.mover.add_child(n.bubble)
	n.greet_cool = 8.0 + float(absi(hash(String(p.id))) % 20)
	n.rain_cool = 3.0 + float(absi(hash(String(p.id) + "r")) % 25)
	if absi(hash(String(p.id) + "u")) % 100 < 55 and String(p.get("job", "")) not in ["beat cop", "patrol officer"]:
		n.umbrella = _umbrella(absi(hash(String(p.id))) % UMBRELLA_COLS.size())
		n.umbrella.visible = false
		n.mover.add_child(n.umbrella)
	npcs[String(p.id)] = n
	_retag(n)

## a person's look, the same every time: their body and build, their outfit, a catalog face picked from their id
## the avenue (side / z places) or a view with fixed points (an airport, a region on foot)
func on_avenue() -> bool:
	return city == "nexus" or city == "neon"

func _spot(place: String, id: String) -> Vector3:
	var at := People.spot(place, id, _walk_x)
	return at if on_avenue() else at + origin

static func look_for(p: Dictionary) -> Dictionary:
	var body := String(p.body)
	var frame := { "slim": "nyx", "athletic": "cipher", "heavy": "goliath" }.get(String(p.build), "cipher") as String
	var look := CharacterStore.clean({ "frame": frame, "body": body, "name": String(p.name).left(18), "outfit": String(p.get("outfit", "")) })
	var faces: Array = Catalog.faces(body)
	if not faces.is_empty():
		look = CharacterStore.apply_face(look, String(faces[absi(hash(String(p.id))) % faces.size()].id))
	# the owner's Meshy people, never a built body (catalog.gd person_model; owner, Nov 28: "use the models i gave")
	look.model = Catalog.person_model(body, "npc-police" if People.is_police(p) else String(p.get("outfit", "")), String(p.id))
	return look

## the name tag: name and job once you've met (a "?" until then), ✉ when they're your errand's recipient, ! when
## they have an errand for you today
func _retag(n: Npc) -> void:
	var id := String(n.p.id)
	var met := bool(Memory.person(state, id).met)
	var e: Dictionary = state.errand
	var mark := ""
	if not e.is_empty() and String(e.to) == id:
		mark = "  ✉"
	elif met and not Memory.errand_offer(state, id, today(), present_ids()).is_empty():
		mark = "  !"
	n.tag.text = (String(n.p.name) + mark + "\n" + String(n.p.job)) if met else ("?" + mark)
	var a := Memory.affinity(state, id)
	n.tag.modulate = Color(1.0, 0.55, 0.5) if a < 0 else (Color(0.6, 1.0, 0.75) if a >= 30 else Color(0.95, 0.95, 1.0))
	if People.tier(n.p) == 3 and met:
		n.tag.text = "★ " + n.tag.text   # the story's own people

func present_ids() -> Array:
	var out: Array = []
	for id in npcs:
		if not (npcs[id] as Npc).leaving:
			out.append(id)
	return out

# --------------------------------------------------------------------------------------------- the frame
func step(dt: float) -> void:
	_resched -= dt
	if _resched <= 0.0:
		_resched = RESCHEDULE_S
		_schedule()
	_scare_cool = maxf(0.0, _scare_cool - dt)
	var gone: Array = []
	for id in npcs:
		var n: Npc = npcs[id]
		_step_one(n, dt)
		if n.leaving and Vector2(n.mover.position.x - n.goal.x, n.mover.position.z - n.goal.z).length() < 2.0:
			gone.append(id)
		if operator:
			n.tag.visible = n.mover.position.distance_to(operator.position) < TAG_R
	for id in gone:
		_end_chat_of(id)
		(npcs[id] as Npc).mover.queue_free()
		npcs.erase(id)
	_police(dt)
	_life(dt)

func _step_one(n: Npc, dt: float) -> void:
	var m: Node3D = n.mover
	n.scare = maxf(0.0, n.scare - dt)
	_react_step(n, dt)
	if n.look_t > 0.0 and n.scare <= 0.0:
		# stopped to look at what happened (a crash, a blast down the street, whoever just walked into them)
		n.look_t -= dt
		_face(m, n.look_at)
		m.idle_clip = "idle"
		m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
		return
	if busy and _panel and _panel.get_meta("npc", "") == String(n.p.id):
		_face(m, operator.position)
		m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
		return
	if not n.chat.is_empty() and String(n.chat.stage) == "talk" and n.scare <= 0.0:
		# turned to whoever they're talking to; the plain stand (a hand on the counter would face the avenue)
		var other: Npc = npcs.get(String(n.chat.b) if String(n.chat.a) == String(n.p.id) else String(n.chat.a))
		if other:
			_face(m, other.mover.position)
		m.idle_clip = "idle"
		m.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
		return
	# where to: a route stop, a beat end, or their place
	if not n.leaving and n.scare <= 0.0:
		match n.activity:
			"patrol":
				var beat: Array = n.p.get("beat", [-80.0, 80.0])
				var side := -1.0 if hash(String(n.p.id)) % 2 == 0 else 1.0
				n.goal = Vector3(side * (_walk_x - 1.0), 0, float(beat[n.leg % 2]))
				if not on_avenue():
					var home := _spot(n.place, String(n.p.id))
					n.goal = Vector3(home.x, 0, origin.z + float(beat[n.leg % 2]))
			"route":
				var stops: Array = n.p.get("route", [n.place])
				n.goal = _spot(String(stops[n.leg % stops.size()]), String(n.p.id))
	if not n.path.is_empty() and Vector2(n.goal.x - m.position.x, n.goal.z - m.position.z).length() < 0.8:
		n.goal = n.path.pop_front()
	var to := Vector2(n.goal.x - m.position.x, n.goal.z - m.position.z)
	if n.scare > 0.0:
		to = Vector2(m.position.x - operator.position.x, m.position.z - operator.position.z).normalized() * 10.0
	var walking := to.length() > 0.6
	# standing at their place they do the job (work_idle.gd); on the move, or between beat ends, the plain stand
	m.idle_clip = WorkIdle.clip_for(n.activity, String(n.p.get("job", ""))) if (not walking and not n.leaving and n.scare <= 0.0 and n.activity not in ["patrol", "route"]) else "idle"
	if not walking and not n.leaving:
		if n.activity in ["patrol", "route"]:
			n.wait += dt
			if n.wait > (2.0 if n.activity == "patrol" else 4.0):
				n.wait = 0.0
				n.leg += 1
		else:
			# at work: face the avenue (or whoever's talking to them)
			if operator and operator.position.distance_to(m.position) < 4.0:
				_face(m, operator.position)
			else:
				if on_avenue():
					m.heading = lerp_angle(m.heading, atan2(-signf(m.position.x), 0.0), minf(1.0, 4.0 * dt))
	var mag := 0.0
	if walking:
		mag = (1.0 if n.scare > 0.0 else 0.38) if n.activity != "route" else 0.5
		if _rain > RAIN_ON and n.umbrella == null and n.scare <= 0.0:
			mag = maxf(mag, 0.62)   # no umbrella: a hunched trot through the rain
		if not n.chat.is_empty():
			mag = maxf(mag, 0.5)   # off to see a friend: a purposeful walk
		if to.length() < 2.0:
			mag *= 0.6
	var stick := Vector2(to.x, -to.y).normalized() * mag if walking else Vector2.ZERO
	if walking:
		# room for the others on the way (they walked through each other, operators and NPCs pass, Nov 28)
		var push := Vector2.ZERO
		for o: Npc in npcs.values():
			if o == n:
				continue
			var d := Vector2(m.position.x - o.mover.position.x, m.position.z - o.mover.position.z)
			if d.length() < 0.9 and d.length() > 0.001:
				push += d.normalized() * (0.9 - d.length())
		if push != Vector2.ZERO:
			stick = (stick + Vector2(push.x, -push.y) * mag * 1.6).limit_length(maxf(mag, 0.3))
	m.step(dt, stick, Vector2.ZERO, false, false)
	m.visible = m.position.z >= _span.x - 2.0 and m.position.z <= _span.y + 2.0

func _face(m: Node3D, at: Vector3) -> void:
	m.heading = lerp_angle(m.heading, atan2(at.x - m.position.x, at.z - m.position.z), 0.25)

## the nearest named person within talking range of `pos`, or ""
func near(pos: Vector3) -> String:
	var best := ""
	var bd := TALK_R
	for id in npcs:
		var n: Npc = npcs[id]
		if n.leaving or not n.mover.visible:
			continue
		var d := Vector2(n.mover.position.x - pos.x, n.mover.position.z - pos.z).length()
		if d < bd:
			bd = d
			best = id
	return best

func label_for(id: String) -> String:
	var met := bool(Memory.person(state, id).met)
	return "TALK · " + (String(People.by_id(id).name).to_upper() if met else String(People.by_id(id).job).to_upper())

## shots on the avenue: named people within earshot are frightened (and like you less), and notoriety builds
func gunfire(at: Vector3) -> void:
	if _scare_cool > 0.0:
		return
	_scare_cool = 1.5
	var heard: Array = []
	for id in npcs:
		var n: Npc = npcs[id]
		if n.mover.position.distance_to(at) < 18.0:
			heard.append(id)
			if not People.is_police(n.p):
				n.scare = 4.0
	Memory.gunfire(state, heard, now())
	Memory.save_state(state)
	for id in heard:
		_retag(npcs[id])

# --------------------------------------------------------------------------------------------- reacting (reactions.gd)
var reacted: Array = []        # [id, kind, text] as said (the tests read it)

## something happened on the street: the people near enough react in their own way (the police shout it down), and the
## nearest couple say so out loud, a beat apart. Gunfire's memory and notoriety stay in gunfire().
func react(kind: String, at: Vector3, talkers := 2) -> void:
	var reach := float(Reactions.REACH.get(kind, 20.0))
	var near: Array = []
	for id in npcs:
		var n: Npc = npcs[id]
		if not n.mover.visible or n.leaving:
			continue
		var d := Vector2(n.mover.position.x - at.x, n.mover.position.z - at.z).length()
		if d > reach:
			continue
		near.append([d, n])
		var cop := People.is_police(n.p)
		match kind:
			"gunfire":
				if not cop:
					n.scare = maxf(n.scare, 4.0)
				else:
					n.look_t = 2.0
					n.look_at = at
			"explosion":
				if d < 14.0 and not cop:
					n.scare = maxf(n.scare, 5.0)
					if d < 9.0:
						var away := n.mover.position - at
						away.y = 0.0
						n.mover.knock(away.normalized() * (9.0 - d) * 0.8)
						if n.mover.rig and n.mover.rig.has_method("act"):
							n.mover.rig.act("stagger")
				else:
					n.look_t = 2.5
					n.look_at = at
			"crash":
				if n.scare <= 0.0:
					n.look_t = 2.2
					n.look_at = at
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var beat := 0.3
	var said := 0
	for e in near:
		if said >= talkers:
			break
		var n: Npc = e[1]
		if n.say_cool > 0.0 or n.say_in >= 0.0 or (busy and _panel and _panel.get_meta("npc", "") == String(n.p.id)):
			continue
		n.say_in = beat
		n.say_kind = kind
		beat += 0.7
		said += 1

## the operator walking into one of them: a flinch, a look, and their word on it; twice in a while and they like you a
## little less
func bump(id: String, sp := 1.5) -> void:
	var n: Npc = npcs.get(id)
	if n == null or not operator:
		return
	n.bump_cool = 1.5
	var again := _clock - n.bump_last < 25.0
	n.bump_last = _clock
	var away := n.mover.position - operator.position
	away.y = 0.0
	n.mover.knock((away.normalized() if away.length() > 0.01 else Vector3.RIGHT) * (1.0 + sp * 0.45))
	if n.mover.rig and n.mover.rig.has_method("act"):
		n.mover.rig.act("stagger" if sp > 4.0 else "hit")
	n.look_t = 1.6 if again else 1.0
	n.look_at = operator.position
	n.say_cool = 0.0
	n.say_in = 0.25
	n.say_kind = "bump_again" if again else "bump"
	if again:
		Memory.nudge(state, id, -1.0, "walked into them")
		Memory.save_state(state)

func _react_step(n: Npc, dt: float) -> void:
	n.say_cool = maxf(0.0, n.say_cool - dt)
	n.bump_cool = maxf(0.0, n.bump_cool - dt)
	if operator and n.bump_cool <= 0.0 and n.mover.visible and not busy:
		var d := Vector2(n.mover.position.x - operator.position.x, n.mover.position.z - operator.position.z)
		var v: Vector3 = operator.velocity if "velocity" in operator else Vector3.ZERO
		var sp := Vector2(v.x, v.z).length()
		if d.length() < 0.62 and sp > 0.8:
			bump(String(n.p.id), sp)
	if n.say_in >= 0.0:
		n.say_in -= dt
		if n.say_in < 0.0:
			shout(String(n.p.id), n.say_kind)

## a named person's word on what happened, in their tone and their own voice (a bubble, and the voiced line nearby)
func shout(id: String, kind: String) -> String:
	var n: Npc = npcs.get(id)
	if n == null or n.say_cool > 0.0:
		return ""
	n.say_cool = 3.0
	var tone := Reactions.tone_of(String(n.p.get("personality", "")), People.is_police(n.p))
	var text := Reactions.named_line(id, tone, kind, n.said_n, Reactions.strong())
	n.said_n += 1
	reacted.append([id, kind, text])
	_show_bubble(n, text, 2.6)
	if n.bubble.visible:
		n.tag.visible = false
	var meta: Dictionary = Talk.people_data().get("people", {}).get(id, {})
	var nm := String(meta.get("name", People.by_id(id).get("name", ""))).to_upper()
	var lid := Lines.find(nm, text)
	if lid != "" and operator:
		Sound.bark(Lines.path(lid), n.mover.position, operator.position)
	return text

## an officer on shift who sees high notoriety walks over; within reach they say their piece
func _police(dt: float) -> void:
	if busy or not operator:
		return
	if Memory.notoriety(state, now()) < Memory.NOTORIETY_COP:
		_cop_coming = ""
		return
	if _cop_coming == "" or not npcs.has(_cop_coming):
		_cop_coming = ""
		var best := 40.0
		for id in npcs:
			var n: Npc = npcs[id]
			if People.is_police(n.p) and not n.leaving and n.mover.position.distance_to(operator.position) < best:
				best = n.mover.position.distance_to(operator.position)
				_cop_coming = id
		if _cop_coming != "" and controls:
			controls.toast("%s is heading your way" % String(People.by_id(_cop_coming).name))
	if _cop_coming == "":
		return
	var cop: Npc = npcs[_cop_coming]
	cop.goal = operator.position + (cop.mover.position - operator.position).normalized() * 1.4
	cop.activity = "work"
	if cop.mover.position.distance_to(operator.position) < 2.2:
		var verdict := Memory.police_verdict(state, _cop_coming, now())
		profile = Gear.profile_load()
		var paid := 0
		if verdict == "fine":
			paid = Memory.pay_fine(profile)
			Gear.profile_save(profile)
		Memory.save_state(state)
		var who := _cop_coming
		_cop_coming = ""
		cop.activity = "patrol"
		_open(who, Talk.police_line(verdict) + ("  (−%d Nex)" % paid if paid > 0 else ""), true)

# --------------------------------------------------------------------------------------------- conversations
## TALK: the greeting (or an introduction), what they remember, and what you can say back
func talk(id: String) -> void:
	if not npcs.has(id):
		return
	var n: Npc = npcs[id]
	var kind := Memory.talk(state, id, today())
	var me := String(CharacterStore.load_look().get("name", "")).strip_edges()
	if me == "":
		me = "Operator"
	var lines: Array[String] = [Talk.greeting(n.p, state, hour(), me, profile)]
	if kind == "met":
		lines.append(Talk.intro(n.p, n.place))
	else:
		var r := Talk.remember(n.p, state)
		if r != "":
			lines.append(r)
	Memory.save_state(state)
	_retag(n)
	_open(id, " ".join(lines), false)

func _open(id: String, text: String, law: bool) -> void:
	_close()
	busy = true
	if controls:
		controls.visible = false
	var p: Dictionary = People.by_id(id)
	_panel = PanelContainer.new()
	_panel.set_meta("npc", id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.92)
	sb.border_color = Color(0.4, 0.75, 1.0, 0.6) if not law else Color(0.4, 0.5, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	# as wide as the screen allows (a phone in portrait is 540 logical pixels across)
	var half := minf(330.0, ui.get_viewport_rect().size.x * 0.5 - 12.0)
	_panel.offset_left = -half
	_panel.offset_right = half
	_panel.offset_top = -24
	_panel.offset_bottom = -24
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN   # as tall as what's said, standing on the bottom edge
	ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var head := Label.new()
	head.name = "Head"
	var a := Memory.affinity(state, id)
	head.text = "%s · %s   [%s %d]" % [String(p.name), String(p.job), Memory.band(a).to_upper(), a]
	head.add_theme_font_size_override("font_size", 18)
	head.modulate = Color(0.65, 0.85, 1.0)
	box.add_child(head)
	var say := Label.new()
	say.name = "Say"
	say.text = "“%s”" % text
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.custom_minimum_size = Vector2(half * 2.0 - 40.0, 0)
	say.add_theme_font_size_override("font_size", 17)
	box.add_child(say)
	var row := HFlowContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	box.add_child(row)
	if not law:
		_button(row, "How's work?", func(): _say(Talk.work_line(p, today())))
		_button(row, "Heard anything?", func(): _say(Talk.rumour(p, today())))
		# a rumour of a hidden unique encounter (encounters.gd), once the story has reached it: asking records the clue
		var pr := Gear.profile_load()
		var rum: Dictionary = Encounters.npc_rumour(pr, id)
		if not rum.is_empty():
			_button(row, "Strange stories?", func(): _strange(id))
		# asking them (people.json): the Fracture, this place, what they think of you, what is happening — voiced
		for ask in Talk.asks():
			var lid := Talk.topic_id(p, String(ask[0]), state, today(), profile)
			if lid != "":
				_button(row, String(ask[1]), func(): _say_line(lid))
		# a shopkeeper on shift sells from their counter (merchants.gd)
		if Merchants.keeps_shop(id) and npcs.has(id) and (npcs[id] as Npc).activity == "work":
			_button(row, "Browse — " + Merchants.stall(id), func(): _browse(id))
		# who they know out here today (street_life.gd)
		for t in Life.ties_of(id):
			var other := String(t[1]) if String(t[0]) == id else String(t[0])
			if npcs.has(other) and bool(Memory.person(state, other).met):
				var oname := String(People.by_id(other).name)
				_button(row, "About %s?" % Life.short(oname), func(): _say(Life.about(id, other, oname)))
				break
		var e: Dictionary = state.errand
		if not e.is_empty() and String(e.to) == id:
			_button(row, "Here — %s, from %s" % [String(e.item), String(People.by_id(String(e.from)).name).get_slice(" ", 0)], func(): _deliver(id))
		elif e.is_empty():
			_button(row, "Need a hand?", func(): _ask_errand(id))
		elif String(e.from) == id:
			_button(row, "About that errand…", func(): _say("%s is waiting on %s. Thanks for doing this." % [String(People.by_id(String(e.to)).name).get_slice(" ", 0), String(e.item)]))
	_button(row, "Bye" if not law else "Understood", _close)

func _strange(id: String) -> void:
	var says := [""]
	var lines := Encounters.with_profile(func(p: Dictionary) -> Array:
		var got: Dictionary = Encounters.npc_clue(p, id)
		if got.is_empty():
			got = Encounters.npc_rumour(p, id)
			says[0] = String(got.c.says) if not got.is_empty() else ""
			return []
		says[0] = String(got.c.says)
		return Encounters.record_clue(p, String(got.e), String(got.c.id)).toast)
	_say(String(says[0]))
	if not lines.is_empty() and _panel:
		var l := _panel.find_child("Say", true, false) as Label
		l.text += "\n\n" + "\n".join(PackedStringArray(lines))
	if not lines.is_empty():
		Sound.sfx("confirm", -6.0)

func _button(row: Control, text: String, f: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(f)
	row.add_child(b)

func _say(text: String) -> void:
	if _panel:
		(_panel.find_child("Say", true, false) as Label).text = "“%s”" % text

## a people line by id: its text, and its recording when the voice pack has one
func _say_line(id: String) -> void:
	_say(Talk.line_text(id))
	if Lines.has(id):
		Sound.voice_path(Lines.path(id))

func _ask_errand(id: String) -> void:
	var offer := Memory.errand_offer(state, id, today(), present_ids())
	if offer.is_empty():
		_say("I'm fine today, thanks." if Memory.affinity(state, id) >= 0 else "From you? No.")
		return
	Memory.take_errand(state, offer)
	Memory.save_state(state)
	var to: Dictionary = People.by_id(String(offer.to))
	_say("Could you take %s to %s? Should be over by %s. I'll make it worth your while — %d Nex." % [String(offer.item), String(to.name), String(People.places(city).get(String((npcs[String(offer.to)] as Npc).place) if npcs.has(String(offer.to)) else "", {}).get("label", "the avenue")), int(offer.reward)])
	for n in npcs.values():
		_retag(n)
	_refresh_buttons(id)

func _deliver(id: String) -> void:
	profile = Gear.profile_load()
	var e := Memory.deliver(state, id, profile)
	if e.is_empty():
		return
	var heat := float(People.by_id(String(e.from)).get("heat", 0.0))
	if heat > 0.0:
		Memory.add_notoriety(state, heat, now())   # a fixer's job: somebody noticed
	Gear.profile_save(profile)
	Memory.save_state(state)
	_say("Oh, brilliant — %s! Tell %s thanks. (+%d Nex)" % [String(e.item), String(People.by_id(String(e.from)).name).get_slice(" ", 0), int(e.reward)])
	if controls:
		controls.toast("Errand done · +%d Nex" % int(e.reward))
	for n in npcs.values():
		_retag(n)
	_refresh_buttons(id)

## rebuild the reply buttons after an errand changes hands (keep the line on screen)
func _refresh_buttons(id: String) -> void:
	var said := (_panel.find_child("Say", true, false) as Label).text
	_open(id, said.trim_prefix("“").trim_suffix("”"), false)

func _close() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	busy = false
	if controls:
		controls.visible = true

# --------------------------------------------------------------------------------------------- shops (merchants.gd)
## the counter: what they say, their wares at today's price for you, a haggle, back to talking
func _browse(id: String, said := "") -> void:
	var t := today()
	_open(id, said if said != "" else Merchants.pitch(state, id, t), false)
	if said == "":
		_speak(id, Merchants.pitch(state, id, t))
	var row := _panel.find_child("Row", true, false) as Control
	for c in row.get_children():
		c.queue_free()
	var prof := Gear.profile_load()
	var head := _panel.find_child("Head", true, false) as Label
	head.text += "   ·   %d Nex" % int(prof.get("nex", 0))
	var gear := Gear.load_save()
	for w in Merchants.wares(state, id, t):
		var owned: bool = String(w.kind) == "outfit" and String(w.id) in (gear.outfits as Array)
		var tag := ("owned" if owned else ("sold out" if int(w.left) <= 0 else "%d Nex%s" % [int(w.cost), ("" if int(w.cost) == int(w.price) else "  (was %d)" % int(w.price))]))
		var fx := String(Merchants.EFFECTS.get(String(w.get("effect", "")), {}).get("blurb", ""))
		if fx != "":
			fx += " for %d min" % int(w.get("minutes", 0))
		var label := "%s%s — %s%s" % ["★ " if bool(w.get("regulars", false)) else "", String(w.name), tag, ("\n" + fx + ("  · %d left" % int(w.left) if String(w.kind) == "ware" and int(w.left) > 0 else "")) if fx != "" else ""]
		var wid := String(w.id)
		_button(row, label, func(): _buy(id, wid))
		var b := row.get_child(row.get_child_count() - 1) as Button
		b.disabled = owned or int(w.left) <= 0
		# GTA: take it to go — it rides in your pockets for the quick menu (gear/pockets.gd, front/quick_menu.gd)
		if String(w.kind) == "ware" and Pockets.USE.has(String(w.get("effect", ""))) and int(w.left) > 0:
			_button(row, "   ↳ To go  ·  %d carried" % Pockets.count(prof, wid), func(): _to_go(id, wid))
	if Merchants.haggled(state, id, t) == "":
		_button(row, "Any chance of a deal?", func(): _haggle(id))
	_button(row, "← Talk", func(): talk(id))
	_button(row, "Bye", _close)

func _buy(id: String, ware: String) -> void:
	var prof := Gear.profile_load()
	var gear := Gear.load_save()
	var r := Merchants.buy(state, id, ware, today(), prof, now(), gear)
	if bool(r.ok):
		Gear.profile_save(prof)
		Gear.save(gear)
		Memory.save_state(state)
		Sound.sfx("confirm", -6.0)
		if controls:
			controls.toast("−%d Nex%s" % [int(r.paid), ("  ·  " + String(r.effect)) if String(r.effect) != "" else ""])
		if npcs.has(id):
			_retag(npcs[id])
	_browse(id, String(r.line))
	_speak(id, String(r.line))

func _to_go(id: String, ware: String) -> void:
	var prof := Gear.profile_load()
	var r := Pockets.to_go(state, id, ware, today(), prof, now())
	if bool(r.ok):
		Gear.profile_save(prof)
		Memory.save_state(state)
		Sound.sfx("confirm", -6.0)
		if controls:
			controls.toast("−%d Nex  ·  in your pocket (hold GEAR / M)" % int(r.paid))
		if npcs.has(id):
			_retag(npcs[id])
	_browse(id, String(r.line))

func _haggle(id: String) -> void:
	var r := Merchants.haggle(state, id, today())
	Memory.save_state(state)
	if npcs.has(id):
		_retag(npcs[id])
	_browse(id, String(r.line))
	_speak(id, String(r.line))

# --------------------------------------------------------------------------------------------- lives (street_life.gd)
## a person's line out loud, in their own voice (data/dialogue/street_life.json and people.json, tools/make_voices.py),
## when it is voiced and you're close enough to hear it; returns the recording's length (0: not played)
const HEAR_R := 11.0
func _speak(id: String, text: String, at := Vector3.INF) -> float:
	if operator and at.is_finite() and at.distance_to(operator.position) > HEAR_R:
		return 0.0
	var meta: Dictionary = Talk.people_data().get("people", {}).get(id, {})
	var nm := String(meta.get("name", People.by_id(id).get("name", ""))).to_upper()
	var lid := Lines.find(nm, text)
	if lid == "":
		return 0.0
	return Sound.voice_path(Lines.path(lid))

func _show_bubble(n: Npc, text: String, secs: float) -> void:
	n.bubble.text = text
	n.bubble_t = secs
	n.bubble.visible = operator == null or n.mover.position.distance_to(operator.position) < OVERHEAR_R

func _free_to_chat(n: Npc) -> bool:
	return n.chat.is_empty() and not n.leaving and n.scare <= 0.0 and n.mover.visible and n.activity not in ["patrol", "route"] \
		and not (busy and _panel and _panel.get_meta("npc", "") == String(n.p.id)) and String(n.p.id) != _cop_coming

## people's lives between them: start a conversation now and then between two who know each other (one off work walks
## over to the other), play the ones going on, and greet the operator in passing
func _life(dt: float) -> void:
	_clock += dt
	_weather(dt)
	for n in npcs.values():
		n.greet_cool = maxf(0.0, n.greet_cool - dt)
		if n.bubble_t > 0.0:
			n.bubble_t -= dt
			n.bubble.visible = n.bubble_t > 0.0 and (operator == null or n.mover.position.distance_to(operator.position) < OVERHEAR_R)
		if n.bubble.visible:
			n.tag.visible = false   # the bubble speaks for them; the name tag would sit under it
	_chat_cool -= dt
	if _chat_cool <= 0.0 and chats.size() < 2:
		_chat_cool = 5.0
		_try_chat()
	for c in chats.duplicate():
		_run_chat(c, dt)
	# in passing: someone who knows you says so (once in a while each)
	if operator and not busy:
		if _me == "":
			_me = String(CharacterStore.load_look().get("name", "")).strip_edges()
			if _me == "":
				_me = "Operator"
		var me := _me
		for id in npcs:
			var n: Npc = npcs[id]
			if n.greet_cool > 0.0 or not n.chat.is_empty() or n.leaving or n.bubble_t > 0.0:
				continue
			if n.mover.position.distance_to(operator.position) < 4.5:
				n.greet_cool = 150.0
				var line := Life.pass_line(state, id, String(n.p.get("personality", "")), me, hour())
				if line != "":
					_show_bubble(n, line, 2.8)

func _tie_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a

func _try_chat() -> void:
	if _rain > RAIN_ON:
		return   # nobody stops to chat in the rain
	var free: Array = []
	for id in npcs:
		if _free_to_chat(npcs[id]):
			free.append(id)
	var best: Array = []
	for t in Life.pairs(free):
		var k := _tie_key(String(t[0]), String(t[1]))
		if _clock - float(_tie_last.get(k, -CHAT_GAP)) < CHAT_GAP:
			continue
		best = t
		break
	if best.is_empty():
		return
	var a: Npc = npcs[String(best[0])]
	var b: Npc = npcs[String(best[1])]
	var d := a.mover.position.distance_to(b.mover.position)
	var walker := ""
	if d > 3.0:
		# someone who isn't tied to a counter walks over; two people both at work only talk across a few metres
		for pair in [[b, a], [a, b]]:
			var w: Npc = pair[0]
			if w.activity in ["sit", "shop", "wait", "play"]:
				walker = String(w.p.id)
				break
		if walker == "" and d > 7.0:
			return
	var k := _tie_key(String(best[0]), String(best[1]))
	var lines := Life.exchange(best, int(_tie_n.get(k, 0)))
	# now and then (every third talk) the talk turns to you, if one of them knows you (street_life.gd GOSSIP)
	var about_you := ""
	if int(_tie_n.get(k, 0)) % 3 == 1 or gossip_always:
		for knower in [String(best[0]), String(best[1])]:
			var topic := Life.gossip_topic(state, knower, Memory.notoriety(state, now()))
			if topic != "":
				var other := String(best[1]) if knower == String(best[0]) else String(best[0])
				lines = Life.gossip(topic, knower, other, int(_tie_n.get(k, 0)))
				about_you = knower
				break
	var c := { "a": String(best[0]), "b": String(best[1]), "lines": lines, "i": -1, "t": 0.0,
		"stage": "walk" if walker != "" else "talk", "walker": walker, "age": 0.0, "about_you": about_you }
	_tie_n[k] = int(_tie_n.get(k, 0)) + 1
	_tie_last[k] = _clock
	a.chat = c
	b.chat = c
	chats.append(c)
	if walker != "":
		var w: Npc = npcs[walker]
		var host: Npc = b if walker == String(a.p.id) else a
		_walk_to(w, host.mover.position, 1.3)

func _run_chat(c: Dictionary, dt: float) -> void:
	c.age = float(c.age) + dt
	if not npcs.has(String(c.a)) or not npcs.has(String(c.b)):
		_end_chat(c)
		return
	var a: Npc = npcs[String(c.a)]
	var b: Npc = npcs[String(c.b)]
	if a.leaving or b.leaving or a.scare > 0.0 or b.scare > 0.0 or float(c.age) > 60.0:
		_end_chat(c)
		return
	if String(c.stage) == "walk":
		var w: Npc = npcs[String(c.walker)]
		var host: Npc = b if String(c.walker) == String(c.a) else a
		if w.path.is_empty() and w.mover.position.distance_to(host.mover.position) < 2.4:
			c.stage = "talk"
		return
	c.t = float(c.t) - dt
	if float(c.t) > 0.0:
		return
	c.i = int(c.i) + 1
	var lines: Array = c.lines
	if int(c.i) >= lines.size():
		_end_chat(c)
		return
	var who: Npc = npcs.get(String(lines[c.i][0]))
	var text := String(lines[c.i][1])
	var secs := 2.4 + text.length() * 0.045
	if who:
		# in their own voice when you're near; the line lasts as long as the recording
		secs = maxf(secs, _speak(String(lines[c.i][0]), text, who.mover.position) + 0.3)
		_show_bubble(who, text, secs)
	c.t = secs + 0.35

func _end_chat(c: Dictionary) -> void:
	chats.erase(c)
	# they were talking about you and here you are
	var knower := String(c.get("about_you", ""))
	if knower != "" and int(c.i) >= 1 and operator and npcs.has(knower) and (npcs[knower] as Npc).mover.position.distance_to(operator.position) < 6.0:
		var kn: Npc = npcs[knower]
		_show_bubble(kn, Life.SPEAK_OF, maxf(2.5, _speak(knower, Life.SPEAK_OF, kn.mover.position) + 0.3))
	for id in [String(c.a), String(c.b)]:
		if npcs.has(id):
			var n: Npc = npcs[id]
			n.chat = {}
			if id == String(c.walker) and not n.leaving:
				_walk_to(n, _spot(n.place, id), 0.0)   # back to where they were

func _end_chat_of(id: String) -> void:
	if npcs.has(id) and not (npcs[id] as Npc).chat.is_empty():
		_end_chat((npcs[id] as Npc).chat)

## a walk on the avenue goes out to the sidewalk's walking line (where the beat cops walk, clear of café tables and
## doorways), along it, and in to `to` (stopping `short` of it); off the avenue, straight there
func _walk_to(n: Npc, to: Vector3, short: float) -> void:
	var from := n.mover.position
	var end := to
	if short > 0.0:
		var off := from - to
		off.y = 0.0
		end = to + (off.normalized() if off.length() > 0.1 else Vector3(1, 0, 0)) * short
	if not on_avenue():
		n.goal = end
		n.path = []
		return
	var lane := signf(to.x if absf(to.x) > 0.1 else from.x) * (_walk_x - 1.0)
	var lane_from := signf(from.x) * (_walk_x - 1.0)
	n.goal = Vector3(lane_from, 0, from.z)
	n.path = [Vector3(lane_from, 0, to.z), Vector3(lane, 0, to.z), Vector3(lerpf(lane, end.x, 0.65), 0, end.z)] if signf(lane) != signf(lane_from) else [Vector3(lane, 0, to.z), Vector3(lerpf(lane, end.x, 0.65), 0, end.z)]

# --------------------------------------------------------------------------------------------- the weather on them
## the rain (street_slice.gd rain_amount): umbrellas open, those without one and with nowhere they must be step in under
## the awnings by the shopfronts (and back out when it stops), the rest hurry; now and then someone says what they
## think of it, in their own voice if you're near (street_life.gd RAIN_LINES)
const UMBRELLA_COLS := [Color(0.08, 0.08, 0.1), Color(0.55, 0.08, 0.1), Color(0.1, 0.22, 0.45), Color(0.85, 0.75, 0.2), Color(0.12, 0.35, 0.22), Color(0.55, 0.55, 0.58)]
static var _umb_mesh: ArrayMesh
static var _umb_mats: Array = []

func _umbrella(ci: int) -> Node3D:
	if _umb_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 8
		var r := 0.56
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			var p0 := Vector3(cos(a0) * r, 0.0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
			var top := Vector3(0, 0.24, 0)
			# each panel bellies a little between its ribs
			var mid := (p0 + p1) * 0.5 * 0.96 + Vector3(0, 0.05, 0)
			for t in [[top, p0, mid], [top, mid, p1], [p0, mid, mid + Vector3(0, -0.02, 0)]]:
				for v in t:
					st.add_vertex(v)
		st.generate_normals()
		_umb_mesh = st.commit()
		var stick := CylinderMesh.new()
		stick.top_radius = 0.012
		stick.bottom_radius = 0.012
		stick.height = 0.85
		stick.radial_segments = 6
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		st2.append_from(stick, 0, Transform3D(Basis(), Vector3(0, -0.2, 0)))
		st2.commit(_umb_mesh)
		for c in UMBRELLA_COLS:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.roughness = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_umb_mats.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = _umb_mesh
	mi.set_surface_override_material(0, _umb_mats[ci])
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.1, 0.1)
	mi.set_surface_override_material(1, dark)
	mi.position = Vector3(0.12, 2.05, 0.08)
	mi.rotation = Vector3(0.08, 0, -0.1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _weather(dt: float) -> void:
	var r := float(rain_amount.call()) if rain_amount.is_valid() else 0.0
	_rain = r
	var wet := r > RAIN_ON
	for id in npcs:
		var n: Npc = npcs[id]
		if n.umbrella:
			n.umbrella.visible = wet and n.mover.visible
		# under the awnings: off-duty people with no umbrella (not at a counter, not walking a beat or a route)
		var should := wet and n.umbrella == null and n.activity in ["sit", "shop", "wait", "play"] and not n.leaving and n.chat.is_empty() and on_avenue()
		if should and not n.sheltering:
			n.sheltering = true
			var side := signf(n.mover.position.x) if absf(n.mover.position.x) > 0.5 else 1.0
			_walk_to(n, Vector3(side * (_walk_x + 2.4), 0, n.mover.position.z + float(absi(hash(id)) % 5) - 2.0), 0.0)
		elif not should and n.sheltering:
			n.sheltering = false
			if not n.leaving:
				_walk_to(n, _spot(n.place, id), 0.0)
		# a word about it, now and then, near you
		if wet:
			n.rain_cool -= dt
			if n.rain_cool <= 0.0 and operator and n.chat.is_empty() and n.bubble_t <= 0.0 and n.mover.position.distance_to(operator.position) < OVERHEAR_R:
				n.rain_cool = 70.0 + float(absi(hash(id + str(_rain_n))) % 60)
				_rain_n += 1
				var line := Life.rain_line(String(n.p.get("personality", "warm")), _rain_n)
				_show_bubble(n, line, maxf(2.8, _speak(id, line, n.mover.position) + 0.3))
