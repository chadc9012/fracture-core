extends Control
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## The Fracture Descent after Mission 01 — Act 1 (schedule step 11): fd-02 to fd-04 in the Verdant Forest (clear the patrols,
## trace the signal, walk to the treeline), fd-05 across the Shrouded Swamps (hold out in the fog, purge the Drowned Relay),
## fd-06 and fd-07 in Neon City (the Blackout Protocol terminal, then the Stitched Neon Core and the Lockdown Warden, the act boss). The
## chain, words and rewards are the web game's (src/game/quests.ts; shards 1:1 as XP and Nex). Each quest names its world:
## moving on rebuilds the region (region_3d.gd in PLAY mode) under the same operator, guns, troopers and gear; the
## cutscenes (cutscene.gd) carry the owner's recorded lines — Mara at the crash site, Dr Aris's World Anchor log at the
## terminal, Serik Vale's recording at the core, Vaelith's first contact as the act's last word. Progress is
## user://quests.json (and rides the cloud save).
##
## Online (Nov 22, online_story.gd): the players on the same chapter play it together — the first one in leads and runs
## it (`authority()`), the others see its troopers, progress, waypoint and boss, and finish the chapter when the leader
## does. On by default (CO-OP OPEN on the HUD; PRIVATE keeps you alone); alone it plays exactly as it did.

signal closed
## the main story goes on (Eldergrove, Mission 11) — main.gd swaps to the next story view
signal roll_on

