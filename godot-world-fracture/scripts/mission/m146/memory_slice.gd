extends Node
## Mission 146 — The Origin's Memory, played for real (owner Jan 1: "Yes" — one mission with its own place, its own boss
## mechanics, its own puzzles, its rewards): the story runner (aftershock.gd) hands this node every chapter of Mission 146
## whose data carries `slice` (tools/campaign/story/ch11.py), and it plays them in the Memory Vault (memory_vault.gd) on
## the rules of memory_rules.gd:
##   A  the opening plays in the Outer Chamber; the circular door opens at its end
##   B  "conduits"  — the three memory conduits, one at a time, the Memory Defenders coming while each charges
##   C  "goto"      — the first-memory platform; the Six Channels evidence goes into the codex
##   D  "chambers"  — walk into memory chambers A, B and C: each plays its recording (`parts` a / b / c)
##   E  "goto"      — Dr Voss's damaged terminal
##   F  "anchors"   — the three independent memory anchors: hold, then pick the original record over the reconstruction
##   G  "boss"      — the Memory Eater's three phases (`parts` p1 / p2 at the phases, the first two closing lines at III)
##   H–J the final memory, the second memory, the ending: cutscenes in the vault; the results go into the profile
## The vault's floor is handed to the operator and everything spawned in it (`ground_at` / `ground_below` wrapped while the
## mission is on); a respawn comes back inside.

