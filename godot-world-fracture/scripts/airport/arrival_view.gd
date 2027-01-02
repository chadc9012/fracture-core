extends Control
## Off the plane in another region (airport.gd DESTINATIONS): the region in 3D, walked on foot with the shared stack (the
## operator, the worn guns, region_3d.gd PLAY mode), from the region's airport if it has one, else its stand point. There is
## no terminal on this map (a region's airport is its own view: FLIGHTS walks you back in), so weapons are as in the wilds (out once the story has armed the operator). FLIGHTS opens the
## return desk: a one-way ticket to Nexus City or Neon City, bought and boarded on the spot (`flew(code)`).

signal closed
signal flew(code: String)
signal transit(map_id: String)   ## the Thalassia sub-dock's dive to another land (world/thalassia_habitat.gd)
## the Sky Sovereign came down (sky_sovereign.gd): main.gd hides this view and opens his fight
signal unique_called(mission: String)
signal job_called(kind: String, id: String)   ## a mission giver taken up out here (mission/world_jobs.gd): "story" / "side"

const Air := preload("res://scripts/airport/airport.gd")
const Region3D := preload("res://scripts/region_3d.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const Stage := preload("res://scripts/mission/stage.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const StreetSlice := preload("res://scripts/city/street_slice.gd")
const NpcStreet := preload("res://scripts/npc/npc_street.gd")
const People := preload("res://scripts/npc/people.gd")
const Encounters := preload("res://scripts/mission/encounters.gd")
const Sovereign := preload("res://scripts/mission/sky_sovereign.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const SafeZones := preload("res://scripts/world/safe_zones.gd")
const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const LostSectors := preload("res://scripts/dungeon/lost_sectors.gd")     # the land's lost sector (Jan 2)
const DungeonView := preload("res://scripts/dungeon/dungeon_view.gd")

var dest := "THA"
## walk a map straight from the street rather than off a flight (the HIGHLANDS FUNICULAR door: "nexus" with `on_cap`)
var region_id := ""
var on_cap := false
## fast travel from the planet map (planet_view.gd): land at this place on the map (a poi id; "" = the airport / centre)
var spawn_poi := ""
## travel to a region with no safe zone found yet (main.gd `_fast_travel`, safe_zones.gd): on foot at its border, far from
## its safe zones, to find one
var border := false
var safe_marks: Node3D   # safe_zone_markers.gd: the light over each safe zone
var safe_here := ""     # the found safe zone the operator stands in ("" = none)
var overlook: Node     # scripts/city/overlook.gd, on a map that has a lookout crag
var region: Control
var operator: Node3D
var controls: Control
var gunplay: Node3D
var profile: Dictionary
var armed := false
var npcs: Node3D        # the people who meet you here (people.gd REGIONS: the Verdant Forest's Warden Ilya and Scout Mira)
var _near := ""
var _shots := 0
var _panel: Control
var beacon: Node3D     # the map's waypoint (waypoint_beacon.gd)
var wildlife: Node3D   # the land's own animals (wildlife_view.gd populate_land), round the player, re-centred as they travel
var _wild_centre := Vector2.INF
var monkeys: Node3D    # the tropical lands' troop in the trees (wildlife/tree_monkeys.gd)
var map_id := ""
# the Unique Scenarios (scenario_runner.gd, Nov 28): the land you flew to has its own; they bring their own foes, so this
# view keeps an enemies node (empty until a scenario runs). `world_id`, `boss`, `coop` are what the runner reads.
var enemies: Node3D
var scenarios: Control
var ops: Control       # the mission layer (ops_layer.gd): a scenario out here plays as a job
var world_id := ""
var boss: Node3D = null
var coop: Node = null
var _respawn_t := 0.0
## a Destiny patrol zone (the Director's PATROL, scripts/mission/patrol.gd): squads walk the land, public events come round
var patrol_mode := false
var patrol: Node
## a Vanguard strike (the Director's PLAYLISTS, scripts/mission/strike.gd): the land run start to boss
var strike_id := ""
var strike: Node

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile = Gear.profile_load()
	var d: Dictionary = Air.DESTINATIONS.get(dest, Air.DESTINATIONS.THA)
	var id := String(d.region) if region_id == "" else region_id
	# a destination whose region has no exported map yet (Frostveil, the Azure Isles, Goldenreach) lands on the
	# nearest mapped land rather than on nothing: without this the region built no world and the walk out crashed
	if Data.map(id).is_empty():
		id = Air.FALLBACK_REGION.get(id, "veridan")
	region = Region3D.new()
	region.set_anchors_preset(Control.PRESET_FULL_RECT)
	region.closed.connect(func(): closed.emit())
	add_child(region)
	var start: Variant = null
	for poi in Data.map(id).get("pois", []):
		if String(poi.id).contains("airport") or String(poi.get("kind", "")).to_lower() == "airport":
			start = Vector2(float(poi.x), float(poi.z))
	for poi in Data.map(id).get("pois", []):
		if spawn_poi != "" and String(poi.id) == spawn_poi:
			start = Vector2(float(poi.x), float(poi.z))
	region.show_region(id, start, Region3D.Mode.PLAY)
	map_id = id
	# the land's dungeon has its way in out here (owner, Dec 2): built before the operator takes the region's boxes
	var taken: Array = []
	for a in preload("res://scripts/region_map.gd").activities(id, Data.map(id)):
		if not String(a.act) in ["dungeon", "event"]:
			taken.append(Vector2(float(a.x), float(a.z)))
	gate = Entrances.build(region, id, taken)
	# and its cave (explore/cave_mouths.gd), off another of its places
	if not gate.is_empty():
		taken.append(gate.at_map)
	mouth = CaveMouths.build(region, id, taken)
	# and its lost sector (dungeon/lost_sectors.gd), off another place again
	if not mouth.is_empty() and mouth.has("at_map"):
		taken.append(mouth.at_map)
	sector = LostSectors.build(region, id, taken)
	controls = TouchControls.new()
	add_child(controls)
	(load("res://scripts/front/coach.gd") as GDScript).call("attach", self, controls)   # the first-hour lessons (front/coach_rules.gd)
	(load("res://scripts/front/photo_mode.gd") as GDScript).call("attach", self)   # PHOTO chip (front/photo_mode.gd)
	beacon = load("res://scripts/nav/waypoint_beacon.gd").new()
	region.world().add_child(beacon)
	beacon.setup(region, controls, id)
	operator = Player.new()
	region.world().add_child(operator)
	var half: float = region.span() * 0.5 - 20.0
	operator.bounds = Rect2(-half, -half, half * 2.0, half * 2.0)
	operator.ground_at = func(x: float, z: float) -> float: return region.ground(x, z)
	operator.ground_below = func(x: float, z: float, y: float) -> float: return region.ground_below(x, z, y)
	if region.has_method("cave_wall"):
		operator.wall_at = func(x: float, z: float, y: float) -> bool: return region.cave_wall(x, z, y)
	# what the feet land on (sand, grass, dirt, snow, water: the footstep's sound), and the owner's footprints on the
	# beaches (Dec 6: his track spawner, picture 01)
	operator.surface_at = func(x: float, z: float) -> String: return region.surface(x, z)
	preload("res://scripts/world/footprints.gd").attach(region.world(), operator, region.water_level(),
		func(p: Vector3) -> bool: return region.surface(p.x, p.z) == "step_sand",
		float(preload("res://scripts/world/destination_switcher.gd").for_land(String(region.map_id)).get("wet_band", 1.35)))
	operator.obstacles = region.building_boxes()
	_jobs_build()
	operator.position = region.stand_point()
	if border:
		operator.position = border_point()
	elif SafeZones.is_found(profile, id, spawn_poi):
		operator.position = zone_point(SafeZones.zone(id, spawn_poi), operator.position)
	operator.build()
	overlook = preload("res://scripts/city/overlook.gd").new()
	add_child(overlook)
	overlook.setup(self, id)
	if on_cap:
		overlook.arrive_on_cap()
	operator.attach_camera(region.camera())
	region.camera().current = true
	# the cinematic pass (owner, Dec 25: volumetric light, lens flare, heat haze, motion blur, depth of field)
	var cine := preload("res://scripts/vfx/cinema_post.gd").new()
	var night: bool = float(region._style.get("night", 0.0)) > 0.5
	cine.preset = "night" if night else ("desert" if region_id in ["solara", "wastelands", "horizon-gate", "crystal-badlands", "ember"] else ("city_day" if region_id in ["nexus", "neon-city"] else "day"))
	region.camera().add_child(cine)
	# leaves (and, in the towns, litter) the wind takes along the ground, leaves coming down in the woods (owner, Dec 26)
	var lk := String({ "forest": "forest", "tropical": "tropical", "swamp": "tropical", "town": "street" }.get(String(WILD_KIND.get(map_id, "")), ""))
	if lk != "":
		var litter := preload("res://scripts/vfx/wind_litter.gd").new()
		region.world().add_child(litter)
		litter.setup(operator, operator.ground_at, lk)
	# the air's dust: motes in the light everywhere, sand streaming low over the desert lands in the wind (owner, Dec 25)
	if not night and preload("res://scripts/vfx/ambient_dust.gd").wanted():
		var dust := preload("res://scripts/vfx/ambient_dust.gd").new()
		region.world().add_child(dust)
		var dry: bool = cine.preset == "desert"
		dust.setup(operator, dry, Color(1.0, 0.86, 0.66) if dry else Color(1.0, 0.95, 0.85))
		# and the sand the player's own feet throw up: slides, hard landings, a sprint's strides (desert lands)
		if dry:
			var fd := preload("res://scripts/vfx/foot_dust.gd").new()
			region.world().add_child(fd)
			fd.setup(operator, Color(0.84, 0.66, 0.46) if region_id != "ember" else Color(0.32, 0.29, 0.27))
	if map_id == "thalassia":
		habitat = preload("res://scripts/world/thalassia_habitat.gd").new()
		habitat.setup(region, operator, controls)
		habitat.transit.connect(func(m: String): transit.emit(m))
	preload("res://scripts/nav/gps.gd").attach(self, region, operator)   # the GPS (owner, Nov 18)
	preload("res://scripts/nav/nav_markers.gd").attach(self, region, controls)   # Destiny's nav markers (owner, Dec 1)
	safe_marks = preload("res://scripts/world/safe_zone_markers.gd").new()
	region.world().add_child(safe_marks)
	safe_marks.setup(region, id, profile)
	gunplay = Gunplay.new()
	region.world().add_child(gunplay)
	gunplay.setup(operator, operator.obstacles)
	# rockets, shells and grenades leave craters in the land (region_3d.crater → world/craters.gd, computers)
	if region.has_method("carved"):
		gunplay.ordnance.carved_at = func(p: Vector3) -> bool: return region.carved(p)
	gunplay.ordnance.exploded.connect(func(at: Vector3, r: float) -> void: if region.has_method("crater"): region.crater(at, r))
	gunplay.grenades.exploded.connect(func(at: Vector3, r: float, _d: float) -> void: if region.has_method("crater"): region.crater(at, r))
	# what the rounds hit out here, for their sound (gunplay.impact_surface): rock and dirt in the wild, the street in town
	gunplay.surface = String({ "town": "concrete", "volcanic": "concrete" }.get(String(WILD_KIND.get(map_id, "")), "dirt"))
	if People.ROSTERS.has(dest) and region_id == "":
		npcs = NpcStreet.new()
		npcs.origin = Vector3(operator.position.x, 0, operator.position.z)
		region.world().add_child(npcs)
		npcs.setup(operator, controls, self, operator.obstacles, operator.bounds, operator.ground_at, 11.5, Vector2(-100000.0, 100000.0), dest)
	var gear := Gear.load_save()
	gunplay.set_loadout(Gear.loadout(gear))
	enemies = Enemies.new()
	region.world().add_child(enemies)
	enemies.setup(operator, gunplay)
	enemies.hull_max = (Enemies.HULL_MAX + Gear.hull_bonus(gear) + Progression.hull_bonus(Gear.profile_load())) * float(enemies.gunplay.feats.get("hull", 1.0) if enemies.gunplay else 1.0)
	enemies.hull = enemies.hull_max
	enemies.level = Progression.level_for(int(Gear.profile_load().get("xp", 0)))
	enemies.operator_down.connect(func(): _respawn_t = 5.0)
	# a foe down out here can drop an engram, as on the streets: it pops out of them glowing in its rarity's colour
	gunplay.killed.connect(_engram_drop)
	_rift_break()
	world_id = id
	scenarios = preload("res://scripts/mission/scenario_runner.gd").new()
	add_child(scenarios)
	scenarios.setup(self)
	ops = preload("res://scripts/mission/ops_layer.gd").new()
	add_child(ops)
	ops.setup(self)
	if patrol_mode:
		patrol = preload("res://scripts/mission/patrol.gd").new()
		add_child(patrol)
		patrol.setup(self, id)
	OutfitLook.apply(operator.rig, Gear.outfit(str(gear.get("outfit", ""))))
	armed = StreetSlice.force_armed or StreetSlice.story_armed() or patrol_mode or strike_id != ""     # a patrol or a strike is a fight: guns out
	gunplay.set_holstered(not armed)
	controls.set_armed(armed)
	var row := HBoxContainer.new()
	row.position = Vector2(250, 8)   # right of the hull bar (HUD rule): it sat on it (polish, Nov 21)
	var upright := get_viewport_rect().size.x < 760.0
	if upright:
		row.position.x = 216.0       # upright: the weapon card is narrower, and ✎ HUD owns the corner
	row.add_theme_constant_override("separation", 6 if upright else 8)
	add_child(row)
	var back := Button.new()
	back.text = "← STREET"
	back.custom_minimum_size = Vector2(88 if upright else 96, 44)
	back.pressed.connect(func(): closed.emit())
	row.add_child(back)
	var fl := Button.new()
	fl.text = "✈ FLY" if upright else "✈ FLIGHTS"
	fl.custom_minimum_size = Vector2(64 if upright else 110, 44)
	fl.pressed.connect(_flights)
	row.add_child(fl)
	# your ride (Jan 1): RIDE, or V, brings your personal vehicle by transmat (world/land_ride.gd)
	ride = LandRide.new()
	ride.host = self
	add_child(ride)
	var rb := Button.new()
	rb.text = "⛟ RIDE"
	rb.custom_minimum_size = Vector2(64 if upright else 84, 44)
	rb.pressed.connect(call_ride)
	row.add_child(rb)
	# the land's map, Destiny's way (owner, Dec 1): its activities and the live event; set a waypoint and come back
	map_button = Button.new()
	map_button.text = "◈ MAP"
	map_button.custom_minimum_size = Vector2(64 if upright else 84, 44)
	map_button.pressed.connect(open_map)
	row.add_child(map_button)
	if strike_id != "":
		strike = load("res://scripts/mission/strike.gd").new()
		add_child(strike)
		strike.setup(self, strike_id)
	elif patrol_mode:
		ops.hud.banner(String(Data.map_name(id)).to_upper(), "PATROL  ·  squads on the land  ·  world events", Color(1, 1, 1), 4.0)
	elif border:
		ops.hud.banner(String(Data.map_name(id)).to_upper(), "NO SAFE ZONE FOUND HERE YET  ·  walk to an amber light to unlock fast travel", Color(1.0, 0.78, 0.4), 5.0)
	elif SafeZones.is_found(profile, id, spawn_poi):
		ops.hud.banner(String(SafeZones.zone(id, spawn_poi).name).to_upper(), "SAFE ZONE  ·  %s" % String(Data.map_name(id)), SafeZoneMarkersFound, 3.5)
	else:
		controls.toast("Highlands Overlook · Nexus City" if on_cap else "Welcome to %s." % String(d.name))
	# out of the cloud deck the flight came down through (airport_view.gd fades to the same veil)
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(0.9, 0.92, 0.95)
	add_child(veil)
	create_tween().tween_property(veil, "color:a", 0.0, 1.6)
	get_tree().create_timer(1.7).timeout.connect(veil.queue_free)

## a fixed look-dev camera (main.gd --shot overlook:x,y,z:tx,ty,tz): its own camera, made current
func look_from(from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	cam.far = 4000.0
	region.world().add_child(cam)
	cam.global_position = from
	cam.look_at(to)
	cam.current = true

func _process(dt: float) -> void:
	if _panel or not operator:
		return
	dt = minf(dt, 0.05)
	# the surf on the beaches (owner's notes, Dec 5), a few times a second
	_surf_t -= dt
	if _surf_t <= 0.0 and region:
		_surf_t = 0.3
		var db: float = region.Beaches.surf_db(region, operator.position)
		if db > -60.0:
			load("res://scripts/audio/sound.gd").loop("surf", "beach_surf", db)
		else:
			load("res://scripts/audio/sound.gd").loop_stop("surf")
	if npcs:
		npcs.step(dt)
		if npcs.busy:
			operator.step(dt, Vector2.ZERO, Vector2.ZERO, false, false)
			return
		if gunplay.shots_fired != _shots:
			_shots = gunplay.shots_fired
			npcs.gunfire(operator.position)
	if overlook and overlook.step(dt):
		return
	# your ride (world/land_ride.gd, Jan 1): while you drive it the drive moves you, and the doorways and circles wait
	var riding: bool = ride != null and ride.step(dt)
	if not riding:
		operator.step(dt, controls.move, controls.take_look(), controls.take_jump(), controls.sprint, controls.crouch)
		if _step_gate(dt):
			return
		if _step_mouth():
			return
		if _step_sector(dt):
			return
		if _step_jobs():
			return
	if map_id == "thalassia" and _step_tube(dt):
		return
	if beacon:
		beacon.step(dt, operator)
	_safe_step(dt)
	if Engine.get_process_frames() % 30 == 0:
		_clue_sense()
	_sovereign(dt)
	if npcs:
		var who: String = npcs.near(operator.position)
		if who != _near:
			_near = who
			# the Ashen Mark: people notice it (one remark per person per visit)
			if who != "" and _sov_marked and not _remarked.has(who):
				_remarked[who] = true
				controls.toast(String(Sovereign.REMARKS[_remarked.size() % Sovereign.REMARKS.size()]))
			controls.prompt(npcs.label_for(who) if who != "" else "")
		if who != "" and controls.take_enter():
			controls.prompt("")
			_near = ""
			npcs.talk(who)
			return
	if controls.take_next():
		gunplay.next_weapon()
	gunplay.step(dt, region.camera(), controls.fire and armed, controls.take_reload(), Vector2(operator.velocity.x, operator.velocity.z).length())
	enemies.step(dt)
	_wild_step(dt)
	controls.show_hull(enemies.hull / enemies.hull_max, enemies.hurt, enemies.down, enemies.shield_frac(), enemies.hull_max, enemies.shield_max)
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			operator.position = respawn_at()
			operator.velocity = Vector3.ZERO
			gunplay.resupply()
	scenarios.step(dt)
	ops.step(dt)
	if patrol:
		patrol.step(dt)
	if strike:
		strike.step(dt)
	var g = gunplay.gun()
	controls.weapon_name.text = g.display_name() if armed else "UNARMED"
	controls.ammo.text = ("RELOADING" if g.reloading > 0.0 else g.ammo_text()) if armed else ""
	controls.show_buffs(g.active_buffs() if armed else [])

## the land's dungeon entrance (dungeon_entrances.gd): its seal turns; within FIND_R it is found (toast, the profile, its
## nav marker from then on); at the seal, ENTER opens the dungeon (true: this frame went to that)
var gate: Dictionary = {}
var _gate_prompt := false
var dungeon_view: Control
func _step_gate(dt: float) -> bool:
	if gate.is_empty():
		return false
	(gate.ring as Node3D).rotate_object_local(Vector3.UP, dt * 0.35)
	var name := String(DungeonView.dungeon(String(gate.id)).get("name", "Dungeon"))
	var at: Vector3 = gate.at
	var d := Vector2(operator.position.x - at.x, operator.position.z - at.z).length()
	if gate.get("breaking", false) and d < 45.0 and not gate.get("break_told", false):
		gate.break_told = true
		controls.toast("RIFT BREAK · %s has spilled its monsters — clear the dungeon to seal it" % name)
	if d < Entrances.FIND_R and not gate.get("shown", false):
		if Entrances.mark_found(String(gate.id), map_id, gate.at_map):
			controls.toast("DUNGEON DISCOVERED · %s" % name)
		gate.shown = true
		Entrances.show_marker(gate, ("RIFT BREAK · " if gate.get("breaking", false) else "") + name)
	elif not gate.get("shown", false) and Entrances.is_found(String(gate.id), profile):
		gate.shown = true
		Entrances.show_marker(gate, ("RIFT BREAK · " if gate.get("breaking", false) else "") + name)
	var near := d < Entrances.ENTER_R and absf(operator.position.y - at.y) < 3.5
	if near != _gate_prompt:
		_gate_prompt = near
		controls.prompt(("ENTER  %s  ·  RANK %s · POWER %d" % [name.to_upper(), DungeonView.rank(String(gate.id)), DungeonView.rec_power(String(gate.id))]) if near else "")
	if near and controls.take_enter():
		_gate_prompt = false
		controls.prompt("")
		enter_dungeon()
		return true
	return false

## the land's cave (explore/cave_mouths.gd): found within FIND_R (a toast, the profile, a marker from then on); ENTER at the
## mouth goes down into it (true: this frame went to that)
const CaveMouths := preload("res://scripts/explore/cave_mouths.gd")
const CavesM := preload("res://scripts/explore/caves.gd")
var mouth: Dictionary = {}
var _mouth_prompt := false
var cave_view: Control
func _step_mouth() -> bool:
	if mouth.is_empty():
		return false
	var at: Vector3 = mouth.at
	var d := Vector2(operator.position.x - at.x, operator.position.z - at.z).length()
	var name := String(CavesM.site(String(mouth.id)).name)
	if not mouth.get("shown", false) and (d < CaveMouths.FIND_R or CavesM.found(profile).has(String(mouth.id))):
		if not CavesM.found(profile).has(String(mouth.id)):
			CavesM.discover(profile, String(mouth.id))
			controls.toast("CAVE DISCOVERED · %s" % name)
		var cs: Dictionary = profile.get("cave_spots", {})
		if not cs.has(String(mouth.id)):
			cs[String(mouth.id)] = [map_id, (mouth.at_map as Vector2).x, (mouth.at_map as Vector2).y]
			profile["cave_spots"] = cs
			Gear.profile_save(profile)
		mouth.shown = true
		CaveMouths.show_marker(mouth)
	var near := d < CaveMouths.ENTER_R and absf(operator.position.y - at.y) < 3.5
	if near != _mouth_prompt:
		_mouth_prompt = near
		var pr := CavesM.progress(profile, String(mouth.id))
		controls.prompt(("GO DOWN  %s  ·  %d of %d searched" % [name, int(pr.taken), int(pr.secrets)]) if near else "")
	if near and controls.take_enter():
		_mouth_prompt = false
		controls.prompt("")
		enter_cave()
		return true
	return false

## THE LOOP, Thalassia's tube (thalassia_retro.gd): at a station ENTER rides you up the lift, round the loop and down at
## the next one (true: this frame went to the ride)
const ThalRetro := preload("res://scripts/thalassia_retro.gd")
const TUBE_RIDE_S := 6.0
var habitat: Node
var tube_ride: Dictionary = {}
var _tube_prompt := ""
func _step_tube(dt: float) -> bool:
	if not tube_ride.is_empty():
		tube_ride.t = float(tube_ride.t) + dt / TUBE_RIDE_S
		var t := minf(1.0, float(tube_ride.t))
		operator.position = ThalRetro.ride_point(int(tube_ride.i), t)
		operator.velocity = Vector3.ZERO
		if t >= 1.0:
			var n := int(tube_ride.i) + 1
			tube_ride = {}
			controls.toast("THE LOOP · %s" % String(ThalRetro.stations[n % ThalRetro.stations.size()].name))
		return true
	if ThalRetro.stations.size() < 2:
		return false
	var near := -1
	for i in ThalRetro.stations.size():
		var at: Vector3 = ThalRetro.stations[i].at
		if Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 3.2:
			near = i
	var label := ("RIDE THE LOOP  ·  to %s" % String(ThalRetro.stations[(near + 1) % ThalRetro.stations.size()].name)) if near >= 0 else ""
	if label != _tube_prompt:
		_tube_prompt = label
		controls.prompt(label)
	if near >= 0 and controls.take_enter():
		ride_tube(near)
		return true
	return false

func ride_tube(from: int) -> void:
	_tube_prompt = ""
	controls.prompt("")
	tube_ride = { "i": from, "t": 0.0 }
	load("res://scripts/audio/sound.gd").sfx("portal", -6.0)

func enter_cave() -> void:
	if cave_view or mouth.is_empty():
		return
	var v: Control = preload("res://scripts/city/interior_view.gd").new()
	v.kind = "cave"
	v.style = String(mouth.id)
	cave_view = v
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.closed.connect(func():
		v.queue_free()
		cave_view = null
		profile = Gear.profile_load()
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT
		region._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var out: Vector3 = (mouth.node as Node3D).transform * Vector3(0, 0, 6.0)
		operator.position = Vector3(out.x, region.ground(out.x, out.z), out.z)
		operator.velocity = Vector3.ZERO)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	region._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_parent().add_child(v)

## the RIFT BREAK (dungeon_entrances.gd `break_due`): a found dungeon left uncleared too long has spilled its monsters
## round its way in — a squad at the gateway, its seal burning red, until the dungeon is cleared
var breakers: Array = []
func _rift_break() -> void:
	if gate.is_empty() or not Entrances.break_due(String(gate.id)):
		return
	var n: Node3D = gate.node
	for k in Entrances.BREAK_SQUAD.size():
		var a := TAU * k / Entrances.BREAK_SQUAD.size()
		var at: Vector3 = n.transform * Vector3(cos(a) * 9.0, 0, 9.0 + sin(a) * 6.0)
		at.y = region.ground(at.x, at.z)
		var e = enemies.spawn(String(Entrances.BREAK_SQUAD[k]), at, [at, gate.at], 0)
		if e:
			e.set_meta("rift_break", true)
			breakers.append(e)
	(gate.ring as MeshInstance3D).material_override = preload("res://scripts/dungeon/dungeon_kit.gd").glyph(Color(1.0, 0.15, 0.1), 4.0)
	gate.breaking = true

## into the land's dungeon from its way in: this view sleeps under it (its 3D not drawn) and you walk back out of the
## doorway when it closes
## the land's lost sector: found within FIND_R (a toast, the profile, a marker from then on); ENTER at the hatch plays it
## in dungeon_view.gd and you climb back out beside it (true: this frame went to that)
var sector: Dictionary = {}
var _sector_prompt := false
func _step_sector(dt: float) -> bool:
	if sector.is_empty():
		return false
	(sector.ring as Node3D).rotate_object_local(Vector3.UP, dt * 0.8)
	var name := String(LostSectors.dungeon(String(sector.id)).get("name", "Lost Sector"))
	var at: Vector3 = sector.at
	var d := Vector2(operator.position.x - at.x, operator.position.z - at.z).length()
	if not sector.get("shown", false) and (d < LostSectors.FIND_R or Entrances.is_found(String(sector.id), profile)):
		if d < LostSectors.FIND_R and Entrances.mark_found(String(sector.id), map_id, sector.at_map):
			controls.toast("LOST SECTOR DISCOVERED · %s" % name)
		sector.shown = true
		LostSectors.show_marker(sector, name)
	var near := d < LostSectors.ENTER_R and absf(operator.position.y - at.y) < 3.0
	if near != _sector_prompt:
		_sector_prompt = near
		controls.prompt(("ENTER LOST SECTOR  %s" % name.to_upper()) if near else "")
	if near and controls.take_enter():
		_sector_prompt = false
		controls.prompt("")
		enter_sector()
		return true
	return false

func enter_sector() -> void:
	if dungeon_view or sector.is_empty():
		return
	var v := DungeonView.new()
	v.dungeon_id = String(sector.id)
	dungeon_view = v
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.closed.connect(func():
		v.queue_free()
		dungeon_view = null
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT
		region._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var out: Vector3 = (sector.node as Node3D).transform * Vector3(0, 0, 4.0)
		operator.position = Vector3(out.x, region.ground(out.x, out.z), out.z)
		operator.velocity = Vector3.ZERO)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	region._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_parent().add_child(v)

func enter_dungeon() -> void:
	if dungeon_view or gate.is_empty():
		return
	var v := DungeonView.new()
	v.dungeon_id = String(gate.id)
	dungeon_view = v
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.closed.connect(func():
		v.queue_free()
		dungeon_view = null
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT
		region._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var out: Vector3 = (gate.node as Node3D).transform * Vector3(0, 0, 7.5)
		operator.position = Vector3(out.x, region.ground(out.x, out.z), out.z)
		operator.velocity = Vector3.ZERO)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	region._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_parent().add_child(v)

## the unique encounters' world and site clues (encounters.gd): walking near one of this region's places records it
var _clue_seen := {}
func _clue_sense() -> void:
	var o: Vector2 = region.origin()
	var at := Vector2(operator.position.x + o.x, operator.position.z + o.y)
	for pl in Encounters.near(map_id, at):
		var k := "%s:%s" % [pl.e, pl.c]
		if _clue_seen.has(k):
			continue
		_clue_seen[k] = true
		var w := map_id
		for l in Encounters.with_profile(func(p: Dictionary) -> Array: return Encounters.sense(p, w, at)):
			controls.toast(String(l))

## Vyrak (sky_sovereign.gd): nothing points here. Alone in Solara, on foot, level 12+, at night by the device's clock, standing
## in the Ribcage crater long enough — and he comes down. The profile is re-read every few seconds, not every frame.
var _sov := Sovereign.new_watch()
var _sov_read := -1.0
var _sov_level := 0
var _sov_slain := true
var _sov_marked := false
var _remarked := {}
func _sovereign(dt: float) -> void:
	_sov_read -= dt
	if _sov_read <= 0.0:
		_sov_read = 3.0
		var p := Gear.profile_load()
		_sov_level = int(p.get("level", 1))
		_sov_slain = Sovereign.is_slain(p)
		_sov_marked = Sovereign.is_marked(p)
	if map_id != Sovereign.WORLD or _sov_slain:
		return
	var lair: Variant = Encounters.pois(map_id).get(Sovereign.LAIR)
	if not (lair is Vector2):
		return
	var o: Vector2 = region.origin()
	var at := Vector2(operator.position.x + o.x, operator.position.z + o.y)
	var c := { "dist": at.distance_to(lair), "night": Sovereign.is_night(), "level": _sov_level, "on_foot": true,
		"alone": not (npcs and npcs.busy) }
	if Sovereign.step(_sov, c, dt, _sov_slain):
		controls.toast("The wind over the crater stops dead.")
		get_tree().create_timer(1.5).timeout.connect(func(): unique_called.emit(Sovereign.MISSION))

# ------------------------------------------------------------------------------------------------ mission givers
## the missions that begin in this land (mission/world_jobs.gd, Dec 30): the giver stands at the mission's starting place
## with its marker over them (gold for the story, teal for a side job) — the same node shows on the land's map. Walk up
## and TALK starts it (main.gd `_job_called`); back from it, the givers are stood again for what is open now.
const WorldJobs := preload("res://scripts/mission/world_jobs.gd")
const NavMarkers := preload("res://scripts/nav/nav_markers.gd")
const JOB_COL := { "story": Color(1.0, 0.82, 0.3), "side": Color(0.4, 0.92, 0.85) }
var givers: Array = []        # [{job, node}]
var _job_prompt := ""

func _jobs_build() -> void:
	for g in givers:
		if is_instance_valid(g.node):
			(g.node as Node).queue_free()
	givers.clear()
	if not region or not operator:
		return
	var org: Vector2 = region.origin()
	var boxes: Array = region.building_boxes()
	var placed: Array = []
	for j in WorldJobs.jobs(map_id):
		var l := _job_spot((j.map as Vector2) - org, boxes, placed)
		placed.append(l)
		var at := Vector3(l.x, region.ground(l.x, l.y), l.y)
		var who := String(j.giver).to_upper()
		var node: Node3D
		if who != "":
			var body := Player.new()
			region.world().add_child(body)
			body.position = at
			body.ground_at = operator.ground_at
			body.civilian = not Stage.is_operator(who)
			body.build(Stage.look_of(who))
			body.scale = Vector3.ONE * Stage.scale_of(who)
			node = body
		else:
			node = Node3D.new()
			region.world().add_child(node)
			node.position = at
		# a column of light over them, seen from afar like the dungeons' glow
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.18
		cm.bottom_radius = 0.35
		cm.height = 14.0
		beam.mesh = cm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color = Color(JOB_COL[j.kind].r, JOB_COL[j.kind].g, JOB_COL[j.kind].b, 0.22)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = mt
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0, 9.4, 0)       # from just over their head up, so the person stands clear of it
		beam.name = "JobBeam"
		node.add_child(beam)
		node.set_meta("job", j)
		NavMarkers.mark(node, String(j.title), JOB_COL[j.kind], "objective", 2.4)
		# the GPS shows them as their contact's letter (S for Sable), the story's with a star
		node.set_meta("nav_letter", "★" if String(j.kind) == "story" else (who.substr(0, 1) if who != "" else "?"))
		# the GTA circle on the ground round them: walk in and stay a moment, and the job begins
		var ring := _job_ring(JOB_COL[j.kind])
		ring.name = "JobCircle"
		node.add_child(ring)
		givers.append({ "job": j, "node": node, "ring": ring })

## where a giver stands: the place itself when it is open ground, else the nearest open ground round it — out of the
## buildings (a place's point is often the building itself), out of the water, a little apart from the other givers
func _job_spot(l: Vector2, boxes: Array, placed: Array) -> Vector2:
	var water: float = region.water_level()
	for rad in [0.0, 4.0, 7.0, 10.0, 14.0, 19.0, 25.0, 32.0, 40.0]:
		var n := 1 if rad == 0.0 else 12
		for k in n:
			var c := l + Vector2(cos(TAU * k / n), sin(TAU * k / n)) * float(rad)
			if region.over_water(c.x, c.y) or region.ground(c.x, c.y) < water + 0.3:
				continue
			var foot := AABB(Vector3(c.x - 1.2, -1000, c.y - 1.2), Vector3(2.4, 3000, 2.4))
			var clear := true
			for b: AABB in boxes:
				if b.intersects(foot):
					clear = false
					break
			for q: Vector2 in placed:
				if q.distance_to(c) < 3.0:
					clear = false
			if clear:
				return c
	return l

const CIRCLE_R := 2.3           # the circle on the ground (m)
const CIRCLE_HOLD := 0.6        # seconds stood in it (not just run through) before the job begins
const FADE_T := 0.45
var _in_circle := 0.0
var _job_fade: ColorRect
var _job_going := false
var _circle_armed := true      # back from a job you may be standing in a circle: step out first

## the circle: a glowing rim and a faint floor in the job's colour (the story gold, a side job teal), drawn on top of
## the sand so slopes don't swallow it
func _job_ring(col: Color) -> Node3D:
	var r := Node3D.new()
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = CIRCLE_R - 0.16
	tm.outer_radius = CIRCLE_R
	tm.rings = 48
	rim.mesh = tm
	rim.scale = Vector3(1, 0.25, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(col.r, col.g, col.b, 0.9)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.emission_enabled = true
	rm.emission = col
	rm.emission_energy_multiplier = 2.0
	rim.material_override = rm
	rim.position.y = 0.08
	rim.name = "Rim"
	r.add_child(rim)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = CIRCLE_R - 0.1
	cm.bottom_radius = CIRCLE_R - 0.1
	cm.height = 0.02
	cm.radial_segments = 48
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(col.r, col.g, col.b, 0.18)
	dm.no_depth_test = false
	disc.material_override = dm
	disc.position.y = 0.06
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.name = "Floor"
	r.add_child(disc)
	return r

## TALK at a giver, or walk into their circle: true when this frame started a mission
func _step_jobs() -> bool:
	if _job_going:
		return true
	# the circles breathe
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.0)
	for g in givers:
		if g.has("ring") and is_instance_valid(g.ring):
			var fl := (g.ring as Node3D).get_node_or_null("Floor") as MeshInstance3D
			if fl:
				(fl.material_override as StandardMaterial3D).albedo_color.a = 0.1 + 0.14 * pulse
	var best: Dictionary = {}
	var bd := WorldJobs.TALK_R
	for g in givers:
		var n: Node3D = g.node
		if not is_instance_valid(n):
			continue
		var d := Vector2(operator.position.x - n.position.x, operator.position.z - n.position.z).length()
		if d < 14.0 and n is Player:
			# they look at you as you come up
			(n as Player).rig.rotation.y = lerp_angle((n as Player).rig.rotation.y, atan2(operator.position.x - n.position.x, operator.position.z - n.position.z), 0.1)
		if d < bd:
			bd = d
			best = g
	var want := ""
	# in a circle (the nearest giver's): hold a moment and it starts
	var inside: Dictionary = {}
	for g in givers:
		var n2: Node3D = g.node
		if is_instance_valid(n2) and Vector2(operator.position.x - n2.position.x, operator.position.z - n2.position.z).length() < CIRCLE_R:
			inside = g
			break
	if inside.is_empty():
		_circle_armed = true
	_in_circle = _in_circle + get_process_delta_time() if not inside.is_empty() and _circle_armed else 0.0
	if not best.is_empty() or not inside.is_empty():
		var j: Dictionary = (inside if not inside.is_empty() else best).job
		var gv := String(j.giver).capitalize()
		want = ("TALK  ·  %s  ·  %s" % [gv, String(j.title)]) if gv != "" else ("BEGIN  ·  %s" % String(j.title))
	if want != _job_prompt:
		_job_prompt = want
		controls.prompt(want)
	var go: Dictionary = {}
	if not inside.is_empty() and _in_circle >= CIRCLE_HOLD:
		go = inside
	elif want != "" and controls.take_enter():
		go = inside if not inside.is_empty() else best
	if go.is_empty():
		return false
	_job_prompt = ""
	controls.prompt("")
	_in_circle = 0.0
	_job_begin(go.job)
	return true

## GTA's way in: the screen fades to black, then the job begins (its opening plays in the mission)
func _job_begin(j: Dictionary) -> void:
	_job_going = true
	if _job_fade == null:
		var cl := CanvasLayer.new()
		cl.layer = 90
		add_child(cl)
		_job_fade = ColorRect.new()
		_job_fade.color = Color(0, 0, 0, 0)
		_job_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_job_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cl.add_child(_job_fade)
	_job_fade.color.a = 0.0
	var tw := create_tween()
	tw.tween_property(_job_fade, "color:a", 1.0, FADE_T)
	tw.tween_callback(func():
		job_called.emit(String(j.kind), String(j.id))
		_job_going = false)

const LandRide := preload("res://scripts/world/land_ride.gd")
var ride: Node = null

## RIDE (the button, or V): not in a fight's lock, not in a patrol or strike's opening, not mid-job
func call_ride() -> void:
	var why := ""
	if _job_going:
		why = "Not now"
	elif strike and strike.has_method("locked") and strike.locked():
		why = "Not in the middle of a fight"
	var r: String = ride.request(why)
	if r != "":
		controls.toast(r)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_V and ride and not ride.driving():
		call_ride()

## back from his fight: the mark (or its absence) shows on the operator at once
func refresh_mark() -> void:
	_sov_read = 0.0
	_jobs_build()     # back from a mission (or his fight): the givers for what is open now
	_circle_armed = false
	if _job_fade:
		create_tween().tween_property(_job_fade, "color:a", 0.0, 0.6)     # and the picture comes back up
	if region:
		region.camera().current = true
	if operator and operator.get("rig"):
		operator.rig.ashen_mark(Sovereign.is_marked(Gear.profile_load()))

var map_button: Button
var nav_map: Control
## the land's map over the view (region_map.gd, in_game: no LAUNCH, no 3D): set a waypoint, see the event, go back.
## The fight goes on underneath, as Destiny's does.
func open_map() -> void:
	if nav_map and is_instance_valid(nav_map):
		return
	var o: Node = load("res://scripts/nav/map_overlay.gd").open(get_tree(), map_id)     # GTA's pause map, Destiny's look
	nav_map = o.map
	controls.visible = false
	if not o.closed.is_connected(close_map):
		o.closed.connect(close_map)

func close_map() -> void:
	nav_map = null
	controls.visible = true
	var o := get_tree().root.get_node_or_null("MapOverlay")
	if o and not bool(o.get("closing")):
		o.close()
	if beacon:
		beacon.set("_check_t", 0.0)     # the waypoint set on the map shows at once

## the return desk: a ticket home, paid and boarded in one press
func _flights() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	controls.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(24, 60)
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var t := Label.new()
	t.text = "FLIGHTS FROM %s · %d Nex" % [String(Air.DESTINATIONS[dest].name).to_upper(), int(profile.get("nex", 0))]
	t.add_theme_font_size_override("font_size", 22)
	box.add_child(t)
	var msg := Label.new()
	msg.modulate = Color(1.0, 0.7, 0.6)
	if Air.AIRPORTS.has(dest):
		# this region has its own airport: walk back into the terminal (tickets, shops, hangars there)
		var walk := Button.new()
		walk.text = "✈ %s · walk in" % String(Air.AIRPORTS[dest].name)
		walk.custom_minimum_size = Vector2(0, 48)
		walk.alignment = HORIZONTAL_ALIGNMENT_LEFT
		walk.pressed.connect(func(): flew.emit(dest))
		box.add_child(walk)
	for home in Air.AIRPORTS:
		if home == dest:
			continue
		var price := Air.fare(home)
		var b := Button.new()
		b.text = "✈ %s (%s) · %d Nex" % [String(Air.AIRPORTS[home].name), Air.tag(home), price]
		b.custom_minimum_size = Vector2(0, 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			if int(profile.get("nex", 0)) < price:
				msg.text = "Needs %d Nex (you have %d)" % [price, int(profile.get("nex", 0))]
				return
			profile.nex = int(profile.nex) - price
			Gear.profile_save(profile)
			flew.emit(home))
		box.add_child(b)
	box.add_child(msg)
	var back := Button.new()
	back.text = "← BACK"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(func():
		_panel.queue_free()
		_panel = null
		controls.visible = true)
	box.add_child(back)

# ---------------- safe zones (safe_zones.gd; owner, Dec 1) ----------------
const SafeZoneMarkersFound := Color(0.35, 1.0, 0.6)
var _safe_t := 0.0

## where the operator stands, in map coordinates
func map_at() -> Vector2:
	var o: Vector2 = region.origin()
	return Vector2(operator.position.x + o.x, operator.position.z + o.y)

## the border entry: of the land around the edge of the walkable square, the point farthest from every safe zone
func border_point() -> Vector3:
	var o: Vector2 = region.origin()
	var half: float = region.span() * 0.5 - 40.0
	var wl: float = region.water_level()
	var pts: Array = []
	for k in 32:
		var a := TAU * float(k) / 32.0
		for f: float in [1.0, 0.85, 0.7]:
			var lx := cos(a) * half * f
			var lz := sin(a) * half * f
			if region.ground(lx, lz) > wl + 0.6:
				pts.append(Vector2(lx + o.x, lz + o.y))
				break
	var pick: Variant = SafeZones.border_pick(map_id if map_id != "" else region_id, pts)
	if pick == null:
		return region.stand_point()
	var lx2: float = (pick as Vector2).x - o.x
	var lz2: float = (pick as Vector2).y - o.y
	return Vector3(lx2, region.ground(lx2, lz2), lz2)

## a fast travel or a respawn lands inside the safe zone: its own spot, else the nearest open ground within it (a village's
## place can sit on a building), else where the region put you
func zone_point(z: Dictionary, fallback: Vector3) -> Vector3:
	if z.is_empty():
		return fallback
	var o: Vector2 = region.origin()
	var c := Vector2(float(z.x) - o.x, float(z.z) - o.y)
	var boxes: Array[AABB] = region.building_boxes()
	var wl: float = region.water_level()
	for r: float in [0.0, 4.0, 8.0, 12.0, 16.0]:
		for k in (1 if r == 0.0 else 12):
			var a := TAU * float(k) / 12.0
			var pt := c + Vector2(cos(a), sin(a)) * r
			var gy: float = region.ground(pt.x, pt.y)
			if gy <= wl + 0.3:
				continue
			var pos := Vector3(pt.x, gy, pt.y)
			if boxes.any(func(bx: AABB): return bx.grow(0.8).has_point(pos + Vector3(0, 1.0, 0))):
				continue
			return pos
	return fallback

## going down: back at the nearest safe zone found in this land, else where the fight allows
func respawn_at() -> Vector3:
	var z := SafeZones.nearest_found(Gear.profile_load(), map_id, map_at())
	if z.is_empty():
		return enemies.respawn_point(region.stand_point())
	return zone_point(z, enemies.respawn_point(region.stand_point()))

## every few frames: walking into a safe zone finds it for good; standing in a found one keeps you safe and topped up
func _safe_step(dt: float) -> void:
	if safe_here != "":
		enemies.hull = minf(enemies.hull_max, enemies.hull + enemies.hull_max * 0.25 * dt)
	_safe_t -= dt
	if _safe_t > 0.0:
		return
	_safe_t = 0.25
	var z := SafeZones.zone_at(map_id, map_at())
	if not z.is_empty() and not SafeZones.is_found(profile, map_id, String(z.id)):
		var p := Gear.profile_load()
		if SafeZones.discover(p, map_id, String(z.id)):
			Gear.profile_save(p)
		profile = p
		if safe_marks:
			safe_marks.paint(String(z.id), true)
		preload("res://scripts/audio/sound.gd").sfx("capture", -4.0)
		ops.hud.banner("SAFE ZONE FOUND", "%s  ·  FAST TRAVEL UNLOCKED  ·  %s" % [String(z.name).to_upper(), SafeZones.tally(profile, map_id)], SafeZoneMarkersFound, 4.0)
	var now := String(z.id) if not z.is_empty() and SafeZones.is_found(profile, map_id, String(z.id)) else ""
	if now != safe_here:
		if now != "" and safe_here == "":
			controls.toast("Safe zone · %s" % String(z.name))
			gunplay.resupply()
		safe_here = now
		enemies.safe = now != ""

## the guns' echo while this view is open (audio.gd SPACES, Dec 3)
func _enter_tree() -> void:
	load("res://scripts/audio/sound.gd").space_push(self, "open")

var _surf_t := 0.0
func _exit_tree() -> void:
	load("res://scripts/audio/sound.gd").space_pop(self)
	load("res://scripts/audio/sound.gd").loop_stop("surf")
	load("res://scripts/audio/sound.gd").loop_stop("life")

# ------------------------------------------------------------------------------------------------ the land's animals
## which wildlife a land keeps (wildlife_view.gd populate_land)
const WILD_KIND := { "solara": "desert", "wastelands": "desert", "horizon-gate": "desert", "crystal-badlands": "desert",
	"ember": "volcanic", "azure-isles": "tropical", "shattered-reefs": "tropical", "goldenreach": "tropical",
	"frostveil": "cold", "frostspire": "cold", "aurora-gate": "cold", "storm": "cold",
	"veridan": "forest", "eldergrove": "forest", "riverdale": "forest", "old-harrow": "forest", "swamps": "swamp",
	"skyhaven": "forest", "nexus": "town", "neon-city": "town" }
const WILD_RADIUS := 150.0

## the animals go about their business round the player whatever the player does (owner, Dec 25): a population per
## land, laid round where they stand, laid again round them when they have travelled well away from it
func _wild_step(dt: float) -> void:
	if map_id == "thalassia" or not region:
		return
	var at := Vector2(operator.position.x, operator.position.z)
	if wildlife == null or _wild_centre.distance_to(at) > WILD_RADIUS * 1.4:
		if wildlife:
			wildlife.queue_free()
		var budget: float = preload("res://scripts/phone.gd").crowd()
		if budget <= 0.05:
			_wild_centre = at
			return
		wildlife = preload("res://scripts/wildlife/wildlife_view.gd").new()
		region.world().add_child(wildlife)
		wildlife.setup(operator, gunplay, func(x: float, z: float) -> float: return region.ground(x, z),
			func(x: float, z: float) -> bool: return region.over_water(x, z), 11)
		wildlife.water_level = region.water_level()
		wildlife.set_night(float(region._style.get("night", 0.0)) > 0.5)
		wildlife.populate_land(String(WILD_KIND.get(map_id, "forest")), at, WILD_RADIUS, budget)
		_wild_centre = at
	if wildlife:
		wildlife.step(dt)
	_life_bed()
	# monkeys up in the trees of the tropical lands (wildlife/tree_monkeys.gd): a troop round the player, re-laid as they go
	if monkeys == null and String(WILD_KIND.get(map_id, "")) in ["tropical", "swamp"] and not region._tree_pts.is_empty() \
			and preload("res://scripts/phone.gd").crowd() > 0.05:
		monkeys = preload("res://scripts/wildlife/tree_monkeys.gd").new()
		region.world().add_child(monkeys)
		monkeys.setup(operator, region._tree_pts, func(x: float, z: float) -> float: return region.ground(x, z), 11)

## the green lands' own life under everything (Dec 30 sound pass): birdsong by day, crickets by night
var life_bed := ""
func _life_bed() -> void:
	var want := ""
	if String(WILD_KIND.get(map_id, "")) in ["forest", "tropical", "swamp"]:
		want = "crickets" if float(region._style.get("night", 0.0)) > 0.5 else "birds_day"
	if want == life_bed:
		return
	life_bed = want
	var snd := load("res://scripts/audio/sound.gd")
	if want == "":
		snd.loop_stop("life")
	else:
		snd.loop("life", want, -20.0 if want == "birds_day" else -22.0, 1.0)

## a kill's drop (gear_store.gd roll_drop, rolled at the operator's power) as an engram on the ground (engram_drop.gd);
## wildlife and broken cover drop nothing
func _engram_drop(t: Variant) -> void:
	if not (t is Gunplay.Target) or not (t as Gunplay.Target).has_meta("enemy"):
		return
	var e: Variant = t.get_meta("enemy")
	var source := "elite" if e != null and String(e.type) in ["elite", "executor", "captain"] else "enemy"
	var gear := Gear.load_save()
	var it := Gear.roll_drop(gear, source, randf(), Gear.operator_power(gear, Progression.level_for(int(Gear.profile_load().get("xp", 0)))), randi())
	if it.is_empty():
		return
	Gear.save(gear)
	var post := String(Gear.find_any(gear, String(it.id)).get("where", "")) == "postmaster"
	var line := "Picked up: %s%s" % [Gear.engram_name(it), "  ·  full: sent to the Dead Drop" if post else "  ·  decrypt it in INVENTORY"]
	var drop := preload("res://scripts/gear/engram_drop.gd").new()
	region.world().add_child(drop)
	drop.launch((t as Gunplay.Target).box.get_center() - Vector3(0, 0.9, 0), Gear.rarity_of(it), operator,
		func(x: float, z: float) -> float: return region.ground(x, z))
	drop.picked.connect(func(_r: String) -> void: controls.toast(line))