const Region3D := preload("res://scripts/region_3d.gd")
const WildlifeView := preload("res://scripts/wildlife/wildlife_view.gd")
const Cutscene := preload("res://scripts/mission/cutscene.gd")
const Scenes := preload("res://scripts/cinema/scenes.gd")
const BossView := preload("res://scripts/combat/boss_view.gd")
const FractureSet := preload("res://scripts/vfx/fracture_set.gd")
const Boss := preload("res://scripts/combat/boss.gd")
var wildlife: Node3D
const Player := preload("res://scripts/player/operator_player.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Merchants := preload("res://scripts/npc/merchants.gd")
const MissionWeapons := preload("res://scripts/gear/mission_weapons.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const SAVE := "user://quests.json"
const REGION := "veridan"

## the chain, in the web game's words. `world` is the region (region_3d), `start` the POI the chapter stands at
const QUESTS := [
	{ "id": "fd-02", "title": "First Resonance", "world": "veridan", "start": "crash-site", "line": "Past the city limits the Verdant Forest is fractured too — its wildlife corrupted, aggressive, and drawn to you specifically.", "kind": "kills", "amount": 5, "label": "Clear the forest patrols", "xp": 150, "nex": 150 },
	{ "id": "fd-03", "title": "Broken Signal", "world": "veridan", "start": "crash-site", "line": "The signal isn't natural. Something built it, and it wants you to find the source.", "kind": "trace", "amount": 3, "label": "Trace the corrupted signal", "xp": 200, "nex": 200 },
	{ "id": "fd-04", "title": "Into the Shrouded Swamps", "world": "veridan", "start": "crash-site", "line": "The treeline ends where the fog begins — the Shrouded Swamps, the forest's corrupted twin.", "kind": "reach", "amount": 1, "label": "Leave the treeline behind", "xp": 120, "nex": 120 },
	{ "id": "fd-05", "title": "Crossing the Shrouded Swamps", "world": "swamps", "start": "ss-drowned-ruins", "line": "Bio-tech mutation thick enough to breathe. Something in the reeds is watching you cross.", "kind": "survive", "amount": 90, "label": "Hold out in the fog", "stage2": "Purge the Drowned Relay", "xp": 260, "nex": 260 },
	{ "id": "fd-06", "title": "Signals in the Static", "world": "neon-city", "start": "neon-underground", "line": "Neon City: the Syndicate's corporate war-machine, sold as civilization. You just tripped a wire.", "kind": "hack", "amount": 30, "label": "Pull off the Blackout Protocol", "xp": 220, "nex": 220 },
	{ "id": "fd-07", "title": "Full Lockdown", "world": "neon-city", "start": "aegis-quartermaster", "line": "Full lockdown. Every drone in the district is hunting one signature — a Resonant Carrier. You.", "kind": "core", "amount": 3, "label": "Breach the Stitched Neon Core", "xp": 320, "nex": 320 },
]
const ACT_END := "done"
## story co-op: open to the other players on your chapter (Online pref "story_coop"), the identity to use (tests give
## each view its own; the shared one when unset), the chapter's co-op node
var online := true
var net: Node
var coop: Node
var _coop_label: Label
var _coop_button: Button
var _boss_to := Vector3.INF
var _pending_done := ""

var region: Control
var operator: Node3D
var controls: Control
var gunplay: Node3D
var enemies: Node3D
var progress := { "done": [], "current": "fd-02", "kills": 0, "relay": 0, "timer": 0.0, "wave": 0, "stage": 0 }
var world_id := ""
## the deserts are the Fracture Raiders' ground: their grunts and brutes stand in for the Nexus scouts and elites there
## (enemies.gd "raider", "brute")
## Only the Wastelands: the script's fights there are raiders (Mission 44's gate road, the army's raider camps and the
## warlord's war-machine, R03 / R06); Ember's are the Choir and the foundry guard, the Crystal Badlands' the Ascendancy
const RAIDER_LANDS := ["wastelands"]
## the Wastelands' kills chapters end on the raider captain (enemies.gd "captain"): he comes out four kills from the end
## and the chapter waits for him
var _captain: RefCounted = null
var _captain_out := false

func _captain_alive() -> bool:
	return _captain != null and _captain.state != Enemies.State.DOWN and _captain.target.alive()

func _who(t: String) -> String:
	if world_id not in RAIDER_LANDS:
		return t
	return {"scout": "raider", "elite": "brute", "executor": "brute"}.get(t, t)
var cutscene: Control
var boss: Node3D
var scenarios: Control        # scenario_runner.gd
## the mission layer (ops_layer.gd, owner Nov 29: "feel like destiny and cyberpunk and war frame"): every combat
## chapter is a job — a fixer's contract and approach, a mission type, champions, the boss ward, a report and a chest
var ops: Control
var _terminal: Node3D
var _wave_t := 0.0
var _seen := {}           # cutscenes shown this session, by key
var quest: Dictionary = {}
var waypoint := Vector3.ZERO
var beacon: Node3D
var waypoint_node: Node3D
var _objective: Label
var _spawn_t := 0.0
var _rng := RandomNumberGenerator.new()
var _spawn_origin := Vector3.ZERO
var _done_panel: Control
var _dir := Vector3(1, 0, 0)     # the direction the trace and the swamp lie in
var _relays: Array[Vector3] = []
var _edge := Vector3.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 23
	_load()
	controls = TouchControls.new()
	var q0 := _quest_def(progress.current)
	_setup_world(String(q0.get("world", REGION)), String(q0.get("start", "crash-site")))
	add_child(controls)
	_objective = Label.new()
	_objective.position = Vector2(16, 122)   # under touch_controls' hull / weapon / ammo / grenade lines (HUD rule, Nov 16)
	_objective.add_theme_font_size_override("font_size", 16)
	_objective.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_objective.add_theme_constant_override("shadow_offset_x", 1)
	_objective.add_theme_constant_override("shadow_offset_y", 1)
	_objective.modulate = Color(0.95, 0.85, 0.5)
	add_child(_objective)
	var back := Button.new()
	_back_button = back
	back.text = "← GLOBE"
	back.position = Vector2(250, 8)   # right of the hull bar
	back.pressed.connect(func(): _save(); closed.emit())
	add_child(back)
	online = bool(load("res://scripts/net/online.gd").pref("story_coop", true)) and online
	_coop_button = Button.new()
	_coop_button.position = Vector2(370, 8)
	_coop_button.pressed.connect(_toggle_coop)
	add_child(_coop_button)
	_coop_label = Label.new()
	_coop_label.position = Vector2(16, 178)
	_coop_label.add_theme_font_size_override("font_size", 13)
	_coop_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	_coop_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(_coop_label)
	_coop_paint()
	cutscene = Cutscene.new()
	add_child(cutscene)
	ops = preload("res://scripts/mission/ops_layer.gd").new()
	add_child(ops)
	ops.setup(self)
	_begin(progress.current)

## the chain (the campaign runner, scripts/mission/campaign.gd, extends this with its own)
func _quests() -> Array:
	return QUESTS

func _save_path() -> String:
	return SAVE

func _first_id() -> String:
	return "fd-02"

func _quest_def(id: String) -> Dictionary:
	for q in _quests():
		if q.id == id:
			return q
	return {}

## the region a quest plays in, with the operator, guns, troopers, gear and (in the wilds) the wildlife on its ground
func _setup_world(world: String, start_poi: String) -> void:
	world_id = world
	region = Region3D.new()
	region.set_anchors_preset(Control.PRESET_FULL_RECT)
	region.closed.connect(func(): closed.emit())
	add_child(region)
	move_child(region, 0)
	var start: Vector2 = Vector2(495.0, -235.0)
	for poi in Data.map(world).get("pois", []):
		if poi.id == start_poi:
			start = Vector2(poi.x, poi.z)
	region.show_region(world, start, Region3D.Mode.PLAY)
	# the map's waypoint, if it's on this region (waypoint_beacon.gd)
	beacon = load("res://scripts/nav/waypoint_beacon.gd").new()
	region.world().add_child(beacon)
	beacon.setup(region, controls, world)
	operator = Player.new()
	region.world().add_child(operator)
	var half: float = region.span() * 0.5 - 20.0
	operator.bounds = Rect2(-half, -half, half * 2.0, half * 2.0)
	operator.ground_at = func(x: float, z: float) -> float: return region.ground(x, z)
	operator.ground_below = func(x: float, z: float, y: float) -> float: return region.ground_below(x, z, y)
	operator.surface_at = func(x: float, z: float) -> String: return region.surface(x, z)
	operator.obstacles = region.building_boxes()
	operator.position = region.stand_point()
	operator.civilian = false   # the armour is for the fights (streetwear in the city)
	operator.build()
	# what the shopkeepers sold you (merchants.gd): well fed, caffeinated, plated — for a while of real time
	var buffs := Merchants.apply_to(operator, Gear.profile_load(), int(Time.get_unix_time_from_system()))
	if not (buffs.labels as Array).is_empty() and controls and controls.has_method("toast"):
		controls.toast.call_deferred(" · ".join(PackedStringArray(buffs.labels)))
	operator.attach_camera(region.camera())
	region.camera().current = true
	_gps = preload("res://scripts/nav/gps.gd").attach(self, region, operator)   # the GPS (owner, Nov 18)
	_nav = NavMarkers.attach(self, region, controls)      # Destiny's nav markers (owner, Dec 1)
	gunplay = Gunplay.new()
	region.world().add_child(gunplay)
	gunplay.setup(operator, operator.obstacles)
	enemies = Enemies.new()
	region.world().add_child(enemies)
	enemies.setup(operator, gunplay)
	enemies.goal_done.connect(func(line: String): controls.toast(line))
	wildlife = null
	if world in ["veridan", "swamps"]:
		# the wilds' wildlife (scripts/wildlife/): herds, a wolf pack, a bear, a panther, the raptor overhead, water life
		wildlife = WildlifeView.new()
		region.world().add_child(wildlife)
		wildlife.setup(operator, gunplay, func(x: float, z: float) -> float: return region.ground(x, z), func(x: float, z: float) -> bool: return region.over_water(x, z), 7)
		wildlife.water_level = region.water_level()
		wildlife.set_night(float(region._style.get("night", 0.0)) > 0.5)
	enemies.operator_down.connect(func(): _respawn_t = 5.0)
	var gear := Gear.load_save()
	gunplay.set_loadout(Gear.loadout(gear))
	enemies.hull_max = (Enemies.HULL_MAX + Gear.hull_bonus(gear) + Progression.hull_bonus(Gear.profile_load())) * float(enemies.gunplay.feats.get("hull", 1.0) if enemies.gunplay else 1.0)   # armour and level
	enemies.level = Progression.level_for(int(Gear.profile_load().get("xp", 0)))   # hostiles meet the operator at its level
	OutfitLook.apply(operator.rig, Gear.outfit(str(gear.get("outfit", ""))))
	gunplay.killed.connect(_on_kill)
	_spawn_origin = operator.position
	# the trace, the swamp edge, the relay, the terminal and the core all lie out from where you stand, toward the map's edge
	_dir = Vector3(1, 0, 0.35).normalized()
	_relays.clear()
	# each relay keeps RELAY_MARGIN inside the map: the third used to run past the edge and be clamped onto it, and since
	# the Dec 5 coast reshaping that edge is a cliff over a beach — its guards stood on two levels a player could not
	# reach between, and fd-03 could not be finished on a fresh save. A relay past the line slides back along its own.
	for i in 3:
		var side := Vector3(0, 0, (i - 1) * 40.0)
		var dist := 90.0 + i * 110.0
		var inner := half - RELAY_MARGIN
		# …and on foot from the one before: no step on the way steeper than a body climbs (the third, pulled in off the
		# coast, first landed on a plateau a cliff above the second — the walk there stalled)
		var from: Vector3 = _relays[i - 1] if i > 0 else _spawn_origin
		var fallback := -1.0
		while dist > 40.0:
			var p := _spawn_origin + _dir * dist + side
			if absf(p.x) <= inner and absf(p.z) <= inner:
				if fallback < 0.0:
					fallback = dist
				if _walkable(from, p):
					break
			dist -= 10.0
		if dist <= 40.0 and fallback > 0.0:
			dist = fallback      # nothing walkable on the line: the first spot inside the map, as before
		_relays.append(_on_ground(_spawn_origin + _dir * dist + side))
	_edge = _on_ground(_spawn_origin + _dir * minf(520.0, half - 40.0))
	if wildlife:
		# the forest's dens, nests and crag keep off the mission's ground: the relays, the far edge and every POI
		var keep: Array[Vector2] = []
		for p in _relays:
			keep.append(Vector2(p.x, p.z))
		keep.append(Vector2(_edge.x, _edge.z))
		for poi in Data.map(world).get("pois", []):
			keep.append(region.local_point(float(poi.x), float(poi.z)))
		wildlife.populate(Vector2(operator.position.x, operator.position.z), 160.0, keep)
	_guards.clear()
	_terminal = null
	boss = null
	waypoint_node = null
	# the Unique Scenarios (scenarios.gd, owner Nov 28): bonus quests that offer themselves when odd conditions line up
	scenarios = preload("res://scripts/mission/scenario_runner.gd").new()
	add_child(scenarios)
	scenarios.setup(self)

## where a quest's site stands: out along the chapter's direction, on land, inside the map — the relay 120 m into the
## swamp, the terminal and the core 60 m into the city so they stay among the blocks
func _site(dist: float) -> Vector3:
	# the farthest point along the line whose whole walk from the start stays on land
	var best := _on_ground(_spawn_origin + _dir * 20.0)
	var d := 10.0
	while d <= dist:
		var p := _on_ground(_spawn_origin + _dir * d)
		if region.over_water(p.x, p.z):
			break
		best = p
		d += 10.0
	return best

var _gps: Control
var _nav: Control
var _back_button: Button
var _hud_hidden := false

func _scene_on() -> bool:
	return cutscene != null and cutscene.playing

## a cutscene is a film: the HUD (hull, ammo, objective, the GPS, the buttons, the touch pad) steps out while it plays
## and comes back when it ends (owner, Nov 22: "Stage everything" — the shots had the minimap over the faces)
func _hud_for_scene() -> void:
	var on := _scene_on()
	if on == _hud_hidden:
		return
	_hud_hidden = on
	for n in [controls, _objective, _coop_button, _coop_label, _gps, _back_button, beacon]:
		if n != null and is_instance_valid(n):
			n.visible = not on
func _teardown_world() -> void:
	_coop_stop()
	if ops:
		ops.abort()
	if scenarios:
		scenarios.queue_free()
		scenarios = null
	if _gps:
		_gps.queue_free()
		_gps = null
	if _nav:
		_nav.queue_free()
		_nav = null
	if region:
		region.queue_free()
		region = null
	operator = null
	gunplay = null
	enemies = null
	wildlife = null
	boss = null
	_terminal = null
	waypoint_node = null
	_guards.clear()

## a quest in another region: rebuild the world there (the cutscene, HUD and controls stay)
func _travel(world: String, start_poi: String) -> void:
	_teardown_world()
	_setup_world(world, start_poi)
	Sound.sfx("portal", -4.0)

## where a downed operator comes back: the last relay locked (not the chapter's start, up to 400 m back)
func _respawn_point() -> Vector3:
	if not quest.is_empty() and String(quest.kind) == "trace" and int(progress.relay) > 0:
		return _on_ground(_relays[mini(int(progress.relay), 3) - 1] - _dir * 15.0)
	if not quest.is_empty() and String(quest.kind) == "reach":
		return _on_ground(_relays[2] - _dir * 15.0)
	return _spawn_origin

func _on_ground(p: Vector3) -> Vector3:
	var half: float = region.span() * 0.5 - 25.0
	var q := Vector3(clampf(p.x, -half, half), 0, clampf(p.z, -half, half))
	# never inside a building or hard against one (Mission 02's stairwell marker sat inside a Nexus tower, Nov 23: the
	# nearest spot with 4 m of open ground round it)
	if operator and not _open_ground(q):
		var found := false
		for rad: float in [5.0, 8.0, 12.0, 16.0, 22.0, 30.0]:
			for k in 12:
				var c := q + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * rad
				if absf(c.x) < half and absf(c.z) < half and _open_ground(c):
					q = c
					found = true
					break
			if found:
				break
	q.y = region.ground(q.x, q.z)
	return q

## how far inside the map's edge a relay stays (the swamp edge itself sits 40 m in)
const RELAY_MARGIN := 45.0
## the steepest rise a straight walk may meet: metres up (or down) per WALK_STEP metres along the ground
const WALK_RISE := 1.6
const WALK_STEP := 3.0

## a straight walk from `a` to `b` over the region's ground meets no step steeper than WALK_RISE per WALK_STEP, no water
## and nothing standing in the way (a 20 m crag sat on the line to the third relay: the walk there stalled against it)
func _walkable(a: Vector3, b: Vector3) -> bool:
	if operator:
		for bx in operator.obstacles:
			var box: AABB = bx
			if box.size.y < 1.2:
				continue
			var ya: float = region.ground(a.x, a.z) + 1.0
			var yb: float = region.ground(b.x, b.z) + 1.0
			if box.intersects_segment(Vector3(a.x, ya, a.z), Vector3(b.x, yb, b.z)) != null:
				return false
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var n := maxi(1, int(ceil(flat.length() / WALK_STEP)))
	var prev: float = region.ground(a.x, a.z)
	var wl: float = region.water_level()
	for k in range(1, n + 1):
		var t := float(k) / n
		var gy: float = region.ground(lerpf(a.x, b.x, t), lerpf(a.z, b.z, t))
		if absf(gy - prev) > WALK_RISE * (flat.length() / n) / WALK_STEP or gy < wl:
			return false
		prev = gy
	return true

## where a guard of `center` stands, toward bearing `a`: on dry ground near the center's own height. The ring at 12 m
## used to put guards wherever it landed — since the Dec 5 coast reshaping the fd-03 source's ring dropped one scout
## under the sea (-2 m) and set one on a 17 m cliff, so no one could reach them and the chapter could not be finished.
## Tries the 12 m ring, then nearer and further rings round from that bearing; never under water, at most GUARD_RISE
## above or below the center, 4 m clear of the other guards; the center's own open ground if nothing fits.
const GUARD_RISE := 3.0
func _guard_spot(center: Vector3, a: float) -> Vector3:
	var wl: float = region.water_level()
	var cy: float = region.ground(center.x, center.z)
	for rad: float in [12.0, 9.0, 15.0, 7.0, 18.0]:
		for k in 12:
			var b := a + (k / 2) * (TAU / 12.0) * (1.0 if k % 2 == 0 else -1.0)
			var p := _on_ground(center + Vector3(cos(b), 0, sin(b)) * rad)
			if p.y > wl + 0.3 and absf(p.y - cy) <= GUARD_RISE and _apart(p):
				return p
	return _on_ground(center + Vector3(cos(a), 0, sin(a)) * 4.0)

## at least 4 m from the guards already out (near a map edge the ring's points clamp onto one spot)
func _apart(p: Vector3) -> bool:
	for e in _guards:
		if Vector2(e.mover.position.x - p.x, e.mover.position.z - p.z).length() < 4.0:
			return false
	return true

## no obstacle box within 4 m of p (on the map plane)
func _open_ground(p: Vector3) -> bool:
	for b in operator.obstacles:
		var bx: AABB = b
		if bx.size.y < 1.2:
			continue   # kerbs and low planters are stepped over
		var dx := maxf(maxf(bx.position.x - p.x, p.x - bx.end.x), 0.0)
		var dz := maxf(maxf(bx.position.z - p.z, p.z - bx.end.z), 0.0)
		if dx * dx + dz * dz < 16.0:
			return false
	return true

# --------------------------------------------------------------------------------------------- the chain
func _begin(id: String) -> void:
	_coop_stop()
	quest = _quest_def(id)
	if quest.is_empty():
		_chapter_done()
		return
	if gunplay:
		gunplay.resupply()     # every chapter starts on full ammo
	if String(quest.world) != world_id:
		_travel(String(quest.world), String(quest.start))
	controls.toast("%s · %s" % [String(quest.id).to_upper(), quest.title])
	_captain = null
	_captain_out = false
	if id == "fd-02":
		# Mara's crash-site line, recorded (audio/voices)
		Sound.voice("mara-crash-site")
	_opening(id)
	_wave_t = 0.0
	match String(quest.kind):
		"survive":
			if int(progress.stage) == 0:
				_set_waypoint(Vector3.ZERO, false)
				_spawn_t = 2.0
			else:
				_set_waypoint(_site(120.0), true)
				_spawn_guards_at(waypoint)
		"hack":
			_set_waypoint(_site(60.0), true)
			_place_terminal(waypoint)
		"core":
			_set_waypoint(_site(60.0), true)
			_place_terminal(waypoint, true)
			if int(progress.wave) >= int(quest.amount) and boss == null:
				_summon_warden()
		"kills":
			_set_waypoint(Vector3.ZERO, false)
			_spawn_t = 1.0
		"trace":
			_set_waypoint(_relays[mini(int(progress.relay), 2)], true)
			if int(progress.relay) >= 3:
				# picked up at the source (a reload, or back from the globe): its guards are there again
				_spawn_guards()
		"reach":
			_set_waypoint(_edge, true)
	_refresh()
	_coop_start()
	if ops:
		# after a subclass's own _begin has placed its waypoint, boss and talker
		call_deferred("_ops_begin")

func _ops_begin() -> void:
	if ops and authority() and not quest.is_empty() and region != null:
		ops.begin(quest, String(quest.get("mission", quest.get("id", ""))), world_id)

func _set_waypoint(p: Vector3, on: bool) -> void:
	waypoint = p
	if waypoint_node:
		waypoint_node.queue_free()
		waypoint_node = null
	if not on:
		return
	waypoint_node = Node3D.new()
	region.world().add_child(waypoint_node)
	waypoint_node.position = p
	NavMarkers.mark(waypoint_node, "OBJECTIVE", Color(0.75, 0.55, 1.0), "objective", 2.5)     # Destiny's nav marker
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 1.2
	cm.height = 60.0
	mi.mesh = cm
	mi.position.y = 30.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.3, 1.0, 0.35)
	m.emission_enabled = true
	m.emission = Color(0.6, 0.3, 1.0)
	m.emission_energy_multiplier = 2.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	waypoint_node.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.3, 1.0)
	l.light_energy = 3.0
	l.omni_range = 18.0
	l.position.y = 2.0
	waypoint_node.add_child(l)