const Rules := preload("res://scripts/mission/m146/memory_rules.gd")
const Vault := preload("res://scripts/mission/m146/memory_vault.gd")
const Codex := preload("res://scripts/mission/m146/codex.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Barks := preload("res://scripts/cinema/barks.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Choice := preload("res://scripts/cinema/choice.gd")
const EaterBody := preload("res://scripts/mission/m146/memory_eater_body.gd")
const MISSION := "146"

var r: Node                       # the runner (aftershock.gd)
var vault: Node3D
var rules: RefCounted
var quest: Dictionary = {}
var part := ""                    # the chapter's `slice`
var _ground0: Callable
var _below0: Callable
var _stalkers: Array = []
var _suppressors: Array = []
var _wave_t := 0.0
var _blink_t := 0.0
var _bark: Node
var _choice: Control
var _hud_blank := false
var _dupes: Array[Node3D] = []
var _relay_targets: Array = []
var _rings: Array[MeshInstance3D] = []
var _played := {}
var _arrived := false
var _rng := RandomNumberGenerator.new()
var done := false

func _init(runner: Node) -> void:
	r = runner
	_rng.seed = 1460

static func wants(def: Dictionary) -> bool:
	return String(def.get("mission", "")) == MISSION

# --------------------------------------------------------------------------------------------- the vault
## the vault is up and the operator inside it (the first time: at the Outer Chamber's spawn point)
func ensure_vault() -> void:
	if vault and is_instance_valid(vault) and vault.is_inside_tree():
		return
	if r.region == null:
		return
	rules = Rules.new()
	vault = Vault.new()
	r.region.world().add_child(vault)
	var at: Vector3 = _site()
	vault.keep = [r.operator, r.enemies, r.waypoint_node, r.boss, r.stage]
	vault.build(at, r.operator.obstacles, r.operator.ground_at)
	_ground0 = r.operator.ground_at
	_below0 = r.operator.ground_below
	var v := vault
	var g0 := _ground0
	var b0 := _below0
	r.operator.ground_at = func(x: float, z: float) -> float:
		return v.floor_y if is_instance_valid(v) and v.inside(x, z) else float(g0.call(x, z))
	r.operator.ground_below = func(x: float, z: float, y: float) -> float:
		if is_instance_valid(v) and v.inside(x, z):
			return v.floor_y
		return float(b0.call(x, z, y)) if b0.is_valid() else float(g0.call(x, z))
	put_operator(vault.spawn_point, PI)

## where the vault goes: the clearest, flattest ground in the region for its footprint (96 m across, 160 m deep along
## -z) — never over a town (its buildings would stand inside the halls), inside the bounds, nearer the operator if tied
func _site() -> Vector3:
	var op: Vector3 = r.operator.position
	var b: Rect2 = r.operator.bounds
	var g: Callable = r.operator.ground_at
	var best := Vector3(op.x, 0, op.z - 6.0)
	var best_score := INF
	var obs: Array = r.operator.obstacles
	var x0 := b.position.x + 52.0
	var x1 := b.end.x - 52.0
	var z0 := b.position.y + 166.0
	var z1 := b.end.y - 4.0
	if x1 <= x0 or z1 <= z0:
		return best
	var x := x0
	while x <= x1:
		var z := z0
		while z <= z1:
			var fp := AABB(Vector3(x - 50.0, -1000.0, z - 160.0), Vector3(100.0, 3000.0, 164.0))
			var hit := 0
			for a in obs:
				if (a as AABB).intersects(fp):
					hit += 1
			var lo := INF
			var hi := -INF
			for gx in [-46.0, 0.0, 46.0]:
				for gz in [0.0, -60.0, -120.0, -150.0]:
					var h := float(g.call(x + gx, z + gz))
					lo = minf(lo, h)
					hi = maxf(hi, h)
			var score := hit * 20.0 + (hi - lo) * 2.0 + Vector2(x - op.x, z - op.z).length() * 0.02
			if score < best_score:
				best_score = score
				best = Vector3(x, 0, z)
			z += 30.0
		x += 30.0
	return best

func put_operator(at: Vector3, heading := PI) -> void:
	r.operator.position = at + Vector3(0, 0.05, 0)
	r.operator.velocity = Vector3.ZERO
	if "heading" in r.operator:
		r.operator.heading = heading

## the mission is over or left: the floor goes back to the region's, the vault comes down
func teardown() -> void:
	if r and r.operator and _ground0.is_valid():
		r.operator.ground_at = _ground0
		if _below0.is_valid():
			r.operator.ground_below = _below0
	_clear_dupes()
	_clear_rings()
	# the Memory Eater does not follow you out of the vault (a mission's boss is freed by the next boss chapter only
	# when it is dead; one left standing here — a skipped fight — would stand in for the next mission's)
	if r and r.boss and is_instance_valid(r.boss) and r.boss.rules and String(r.boss.rules.def.get("name", "")) == "The Memory Eater":
		r.boss.queue_free()
		r.boss = null
	for t in _relay_targets:
		r.gunplay.targets.erase(t)
	_relay_targets.clear()
	if vault and is_instance_valid(vault):
		vault.queue_free()
	vault = null

func respawn_point() -> Vector3:
	if vault == null:
		return Vector3.INF
	match part:
		"boss":
			return vault.arena_entry
		"anchors":
			return vault.memory_platform
		"conduits", "chambers", "goto":
			return vault.memory_platform if vault.door_open() else vault.spawn_point
	return vault.spawn_point

# --------------------------------------------------------------------------------------------- the chapters
func begin(def: Dictionary) -> void:
	quest = def
	part = String(def.get("slice", ""))
	_arrived = false
	_wave_t = 3.0
	ensure_vault()
	match part:
		"conduits":
			_conduit_mark()
		"goto":
			r._set_waypoint(_goto_point(), true)
		"chambers":
			r._set_waypoint(vault.chamber_points.get(_next_chamber(), vault.memory_platform), true)
		"anchors":
			for i in Rules.ANCHORS:
				vault.set_pillar(vault.anchor_nodes[i], "idle")
			_anchor_mark()
		"boss":
			if not vault.gate_open():
				vault.open_gate()
			put_operator(vault.arena_entry, PI)
			r._summon_boss(String(def.get("boss", "colossus")))
			if r.boss:
				r.boss.position = vault.arena_center
				r.boss.rules.floor_frac = Rules.P1_FLOOR
				EaterBody.dress(r.boss)       # its own body of black crystal, not the borrowed hull's
				_make_dupes()
	refresh()

## a Mission 146 cutscene chapter: the memory it shows stands in the vault while its lines play
func scene_chapter(id: String) -> void:
	if vault == null:
		return
	match id:
		"A146H":
			# the six platforms light; the original custodians stand before the Origin
			for k in vault.markers.size():
				vault.set_marker(k, false, true, false)
			vault.show_figures(vault.arena_center, 6, 60.0, 9.0)
		"A146I":
			vault.show_figures(vault.arena_center, 1, 45.0, 0.01)      # Dr Voss's recording

func _goto_point() -> Vector3:
	return vault.terminal_point if String(quest.get("to_point", "")) == "terminal" else vault.memory_platform

## the opening's end (the runner calls it when 146A closes): the door opens
func opened() -> void:
	ensure_vault()
	if not vault.door_open():
		vault.open_door()
		Sound.sfx("confirm", -2.0)

func _next_chamber() -> String:
	for c in Rules.CHAMBERS:
		if not rules.chambers_seen.has(c):
			return c
	return "C"

func _conduit_mark() -> void:
	if rules.conduit < Rules.CONDUITS:
		r._set_waypoint(vault.conduits[rules.conduit], true)
		vault.set_pillar(vault.conduit_nodes[rules.conduit], "active")

func _anchor_mark() -> void:
	if rules.anchor < Rules.ANCHORS:
		r._set_waypoint(vault.anchors[rules.anchor], true)
		vault.set_pillar(vault.anchor_nodes[rules.anchor], "active")

func _near(p: Vector3, rad: float) -> bool:
	var o: Vector3 = r.operator.position
	return Vector2(o.x - p.x, o.z - p.z).length() <= rad

func _busy() -> bool:
	return (r.cutscene and r.cutscene.playing) or (_choice and _choice.visible) or String(r._closing) != ""

func step(dt: float, lead := true) -> void:
	if vault == null or not is_instance_valid(vault):
		return
	vault.step(dt)
	var o: Vector3 = r.operator.position
	vault.set_interior(vault.inside(o.x, o.z))
	if not lead:
		return
	if quest.is_empty() or String(r.quest.get("id", "")) != String(quest.get("id", "")) or _busy():
		return
	match part:
		"conduits":
			_conduits(dt)
		"goto":
			if not _arrived and _near(_goto_point(), 4.0):
				_arrived = true
				if String(quest.get("to_point", "")) == "terminal":
					_unlock("voss-warning")
				else:
					_unlock("six-channels")
					vault.show_figures(vault.memory_platform, 3, 40.0, 2.6)   # three custodians round the structure
				r._complete()
		"chambers":
			_chambers()
		"anchors":
			_anchors(dt)
		"boss":
			_boss(dt)
	_blink_stalkers(dt)
	_suppress_hud()
	if Engine.get_process_frames() % 10 == 0:
		refresh()

# --------------------------------------------------------------------------------------------- B: the conduits
func _conduits(dt: float) -> void:
	if rules.conduit >= Rules.CONDUITS:
		return
	var inside := _near(vault.conduits[rules.conduit], Rules.CONDUIT_RING)
	var ev: String = rules.conduits_step(dt, inside)
	if inside:
		_wave_t -= dt
		if _wave_t <= 0.0 and _hostiles() < 5:
			_wave_t = 9.0
			_defenders(rules.conduit)
	match ev:
		"conduit":
			vault.set_pillar(vault.conduit_nodes[rules.conduit - 1], "done")
			vault.light_channel()
			r.controls.toast("Conduit %d of 3 · NOVA has access through it" % rules.conduit)
			Sound.sfx("confirm", -3.0)
			_conduit_mark()
		"open":
			vault.set_pillar(vault.conduit_nodes[2], "done")
			vault.light_channel()
			vault.light_channel()
			vault.light_channel()
			r.controls.toast("The central archive illuminates")
			Sound.sfx("confirm", -1.0)
			r._set_waypoint(Vector3.ZERO, false)
			r._complete()

## the Memory Defenders, heavier with each conduit: sentinels, stalkers, a suppressor, a guardian on the last
func _defenders(i: int) -> void:
	var roster: Array = [["origin-sentinel", "origin-sentinel", "echo-stalker"],
		["origin-sentinel", "echo-stalker", "echo-stalker", "memory-suppressor"],
		["archive-guardian", "origin-sentinel", "echo-stalker", "memory-suppressor"]]
	for t in roster[clampi(i, 0, 2)]:
		_spawn(String(t), vault.spawn_ring[_rng.randi() % vault.spawn_ring.size()])

func _spawn(type: String, at: Vector3) -> RefCounted:
	var e: RefCounted = r.enemies.spawn(type, at + Vector3(_rng.randf_range(-2, 2), 0, _rng.randf_range(-2, 2)))
	e.state = Enemies.State.ENGAGE
	e.stays_down = true
	if type == "echo-stalker":
		_stalkers.append(e)
	elif type == "memory-suppressor":
		_suppressors.append(e)
	return e

func _hostiles() -> int:
	var n := 0
	for e in r.enemies.enemies:
		if e.team != 1 and e.state != Enemies.State.DOWN and e.target.alive():
			n += 1
	return n

## the Echo Stalkers "briefly disappear and reappear around the player"
func _blink_stalkers(dt: float) -> void:
	_blink_t -= dt
	if _blink_t > 0.0:
		return
	_blink_t = 3.5
	var keep: Array = []
	for e in _stalkers:
		if e.state == Enemies.State.DOWN or not e.target.alive():
			continue
		keep.append(e)
		if _rng.randf() < 0.6:
			var a := _rng.randf() * TAU
			var p: Vector3 = r.operator.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(4.0, 7.0)
			if vault.inside(p.x, p.z):
				r.gunplay.spark(e.mover.position + Vector3(0, 1, 0), false)
				e.mover.position = Vector3(p.x, vault.floor_y, p.z)
	_stalkers = keep

## the Memory Suppressors "disable portions of the Operator's HUD until destroyed": the minimap and the objective go
func _suppress_hud() -> void:
	var live := false
	for e in _suppressors:
		if e.state != Enemies.State.DOWN and e.target.alive():
			live = true
			break
	if live == _hud_blank:
		return
	_hud_blank = live
	for path in ["_gps", "_nav"]:
		var n: Variant = r.get(path)
		if n is CanvasItem:
			(n as CanvasItem).visible = not live
	if live:
		r.controls.toast("MEMORY SUPPRESSION · destroy the suppressor to restore your HUD")

# --------------------------------------------------------------------------------------------- D: the chambers
func _chambers() -> void:
	for c in Rules.CHAMBERS:
		var rect: Rect2 = vault.chambers[c]
		var o: Vector3 = r.operator.position
		if rect.has_point(Vector2(o.x, o.z)) and rules.enter_chamber(c):
			vault.show_figures(vault.chamber_points[c], { "A": 2, "B": 3, "C": 6 }[c], 30.0, 1.8 if c != "C" else 3.0)
			_play_part(c.to_lower(), vault.chamber_points[c])
			if rules.chambers_done():
				_unlock("internal-breach")
				r._set_waypoint(Vector3.ZERO, false)
				if r.cutscene.playing:
					r.cutscene.finished.connect(func(): r._complete(), CONNECT_ONE_SHOT)
				else:
					r._complete()
			else:
				r._set_waypoint(vault.chamber_points[_next_chamber()], true)
			return

## a named group of the chapter's lines (`parts`) as a scene where the operator stands, looking at `look`
func _play_part(key: String, look: Vector3) -> void:
	var ids: Array = (quest.get("parts", {}) as Dictionary).get(key, [])
	if ids.is_empty() or r.cutscene == null:
		return
	var beats: Array = r._beats(ids, look, 0.0)
	if not beats.is_empty():
		r.cutscene.play(beats, r.region.camera())

# --------------------------------------------------------------------------------------------- F: the anchors
func _anchors(dt: float) -> void:
	if rules.anchors_done():
		return
	var i: int = rules.anchor
	var inside := _near(vault.anchors[i], Rules.ANCHOR_RING)
	var other := false
	for k in Rules.ANCHORS:
		if k != i and vault.anchor_nodes[k] and _near(vault.anchors[k], Rules.ANCHOR_RING) and rules.anchor_state[k] == Rules.Anchor.DORMANT:
			other = true
	var ev: String = rules.anchors_step(dt, inside, other)
	# the redaction units come for the anchor while it is held
	if inside:
		_wave_t -= dt
		if _wave_t <= 0.0 and _hostiles() < 5:
			_wave_t = 10.0
			for t in ["memory-eraser", "redaction-unit", "origin-sentinel"] + (["archive-breaker"] if i == 2 else []):
				_spawn(String(t), vault.spawn_ring[_rng.randi() % vault.spawn_ring.size()])
	match ev:
		"interrupted":
			r.controls.toast("Two anchors at once: the check resets. Verify each record separately.")
		"verify":
			_ask_record(i)

func _ask_record(i: int) -> void:
	if _choice == null:
		_choice = Choice.new()
		r.add_child(_choice)
		_choice.chosen.connect(_on_record)
	var rec: Dictionary = Rules.RECORDS[i]
	var opts: Array = rules.anchor_options(i)
	var shown: Array = []
	for o in opts:
		shown.append([String(o[0]), String(o[1]), ""])
	r.controls.visible = false
	_choice.visible = true
	_choice.ask("%s\nTwo versions of this record. Which one is the original?" % String(rec.title), shown)

func _on_record(key: String) -> void:
	r.controls.visible = true
	var i: int = rules.anchor
	var res: String = rules.anchor_pick(key)
	match res:
		"restored":
			vault.set_pillar(vault.anchor_nodes[i], "done")
			r.controls.toast("Anchor %d restored · the original record holds" % (i + 1))
			Sound.sfx("confirm", -2.0)
		"corrupted":
			vault.set_pillar(vault.anchor_nodes[i], "lost")
			r.controls.toast("RECONSTRUCTION ACCEPTED · the anchor corrupts — a redaction squad answers. Hold it again.")
			Sound.sfx("buzzer", -2.0)
			for t in ["redaction-unit", "redaction-unit", "memory-eraser"]:
				_spawn(String(t), vault.spawn_ring[_rng.randi() % vault.spawn_ring.size()])
		"lost":
			vault.set_pillar(vault.anchor_nodes[i], "lost")
			r.controls.toast("Anchor %d's memory is lost for good" % (i + 1))
			Sound.sfx("buzzer", -1.0)
	if rules.anchors_done():
		vault.open_gate()
		r.controls.toast("Original memory restored · %d of 3 records intact" % rules.anchors_restored())
		r._set_waypoint(Vector3.ZERO, false)
		r._complete()
	else:
		_anchor_mark()

# --------------------------------------------------------------------------------------------- G: the Memory Eater
func _make_dupes() -> void:
	_clear_dupes()
	if r.boss == null or r.boss.body == null:
		return
	for k in Rules.DUPLICATES:
		var d := r.boss.body.duplicate() as Node3D
		vault.add_child(d)
		_dupes.append(d)
	_place_bodies()

func _clear_dupes() -> void:
	for d in _dupes:
		if is_instance_valid(d):
			d.queue_free()
	_dupes.clear()

## phase I: the real body and its two duplicates in a triangle round the centre, the real one at `real_slot`
func _place_bodies() -> void:
	if r.boss == null:
		return
	var c: Vector3 = vault.arena_center
	var slots: Array[Vector3] = []
	for k in 3:
		var a := -PI * 0.5 + k * TAU / 3.0 + _rng.randf_range(-0.3, 0.3)
		slots.append(Vector3(c.x + cos(a) * 9.0, vault.floor_y, c.z + sin(a) * 9.0))
	r.boss.position = slots[rules.real_slot]
	var j := 0
	for k in 3:
		if k == rules.real_slot or j >= _dupes.size():
			continue
		_dupes[j].global_position = slots[k]
		_dupes[j].global_rotation = r.boss.body.global_rotation
		j += 1

func _boss(dt: float) -> void:
	if r.boss == null or not is_instance_valid(r.boss) or r.boss.rules == null:
		return
	var br = r.boss.rules
	var frac := float(br.hull) / float(br.hull_max)
	match rules.boss_hull(frac):
		"phase2":
			_clear_dupes()
			r.boss.position = vault.arena_center
			_say_part("p2")
			r.controls.toast("FALSE HISTORY · activate the six original memory markers (the six-point sigil); the reconstructions heal it")
			for k in vault.markers.size():
				var m: Dictionary = rules.markers[k]
				vault.set_marker(k, true, bool(m.original), false)
		"phase3":
			var close: Array = quest.get("close", [])
			_say_ids(close.slice(0, 2))
			quest["close"] = close.slice(2)           # the runner plays the rest when the boss is contained
			r.controls.toast("THE ORIGINAL BREACH · destroy the three command relays, then hold the verification platform")
			for k in vault.markers.size():
				vault.set_marker(k, false, true, false)
			_make_relay_targets()
	match rules.phase:
		0:
			if rules.shuffle_step(dt):
				_place_bodies()
				r.gunplay.spark(vault.arena_center + Vector3(0, 2, 0), false)
			# the real one's core flickers out of step ("its inconsistent crystalline core")
			_flicker_core(true)
			if Engine.get_process_frames() % 240 == 0 and _hostiles() < 3:
				_spawn("echo-stalker", vault.arena_entry + Vector3(0, 0, -6))
		1:
			_flicker_core(false)
			var on := -1
			for k in vault.markers.size():
				if _near(vault.markers[k], Rules.MARKER_RING):
					on = k
					break
			var ev: String = rules.marker_step(dt, on)
			match ev:
				"original":
					vault.set_marker(on, true, true, true)
					r.controls.toast("Original memory %d of 6" % rules.originals_on)
					Sound.sfx("confirm", -4.0)
				"all":
					vault.set_marker(on, true, true, true)
					r.controls.toast("THE SIX ORIGINALS HOLD · it can be hurt again")
				"false":
					br.hull = minf(float(br.hull_max), float(br.hull) + float(br.hull_max) * Rules.FALSE_HEAL)
					r.controls.toast("A RECONSTRUCTION · the Memory Eater feeds on it")
					Sound.sfx("buzzer", -3.0)
		2:
			var on_pad := _near(vault.verify_point, Rules.PLATFORM_RING)
			var air: bool = not bool(r.operator.get("grounded")) if r.operator.get("grounded") != null else false
			var d := Vector2(r.operator.position.x - r.boss.position.x, r.operator.position.z - r.boss.position.z).length()
			var out: Dictionary = rules.breach_step(dt, on_pad, d, air)
			match String(out.event):
				"verified":
					vault.set_verify("on")
					r.controls.toast("INDEPENDENT VERIFICATION · the core is exposed")
				"open":
					r.controls.toast("The core opens")
				"shut":
					r.controls.toast("The core seals · keep clear of the distortions")
			if float(out.hit) > 0.0:
				r.enemies._hit_operator(float(out.hit), r.boss.position, false, null)
			if rules.relays_down() >= Rules.RELAYS and not rules.verified:
				vault.set_verify("ready" if not on_pad else "on")
			_draw_rings()
	br.floor_frac = rules.boss_floor()
	br.immune = rules.boss_immune()
	br.damage_mult = rules.boss_mult()
	if br.dead and rules.phase < 3:
		rules.contain()
		_clear_rings()
		_write_results(false)

func _flicker_core(real_only: bool) -> void:
	var core: MeshInstance3D = r.boss.get("_core")
	if core == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	core.visible = not real_only or fmod(t * 7.3, 1.0) > 0.22

func _make_relay_targets() -> void:
	_relay_targets.clear()
	for k in Rules.RELAYS:
		var p: Vector3 = vault.relays[k]
		var t := Gunplay.Target.new(AABB(p + Vector3(-1.2, 5.5, -1.2), Vector3(2.4, 3.0, 2.4)), Rules.RELAY_HP, vault.relay_nodes[k])
		t.set_meta("blood", Color(1.0, 0.3, 0.4))
		r.gunplay.targets.append(t)
		_relay_targets.append(t)
	if not r.gunplay.hit.is_connected(_on_relay_hit):
		r.gunplay.hit.connect(_on_relay_hit)

func _on_relay_hit(t: Gunplay.Target, damage: float, _head: bool) -> void:
	var k := _relay_targets.find(t)
	if k < 0:
		return
	if rules.relay_hit(k, damage):
		vault.set_relay(k, true)
		r.gunplay.targets.erase(t)
		r.controls.toast("Command relay down · %d of 3" % rules.relays_down())
		Sound.sfx("confirm", -3.0)

func _draw_rings() -> void:
	while _rings.size() < rules.distortions.size():
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.0
		tm.rings = 48
		mi.mesh = tm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.2, 1.0, 0.8)
		m.emission_enabled = true
		m.emission = Color(0.75, 0.2, 1.0)
		m.emission_energy_multiplier = 3.0
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vault.add_child(mi)
		_rings.append(mi)
	while _rings.size() > rules.distortions.size():
		_rings.pop_front().queue_free()
	for k in _rings.size():
		var rad := maxf(0.5, float(rules.distortions[k]))
		_rings[k].global_position = Vector3(r.boss.position.x, vault.floor_y + 0.3, r.boss.position.z)
		_rings[k].scale = Vector3(rad, 1.2, rad)