func _on_kill(_t: Variant) -> void:
	_clue_on_kill()
	if quest.is_empty():
		return
	if quest.kind == "kills":
		progress.kills = int(progress.kills) + 1
		if int(progress.kills) >= int(quest.amount) and not _captain_alive():
			_complete()
	_refresh()

## the unique encounters' clues (encounters.gd): a kill can turn up a combat clue, standing near a place a world / site
## clue; checked against the POIs without the profile, which is read only when one is in reach
func _clue_on_kill() -> void:
	if world_id == "" or not gunplay or not Encounters.combat_in(world_id):
		return
	var kind := String(gunplay.gun().element) if not gunplay.guns.is_empty() else "BALLISTIC"
	var w := world_id
	for l in Encounters.with_profile(func(p: Dictionary) -> Array: return Encounters.on_kill(p, w, kind)):
		controls.toast(String(l))

var _clue_seen := {}
func _clue_sense() -> void:
	if world_id == "" or not operator or not region:
		return
	var o: Vector2 = region.origin()
	var at := Vector2(operator.position.x + o.x, operator.position.z + o.y)
	for pl in Encounters.near(world_id, at):
		var k := "%s:%s" % [pl.e, pl.c]
		if _clue_seen.has(k):
			continue
		_clue_seen[k] = true
		var w := world_id
		for l in Encounters.with_profile(func(p: Dictionary) -> Array: return Encounters.sense(p, w, at)):
			controls.toast(String(l))

var _guards: Array = []      # the source's guards: fd-03 is done when all three are down
var _respawn_t := 0.0

func _complete() -> void:
	var id := String(quest.id)
	if id in progress.done:
		return
	if coop and coop.leader:
		coop.send("done", { "id": id })
	progress.done.append(id)
	if ops:
		ops.finish(int(quest.get("nex", 150)))
	var p := Gear.profile_load()
	var res := Progression.grant(p, "quest", int(quest.nex), int(quest.xp), "%s complete" % String(quest.title))
	Gear.profile_save(p)
	# a quest drops from the elite pool, and a Fracture Descent chapter pays its exotic (gear/mission_weapons.gd)
	var gear := Gear.load_save()
	var xw := MissionWeapons.grant_extra(gear, id, Gear.operator_power(gear, int(p.level)))
	if not xw.is_empty():
		Gear.save(gear)
		res.lines.append("RELIC · %s (%d power)" % [String(xw.name), int(xw.power)])
	var it := Gear.roll_drop(gear, "elite", randf(), Gear.operator_power(gear, int(p.level)), randi())
	if not it.is_empty():
		Gear.save(gear)
		res.lines.append("LOOT · %s" % Gear.drop_text(it))
	for l in res.lines:
		controls.toast(String(l))
	Sound.sfx("confirm", -3.0)
	var i := 0
	var qs := _quests()
	for q in qs:
		if q.id == id:
			break
		i += 1
	progress.current = String(qs[i + 1].id) if i + 1 < qs.size() else ACT_END
	progress.kills = 0
	progress.relay = 0
	progress.timer = 0.0
	progress.wave = 0
	progress.stage = 0
	_save()
	_begin(progress.current)