func _clear_rings() -> void:
	for m in _rings:
		if is_instance_valid(m):
			m.queue_free()
	_rings.clear()

func _say_part(key: String) -> void:
	_say_ids((quest.get("parts", {}) as Dictionary).get(key, []))

func _say_ids(ids: Array) -> void:
	if ids.is_empty():
		return
	if _bark == null:
		_bark = Barks.new()
		r.add_child(_bark)
	var delay := 0.0
	for id in ids:
		var lid := String(id)
		if delay <= 0.0:
			_bark.say(lid)
		else:
			get_tree().create_timer(delay).timeout.connect(_say_later.bind(lid))
		delay += 4.5

func _say_later(lid: String) -> void:
	if is_instance_valid(_bark):
		_bark.say(lid)

# --------------------------------------------------------------------------------------------- the objective line
func refresh() -> void:
	if r._objective == null or quest.is_empty() or rules == null or vault == null:
		return
	var t := String(quest.title)
	match part:
		"conduits":
			if rules.conduit < Rules.CONDUITS:
				var inside := _near(vault.conduits[rules.conduit], Rules.CONDUIT_RING)
				r._objective.text = "%s\nConduit %d / 3 · %s" % [t, rules.conduit + 1, ("establishing access %d%%" % int(rules.conduit_fraction() * 100.0)) if inside else "stand in its ring"]
		"goto":
			r._objective.text = "%s\n%s" % [t, String(quest.get("label", t))]
		"chambers":
			r._objective.text = "%s\nMemory chambers %d / 3" % [t, rules.chambers_seen.size()]
		"anchors":
			if rules.anchor < Rules.ANCHORS:
				var inside2 := _near(vault.anchors[rules.anchor], Rules.ANCHOR_RING)
				var hold := int(100.0 * float(rules.anchor_hold) / Rules.ANCHOR_HOLD)
				r._objective.text = "%s\nAnchor %d / 3 · %s" % [t, rules.anchor + 1, ("holding %d%%" % hold) if inside2 else "one at a time: stand in its ring"]
		"boss":
			match rules.phase:
				0:
					r._objective.text = "THE MEMORY EATER · I Reconstructed Identity\nFind the real one: its core flickers"
				1:
					r._objective.text = "THE MEMORY EATER · II False History\nOriginal memories %d / 6 · the six-point sigil only" % rules.originals_on
				2:
					if not rules.verified:
						r._objective.text = "THE MEMORY EATER · III The Original Breach\nRelays %d / 3%s" % [rules.relays_down(), " · hold the verification platform" if rules.relays_down() >= 3 else ""]
					else:
						r._objective.text = "THE MEMORY EATER · III The Original Breach\n%s" % ("THE CORE IS OPEN" if rules.core_open else "the core is sealed")
				_:
					r._objective.text = "THE MEMORY EATER · contained"