func _chapter_done() -> void:
	_set_waypoint(Vector3.ZERO, false)
	_objective.text = "Act 1 complete."
	if _done_panel:
		return
	if not _seen.has("act-end"):
		_seen["act-end"] = true
		# the act's last word: Vaelith, somewhere in the Ember Peaks (the owner's recording)
		var look := operator.position + Vector3(0, 0, -30)
		cutscene.play([
			Cutscene.beat("NOVA", "Massive life-form on the long-range scan. Thermal reading is impossible. It appears to be burning without consuming oxygen.", 5.0, look, { "orbit": { "radius": 14.0, "height": 6.0, "deg0": 200.0, "deg1": 240.0 } }),
			Cutscene.beat("Vaelith · the Ember Peaks", "", 7.0, look, { "voice": "vaelith-first-contact", "orbit": { "radius": 11.0, "height": 4.0, "deg0": 240.0, "deg1": 290.0 } }),
			Cutscene.beat("NOVA", "That was not a Fracture creature. It can wait. The signal from the source points deeper into the forest: Eldergrove.", 4.0, look, { "orbit": { "radius": 16.0, "height": 8.0, "deg0": 290.0, "deg1": 320.0 } }),
		], region.camera())
		cutscene.finished.connect(_chapter_done, CONNECT_ONE_SHOT)
		return
	_done_panel = PanelContainer.new()
	_done_panel.set_anchors_preset(Control.PRESET_CENTER)
	_done_panel.position = Vector2(-200, -80)
	var v := VBoxContainer.new()
	_done_panel.add_child(v)
	var t := Label.new()
	t.text = "THE FRACTURE DESCENT COMPLETE\nthe lockdown is broken · the road out of Nexus is open\nNext: Chapter 2 — The Voice and the Map"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	v.add_child(t)
	var b := Button.new()
	b.text = "CONTINUE THE STORY"
	b.custom_minimum_size = Vector2(340, 48)
	b.pressed.connect(func(): _save(); roll_on.emit())
	v.add_child(b)
	var g := Button.new()
	g.text = "BACK TO THE CITY"
	g.custom_minimum_size = Vector2(340, 40)
	g.pressed.connect(func(): _save(); closed.emit())
	v.add_child(g)
	add_child(_done_panel)

func _refresh() -> void:
	if quest.is_empty():
		return
	var d := Vector2(waypoint.x - operator.position.x, waypoint.z - operator.position.z).length()
	match String(quest.kind):
		"kills":
			_objective.text = "%s\n%s · %d / %d" % [quest.title, quest.label, int(progress.kills), int(quest.amount)]
		"trace":
			if int(progress.relay) < 3:
				_objective.text = "%s\nRelay %d / 3 · %d m" % [quest.title, int(progress.relay) + 1, int(d)]
			else:
				_objective.text = "%s\nBreak the source: %d / 3 guards down" % [quest.title, _guards_down()]
		"reach":
			_objective.text = "%s\n%s · %d m" % [quest.title, quest.label, int(d)]
		"survive":
			if int(progress.stage) == 0:
				_objective.text = "%s\n%s · %d / %d s" % [quest.title, quest.label, int(progress.timer), int(quest.amount)]
			else:
				_objective.text = "%s\n%s · %d / 3 guards down · %d m" % [quest.title, String(quest.get("stage2", quest.label)), _guards_down(), int(d)]
		"hack":
			_objective.text = "%s\n%s · %d / %d s%s" % [quest.title, quest.label, int(progress.timer), int(quest.amount), "" if d < 9.0 else " · terminal %d m" % int(d)]
		"core":
			if boss:
				_objective.text = "%s\nTHE LOCKDOWN WARDEN · break its frame" % quest.title
			else:
				_objective.text = "%s\n%s · wave %d / %d%s" % [quest.title, quest.label, mini(int(progress.wave) + 1, int(quest.amount)), int(quest.amount), "" if d < 14.0 else " · core %d m" % int(d)]

# --------------------------------------------------------------------------------------------- the frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if region == null or enemies == null:
		return
	_hud_for_scene()
	if cutscene and cutscene.playing:
		# the scene plays; the world idles under it
		enemies.step(dt)
		if boss:
			boss.step(dt)
		return
	enemies.step(dt)
	if coop:
		coop.step(dt)
		if Engine.get_process_frames() % 15 == 0:
			_coop_label.text = String(coop.hud_lines()).strip_edges()
	if boss:
		boss.echo = not authority()
		boss.step(dt)
		if region == null or enemies == null:
			# the boss went down in that step and the next chapter moved the story to another world
			return
		if boss and boss.echo and _boss_to != Vector3.INF:
			boss.position = boss.position.lerp(_boss_to, minf(1.0, dt * 8.0))
	if wildlife:
		wildlife.step(dt)
	controls.show_hull(enemies.hull / enemies.hull_max, enemies.hurt, enemies.down, enemies.shield_frac(), enemies.hull_max, enemies.shield_max)
	_board_objective()
	if Engine.get_process_frames() % 30 == 0:
		_clue_sense()
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			operator.position = enemies.respawn_point(_respawn_point()) if enemies else _respawn_point()
			if gunplay:
				gunplay.resupply()
			operator.velocity = Vector3.ZERO
	operator.step(dt, controls.move, controls.take_look(), controls.take_jump(), controls.sprint, controls.crouch)
	if beacon:
		beacon.step(dt, operator)
	if controls.take_next():
		gunplay.next_weapon()
	gunplay.step(dt, region.camera(), controls.fire, controls.take_reload(), Vector2(operator.velocity.x, operator.velocity.z).length())
	var g = gunplay.gun()
	controls.weapon_name.text = g.display_name()
	controls.ammo.text = ("RELOADING" if g.reloading > 0.0 else g.ammo_text())
	if scenarios and authority():
		scenarios.step(dt)
	if ops and authority():
		ops.step(dt)
	if quest.is_empty():
		return
	if _pending_done != "" and not _busy():
		var pd := _pending_done
		_pending_done = ""
		coop_done(pd)
	if not authority():
		# the leader runs the chapter; this screen shows where it stands
		if Engine.get_process_frames() % 10 == 0:
			_refresh()
		return
	match String(quest.kind):
		"kills":
			# patrols come out of the trees two at a time until the count is met
			_spawn_t -= dt
			if world_id in RAIDER_LANDS and not _captain_out and int(progress.kills) >= int(quest.amount) - 4:
				_captain_out = true
				var a := _rng.randf() * TAU
				_captain = enemies.spawn("captain", _on_ground(operator.position + Vector3(cos(a), 0, sin(a)) * 30.0))
				_captain.state = Enemies.State.ALERT
				_captain.timer = 0.3
				controls.toast("The raider captain is coming for you")
				_refresh()
			elif _spawn_t <= 0.0 and _alive() < 2 and int(progress.kills) + _alive() < int(quest.amount) + 1:
				_spawn_patrol(_rng.randf() < 0.75)
				_spawn_t = 6.0
		"trace":
			var d := Vector2(waypoint.x - operator.position.x, waypoint.z - operator.position.z).length()
			# a relay locks once its upload is done (ops_layer.gd MOBILE DEFENSE: stand on it under fire)
			if int(progress.relay) < 3 and _near(waypoint, 6.0) and (ops == null or not authority() or ops.relay_upload(dt)):
				progress.relay = int(progress.relay) + 1
				controls.toast("Relay %d locked · the signal runs on" % int(progress.relay))
				if int(progress.relay) < 3:
					_set_waypoint(_relays[int(progress.relay)], true)
				else:
					_spawn_guards()
					controls.toast("The source is guarded")
				_save()
			elif int(progress.relay) >= 3 and _guards.size() == 3 and _guards_down() >= 3:
				# counted from the guards themselves: the kill counter only catches up on the next enemy step, so
				# checking it from the kill signal missed the third guard and left the chapter stuck
				_complete()
				return
			_refresh()
		"reach":
			var d2 := Vector2(waypoint.x - operator.position.x, waypoint.z - operator.position.z).length()
			if _near(waypoint, 8.0):
				_complete()
			elif Engine.get_process_frames() % 15 == 0:
				_refresh()
		"survive":
			if int(progress.stage) == 0:
				# the fog: patrols keep coming out of the reeds until the timer runs out
				progress.timer = float(progress.timer) + dt
				_spawn_t -= dt
				if _spawn_t <= 0.0 and _alive() < 3:
					_spawn_patrol(_rng.randf() < 0.7)
					_spawn_t = 8.0
				if float(progress.timer) >= float(quest.amount):
					progress.stage = 1
					progress.timer = 0.0
					controls.toast("The fog thins · the Drowned Relay is close")
					_set_waypoint(_site(120.0), true)
					_spawn_guards_at(waypoint)
					_save()
				if Engine.get_process_frames() % 10 == 0:
					_refresh()
			elif _guards.size() == 3 and _guards_down() >= 3:
				_complete()
				return
		"hack":
			var d3 := Vector2(waypoint.x - operator.position.x, waypoint.z - operator.position.z).length()
			if _near(waypoint, 9.0):
				progress.timer = float(progress.timer) + dt
				_wave_t -= dt
				if _wave_t <= 0.0:
					# the Syndicate's drones answer the breach: heat rises
					_wave_t = 10.0
					progress.wave = int(progress.wave) + 1
					for k in 3:
						var a := _rng.randf() * TAU
						var e: RefCounted = enemies.spawn(_who("drone" if k < 2 else "scout"), _on_ground(waypoint + Vector3(cos(a), 0, sin(a)) * 26.0))
						e.state = Enemies.State.ENGAGE
						e.stays_down = true
					controls.toast("HEAT %d · the district answers" % mini(int(progress.wave), 5))
				if float(progress.timer) >= float(quest.amount):
					_hack_done()
					return
			if Engine.get_process_frames() % 10 == 0:
				_refresh()
		"core":
			var d4 := Vector2(waypoint.x - operator.position.x, waypoint.z - operator.position.z).length()
			if boss == null and int(progress.wave) < int(quest.amount) and _near(waypoint, 14.0):
				_wave_t -= dt
				if _wave_t <= 0.0 and _alive() == 0:
					progress.wave = int(progress.wave) + 1
					_wave_t = 14.0
					_spawn_core_wave(int(progress.wave))
					controls.toast("LOCKDOWN · wave %d of %d" % [int(progress.wave), int(quest.amount)])
					_save()
			elif boss == null and int(progress.wave) >= int(quest.amount) and _alive() == 0:
				_core_breached()
				return
			if Engine.get_process_frames() % 10 == 0:
				_refresh()
			# the lockdown is fought at the core: a hostile that has ended up far from it (lost behind the city's
			# blocks — an elite idled 117 m off and the core never opened, Nov 23) is dropped back in at its edge
			if boss == null and Engine.get_process_frames() % 90 == 0 and authority():
				var k := 0
				for e in enemies.enemies:
					if e.team != 1 and e.state != Enemies.State.DOWN and e.target.alive():
						var off: Vector3 = e.mover.position - waypoint
						if Vector2(off.x, off.z).length() > 70.0:
							var a := atan2(off.z, off.x) + k * 0.5
							e.mover.position = _on_ground(waypoint + Vector3(cos(a), 0, sin(a)) * 30.0)
							e.state = Enemies.State.ENGAGE
							k += 1

## the source: a marksman and two scouts guard it (once; they stay down when shot, they don't respawn into it)
func _spawn_guards() -> void:
	if not _guards.is_empty() or not authority():
		return
	# the marker stays over the source until it's broken (picked up after a reload you start back at the crash site)
	_set_waypoint(_relays[2], true)
	for k in 3:
		var a := k * TAU / 3.0
		var e: RefCounted = enemies.spawn(_who("marksman" if k == 0 else "scout"), _guard_spot(_relays[2], a))
		e.stays_down = true      # a shot guard stays down (they used to stand again 8 s later)
		_guards.append(e)

func _guards_down() -> int:
	var n := 0
	for e in _guards:
		if e.state == Enemies.State.DOWN or e.fell:
			n += 1
	return n

func _alive() -> int:
	var n := 0
	for e in enemies.enemies:
		# the hostiles only: another player's body here (story co-op) is on your side
		if e.team != 1 and e.state != Enemies.State.DOWN and e.target.alive():
			n += 1
	return n

func _spawn_patrol(scout: bool) -> void:
	if not authority():
		return
	var a := _rng.randf() * TAU
	var at := _on_ground(operator.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(28.0, 42.0))
	var e: RefCounted = enemies.spawn(_who("scout" if scout else "executor"), at)
	e.state = Enemies.State.ALERT
	e.timer = 0.3
	_refresh()