# --------------------------------------------------------------------------------------------- rewards and what carries on
func _unlock(id: String) -> void:
	var p: Dictionary = r._profile()
	if Codex.unlock(p, id):
		r._profile_save(p)
		Codex.card(r.controls, id)
		Sound.sfx("confirm", -4.0)

## the mission's end: the codex entries, the title, and what the later missions hear (`m146_*` in the profile)
func finish() -> void:
	_write_results(true)
	done = true

func _write_results(all: bool) -> void:
	var p: Dictionary = r._profile()
	for k in rules.results():
		p[k] = rules.results()[k]
	var titles: Array = p.get("titles", [])
	var title := "Keeper of the Original Record" if rules.anchors_restored() == Rules.ANCHORS else "Witness of the Origin"
	var fresh := not titles.has(title)
	if fresh:
		titles.append(title)
		p["titles"] = titles
	var codex_new: Array = []
	for id in (["memory-eater", "custodians-agreement", "witness-beyond"] if all else ["memory-eater"]):
		if Codex.unlock(p, id):
			codex_new.append(id)
	r._profile_save(p)
	if fresh:
		r.controls.toast("TITLE · %s" % title)
	for id in codex_new:
		r.controls.toast("CODEX · %s" % String(Codex.ENTRIES[id].title))

## what Mission 147 opens on, from this mission's results (memory_slice.gd's `later_line`, aftershock.gd shows it)
static func later_line(p: Dictionary) -> String:
	if not p.has("m146_anchors_restored"):
		return ""
	var n := int(p.m146_anchors_restored)
	if n >= 3:
		return "NOVA · The original memory holds in all three independent locations."
	if n == 0:
		return "NOVA · None of the anchors' records survived intact. We carry the custodians' memory on the Six Channels evidence alone."
	return "NOVA · The original memory holds in %d of three locations. What was lost in the vault stays lost." % n