# --------------------------------------------------------------------------------------------- saving
func _load() -> void:
	var f := FileAccess.open(_save_path(), FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			progress.merge(d, true)
	var ids: Array[String] = [ACT_END]
	for q in _quests():
		ids.append(String(q.id))
	if progress.current not in ids:
		progress.current = _first_id()

func _save() -> void:
	var f := FileAccess.open(_save_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(progress))

static func chapter_cleared() -> bool:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if not f:
		return false
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d is Dictionary and d.get("current", "") == ACT_END

# --------------------------------------------------------------------------------------------- Act 1 past the forest
## the openings: a short scene the first time a quest starts this session (the owner's recordings where there is one)
func _opening(id: String) -> void:
	if _seen.has(id) or cutscene == null:
		return
	_seen[id] = true
	var look := operator.position
	match id:
		"fd-02":
			# Mission 06's arrival, the owner's scene 06A (scripts/cinema/scenes.gd): NOVA at the tree line, Scout Mira
			cutscene.play(Scenes.descent_beats(["06A"], look, 10.0), region.camera())
		"fd-03":
			# 06B on the root path and 06C at the ancient roots: Mira, and the signal beneath them
			cutscene.play(Scenes.descent_beats(["06B", "06C"], look, 120.0), region.camera())
		"fd-05":
			cutscene.play([
				Cutscene.beat("NOVA", String(quest.line), 5.0, look, { "orbit": { "radius": 9.0, "height": 3.0, "deg0": 20.0, "deg1": 70.0 } }),
				Cutscene.beat("NOVA", "Hold out until the fog thins, then find the Drowned Relay. It is what the signal was feeding.", 4.5, look, { "orbit": { "radius": 7.0, "height": 2.5, "deg0": 70.0, "deg1": 110.0 } }),
			], region.camera())
		"fd-06":
			cutscene.play([
				Cutscene.line("M11_001", look, { "orbit": { "radius": 9.0, "height": 3.5, "deg0": 200.0, "deg1": 250.0 } }),
				Cutscene.line("M11_002", look, { "orbit": { "radius": 7.0, "height": 2.5, "deg0": 250.0, "deg1": 280.0 } }),
				Cutscene.beat("NOVA", "The Blackout Protocol terminal is in the Underlink. Stay on it while I pull the archive — the district will notice.", 4.5, look, { "orbit": { "radius": 7.0, "height": 2.5, "deg0": 280.0, "deg1": 310.0 } }),
			], region.camera())
		"fd-07":
			cutscene.play([
				Cutscene.beat("NOVA", String(quest.line), 5.0, look, { "orbit": { "radius": 10.0, "height": 4.0, "deg0": 0.0, "deg1": 50.0 } }),
				Cutscene.beat("NOVA", "The Stitched Neon Core is ahead. Hold the breach through the lockdown; something older than the Syndicate is waiting behind it.", 4.5, look, { "orbit": { "radius": 7.0, "height": 2.5, "deg0": 50.0, "deg1": 90.0 } }),
			], region.camera())

## the relay's guards (fd-05) stand around the given point: a marksman and two scouts, down for good when shot
func _spawn_guards_at(at: Vector3) -> void:
	if not _guards.is_empty() or not authority():
		return
	for k in 3:
		var a := k * TAU / 3.0
		var e: RefCounted = enemies.spawn(_who("marksman" if k == 0 else "scout"), _guard_spot(at, a))
		e.stays_down = true
		_guards.append(e)

## the terminal (fd-06) or the core (fd-07): a pillar with a lit face
func _place_terminal(at: Vector3, core := false) -> void:
	if _terminal:
		return
	_terminal = Node3D.new()
	region.world().add_child(_terminal)
	_terminal.position = at
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 2.6, 0.8) if not core else Vector3(4.0, 7.0, 4.0)
	mi.mesh = bm
	mi.position.y = bm.size.y * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.12, 0.16)
	m.metallic = 0.6
	m.roughness = 0.35
	mi.material_override = m
	_terminal.add_child(mi)
	var face := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.2, 0.8, 0.1) if not core else Vector3(3.2, 5.0, 0.2)
	face.mesh = fm
	face.position = Vector3(0, bm.size.y * 0.6, bm.size.z * 0.5 + 0.02)
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.1, 0.9, 1.0) if not core else Color(1.0, 0.3, 0.6)
	em.emission_enabled = true
	em.emission = em.albedo_color
	em.emission_energy_multiplier = 3.0
	face.material_override = em
	_terminal.add_child(face)
	var l := OmniLight3D.new()
	l.light_color = em.albedo_color
	l.light_energy = 2.5
	l.omni_range = 14.0
	l.position.y = bm.size.y * 0.7
	_terminal.add_child(l)
	operator.obstacles.append(AABB(at + Vector3(-bm.size.x * 0.5, 0, -bm.size.z * 0.5), bm.size))
	if core:
		# the Stitched Neon Core is fed by conduits from four pylons, crystals grown where the Fracture seeps through
		var rng := RandomNumberGenerator.new()
		rng.seed = 707
		for i in 4:
			var a2 := TAU * i / 4.0 + PI * 0.25
			var foot := _on_ground(at + Vector3(cos(a2), 0, sin(a2)) * 14.0)
			# a pylon, and the cable from its head to the core's crown, overhead
			FractureSet.conduit(region.world(), foot, foot + Vector3(0, 7.0, 0), Color(1.0, 0.3, 0.6), 0.3)
			FractureSet.conduit(region.world(), foot + Vector3(0, 7.0, 0), at + Vector3(0, 7.2, 0), Color(1.0, 0.3, 0.6))
		FractureSet.crystals(region.world(), at, 12.0, 6, Color(1.0, 0.35, 0.65), rng, operator.ground_at)
		FractureSet.floating_ruins(region.world(), at, 10.0, 5, rng, Color(0.2, 0.18, 0.24))

## fd-06 done: the terminal gives up Dr Aris's World Anchor log (the owner's recording), then the quest pays
func _hack_done() -> void:
	if _seen.has("fd-06-log"):
		return
	_seen["fd-06-log"] = true
	var look: Vector3 = waypoint
	cutscene.play([
		Cutscene.beat("NOVA", "Archive open. One file survived the purge: a research log, stamped World Anchor Project.", 4.0, look, { "orbit": { "radius": 7.0, "height": 2.5, "deg0": 180.0, "deg1": 220.0 }, "look_up": 1.8 }),
		Cutscene.beat("Dr Aris · World Anchor log", "", 9.0, look, { "voice": "dr-aris-world-anchor-log", "orbit": { "radius": 5.5, "height": 2.0, "deg0": 220.0, "deg1": 270.0 }, "look_up": 1.8 }),
		Cutscene.beat("NOVA", "So the Fracture was anchored on purpose. Somebody built the thing that broke the world.", 4.0, look, { "orbit": { "radius": 8.0, "height": 3.0, "deg0": 270.0, "deg1": 300.0 }, "look_up": 1.8 }),
	], region.camera())
	cutscene.finished.connect(_complete, CONNECT_ONE_SHOT)

## fd-07: the lockdown's waves at the core, heavier each time
func _spawn_core_wave(n: int) -> void:
	if not authority():
		return
	var roster: Array = [["drone", "drone", "scout"], ["scout", "scout", "marksman", "drone"], ["elite", "marksman", "scout", "drone", "drone"]]
	var types: Array = roster[clampi(n - 1, 0, roster.size() - 1)]
	for k in types.size():
		var a := _rng.randf() * TAU
		var e: RefCounted = enemies.spawn(_who(String(types[k])), _on_ground(waypoint + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(22.0, 32.0)))
		e.state = Enemies.State.ENGAGE
		e.stays_down = true      # a wave is beaten when it is down, it does not stand again

## the core breached: Serik Vale's recording (the owner's), then the Lockdown Warden wakes — the act boss. (Vyrak was
## the act boss until Nov 23; the owner: he is a hidden unique encounter only, unique_encounters.json U09.)
func _core_breached() -> void:
	if _seen.has("fd-07-core"):
		return
	_seen["fd-07-core"] = true
	var look: Vector3 = waypoint
	cutscene.play([
		Cutscene.beat("NOVA", "Core open. There is a recording wired into it — Vanguard, old. Serik Vale.", 4.0, look, { "orbit": { "radius": 12.0, "height": 4.0, "deg0": 160.0, "deg1": 200.0 }, "look_up": 3.0 }),
		Cutscene.beat("Serik Vale · recording", "", 9.0, look, { "voice": "serik-vale-warning", "orbit": { "radius": 9.0, "height": 3.5, "deg0": 200.0, "deg1": 250.0 }, "look_up": 3.0 }),
		Cutscene.beat("Serik Vale · recording", "If the Anchor wakes again, don't let the system make the choice for you.", 4.0, look, { "orbit": { "radius": 9.0, "height": 3.5, "deg0": 250.0, "deg1": 280.0 }, "look_up": 3.0 }),
		Cutscene.beat("NOVA", "Something under the core just powered up. The lockdown has a warden, and it has your signature.", 4.0, look + Vector3(0, 0, -20), { "orbit": { "radius": 16.0, "height": 5.0, "deg0": 60.0, "deg1": 110.0 }, "look_up": 2.5 }),
		Cutscene.beat("NOVA", "It is calling every drone in the district. Break the frame and the lockdown dies with it.", 4.0, look + Vector3(0, 0, -20), { "orbit": { "radius": 13.0, "height": 4.5, "deg0": 110.0, "deg1": 150.0 }, "look_up": 2.5 }),
	], region.camera())
	_summon_warden()
	cutscene.finished.connect(func(): controls.toast("THE LOCKDOWN WARDEN"), CONNECT_ONE_SHOT)

const ACT_BOSS := "lockdown-warden"

func _summon_warden() -> void:
	if boss:
		return
	boss = BossView.new()
	region.world().add_child(boss)
	var at := _on_ground(waypoint + Vector3(0, 0, -20.0))
	boss.setup(ACT_BOSS, at, operator, gunplay, enemies, operator.ground_at)
	boss.obstacles = operator.obstacles
	boss.heading = PI
	boss.toast = func(t: String) -> void: controls.toast(t)
	boss.killed.connect(_on_warden_down)
	Sound.sfx("roar", -2.0)

## the Warden down: the lockdown breaks; the boss pays as a story clear (boss_clears, like a Rift Gate clear)
func _on_warden_down(_id: String, reward: Dictionary) -> void:
	var p := Gear.profile_load()
	var clears: Dictionary = p.get("boss_clears", {})
	var first: bool = not clears.has(ACT_BOSS)
	var res := Progression.grant(p, "boss", int(reward.nex) / (1 if first else 3), int(reward.xp) / (1 if first else 3), "The Lockdown Warden")
	clears[ACT_BOSS] = int(clears.get(ACT_BOSS, 0)) + 1
	p.boss_clears = clears
	Gear.profile_save(p)
	for l in res.lines:
		controls.toast(String(l))
	var look: Vector3 = boss.position
	cutscene.play([
		Cutscene.beat("NOVA", "Frame down. The lockdown is losing the thread — drones are dropping out of the hunt one by one.", 4.0, look, { "orbit": { "radius": 14.0, "height": 5.0, "deg0": 40.0, "deg1": 100.0 }, "look_up": 2.0 }),
		Cutscene.beat("NOVA", "Neon City just forgot your signature. Let us not give it a reason to remember.", 4.0, look, { "orbit": { "radius": 11.0, "height": 3.5, "deg0": 100.0, "deg1": 170.0 }, "look_up": 2.0 }),
	], region.camera())
	cutscene.finished.connect(_complete, CONNECT_ONE_SHOT)

# --------------------------------------------------------------------------------------------- story co-op
## which story this is, for the chapter's room (campaign.gd: "campaign")
func coop_chain() -> String:
	return "descent"

## this screen runs the chapter: alone, offline, or the co-op's leader (not while the lead is still being decided)
func authority() -> bool:
	return coop == null or (coop.decided and coop.leader)

## somebody in the fireteam stands within `r` of `p` (alone: you)
func _near(p: Vector3, r: float) -> bool:
	if coop:
		return coop.anyone_near(p, r)
	return enemies.down <= 0.0 and Vector2(operator.position.x - p.x, operator.position.z - p.z).length() < r

## a cutscene (or a choice) is up: a chapter the leader finished waits for it
func _busy() -> bool:
	return cutscene != null and cutscene.playing

func _coop_start() -> void:
	if not online or coop != null or quest.is_empty() or region == null:
		return
	coop = load("res://scripts/net/online_story.gd").new()
	add_child(coop)
	if not coop.setup(self, net):
		coop.queue_free()
		coop = null
		return
	coop.remote_kill.connect(_on_kill)
	_coop_paint()

func _coop_stop() -> void:
	if coop == null:
		return
	coop.shutdown()
	coop.queue_free()
	coop = null
	_boss_to = Vector3.INF
	_pending_done = ""
	if _coop_label:
		_coop_label.text = ""

## the lead is decided (or passed here): the leader puts the chapter's guards out where the counts stand
func coop_ready(lead: bool, first: bool) -> void:
	if not lead:
		controls.toast("Co-op · %s leads this chapter" % coop.name_of(coop.leader_id))
		return
	if not first:
		_guards.clear()
		controls.toast("Co-op · you lead this chapter now")
	elif coop and coop.count() > 1:
		controls.toast("Co-op · you lead · %d players" % coop.count())
	if ops and ops.job.is_empty():
		_ops_begin()     # the chapter's job starts with whoever leads it
	match String(quest.get("kind", "")):
		"trace":
			if int(progress.relay) >= 3:
				_spawn_guards()
		"survive":
			if int(progress.stage) == 1:
				_spawn_guards_at(waypoint)

## the leader finished the chapter: so does this screen (its own rewards and save), once any scene playing is over
func coop_done(id: String) -> void:
	if quest.is_empty() or String(quest.id) != id or id in progress.done:
		return
	if _busy():
		_pending_done = id
		return
	if boss and boss.echo and boss.rules and not boss.rules.dead:
		# the leader's boss fell before its last state reached here: the echo falls now, and its kill (the reward, the
		# scene) finishes the chapter
		boss.rules.hit(1e9)
		return
	if String(quest.kind) == "hack":
		_hack_done()
	else:
		_complete()

## the leader's boss, here as an echo: where it stands, its hull, down or not
func coop_boss(at: Vector3, heading: float, hull: float, dead: bool) -> void:
	if boss == null:
		_summon_warden()
	if boss == null or boss.rules == null:
		return
	boss.echo = true
	_boss_to = at
	boss.heading = heading
	if not boss.rules.dead:
		boss.rules.hull = minf(boss.rules.hull_max, hull)
		boss.target.hp = boss.rules.hull
		if dead:
			boss.rules.hit(1e9)

func _toggle_coop() -> void:
	online = not online
	load("res://scripts/net/online.gd").set_pref("story_coop", online)
	if online:
		_coop_start()
	else:
		_coop_stop()
		if not quest.is_empty():
			# alone again: the chapter's guards come back out on this screen
			coop_ready(true, true)
	_coop_paint()

func _coop_paint() -> void:
	if _coop_button:
		_coop_button.text = "CO-OP: OPEN" if online else "CO-OP: PRIVATE"

## the boards' quest panel (board_hud.gd) carries the objective: first line the title, the rest its steps; the old label
## keeps the text (tests and co-op read it) but no longer draws
var _board_obj_was := ""
func _board_objective() -> void:
	if not controls or not controls.hud or not _objective:
		return
	_objective.self_modulate.a = 0.0
	var t := _objective.text
	if t == _board_obj_was:
		return
	_board_obj_was = t
	var rows := t.split("\n", false)
	if rows.is_empty():
		controls.hud.call("set_quest", "", [])
		return
	var lines: Array = []
	for i in range(1, rows.size()):
		lines.append({ "text": rows[i], "done": false })
	if lines.is_empty():
		lines.append({ "text": rows[0], "done": true })
	controls.hud.call("set_quest", rows[0], lines)
	var w := String(quest.get("world", "")) if quest is Dictionary else ""
	var names := { "veridan": "Verdant Forest", "neon": "Neon City", "nexus": "Nexus City", "swamps": "Shrouded Swamps", "solara": "Solara Desert", "ember": "Ember Peaks", "frostspire": "Frost Spire", "wastelands": "The Wastelands", "thalassia": "Thalassia" }
	controls.hud.set("place", String(names.get(w, w.capitalize())) + ("  •  " + String(quest.get("title", "")) if quest is Dictionary and quest.has("title") else ""))

