extends Control
const SessionStore := preload("res://scripts/driving/drive_session_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## World Fracture (Godot): the Planetary Director. The globe is home; tapping a continent twice (or OPEN MAP) opens its region
## map, and Back returns to the globe. Android's back gesture goes back too.

const PlanetView := preload("res://scripts/planet_view.gd")
const RegionMap := preload("res://scripts/region_map.gd")
const Region3D := preload("res://scripts/region_3d.gd")
const GarageView := preload("res://scripts/garage/garage_view.gd")
const DriveView := preload("res://scripts/driving/drive_view.gd")
const StreetSlice := preload("res://scripts/city/street_slice.gd")
const CharacterCreator := preload("res://scripts/character/character_creator.gd")
const CharacterStore := preload("res://scripts/character/character_store.gd")
const CloudSave := preload("res://scripts/cloud/cloud_save.gd")
const CloudPanel := preload("res://scripts/cloud/cloud_panel.gd")
const RaceView := preload("res://scripts/racing/race_view.gd")
const Descent := preload("res://scripts/mission/descent.gd")
const Campaign := preload("res://scripts/mission/campaign.gd")
const Aftershock := preload("res://scripts/mission/aftershock.gd")
const ArenaView := preload("res://scripts/killbox/arena_view.gd")
const RoyaleView := preload("res://scripts/killbox/royale_view.gd")
const SkywaysView := preload("res://scripts/flying/skyways_view.gd")
var skyways: Control
const BossArena := preload("res://scripts/combat/boss_arena.gd")
const Boss := preload("res://scripts/combat/boss.gd")
const Airport := preload("res://scripts/airport/airport.gd")
const AirportView := preload("res://scripts/airport/airport_view.gd")
const ArrivalView := preload("res://scripts/airport/arrival_view.gd")
var boss_arena: Control
const Title := preload("res://scripts/front/title.gd")
const SettingsView := preload("res://scripts/front/settings_view.gd")
const PerfHud := preload("res://scripts/front/perf_hud.gd")
const ProfileView := preload("res://scripts/progress/profile_view.gd")
var title: Control
var settings_view: Control
## the view a street door opened; when it closes the street comes back
var _from_street: Control
var _mission_from_onboarding := false
const ModesHub := preload("res://scripts/modes/modes_hub.gd")
var modes: Control
var descent: Control
var killbox: Control
var royale: Control
var race_view: Control
var cloud: Node
var cloud_panel: Control
var cloud_line: Label
const Mission01 := preload("res://scripts/mission/mission_01.gd")

var planet_view: Control
var region_map: Control
var _dock: GridContainer
var _dock_panel: PanelContainer
var region_3d: Control
var garage: Control
var driving: Control

func _ready() -> void:
	# a save cut off by a crash is put back from its newest good backup before anything reads it (progress/safe_save.gd)
	for sp in ["user://profile.json", "user://inventory.json"]:
		(load("res://scripts/progress/safe_save.gd") as GDScript).call("recover", sp)
	(load("res://scripts/front/access.gd") as GDScript).call("apply", get_tree())   # the saved colour-blind filter
	preload("res://scripts/front/settings_store.gd").apply_orientation()   # the player's saved screen orientation
	preload("res://scripts/phone.gd").apply_global()   # the tier's shadow filter (realism pass, Nov 24)
	# NOVA's shell perk switched on from the save (gear/nova_shells.gd, Jan 1)
	(load("res://scripts/gear/nova_shells.gd") as GDScript).call("apply", (load("res://scripts/gear/gear_store.gd") as GDScript).call("profile_load"))
	# every shader compiled once behind the title, so the first shot / rain / blast never hitches (Jan 1, vfx/shader_warmup.gd)
	var warm: Node = load("res://scripts/vfx/shader_warmup.gd").new()
	warm.name = "ShaderWarmup"
	add_child(warm)
	# the UI is laid out for a 540 px wide portrait phone; turned sideways the same rule would shrink every button to half
	# its size, so the design size turns with the screen (540 × 1170 upright, 1170 × 540 on its side)
	get_tree().root.size_changed.connect(_fit_design_size)
	_fit_design_size()
	_unique_claims.call_deferred()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # the overlays (title, settings, operator) fill the window
	var bg := ColorRect.new()
	bg.color = Data.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# the front-door overlays (title, settings, operator panel) live on their own layer, over whatever the globe or a mode
	# adds later and under the frame-time readout
	_overlays = CanvasLayer.new()
	_overlays.layer = 50
	add_child(_overlays)
	add_child(PerfHud.new())   # the frame-time readout over everything (settings: perf_hud)
	add_child(preload("res://scripts/progress/trophy_popup.gd").new())   # trophies pop here (trophies.gd, Dec 25)
	planet_view = PlanetView.new()
	planet_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	planet_view.open_map.connect(_open_map)
	planet_view.fast_travel.connect(_fast_travel)
	add_child(planet_view)
	# the director's menu (Nov 18, the owner: "clean up the map tab, it's too cluttered … like Destiny and GTA"): the globe
	# stands alone; every shortcut that sat over it lives behind ☰ MENU, two columns in a panel at the bottom left
	_dock_panel = PanelContainer.new()
	_dock_panel.add_theme_stylebox_override("panel", Data.box(Color(0.02, 0.04, 0.07, 0.94), Data.RULE, 12))
	_dock_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_dock_panel.visible = false
	_dock = GridContainer.new()
	_dock.columns = 2
	_dock.add_theme_constant_override("h_separation", 6)
	_dock.add_theme_constant_override("v_separation", 6)
	_dock.custom_minimum_size = Vector2(460, 0)
	_dock_panel.add_child(_dock)
	# the DIRECTOR (front/director.gd, owner Dec 1: "function more like destiny menus"): the one place to pick what to
	# play — destinations, playlists, story, character, system. The old ☰ MENU dock below stays built for the shot hooks
	# but is never shown.
	var menu_b := Data.button("◆ ATLAS", true)
	menu_b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	menu_b.position = Vector2(20, -70)
	menu_b.custom_minimum_size = Vector2(170, 52)
	menu_b.pressed.connect(_open_director)
	# the garage (scripts/garage): a button over the globe
	var gb := Data.button("GARAGE", true)
	gb.custom_minimum_size = Vector2(0, 48)
	gb.pressed.connect(_open_garage)
	_dock_add(gb)
	var drive_button := Data.button("DRIVE", true)
	drive_button.custom_minimum_size = Vector2(0, 48)
	drive_button.pressed.connect(_open_drive)
	_dock_add(drive_button)
	var street_button := Data.button("NEXUS STREET", true)
	street_button.custom_minimum_size = Vector2(0, 48)
	street_button.pressed.connect(_open_street)
	_dock_add(street_button)
	var play := Data.button("▶ PLAY · M1 THE FRACTURE", true)
	play.custom_minimum_size = Vector2(0, 48)
	play.add_theme_font_size_override("font_size", 18)
	play.pressed.connect(_open_mission)
	_dock_add(play)
	var op_button := Data.button("OPERATOR", true)
	op_button.custom_minimum_size = Vector2(0, 48)
	op_button.pressed.connect(_open_creator)
	# the character menu (front/character_menu.gd): gear, armour style, clothes, appearance — as in every view
	var char_b := Data.button("CHARACTER · GEAR", true)
	char_b.custom_minimum_size = Vector2(0, 48)
	char_b.pressed.connect(func() -> void: load("res://scripts/front/character_menu.gd").open(get_tree()))
	_dock_add(char_b)
	# cloud save (scripts/cloud): sign-in and sync from the globe; a sync runs on launch and whenever a view closes
	cloud = CloudSave.new()
	cloud.add_to_group("cloud")    # online.gd takes your account id from it
	add_child(cloud)
	var life_button := Data.button("LIFE · BUSINESS · CREW · FAMILY · FACTION", true)
	life_button.custom_minimum_size = Vector2(0, 48)
	life_button.pressed.connect(_open_life)
	_dock_add(life_button)
	var cloud_button := Data.button("CLOUD", true)
	cloud_button.custom_minimum_size = Vector2(0, 48)
	cloud_button.pressed.connect(_open_cloud)
	_dock_add(cloud_button)
	# Game Modes (scripts/modes): PvP, Raids and Races, each its own mode
	var gm := Data.button("⚔ GAME MODES · PVP · RAIDS · RACES", true)
	gm.custom_minimum_size = Vector2(0, 48)
	gm.add_theme_font_size_override("font_size", 18)
	gm.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	gm.pressed.connect(_open_modes)
	_dock_add(gm)
	var fd := Data.button("▶ FRACTURE DESCENT · ACT 1 · fd-02…07", true)
	fd.custom_minimum_size = Vector2(0, 48)
	fd.add_theme_font_size_override("font_size", 18)
	fd.pressed.connect(_open_descent)
	_dock_add(fd)
	var side := Data.button("SIDE MISSIONS · quests, factions, world events", true)
	side.custom_minimum_size = Vector2(0, 48)
	side.pressed.connect(_open_side_board)
	_dock_add(side)
	var enc := Data.button("ENCOUNTER JOURNAL · the hidden unique encounters", true)
	enc.custom_minimum_size = Vector2(0, 48)
	enc.pressed.connect(_open_journal)
	_dock_add(enc)
	var race_button := Data.button("RACE", true)
	race_button.custom_minimum_size = Vector2(0, 48)
	race_button.pressed.connect(func(): _open_race())
	_dock_add(race_button)
	var kb := Data.button("KILLBOX", true)
	kb.custom_minimum_size = Vector2(0, 48)
	kb.add_theme_color_override("font_color", Color(1.0, 0.45, 0.7))
	kb.pressed.connect(_open_killbox)
	_dock_add(kb)
	var sky := Data.button("SKYWAYS", true)
	sky.custom_minimum_size = Vector2(0, 48)
	sky.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	sky.pressed.connect(_open_skyways)
	_dock_add(sky)
	var settings_b := Data.button("SETTINGS", true)
	settings_b.custom_minimum_size = Vector2(0, 48)
	settings_b.pressed.connect(_open_settings)
	_dock_add(settings_b)
	var rift := Data.button("RIFT GATE", true)
	rift.custom_minimum_size = Vector2(0, 48)
	rift.add_theme_color_override("font_color", Color(0.85, 0.55, 1.0))
	rift.pressed.connect(_open_boss)
	_dock_add(rift)
	add_child(_dock_panel)
	add_child(menu_b)
	cloud_line = Label.new()
	cloud_line.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	cloud_line.position = Vector2(160, -50)
	cloud_line.add_theme_font_size_override("font_size", 13)
	cloud_line.modulate = Color(0.7, 0.85, 0.95)
	cloud_line.text = cloud.status()
	add_child(cloud_line)
	cloud.status_changed.connect(func(t: String): cloud_line.text = t)
	if cloud.signed_in() and OS.get_cmdline_user_args().find("--shot") < 0:
		_sync_later.call_deferred()
	_dock_add(op_button)
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	# the front door: the title screen (step 7); shots skip it
	if OS.get_cmdline_user_args().find("--shot") < 0:
		_open_title.call_deferred()
	# a capture hook for checking the look off-device: --shot <png> [map:<id>] [sat]
	var args := OS.get_cmdline_user_args()
	var i := args.find("--shot")
	if i >= 0 and i + 1 < args.size():
		_shoot.call_deferred(args[i + 1], args.slice(i + 2))

## a director shortcut into the ☰ MENU column (it closes the menu when pressed)
func _dock_add(b: Button) -> void:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	b.clip_text = true
	b.custom_minimum_size.x = 220
	b.pressed.connect(func(): _dock_panel.visible = false)
	_dock.add_child(b)

## FAST TRAVEL from the planet map (owner, Nov 29): that region on foot, at the place picked; leaving it comes back to the
## planet with that continent as "you are here"
var _travel: Control
func _fast_travel(map_id: String, poi_id: String, patrol := false, strike := "") -> void:
	if _travel or Data.map(map_id).is_empty():
		return
	_dock_panel.visible = false
	var v := ArrivalView.new()
	v.dest = "NXC"
	v.region_id = map_id
	# safe zones (owner, Dec 1; scripts/world/safe_zones.gd): fast travel lands only on a safe zone you have found there.
	# Anything else (a place you have not found, or a land with none found) is the walk in from the border to find one.
	# A patrol or a strike is a launched activity and keeps its own start.
	if not patrol and strike == "":
		var SafeZones := preload("res://scripts/world/safe_zones.gd")
		var prof := preload("res://scripts/gear/gear_store.gd").profile_load()
		if not SafeZones.can_fast_travel(prof, map_id, poi_id):
			var found := SafeZones.found_in(prof, map_id)
			poi_id = String(found[0].id) if poi_id == "" and not found.is_empty() else ""
			v.border = poi_id == ""
	v.spawn_poi = poi_id
	v.patrol_mode = patrol     # the Director's PATROL: a Destiny patrol zone (patrol.gd)
	v.strike_id = strike       # the Director's VANGUARD STRIKES (strike.gd)
	v.closed.connect(func():
		if _travel:
			_travel.queue_free()
		_travel = null
		Sound.loops_stop()
		planet_view.set_here_map(map_id)
		planet_view.visible = true
		_planet_live(true))
	v.transit.connect(func(m: String):   # the Thalassia sub-dock's dive: close this land, open the next
		v.closed.emit()
		_fast_travel.call_deferred(m, ""))
	_travel = v
	planet_view.visible = false
	_planet_live(false)
	Sound.loops_stop()
	add_child(v)

func _open_map(map_id: String) -> void:
	if region_map:
		region_map.queue_free()
	region_map = RegionMap.new()
	region_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	region_map.closed.connect(_close_map)
	region_map.open_3d.connect(_open_3d)
	region_map.launch.connect(_map_launch)     # the map's director layer: LAUNCH / TRAVEL HERE (owner, Dec 1)
	add_child(region_map)
	region_map.show_map(map_id)
	planet_view.visible = false
	_planet_live(false)

func _open_3d(map_id: String, at: Variant, street: bool) -> void:
	_close_3d()
	region_3d = Region3D.new()
	region_3d.set_anchors_preset(Control.PRESET_FULL_RECT)
	region_3d.closed.connect(_close_3d)
	region_3d.enter_venue.connect(_enter_venue)
	add_child(region_3d)
	region_3d.show_region(map_id, at, Region3D.Mode.STREET if street else Region3D.Mode.CITY)
	if region_map:
		region_map.visible = false

## walks into a building from a 3D region's Street View (Thalassia's venues): the region waits under the interior and comes back
## when you step out
var _venue_view: Control
func _enter_venue(kind: String) -> void:
	if region_3d == null or _venue_view != null:
		return
	var view: Control
	if kind == "mall":
		var Gear := preload("res://scripts/gear/gear_store.gd")
		view = preload("res://scripts/city/mall_interior.gd").new()
		var gear: Dictionary = Gear.load_save()
		view.gear = gear
		view.profile = Gear.profile_load()
		view.shop_changed.connect(func():
			Gear.save(gear)
			Gear.profile_save(view.profile))
	else:
		if not preload("res://scripts/city/interiors.gd").VENUES.has(kind):
			return
		view = preload("res://scripts/city/interior_view.gd").new()
		view.kind = kind
		view.style = "thalassia" if region_3d.map_id == "thalassia" else region_3d.map_id
	_venue_view = view
	view.closed.connect(func():
		view.queue_free()
		_venue_view = null
		if region_3d:
			region_3d.visible = true
			region_3d.set_process(true)
			region_3d._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS)
	region_3d.visible = false
	region_3d.set_process(false)
	region_3d._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(view)

func _close_3d() -> void:
	if _venue_view:
		_venue_view.queue_free()
		_venue_view = null
	if region_3d:
		region_3d.queue_free()
		region_3d = null
	if region_map:
		region_map.visible = true

func _open_drive() -> void:
	if driving or garage:
		return
	driving = DriveView.new()
	driving.set_anchors_preset(Control.PRESET_FULL_RECT)
	driving.closed.connect(_close_drive)
	add_child(driving)
	_planet_live(false)

var street: Control
## Nexus City opens at night (the owner's Nov 8 references: neon, wet streets, the spire's rings); DAY toggles it back
## the streets follow the cities' day-night cycle (owner, Dec 5: "Day-night cycle" — daylight like the South Beach and
## Long Beach pictures, the neon at night): night unless the clock says day (Region3D.city_phase; headless stays night)
func _clock_night() -> bool:
	return not Region3D.city_phase() in ["day", "golden"]

func _open_street(night := true, style := "nexus", walk := true) -> void:
	if street or driving or garage:
		return
	if style == "neon" and not night:
		style = "coast"      # Neon City by day is its South Beach strip (Ocean Drive); the neon canyon is its night
	street = StreetSlice.new()
	street.night = night
	street.golden = not night and Region3D.city_phase() == "golden"     # the late-afternoon light (owner, Dec 6)
	street.style = style
	street.walk = walk
	street.toggle_style.connect(func():
		var n: bool = street.night
		var st: String = street.style
		_close_street()
		_open_street(n, StreetSlice.STYLES[(StreetSlice.STYLES.find(st) + 1) % StreetSlice.STYLES.size()], walk))
	street.toggle_night.connect(func():
		var was: bool = street.night
		var st2: String = street.style
		_close_street()
		_open_street(not was, st2, walk))
	street.closed.connect(_close_street)
	street.door.connect(_street_door)
	add_child(street)
	_planet_live(false)

## a hub door on the street: the street waits (hidden, not processing) while the mode runs, then comes back
func _street_door(id: String) -> void:
	if not street or _from_street:
		return
	var view: Control = null
	match id:
		"modes":
			view = ModesHub.new()
		"skyways":
			view = SkywaysView.new()
		"rift":
			view = BossArena.new()
		"descent":
			# the crash-site transport: the main story (Chapter 1 — The Aftershock, the owner's Nov 22 screenplays, to Mission 70)
			view = _story_view()
		"apartment":
			# after Mission 1 the door is your home: sleep and save (mission_01.gd `home`)
			Mission01.home = Mission01.done_before()
			view = Mission01.new()
			view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"fort":
			view = preload("res://scripts/military/fort_view.gd").new()
		"overlook":
			# the Highlands Overlook (overlook.gd): Nexus on foot, from the crag's cap
			view = ArrivalView.new()
			view.dest = "NXC"
			view.region_id = "nexus"
			view.on_cap = true
		"drain":
			# under the city (explore/caves.gd): the Underline under Nexus, the Neon Undercity under Neon City
			view = preload("res://scripts/city/interior_view.gd").new()
			view.kind = "cave"
			view.style = "neon-sewers" if street.style == "neon" else "underline"
		"airport":
			# the city's own airport: Neon City International from Neon City's street, Nexus City International otherwise
			view = _airport_view("NEC" if street.style == "neon" else "NXC", false)
		_:
			# the buildings you walk into (interiors.gd)
			if preload("res://scripts/city/interiors.gd").DOORS.has(id):
				view = preload("res://scripts/city/interior_view.gd").new()
				view.kind = id
				view.style = street.style
	if view == null:
		return
	street.visible = false
	street.set_process(false)
	street._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	street.sound_off()
	_show_from_street(view)

## puts a system over the hidden street; closing it brings the street back (in the city you left from, if you flew)
func _show_from_street(view: Control) -> void:
	_from_street = view
	view.closed.connect(func():
		var come_back: String = String(_from_street.get("return_style")) if _from_street.get("return_style") != null else ""
		# the metro rides you down the avenue: the view says where you come up (interior_view.gd `exit_at`)
		var come_up: Variant = _from_street.get("exit_at")
		# slept at home: the street outside at the hour you woke (mission_01.gd `wake_night`)
		var woke: Variant = _from_street.get("wake_night")
		_from_street.queue_free()
		_from_street = null
		Sound.loops_stop()
		if street and come_back != "" and come_back != street.style:
			# you flew to the other city: its street, at its usual hour
			var walk: bool = street.walk
			_close_street()
			_open_street(come_back == "neon", come_back, walk)
		elif street:
			street.visible = true
			street.set_process(true)
			street._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			street.sound_on()
			if come_up is Vector3 and come_up != Vector3.INF:
				street.come_up_at(come_up)
			if woke is bool and bool(woke) != street.night:
				street.toggle_night.emit()
		_sync_later())
	if view.has_signal("flew"):
		view.flew.connect(_flown.bind(view))
	if view.has_signal("outside"):
		view.outside.connect(_walk_out.bind(view))
	if view.has_signal("roll_on"):
		view.roll_on.connect(_roll_on.bind(view))
	if view.has_signal("story_next"):
		view.story_next.connect(_roll_on.bind(view))
	if view.has_signal("unique_called"):
		view.unique_called.connect(_unique_called.bind(view))
	if view.has_signal("job_called"):
		view.job_called.connect(_job_called.bind(view))
	add_child(view)

func _airport_view(code: String, arriving: bool) -> Control:
	var v := AirportView.new()
	v.code = code
	v.arriving = arriving
	return v

## the story the crash-site door opens: the main story, Missions 2–70, and nothing after it (owner, Nov 24: "we shouldn't
## be moving backwards, no duplicate missions" — it used to roll on into the original campaign, which starts again at
## Mission 02 and retells the same arc; the original set and Act 1's descent are no longer on the story path)
## Mission 1 first: until it has been played through (profile `m1_drop`, set at its end) the door opens the apartment
func _story_view() -> Control:
	var pf := FileAccess.open("user://profile.json", FileAccess.READ)
	if pf:
		var pd: Variant = JSON.parse_string(pf.get_as_text())
		if pd is Dictionary and (pd as Dictionary).get("m1_drop", false) == true:
			# the Fracture Descent is the road out of Nexus between Mission 10 and Mission 11 (owner, Nov 24: fold it in)
			if ((pd as Dictionary).get("aftershock_done", []) as Array).has("10") and not Descent.chapter_cleared():
				return Descent.new()
			return Aftershock.new()
	var m1: Control = Mission01.new()
	m1.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return m1

## the story goes on in the same place: Mission 01 → the main story, over the same hidden street
func _roll_on(from_view: Control) -> void:
	if _from_street != from_view:
		return
	_from_street = null
	from_view.queue_free()
	Sound.loops_stop()
	_show_from_street(_story_view())

## walked out of a region's airport (Azure Isles, Frostveil, Solara): that region on foot
func _walk_out(code: String, from_view: Control) -> void:
	if _from_street != from_view:
		return
	var next := ArrivalView.new()
	next.dest = code
	_from_street = null
	from_view.queue_free()
	Sound.loops_stop()
	_show_from_street(next)

## a flight took off: the old view goes, the destination opens over the street (the other airport, or a region)
func _flown(to: String, from_view: Control) -> void:
	if _from_street != from_view:
		return
	var next: Control
	if Airport.AIRPORTS.has(to):
		next = _airport_view(to, true)
	else:
		next = ArrivalView.new()
		next.dest = to
	_from_street = null
	from_view.queue_free()
	Sound.loops_stop()
	_show_from_street(next)

## the title screen and what its buttons do
func _open_title() -> void:
	if title:
		return
	title = Title.new()
	title.pressed.connect(_title_action)
	_overlays.add_child(title)
	_planet_live(false)

func _close_title() -> void:
	if title:
		title.queue_free()
		title = null
	_planet_live(true)

func _title_action(action: String) -> void:
	match action:
		"continue":
			_close_title()
			_open_street(_clock_night(), "nexus", true)
		"story":
			# the main story at the next mission (title.gd STORY): the street, then the crash-site transport at once
			_close_title()
			_open_street(_clock_night(), "nexus", true)
			_street_door.call_deferred("descent")
		"new":
			_close_title()
			_back_to_title = true
			_open_creator(true)
		"modes":
			_close_title()
			_open_modes()
		"globe":
			_close_title()
		"director":
			_close_title()
			_open_director()
		"settings":
			_open_settings()
		"operator":
			_open_profile()
		"cloud":
			_close_title()
			_back_to_title = true
			_open_cloud()

## the DIRECTOR (front/director.gd): opened from the globe's ◆ DIRECTOR and the title; LAUNCH runs the activity here
var director: Control
func _open_director() -> void:
	if director:
		return
	director = load("res://scripts/front/director.gd").new()
	director.closed.connect(_close_director)
	director.launch.connect(_director_launch)
	_overlays.add_child(director)

func _close_director() -> void:
	if director:
		director.queue_free()
		director = null

## a region map's activity card: TRAVEL HERE ("travel", "map|poi") lands you at the place, the rest run as the
## Director's LAUNCH does
func _map_launch(action: String, arg: String) -> void:
	_close_map()
	if action == "travel":
		var parts := arg.split("|")
		_fast_travel(parts[0], parts[1] if parts.size() > 1 else "")
	else:
		_director_launch(action, arg)

func _director_launch(action: String, arg: String) -> void:
	_close_director()
	match action:
		"map":
			_open_map(arg)     # a destination's map, Destiny's director view of it (region_map.gd activities)
		"tower":
			# the Tower off Nexus City's avenue (interiors.gd "tower"): the street first, then in through its door
			_open_street(_clock_night(), "nexus", true)
			await get_tree().process_frame
			await get_tree().process_frame
			_street_door("tower")
		"patrol":
			_fast_travel(arg, "", true)
		"street":
			_open_street()
		"garage":
			_open_garage()
		"drive":
			_open_drive()
		"story":
			# the main story leaves from the crash-site transport on the avenue, as it does on foot; Mission 1 first
			if not Mission01.done_before():
				_open_mission()
			else:
				_open_street(_clock_night(), "nexus", true)
				await get_tree().process_frame
				await get_tree().process_frame
				_street_door("descent")
		"descent":
			_open_descent()
		"side":
			_open_side_board()
		"side_one":
			# one side mission, from its giver's node on a land's map (mission/world_jobs.gd)
			_open_side(arg)
		"journal":
			_open_journal()
		"dungeon":
			# a dungeon whose way in has been found (the land map's DUNGEON node, dungeon_entrances.gd): straight in
			var dv: Control = load("res://scripts/dungeon/dungeon_view.gd").new()
			dv.dungeon_id = arg
			dv.set_anchors_preset(Control.PRESET_FULL_RECT)
			dv.closed.connect(func():
				dv.queue_free()
				_planet_live(true))
			_planet_live(false)
			add_child(dv)
		"strike":
			# a Vanguard strike (strike.gd) in its land; "rift" is the Rift Gate's boss arena; "" the playlist's pick
			if arg == "rift":
				_open_boss()
			else:
				var Strike = load("res://scripts/mission/strike.gd")
				var sid: String = arg if Strike.STRIKES.has(arg) else String(Strike.pick(randf()))
				_fast_travel(String(Strike.STRIKES[sid].land), "", false, sid)
		"crucible", "royale":
			_open_modes()
			if modes:
				modes.open_mode("pvp")
		"raid":
			_open_modes()
			if modes:
				modes.open_mode("raids")
		"race":
			_open_race()
		"skyways":
			_open_skyways()
		"character":
			load("res://scripts/front/character_menu.gd").open(get_tree())
		"profile":
			_open_profile()
		"operator":
			_open_creator()
		"life":
			_open_life()
		"settings":
			_open_settings()
		"cloud":
			_open_cloud()

func _open_settings() -> void:
	if settings_view:
		return
	settings_view = SettingsView.new()
	settings_view.closed.connect(func():
		settings_view.queue_free()
		settings_view = null)
	_overlays.add_child(settings_view)

var profile_view: Control
var _overlays: CanvasLayer
func _open_profile() -> void:
	if profile_view:
		return
	profile_view = ProfileView.new()
	profile_view.closed.connect(func():
		profile_view.queue_free()
		profile_view = null)
	_overlays.add_child(profile_view)

var life_view: Control
## LIFE (progress/life_view.gd): the sandbox's ventures, from the globe
func _open_life() -> void:
	if life_view:
		return
	life_view = preload("res://scripts/progress/life_view.gd").new()
	life_view.closed.connect(func():
		life_view.queue_free()
		life_view = null)
	_overlays.add_child(life_view)

func _close_street() -> void:
	if street:
		street.queue_free()
		street = null
	Sound.ambience("")
	_planet_live(true)
	_sync_later()

func _open_descent() -> void:
	if descent:
		return
	descent = Descent.new()
	descent.closed.connect(_close_descent)
	descent.roll_on.connect(_close_descent)   # played from the globe: CONTINUE comes back here; the street door goes on
	add_child(descent)
	_planet_live(false)

## the side missions (scripts/mission/side_board.gd → side_mission.gd): the board, then one mission over the globe
var side_board: Control
func _open_side_board() -> void:
	if side_board or descent:
		return
	side_board = load("res://scripts/mission/side_board.gd").new()
	side_board.closed.connect(func(): side_board.queue_free(); side_board = null)
	side_board.play.connect(_open_side)
	add_child(side_board)

func _open_side(id: String) -> void:
	if side_board:
		side_board.queue_free()
		side_board = null
	if descent:
		return
	var SideMission = load("res://scripts/mission/side_mission.gd")
	SideMission.pending = id
	descent = SideMission.new()
	descent.closed.connect(_close_descent)
	add_child(descent)
	_planet_live(false)

## the hidden unique encounters (scripts/mission/encounter_journal.gd → unique_encounter.gd)
var journal: Control
func _open_journal() -> void:
	if journal or descent:
		return
	journal = load("res://scripts/mission/encounter_journal.gd").new()
	journal.closed.connect(func(): journal.queue_free(); journal = null)
	journal.play.connect(_open_unique)
	add_child(journal)

func _open_unique(mission: String, rematch := false) -> void:
	if journal:
		journal.queue_free()
		journal = null
	if descent:
		return
	var Unique = load("res://scripts/mission/unique_encounter.gd")
	Unique.pending = mission
	Unique.rematch = rematch
	descent = Unique.new()
	descent.closed.connect(_close_descent)
	add_child(descent)
	_planet_live(false)

## the Sky Sovereign came down over a free-roam view (sky_sovereign.gd): the view sleeps under his fight and wakes after
var _under_unique: Control
func _unique_called(mission: String, view: Control) -> void:
	if descent or _from_street != view:
		return
	_under_unique = view
	view.visible = false
	view.process_mode = Node.PROCESS_MODE_DISABLED
	_open_unique(mission, true)

## a mission taken up from its giver out in a land (arrival_view.gd givers, mission/world_jobs.gd): the land sleeps under
## the mission, as under the Sovereign's fight, and wakes with you where you stood
func _job_called(kind: String, id: String, view: Control) -> void:
	if descent or _from_street != view:
		return
	_under_unique = view
	view.visible = false
	view.process_mode = Node.PROCESS_MODE_DISABLED
	if kind == "side":
		_open_side(id)
		return
	descent = _story_view()
	if descent.has_signal("closed"):
		descent.closed.connect(_close_descent)
	descent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(descent)
	_planet_live(false)

func _close_descent() -> void:
	if descent:
		descent.queue_free()
		descent = null
	if _under_unique and is_instance_valid(_under_unique):
		_under_unique.visible = true
		_under_unique.process_mode = Node.PROCESS_MODE_INHERIT
		if _under_unique.has_method("refresh_mark"):
			_under_unique.refresh_mark()
	_under_unique = null
	_planet_live(true)
	_sync_later()

## the planet under a view: paused, and its 3D no longer drawn (a full-screen view over it does not stop its SubViewport
## rendering — the race paid for a hidden planet every frame, ~0.7M primitives on a phone, Nov 29); live again, both back.
## The viewport keeps its last frame, so a view that leaves the planet showing round it shows it still.
func _planet_live(on: bool) -> void:
	if planet_view == null:
		return
	planet_view.set_process(on)
	var vp: Variant = planet_view.get("_vp")
	if vp is SubViewport:
		(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func _open_race(track_id := "") -> void:
	if race_view:
		return
	race_view = RaceView.new()
	if track_id != "":
		race_view.track_id = track_id
	race_view.closed.connect(_close_race)
	add_child(race_view)
	_planet_live(false)

func _close_race() -> void:
	if race_view:
		race_view.queue_free()
		race_view = null
	_planet_live(true)   # the race opens from the planet's RACE button; back to a live globe

## Game Modes: the hub hosts the PvP, Raids and Races views itself (scripts/modes/modes_hub.gd)
func _open_modes() -> void:
	if modes:
		return
	modes = ModesHub.new()
	modes.closed.connect(_close_modes)
	add_child(modes)
	_planet_live(false)

func _close_modes() -> void:
	if modes:
		modes.queue_free()
		modes = null
	_planet_live(true)
	_sync_later()

## the Killbox: its own mode like Destiny's Crucible (owner, Dec 1) — the hub's Killbox page on its own, playlists,
## Valor and Glory (scripts/killbox/crucible.gd); BACK there comes back here
func _open_killbox() -> void:
	if killbox:
		return
	killbox = ModesHub.new()
	killbox.direct = "pvp"
	_planet_live(false)
	killbox.closed.connect(_close_killbox)
	add_child(killbox)

## the Rift Gate: the six Fracture bosses (scripts/combat/boss*.gd)
func _open_boss() -> void:
	if boss_arena:
		return
	boss_arena = BossArena.new()
	boss_arena.closed.connect(_close_boss)
	add_child(boss_arena)

func _close_boss() -> void:
	if boss_arena:
		boss_arena.queue_free()
		boss_arena = null

## Skyways: aircraft and watercraft over Nexus City (scripts/flying/)
func _open_skyways() -> void:
	if skyways:
		return
	skyways = SkywaysView.new()
	skyways.closed.connect(_close_skyways)
	add_child(skyways)

func _close_skyways() -> void:
	if skyways:
		skyways.queue_free()
		skyways = null

func _close_killbox() -> void:
	if killbox:
		killbox.queue_free()
		killbox = null
	_planet_live(true)
	_sync_later()

func _open_cloud() -> void:
	if cloud_panel:
		return
	cloud_panel = CloudPanel.new()
	cloud_panel.cloud = cloud
	cloud_panel.closed.connect(_close_cloud)
	_overlays.add_child(cloud_panel)     # over the globe's own UI layers, so nothing shows or taps through
	_planet_live(false)

func _close_cloud() -> void:
	if cloud_panel:
		cloud_panel.queue_free()
		cloud_panel = null
	_planet_live(true)
	_return_to_title()

## ACCOUNT and NEW GAME opened from the title come back to it on BACK (owner, Nov 28: "Account setup needs a back button")
var _back_to_title := false
func _return_to_title() -> void:
	if _back_to_title:
		_back_to_title = false
		_open_title()

## a background sync when signed in (the files may have changed while a view was open)
func _sync_later() -> void:
	if cloud and cloud.signed_in() and not cloud.busy:
		cloud.sync()

var creator: Control
func _open_creator(first := false) -> void:
	if creator:
		return
	creator = CharacterCreator.new()
	creator.onboarding = first
	creator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	creator.closed.connect(func() -> void: _close_creator(); _return_to_title())
	creator.confirmed.connect(func(_l: Dictionary) -> void:
		_back_to_title = false
		var was_first: bool = creator.onboarding
		_close_creator()
		if was_first:
			_mission_from_onboarding = true
			_open_mission())
	add_child(creator)
	_planet_live(false)

var mission: Control
func _open_mission() -> void:
	if mission or creator:
		return
	mission = Mission01.new()
	mission.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mission.closed.connect(_close_mission)
	mission.story_next.connect(_mission_on_to_story)
	add_child(mission)
	_planet_live(false)
	planet_view.visible = false

## Mission 1 done and the player went straight on: the city opens (home), and Mission 2 over it
func _mission_on_to_story() -> void:
	_mission_from_onboarding = false
	_close_mission()
	_open_street(_clock_night(), "nexus", true)
	await get_tree().process_frame
	await get_tree().process_frame
	_street_door("descent")

func _close_mission() -> void:
	if mission:
		mission.queue_free()
		mission = null
	planet_view.visible = true
	_planet_live(true)
	_sync_later()
	if _mission_from_onboarding:
		# the opening done: the city is home
		_mission_from_onboarding = false
		_open_street(_clock_night(), "nexus", true)

func _close_creator() -> void:
	if creator:
		creator.queue_free()
		creator = null
	_planet_live(true)
	_sync_later()

func _close_drive() -> void:
	if driving:
		driving.queue_free()
		driving = null
	_planet_live(true)

func _open_garage() -> void:
	if garage:
		return
	garage = GarageView.new()
	garage.set_anchors_preset(Control.PRESET_FULL_RECT)
	garage.closed.connect(_close_garage)
	add_child(garage)
	_planet_live(false)

func _close_garage() -> void:
	if garage:
		garage.queue_free()
		garage = null
	_planet_live(true)

func _close_map() -> void:
	if region_map:
		region_map.queue_free()
		region_map = null
	planet_view.visible = true
	_planet_live(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if mission:
			_close_mission()
		elif creator and not creator.onboarding:
			_close_creator()
		elif modes and modes.view:
			modes._view_closed()
		elif modes and modes._mode != "":
			modes.show_hub()
		elif modes:
			_close_modes()
		elif street and street.sports_overlay:
			street.close_sports()
		elif street and street.casino_overlay:
			street.close_casino()
		elif street and street.condo_overlay:
			street.close_condos()
		elif street and street.mall_overlay and street.mall_overlay.shop_overlay:
			street.mall_overlay.close_shop()
		elif street and street.mall_overlay:
			street.close_mall()
		elif street and street.garage_overlay:
			street.close_garage()
		elif street:
			_close_street()
		elif driving and driving.garage_overlay != null:
			driving._close_city_garage()
		elif driving:
			_close_drive()
		elif garage:
			_close_garage()
		elif region_3d:
			_close_3d()
		elif region_map:
			_close_map()
		elif what == NOTIFICATION_WM_CLOSE_REQUEST:
			get_tree().quit()

func _shoot(path: String, opts: Array) -> void:
	for o in opts:
		if String(o).begins_with("select:"):
			planet_view.select(String(o).substr(7))
		if String(o).begins_with("map:"):
			_open_map(String(o).substr(4))
		# facility:<aviation|military>:<vehicle>[:opt=level,...]  the Aviation Hangar / Military Motor Pool with that
		# vehicle owned and worked on (a scratch save: nothing is written)
		if String(o).begins_with("facility:"):
			var fa := String(o).split(":")
			var fv: Control = load("res://scripts/garage/facility_view.gd").new()
			fv.fac = fa[1]
			fv.persist = false
			fv.state = load("res://scripts/garage/garage_state.gd").fresh()
			fv.state.credits = 64000
			var fid := fa[2] if fa.size() > 2 else ""
			fv.profile = { "nex": 64000, "air": { "aircraft": { "NXC": [fid] } }, "cars_owned": [fid] }
			if fa.size() > 3:
				var lv := {}
				for kv in fa[3].split(","):
					lv[kv.get_slice("=", 0)] = int(kv.get_slice("=", 1))
				fv.state.upgrades[fid] = lv
			fv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(fv)
			await get_tree().process_frame
			if fid != "":
				fv.show_vehicle(fid)
		# garage[:shop[:car[:item,item...]]]  e.g. garage:neon-performance:street-racer:paint-red,spoiler-gt,glow-cyan
		if String(o).begins_with("garage"):
			var g := String(o).split(":")
			_open_garage()
			if g.size() > 1 and g[1] != "":
				garage._enter_shop(g[1])
			if g.size() > 2 and g[2] != "":
				garage.show_car(g[2])
			if g.size() > 3:
				garage.state.rep = { "nexus-customs": 3, "neon-performance": 3, "ironworks": 3, "fracture-dynamics": 3 }
				garage.pick(Array(g[3].split(",")))
			# garage:<shop>:<car>:<parts>:<tab>  opens a tab (e.g. TUNING)
			if g.size() > 4 and g[4] != "":
				garage.group = g[4].to_upper()
				garage.set_tune("rim", 22)
				garage.set_tune("camber", -6)
				garage._refresh()
		# drive[:vehicle index[:throttle]]  e.g. drive:0:1 drives the first car flat out
		if String(o).begins_with("drive"):
			var d := String(o).split(":")
			_open_drive()
			await get_tree().process_frame
			if d.size() > 1:
				driving._select_index(int(d[1]))
			if d.size() > 2:
				driving._touch_changed(float(d[2]), float(d[3]) if d.size() > 3 else 0.0, 0.0)
			# drive:i:0:0:garage parks at Nexus Customs and opens it over the street
			if d.size() > 4 and d[4] == "garage":
				driving.vehicle.position = Vector3(-32, 0, -66)
				driving.vehicle.rotation.y = 0.0
				for k in 20:
					await get_tree().process_frame
				driving._open_city_garage()
		# slice[day][coast|neon][walk][garage]  the street slice as a look-dev shot (fixed camera), or on foot with "walk"
		if String(o).begins_with("slice"):
			# slicewalk:armed  walks the street armed whatever Mission 01's save says (holsters, cover, the troopers)
			if String(o).contains("armed"):
				load("res://scripts/city/street_slice.gd").force_armed = true
			_open_street(String(o).contains("night") or not String(o).contains("day"), "coast" if String(o).contains("coast") else ("neon" if String(o).contains("neon") else "nexus"), String(o).contains("walk"))
			# slice:at=z  stands the operator that far along the avenue first (its blocks stream in round there)
			if String(o).contains("at="):
				var az := float(String(o).split("at=")[1].split(":")[0].split(",")[0])
				await get_tree().process_frame
				street.operator.position = Vector3(0, 0, az)
				if street.district:
					street._apply_district(street.district.update(az, true))
			# slice:look=x,y,z,tx,ty,tz  the look-dev camera from a point at a target (street set and wet-night checks)
			if String(o).contains("look="):
				var v := String(o).split("look=")[1].split(",")
				if v.size() >= 6:
					street.look_from(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
			# slicewalk:run holds the stick forward-right with sprint for the shot; slicewalk:jump also jumps once
			if String(o).contains("walk:"):
				street.controls.scripted = true
				street.controls.move = Vector2(0.35, 1.0) if String(o).contains("run") else Vector2(0.0, 1.0)
				street.controls.sprint = String(o).contains("run")
				if String(o).contains("jump"):
					street.controls._jump = true
			# slicewalk:armed:grapple  faces the west facade from the walk, fires the grapple at it and shoots mid-pull
			if String(o).contains("grapple"):
				street.controls.scripted = true
				street.controls.move = Vector2.ZERO
				street.operator.position = Vector3(2.0, 0.18, -20.0)
				street.operator.cam_yaw = -PI * 0.5
				street.operator.cam_pitch = -0.08   # a touch up: the facade, not the kerb
				street._look_pts = []   # the chase camera, not the look-dev one
				for i in 30:
					await get_tree().process_frame
				street.controls._grapple = true
				for i in 14:
					await get_tree().process_frame
				print("grapple: anchored ", street.operator.grapple_anchor, " at ", street.operator.position.round(), " pulling ", street.operator.grappling())
			# slicewalk:doors stands at the Killbox terminal with its ENTER prompt up
			if String(o).contains("walk:doors"):
				street.operator.position = Vector3(-10.0, 0.18, -40.6)
				street.operator.heading = PI * 1.5
				street.operator.cam_yaw = PI * 0.5
			# slicewalk:blackmarket  stands at Rusty Trigger's door (the ☰ BLACK MARKET entry); slicewalk:cel forces the street look on
			if String(o).contains("blackmarket"):
				street.go_to_black_market()
				street.controls.move = Vector2.ZERO
				street._look_pts = []   # the chase camera, not the look-dev one
			# slicewalk:skate[=grind]  the skate race on (no skates needed for the shot), past the countdown; =grind drops
			# the operator onto the first rail
			if String(o).contains("skate") and street.skate:
				street.skate.free_pass = true
				street.skate.begin()
				street.skate.state = "racing"
				street.controls.move = Vector2.ZERO
				if not String(o).contains("look="):
					street._look_pts = []
				street.operator.cam_yaw = 0.45      # behind and to the road side
				street.operator.cam_pitch = -0.12
				if String(o).contains("skate=grind"):
					var rl: Dictionary = street.skate.rails[0]
					street.operator.position = (rl.a as Vector3).lerp(rl.b, 0.3) + Vector3(0.2, 0.4, 0)
					street.operator.grounded = false
					street.operator.velocity = ((rl.b as Vector3) - (rl.a as Vector3)).normalized() * 11.0
			# slicewalk:...:nolook  the phone look's pass off (vfx/look_post.gd), for before / after shots
			# slicewalk:...:chase  the operator's own camera instead of the look-dev one
			if String(o).contains("chase"):
				street._look_pts = []
			if String(o).contains("nolook") and street.look:
				street.look.visible = false
			if String(o).contains("aodebug") and street.look and street.look.material_override:
				(street.look.material_override as ShaderMaterial).set_shader_parameter("debug_ao", true)
			if String(o).contains(":cel"):
				street.cel_forced = true
				street.cel.snap(true)
			# slicewalk:court=<id>[:still]  starts at a Nexus district court's side street (nexus_districts.gd COURTS ids) and walks in
			if String(o).contains("court="):
				street.go_to_court(String(o).split("court=")[1].split(":")[0])
				if String(o).contains("still"):
					street.controls.move = Vector2.ZERO
			# slicewalk:npc=<id>[:hour=<h>][:talk|:browse|:chat=<other>]  stands by one of Nexus City's named people (scripts/npc/) at that hour, and
			# optionally opens a conversation
			if String(o).contains("npc=") and street.npcs:
				var nid := String(o).split("npc=")[1].split(":")[0]
				if String(o).contains("hour="):
					street.npcs.hour_override = float(String(o).split("hour=")[1].split(":")[0])
					street.npcs._schedule()
				street.controls.scripted = true
				street.controls.move = Vector2.ZERO
				if street.npcs.npcs.has(nid):
					var nm: Node3D = street.npcs.npcs[nid].mover
					nm.position = nm.position.move_toward(street.npcs.npcs[nid].goal, 99.0)
					var at: Vector3 = nm.position + Vector3(-signf(nm.position.x) * 2.6, 0, 1.6)
					street.operator.position = at
					street.operator.heading = atan2(nm.position.x - at.x, nm.position.z - at.z)
					street.operator.cam_yaw = street.operator.heading + PI
					# :chat=<other>  the two of them mid-conversation (street_life.gd), the other stood beside, speech bubbles up
					if String(o).contains(":chat=") and street.npcs.npcs.has(String(o).split(":chat=")[1].split(":")[0]):
						var oid := String(o).split(":chat=")[1].split(":")[0]
						var on: Node3D = street.npcs.npcs[oid].mover
						on.position = nm.position + Vector3(signf(nm.position.x) * -1.4, 0, -1.2)
						street.npcs.npcs[oid].goal = on.position
						street.npcs.npcs[oid].path = []
						street.operator.position = nm.position + Vector3(-signf(nm.position.x) * 4.5, 0, 4.0)
						street.operator.heading = atan2(nm.position.x - street.operator.position.x, nm.position.z - street.operator.position.z)
						street.operator.cam_yaw = street.operator.heading + PI
						street.look_from(nm.position + Vector3(-signf(nm.position.x) * 3.6, 1.9, 5.2), nm.position + Vector3(-signf(nm.position.x) * 0.7, 1.7, -0.6))
						var t: Array = street.npcs.Life.tie(nid, oid)
						if not t.is_empty():
							var c := { "a": String(t[0]), "b": String(t[1]), "lines": street.npcs.Life.exchange(t, 0), "i": -1, "t": 0.0, "stage": "talk", "walker": "", "age": 0.0 }
							street.npcs.npcs[nid].chat = c
							street.npcs.npcs[oid].chat = c
							street.npcs.chats.append(c)
							street.npcs._chat_cool = 999.0
					if String(o).contains(":talk") or String(o).contains(":browse"):
						for k in 3:
							await get_tree().process_frame
						street.npcs.talk(nid)
						if String(o).contains(":browse"):
							street.npcs._browse(nid)
			# slicewalk:tank walks the operator to the Goliath tank by the garage and climbs in (then drives)
			if String(o).contains("walk:tank"):
				for c in street.parked:
					if String(c.get_meta("vehicle", "")) == "goliath-tank":
						street.operator.position = c.position + Vector3(3.0, 0.18, 0.0)
						street.enter_car(c)
				street.controls.scripted = true
				street.controls.move = Vector2(0.6, 0.8)
			# slicewalk:tankfire[:missiles][:delay=N] parks the Goliath mid-road facing down the avenue and, N frames in
			# (default 40), holds CANNON or fires the missile pod once: a look at the shells, the rockets and the blasts
			if String(o).contains("walk:tankfire"):
				var st3 := street
				var wait := [int(String(o).split("delay=")[1].split(":")[0]) if String(o).contains("delay=") else 40]
				var pod := String(o).contains("missiles")
				st3.controls.move = Vector2.ZERO
				if st3.driving_car:
					var tn: Node3D = st3.driving_car.node
					tn.position = Vector3(1.5, 0.0, 30.0)
					tn.rotation.y = 0.0
					st3.operator.cam_yaw = 0.0
					st3.operator.cam_pitch = -0.06
				var tick := func() -> void:
					wait[0] -= 1
					if wait[0] == 0:
						if pod:
							st3.controls._missiles = true
						else:
							st3.controls._cannon_held = true
				get_tree().process_frame.connect(tick)
			# slicewalk:district starts at the far end of the hub block walking +z across the tile boundary
			if String(o).contains("walk:district"):
				street.controls.scripted = true
				street.operator.position = Vector3(8.0 + 3.4, 0.18, 125.0)
				street.operator.heading = 0.0
				street.operator.cam_yaw = PI
				street.controls.move = Vector2(0.0, 1.0)
				street.controls.sprint = true
			# slicewalk:fire stands and holds the trigger at the dummies; :sniper / :fusion swap first
			if String(o).contains("walk:fight"):
				street.controls.scripted = true
				street.controls.move = Vector2(0.0, 1.0)
				street.controls.sprint = true
			# slicewalk:drive[:N] takes the nearest parked car and drives forward with the stick for N frames
			if String(o).contains("walk:drive"):
				street.controls.scripted = true
				# a frame later: the street's first frame settles the operator and the parked cars before anyone climbs in
				# (walk:drive:bike=<id> drives a showroom bike out of the garage instead: the rider astride it in a helmet)
				var st := street
				var bike_id := String(o).split("bike=")[1].split(":")[0] if String(o).contains("bike=") else ""
				get_tree().process_frame.connect(func():
					if bike_id != "":
						st.drive_out(bike_id)
						st.controls.move = Vector2(-0.12, 1.0)
						return
					var nearest: Node3D = null
					for c in st.parked:
						if nearest == null or c.position.distance_to(st.operator.position) < nearest.position.distance_to(st.operator.position):
							nearest = c
					if nearest:
						st.enter_car(nearest)
						st.controls.move = Vector2(-0.12, 1.0)   # pull out toward the road
					, CONNECT_ONE_SHOT)
			# slicewalk:neon:race=<event id>  takes a road car to that meet and starts the race, driving itself (shots);
			# race=meet only parks at the meets for a look at them
			if String(o).contains("race="):
				var rid := String(o).split("race=")[1].split(":")[0]
				var st2 := street
				get_tree().process_frame.connect(func():
					for c in st2.parked:
						if is_instance_valid(c) and String(c.get_meta("vehicle", "")) in ["tuner", "street-racer", "muscle-car"]:
							st2.enter_car(c)
							break
					st2.controls.scripted = true
					st2.controls.move = Vector2.ZERO
					if st2.driving_car == null or st2.life == null:
						return
					var car: RefCounted = st2.driving_car
					if rid == "meet":
						car.node.position = Vector3(0, 0, 105.0)
						car.node.rotation.y = 0.0
						st2.operator.cam_yaw = 0.0
						return
					var e: Dictionary = load("res://scripts/racing/street_career.gd").event(rid)
					car.node.position = Vector3(0, 0, float(e.get("at", 0.0)))
					st2.life.begin(rid)
					st2.life.countdown = 0.05     # straight to GO
					st2.life.autopilot = true
					, CONNECT_ONE_SHOT)
			if String(o).contains("walk:shop"):
				street.open_mall()
				street.mall_overlay.open_shop("haven" if String(o).contains("haven") else "nova")
			if String(o).contains("walk:inventory"):
				street.open_inventory()
			if String(o).contains("walk:fire"):
				street.controls.scripted = true
				street.controls.move = Vector2.ZERO
				street.controls.fire = true
				if String(o).contains("sniper"):
					street.gunplay.next_weapon()
				elif String(o).contains("fusion"):
					street.gunplay.next_weapon(); street.gunplay.next_weapon()
				if String(o).contains("aim"):
					await get_tree().process_frame
					street.gunplay.aim_at(street.gunplay.targets[0], street.cam)
			if String(o).contains("garage"):
				street.open_garage()
			var cam_q := String(o).split(":")
			if cam_q.size() > 2 and cam_q[1].contains(",") and cam_q[2].contains(","):
				var cf := cam_q[1].split(","); var ct := cam_q[2].split(",")
				street.look_from(Vector3(float(cf[0]), float(cf[1]), float(cf[2])), Vector3(float(ct[0]), float(ct[1]), float(ct[2])))
				# a look off the hub block: the operator goes there too, so the district streams that block in
				if absf(float(ct[2])) > 130.0:
					street.operator.position = Vector3(12.0 * signf(float(ct[0])) if float(ct[0]) != 0.0 else 12.0, 0.18, float(ct[2]))
		# casino[:view]  the Neon City Grand Casino (Neon City's alone): 0-3 the floor, 4-6 the penthouse, 7-8 the skydeck concert
		if String(o).begins_with("casino"):
			_open_street(true, "neon", false)
			street.open_casino()
			var cv := String(o).split(":")
			if cv.size() > 1:
				street.casino_overlay.show_view(int(cv[1]))
		# condos:<nexus|neon>[:view]  the condo tower off that city's avenue (condo_view.gd): 0-1 the lobby, then the units
		if String(o).begins_with("condos"):
			var cd := String(o).split(":")
			_open_street(true, cd[1] if cd.size() > 1 else "nexus", false)
			street.open_condos()
			if cd.size() > 2:
				street.condo_overlay.show_view(int(cd[2]))
		# sports[:view]  the sports district: 0-2 Pulse Arena, 3-4 Sunset Courts, 5-7 Iron Pulse gym
		if String(o).begins_with("sports"):
			_open_street(false, "nexus", false)
			street.open_sports()
			var sv := String(o).split(":")
			if sv.size() > 1:
				street.sports_overlay.show_view(int(sv[1]))
			# sports:<view>:hoops  a 3v3 game on that view's court, all six on the AI (look-dev of the game)
			if sv.size() > 2 and sv[2] == "hoops":
				street.sports_overlay.play_hoops(5)
				street.sports_overlay.hoops.game.autoplay = true
		# airport[:NXC|NEC[:x,y,z:tx,ty,tz]]  Nexus / Neon City International from its street's door; a camera to look from
		# interior:<kind>[:<city>][:<x>,<y>,<z>:<x>,<y>,<z>]  walks into a building off that city's street (interiors.gd);
		# the two points fix the camera (from, to) for look-dev
		if String(o).begins_with("interior:"):
			var iq := String(o).split(":")
			var ist := iq[2] if iq.size() > 2 and not iq[2].contains(",") else "nexus"
			if preload("res://scripts/city/interiors.gd").VENUES.has(iq[1]):
				# one of Thalassia's rooms (entered from the 3D region, not a street): straight into its view
				var vv: Control = preload("res://scripts/city/interior_view.gd").new()
				vv.kind = iq[1]
				vv.style = "thalassia"
				vv.set_anchors_preset(Control.PRESET_FULL_RECT)
				add_child(vv)
				_from_street = vv
				# show:<id>:<seconds in>  buys the ticket, takes the seat, and runs the show that far (look-dev: the theatre)
				for o2 in opts:
					if String(o2).begins_with("show:"):
						await get_tree().process_frame
						var sq := String(o2).split(":")
						var shows := preload("res://scripts/city/theatre_shows.gd")
						for k in shows.SHOWS.size():
							if String(shows.SHOWS[k].id) == sq[1]:
								vv.data["sel"] = k
						vv.profile.nex = 9999
						vv.use("ticket")
						vv.use("seat")
						for n in int(float(sq[2]) / 0.5):
							for f in vv.animate:
								f.call(0.5)
			else:
				_open_street(ist == "neon", ist, true)
				await get_tree().process_frame
				_street_door(iq[1])
			var pts: Array = []
			for part in iq:
				if part.count(",") == 2:
					var n := part.split_floats(",")
					pts.append(Vector3(n[0], n[1], n[2]))
			if pts.size() == 2 and _from_street and _from_street.has_method("look_from"):
				_from_street.look_from(pts[0], pts[1])
		# cave:<site>[:open][:x,y,z:tx,ty,tz]  straight into a place under the world (explore/caves.gd); :open first gives the
		# profile every key, level 30 and the story (a look-dev run under its own XDG_DATA_HOME) so every seal stands open
		if String(o).begins_with("cave:"):
			var cq := String(o).split(":")
			if cq.has("open"):
				var GearC := preload("res://scripts/gear/gear_store.gd")
				var pc := GearC.profile_load()
				pc["cave_keys"] = ["valve-wheel", "glass-fuse", "rime-lens", "pressure-seal", "root-sigil", "ember-core"]
				pc.xp = preload("res://scripts/progress/progression.gd").total_for_level(30)
				var sd: Array = []
				for k in 30:
					sd.append("%02d" % (k + 1))
				pc["aftershock_done"] = sd
				GearC.profile_save(pc)
			var cv: Control = preload("res://scripts/city/interior_view.gd").new()
			cv.kind = "cave"
			cv.style = cq[1]
			cv.set_anchors_preset(Control.PRESET_FULL_RECT)
			add_child(cv)
			_from_street = cv
			var cpts: Array = []
			for part in cq:
				if part.count(",") == 2:
					var n := part.split_floats(",")
					cpts.append(Vector3(n[0], n[1], n[2]))
			if cpts.size() == 2:
				cv.look_from(cpts[0], cpts[1])
		# property[:tab[:demo]]  the PROPERTIES screen on that tab; demo first gives the profile Nex and a few places with
		# money waiting (a look-dev shot run under its own XDG_DATA_HOME, never on a player's save)
		if String(o).begins_with("property"):
			var pq := String(o).split(":")
			if pq.size() > 2 and pq[2] == "demo":
				var PropertyM := preload("res://scripts/property/property.gd")
				var GearM := preload("res://scripts/gear/gear_store.gd")
				var pp := GearM.profile_load()
				pp.nex = 400000
				pp["cars_owned"] = ["street-coupe", "rally-hatch", "night-gt"]
				var t0 := Time.get_unix_time_from_system() - 4.0 * 3600.0
				for id in ["club-afterglow", "wash-sudline", "bunker-wastes", "garage-midtown"]:
					PropertyM.buy(pp, id, t0)
				PropertyM.buy_upgrade(pp, "club-afterglow", "equipment", t0)
				GearM.profile_save(pp)
			var ps = load("res://scripts/property/property_screen.gd").open(get_tree())
			if pq.size() > 1:
				ps._tab = pq[1]
				ps._rebuild()
		# fort[:x,y,z:tx,ty,tz][:night]  Fort Kessler from the street, then a fixed look-dev camera
		if String(o).begins_with("fort"):
			var fq := String(o).split(":")
			_open_street(false, "nexus", true)
			await get_tree().process_frame
			_street_door("fort")
			if fq.size() > 2 and _from_street and _from_street.has_method("look_from"):
				var ff := fq[1].split_floats(","); var ft := fq[2].split_floats(",")
				_from_street.look_from(Vector3(ff[0], ff[1], ff[2]), Vector3(ft[0], ft[1], ft[2]))
			# fort:...:night  NIGHT RAID's dusk (the owner's picture 09)
			if fq.has("night") and _from_street and _from_street.has_method("set_night"):
				_from_street.set_night(true)
		# overlook[:bunker]  the Highlands Overlook from the street's funicular door; :bunker looks at the bunker beside its foot
		if String(o).begins_with("overlook"):
			_open_street(false, "nexus", true)
			await get_tree().process_frame
			_street_door("overlook")
			for i in 20:
				await get_tree().process_frame
			if String(o).contains("bunker") and _from_street and _from_street.get("overlook") and _from_street.overlook.bunker != Vector3.ZERO:
				var bp: Vector3 = _from_street.overlook.bunker
				_from_street.look_from(bp + Vector3(16, 8, 16), bp + Vector3(0, 3, 0))
		if String(o).begins_with("airport"):
			var aq := String(o).split(":")
			var ac := aq[1] if aq.size() > 1 else "NXC"
			_open_street(ac == "NEC", "neon" if ac == "NEC" else "nexus", true)
			await get_tree().process_frame
			_street_door("airport")
			if ac not in ["NXC", "NEC"] and _from_street:
				_flown(ac, _from_street)   # a region's airport: as if flown in
			# airport:<code>:land:<seconds>  flies in and shoots the landing that far in
			if aq.size() > 3 and aq[2] == "land" and _from_street:
				_flown(ac, _from_street)
				_from_street._landing.t = float(aq[3])
				# …:land:<s>:x,y,z:tx,ty,tz  then looks from a point (after the landing)
				if aq.size() > 5:
					var lf := aq[4].split(","); var lt := aq[5].split(",")
					_from_street.look_from(Vector3(float(lf[0]), float(lf[1]), float(lf[2])), Vector3(float(lt[0]), float(lt[1]), float(lt[2])))
			# airport:<code>:board:<to>:<seconds>  buys and boards a flight and shoots it that far in
			elif aq.size() > 4 and aq[2] == "board" and _from_street:
				Airport.buy_ticket(_from_street.profile, ac, aq[3])
				_from_street._board(aq[3])
				_from_street._flight.t = float(aq[4])
			elif aq.size() > 3 and _from_street:
				var af := aq[2].split(","); var at := aq[3].split(",")
				_from_street.look_from(Vector3(float(af[0]), float(af[1]), float(af[2])), Vector3(float(at[0]), float(at[1]), float(at[2])))
		# clothes[:store[:kind[:item]]]  a clothing store's dressing room (nova, lumen, block), e.g. clothes:lumen:wear:chain
		if String(o).begins_with("clothes"):
			_open_street(false, "nexus", false)
			var cq := String(o).split(":")
			if cq.size() > 1 and cq[1] != "block":
				street.open_mall()
				street.mall_overlay.open_clothes(cq[1])
			else:
				street.open_clothes("block")
			var cs: Control = street.mall_overlay.shop_overlay if street.mall_overlay else street.shop_overlay
			if cq.size() > 2:
				cs._kind = cq[2]
				cs._sel = cq[3] if cq.size() > 3 else ""
				cs._refresh()
				cs._dress()
		# mall[:view]  the Galleria mall interior
		if String(o).begins_with("mall"):
			_open_street(false, "nexus", false)
			street.open_mall()
			var mv := String(o).split(":")
			if mv.size() > 1:
				street.mall_overlay.show_view(int(mv[1]))
			var sl := street
			var q := String(o).split(":")
			if q.size() > 2:
				var f := q[1].split(","); var t := q[2].split(",")
				sl.look_from(Vector3(float(f[0]), float(f[1]), float(f[2])), Vector3(float(t[0]), float(t[1]), float(t[2])))
		# m1[:moment]  Mission 01: apt (default), apt2, hall, lobby, lounge, cine, dazed, surge, anchor, done
		if String(o).begins_with("m1"):
			var mm := String(o).split(":")
			if mm.size() > 2:
				Mission01.skip_cinema = true   # the abilities' shots want the street, not the scene, and a mission in play
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mission01.json"))
			_open_mission()
			if mm.size() > 1:
				await get_tree().process_frame
				mission.shot(mm[1])
			# m1:anchor:blast / m1:anchor:dash  the abilities' visuals: the blast cast (the charge, then the release), the dash
			if mm.size() > 2 and mm[2] in ["blast", "dash"]:
				for k in 3:
					await get_tree().process_frame
				mission.op.powers = 2
				mission.op.frozen = false
				if mm[2] == "blast":
					mission.op.blast()
				else:
					mission.op.move = Vector2(1, 0)   # a dash to the right: the afterimages trail across the frame
					mission.op.dash()
		# char[:body[:face[:tab[:key=value,...]]]]  the operator creator, e.g. char:female:f-cyber:HAIR or char:male:m-rebel:FACE:hair=afro,beard=full
		if String(o) == "cloud":
			_open_cloud()
		# aftershock[:<chapter id>][:scene]  Chapter 1 — The Aftershock (scripts/mission/aftershock.gd) standing in a chapter
		# (A02A … A07G), its opening skipped, or :scene with it playing (:b<n> jumps to its n-th line; :close plays the
		# chapter's closing lines on its set)
		if String(o).begins_with("aftershock"):
			var aid := "A02A"
			var beat := -1
			for part in String(o).split(":"):
				if part.length() == 4 and part.begins_with("A") and part.substr(1, 2).is_valid_int():
					aid = part
				if part.begins_with("b") and part.substr(1).is_valid_int():
					beat = int(part.substr(1))
			var fa := FileAccess.open("user://aftershock.json", FileAccess.WRITE)
			fa.store_string(JSON.stringify({ "done": [], "current": aid, "kills": 0, "relay": 0, "timer": 0.0, "wave": 0, "stage": 0 }))
			fa.close()
			var aft: Control = Aftershock.new()
			aft.closed.connect(_close_descent)
			descent = aft
			add_child(aft)
			_planet_live(false)
			if not String(o).contains("scene") and aft.cutscene and aft.cutscene.playing:
				aft.cutscene._end()
			if String(o).contains("close"):
				if aft.cutscene.playing:
					aft.cutscene._end()
				var cdef: Dictionary = aft._quest_def(aid)
				var cb: Array = aft._scene(cdef, cdef.get("close", []), 200.0)
				if not cb.is_empty():
					aft.cutscene.play(cb, aft.region.camera())
			if beat > 0 and aft.cutscene.playing:
				aft.cutscene._i = beat - 2
				aft.cutscene._next()
		# unique:<chapter id>[:scene]  a hidden encounter's mission (scripts/mission/unique_encounter.gd) standing in a chapter
		# (U01A … U18D) with its opening skipped, or :scene with it playing; journal  the Encounter Journal
		if String(o).begins_with("unique:"):
			var uid := String(o).split(":")[1]
			var fu := FileAccess.open("user://unique_%s.json" % uid.substr(0, 3), FileAccess.WRITE)
			fu.store_string(JSON.stringify({ "done": [], "current": uid, "kills": 0, "relay": 0, "timer": 0.0, "wave": 0, "stage": 0 }))
			fu.close()
			_open_unique(uid.substr(0, 3))
			if not String(o).contains("scene") and descent.cutscene and descent.cutscene.playing:
				descent.cutscene._end()
		if String(o) == "journal":
			_open_journal()
		# campaign[:<chapter id>][:scene]  the campaign's chapters (scripts/mission/campaign.gd) standing in a chapter (02A …
		# 25C) with its opening skipped, or :scene with it playing
		if String(o).begins_with("campaign"):
			var cid := "02A"
			for part in String(o).split(":"):
				if part.length() == 3 and part.substr(0, 2).is_valid_int():
					cid = part
			var fc := FileAccess.open("user://campaign.json", FileAccess.WRITE)
			fc.store_string(JSON.stringify({ "done": [], "current": cid, "kills": 0, "relay": 0, "timer": 0.0, "wave": 0, "stage": 0 }))
			fc.close()
			var camp: Control = Campaign.new()
			camp.closed.connect(_close_descent)
			descent = camp
			add_child(camp)
			_planet_live(false)
			if not String(o).contains("scene") and camp.cutscene and camp.cutscene.playing:
				camp.cutscene._end()
		# descent[:fight|:wild]  the Fracture Descent in the Verdant Forest; :fight sprints and fires; :wild stands by the deer herd
		if String(o).begins_with("descent"):
			# descent[:wild] [:fd-05|:fd-06|:fd-07] [:boss]: the quest to stand in (the chain is set to it), boss summons fd-07's act boss
			for qid in ["fd-05", "fd-06", "fd-07"]:
				if String(o).contains(qid):
					var f := FileAccess.open("user://quests.json", FileAccess.WRITE)
					f.store_string(JSON.stringify({ "done": [], "current": qid, "kills": 0, "relay": 0, "timer": 0.0, "wave": 3 if String(o).contains("boss") else 0, "stage": 1 if qid == "fd-05" else 0 }))
					f.close()
			_open_descent()
			if descent.cutscene and descent.cutscene.playing:
				descent.cutscene._end()
			if String(o).contains("boss") and descent.quest.get("id", "") == "fd-07":
				descent.operator.position = descent.waypoint + Vector3(6, 0, 10)
				descent.operator.position.y = descent.region.ground(descent.operator.position.x, descent.operator.position.z)
				descent.operator.heading = 0.0
				descent.operator.cam_yaw = 0.0
				if descent.boss:
					descent.boss.position = descent.waypoint + Vector3(2, 0, -6)
					descent.boss.position.y = descent.region.ground(descent.boss.position.x, descent.boss.position.z)
			elif String(o).contains("fd-0"):
				descent.operator.position = descent.waypoint + Vector3(5, 0, 9)
				descent.operator.position.y = descent.region.ground(descent.operator.position.x, descent.operator.position.z)
				descent.operator.heading = 0.0
				descent.operator.cam_yaw = 0.0
			if String(o).contains("wild"):
				# the shot: bring a deer herd, the fox and a wolf to the open ground at the crash site so the bodies show
				var sp: Vector3 = descent.region.stand_point()
				var k := 0
				for c in descent.wildlife.rules.critters:
					if c.species in ["DEER", "FOX", "WOLF", "BOAR", "BEAR", "RABBIT", "CROCODILE", "REPTILE", "PANTHER"]:
						c.home = Vector2(sp.x, sp.z) + Vector2(-6.0 + 2.4 * (k % 6), -7.0 - 2.5 * (k / 6))
						c.pos = c.home
						c.target = c.home
						c.state = 1 if c.species == "DEER" else 0   # GRAZE / IDLE
						c.timer = 30.0
						k += 1
				descent.operator.position = sp
				descent.operator.heading = PI
				descent.operator.cam_yaw = 0.0
				descent.operator.cam_pitch = -0.25
			if String(o).contains("fight"):
				descent.controls.scripted = true
				descent.controls.move = Vector2(0.0, 1.0)
				descent.controls.sprint = true
				descent.controls.fire = true
		# title / settings  the front door and the settings screen
		if String(o) == "title":
			_open_title()
		if String(o) == "settings":
			_open_settings()
		if String(o) == "operator":
			_open_profile()
		if String(o).begins_with("life"):
			_open_life()
			if String(o).contains(":"):
				life_view.tab = String(o).get_slice(":", 1).to_upper()
				life_view._build()
		# creator[:<tab>]  the operator creator on a tab (body by default)
		if String(o).begins_with("creator"):
			_open_creator()
			if String(o).contains(":"):
				creator.show_tab(String(o).get_slice(":", 1).to_upper())
		# boss[:<id>][:fight]  a Fracture boss at the crash-site clearing (rift-hound by default; any BOSSES / STORY / UNIQUE
		# id); :fight holds fire
		if String(o).begins_with("boss"):
			boss_arena = BossArena.new()
			boss_arena.boss_id = "rift-hound"
			for id in Boss.BOSSES.keys() + Boss.STORY.keys() + Boss.UNIQUE.keys():
				if String(o).contains(id):
					boss_arena.boss_id = id
			boss_arena.closed.connect(_close_boss)
			add_child(boss_arena)
			if String(o).contains("fight"):
				boss_arena.controls.scripted = true
				boss_arena.controls.fire = true
				boss_arena.operator.heading = PI
				boss_arena.operator.cam_yaw = 0.0
		# skyways[:heli|:jet|:boat|:sub][:go]  a craft over Nexus City; :go holds throttle and UP
		if String(o).begins_with("skyways"):
			skyways = SkywaysView.new()
			skyways.craft_id = "rift-helicopter"
			for pair in [["jet", "vanguard-jet"], ["boat", "scrap-patrol-boat"], ["sub", "hydro-sub-skiff"], ["airship", "leviathan"], ["hover", "skirmisher-hovercraft"]]:
				if String(o).contains(String(pair[0])):
					skyways.craft_id = String(pair[1])
			skyways.closed.connect(_close_skyways)
			if String(o).contains("race"):
				skyways.air_race = true   # the ring course against three rival jets (air_race.gd)
			add_child(skyways)
			if String(o).contains("side"):
				skyways.look_dev = Vector3(14.0, 1.2, 6.0)   # low, off the right wing: the undercarriage
			if String(o).contains("go"):
				skyways.controls.scripted = true
				skyways.controls.move = Vector2(0.0, 1.0)
				skyways.controls._brake_held = true
		# killbox[:fracture|:prime|:skydock][:dominion|:freefall|:lockdown|:ascendancy][:fight]  an arena (Kaiju Complex by
		# default) in a mode (Clash by default); :fight sprints and fires
		if String(o).begins_with("royale"):
			# royale[:solo|:duo][:ground][:city][:boom][:fight]  Fracture Royale on Fracture Isle; `ground` skips the drop,
			# `city` stands you in Port Veyra's streets, `boom` brings the nearest tower down in front of you, `fight`
			# runs the clock to the first closing phase
			royale = RoyaleView.new()
			royale.team_size = 1 if String(o).contains("solo") else (2 if String(o).contains("duo") else 3)
			royale.drop_in = not (String(o).contains("ground") or String(o).contains("city") or String(o).contains("boom"))
			royale.closed.connect(func(): royale.queue_free(); royale = null)
			add_child(royale)
			if String(o).contains("city") or String(o).contains("boom"):
				var pv: Dictionary = royale.region.gen.spot("port-veyra")
				var at := Vector2(pv.p) + Vector2(17.0, 40.0)
				royale.operator.position = Vector3(at.x, royale.region.ground(at.x, at.y), at.y)
				royale.operator.cam_yaw = PI
				royale.controls.scripted = true
				for i in 4:
					royale._process(0.05)
			if String(o).contains("boom"):
				# the tallest building within 80 m: rockets into its ground floor until it comes down
				var best: Node3D = null
				for bd in royale.region.buildings:
					if bd.global_position.distance_to(royale.operator.position) < 80.0 and (best == null or int(bd.floors) > int(best.floors)):
						best = bd
				if best:
					royale.operator.cam_yaw = atan2(royale.operator.position.x - best.global_position.x, royale.operator.position.z - best.global_position.z)
					for k in 10:
						for side in 4:
							var off: Vector3 = [Vector3(0, 1.7, float(best.d) * 0.5), Vector3(0, 1.7, -float(best.d) * 0.5), Vector3(float(best.w) * 0.5, 1.7, 0), Vector3(-float(best.w) * 0.5, 1.7, 0)][side]
							off += Vector3(randf_range(-4, 4), 0, 0) if side < 2 else Vector3(0, 0, randf_range(-4, 4))
							royale.gunplay.ordnance.exploded.emit(best.to_global(off), 4.0)
						if not best.standing():
							break
					for i in 14:
						royale._process(0.05)
			if String(o).contains("fight"):
				royale.controls.scripted = true
				for i in 1100:
					royale._process(0.05)
		if String(o).begins_with("killbox"):
			killbox = ArenaView.new()
			killbox.arena_id = "kaiju-complex"
			for mid in ["dominion", "freefall", "lockdown", "ascendancy", "extraction", "ranked", "harvest", "convoy"]:
				if String(o).contains(mid):
					killbox.mode_id = mid
			for id in ["fracture-floor", "killbox-prime", "skydock", "neon-yard", "glass-spire", "riverfront", "solara-outpost", "frostveil-ring", "thalassia-dome", "void-rift", "foundry-row", "sanctum", "rig-nine", "celestial-span"]:
				if String(o).contains(String(id).split("-")[0] if id != "killbox-prime" else "prime"):
					killbox.arena_id = id
			# any arena by id: killbox:arena=neon-skyline
			if String(o).contains("arena="):
				killbox.arena_id = String(o).split("arena=")[1].split(":")[0].split(" ")[0]
			killbox.closed.connect(_close_killbox)
			add_child(killbox)
			# a camera of your own for map checks: WF_KB_CAM="x,y,z:tx,ty,tz" in arena metres
			if OS.has_environment("WF_KB_CAM"):
				var q := OS.get_environment("WF_KB_CAM").split(":")
				var a := q[0].split_floats(",")
				var b := q[1].split_floats(",")
				var look_cam := Camera3D.new()
				look_cam.far = 4000.0
				look_cam.fov = 70.0
				killbox.world.add_child(look_cam)
				look_cam.position = Vector3(a[0], a[1], a[2])
				look_cam.look_at(Vector3(b[0], b[1], b[2]))
				look_cam.current = true
			if String(o).contains("fight"):
				killbox.controls.scripted = true
				if killbox.arena_id == "kaiju-complex":
					killbox.operator.position = Vector3(0, 20, 26)   # the top of the billboard bridge
				killbox.controls.move = Vector2(0.0, 1.0)
				killbox.controls.sprint = true
				killbox.controls.fire = true
			# :cover  stands 5 m in front of the first crate and fires into it (destructible cover)
			if String(o).contains("cover"):
				for id in killbox._cover_targets:
					var ct: Variant = killbox._cover_targets[id]
					var c: Vector3 = ct.box.get_center()
					killbox.operator.position = Vector3(c.x, ct.box.position.y, c.z + 5.0)
					killbox.operator.heading = PI
					killbox.controls.scripted = true
					killbox.controls.fire = true
					break
		# modes[:pvp|:raids|:races]  the Game Modes hub, or one mode's lobby
		if String(o).begins_with("modes"):
			_open_modes()
			var mm := String(o).split(":")
			if mm.size() > 1:
				modes.open_mode(mm[1])
		# raid[:boss][:fight]  Raid 01 from the gate (or the boss); :fight turns the operator to the fight and fires
		if String(o).begins_with("raid"):
			_open_modes()
			modes.open_mode("raids")
			modes._launch_raid("hollow-star-boss" if String(o).contains("boss") else "broken-gate")
			var rv: Control = modes.view
			if String(o).contains("fight"):
				rv.controls.scripted = true
				rv.controls.fire = true
				rv.autopilot = true
				if String(o).contains("boss"):
					rv.operator.cam_yaw = 0.0
					rv.operator.cam_pitch = 0.12
				else:
					rv.operator.cam_yaw = 0.0
		# street-race[:go]  the Neon Night Circuit; :go skips the lights and drives itself
		if String(o).begins_with("street-race"):
			_open_modes()
			modes.open_mode("races")
			modes._launch_race("neon-circuit")
			if String(o).contains("go"):
				modes.view.countdown = 0.05
				modes.view.controls.scripted = true
				modes.view.autopilot = true
		# race[:<track id>][:go]  Nexus Speedway (or any track, e.g. race:glass-flats-rally:go) from the grid; :go skips
		# the lights and drives itself
		if String(o).begins_with("race") and not String(o).begins_with("race="):
			var rq := String(o).split(":")
			# race:<track>[:go][:in=<vehicle id>]  in= races that car or bike (as the last one driven would)
			if String(o).contains("in="):
				SessionStore.save(String(o).split("in=")[1].split(":")[0], 0.0)
			_open_race(rq[1] if rq.size() > 1 and rq[1] not in ["go"] and not rq[1].begins_with("in=") else "")
			if String(o).contains("go"):
				race_view.countdown = 0.05
				race_view.controls.scripted = true
				race_view.autopilot = true
			# race:<track>:at=<metres>  the player's car that far down the road from the start line (looking at a stretch)
			if String(o).contains("at="):
				var m := float(String(o).split("at=")[1].split(":")[0])
				var tr = race_view.track
				var dd: float = float(tr.def.start) + m
				var f: Vector3 = tr.dir_at(dd)
				race_view.player.node.position = tr.at(dd)
				race_view.player.node.rotation.y = atan2(-f.x, -f.z)
				race_view.cam_yaw = race_view.player.node.rotation.y
				race_view._place_camera(1.0)
		if String(o).begins_with("char"):
			var c := String(o).split(":")
			var lk := CharacterStore.default_look()
			if c.size() > 1 and c[1] != "":
				lk = CharacterStore.clean({"frame": "goliath" if c[1] != "female" else "nyx", "body": c[1], "face": c[2] if c.size() > 2 else ""}, true)
			if c.size() > 4:
				for kv in c[4].split(","):
					var pair := kv.split("=")
					if pair.size() == 2:
						lk[pair[0]] = Array(pair[1].split("+")) if pair[0] in ["marks", "wear"] else pair[1]
				lk = CharacterStore.clean(lk)
			creator = CharacterCreator.new()
			creator.look = lk
			if c.size() > 3 and c[3] != "":
				creator.tab = c[3].replace("_", " ")
			creator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(creator)
		if String(o) == "sat" and region_map:
			region_map.set_satellite(true)
		if String(o).begins_with("zoom:") and region_map:
			region_map.zoom_by(float(String(o).substr(5)))
		# season:0..3 shows the regions in spring / summer / autumn / winter
		if String(o).begins_with("season:"):
			Region3D.season = int(String(o).substr(7))
		# bolt: the region's lightning strikes at once and stays lit (Storm Islands, swamps)
		if String(o) == "bolt":
			preload("res://scripts/region_weather.gd").hold = true
		# weather:<type> holds that weather (scripts/world/weather.gd TYPES: rain, thunderstorm, fog, sandstorm, ...)
		if String(o).begins_with("weather:"):
			preload("res://scripts/world/weather.gd").forced = String(o).substr(8)
		if String(o) == "3d" and region_map:
			_open_3d(region_map.map_id, null, false)
		if String(o).begins_with("street:") and region_map:
			var p: Dictionary = {}
			for q in Data.map(region_map.map_id).pois:
				if q.id == String(o).substr(7):
					p = q
			_open_3d(region_map.map_id, Vector2(p.x, p.z) if not p.is_empty() else null, true)
	var frames := 150
	for o in opts:
		if String(o).begins_with("frames:"):
			frames = int(String(o).substr(7))
	var perf := ""
	for o in opts:
		if String(o).begins_with("perf:"):
			perf = String(o).substr(5)
	# eye:x,z,yaw  the street-mode eye at a point; eye:root puts it 4 m off the nearest root-flared trunk, facing it
	# (after the region has built, which takes a few frames)
	for o in opts:
		if String(o).begins_with("eye:") and region_3d:
			for i in 3:
				await get_tree().process_frame
			if String(o).begins_with("eye:look:"):
				# eye:look:<name>[:pitch]  stays where Street View stood and turns to face a board landmark
				var lk := String(o).split(":")
				var lspots: Dictionary = region_3d.get_meta("board_spots", {})
				if lspots.has(lk[2]):
					var ls: Vector3 = lspots[lk[2]]
					var e3: Vector3 = region_3d._eye
					region_3d._look_yaw = atan2(-(ls.x - e3.x), -(ls.z - e3.z))
					region_3d._look_pitch = float(lk[3]) if lk.size() > 3 else 6.0
					region_3d._apply_cam()
				continue
			if String(o).begins_with("eye:highway"):
				# eye:highway[:t][:side]  stands on the region's first highway at fraction t of its length (default 0.4), on
				# the deck or (side) 30 m off it, looking along it
				var hk := String(o).split(":")
				var ht := float(hk[2]) if hk.size() > 2 else 0.4
				for r in region_3d.m.roads:
					if r.cls != "highway":
						continue
					var pts: Array = r.pts
					var k := clampi(int(ht * (pts.size() - 1)), 0, pts.size() - 2)
					var a2: Vector2 = region_3d._loc(pts[k][0], pts[k][1])
					var b2: Vector2 = region_3d._loc(pts[k + 1][0], pts[k + 1][1])
					var dir := (b2 - a2).normalized()
					var at := a2
					var yaw := atan2(-dir.x, -dir.y)
					if hk.size() > 3:
						at = a2 + dir.orthogonal() * 34.0 - dir * 20.0
						yaw = atan2(-(dir.x * 0.8 - dir.orthogonal().x * 0.6), -(dir.y * 0.8 - dir.orthogonal().y * 0.6))
					region_3d.set_eye(at.x, at.y, yaw)
					region_3d._look_pitch = -4.0
					region_3d._apply_cam()
					break
				continue
			if String(o).begins_with("eye:board:"):
				# eye:board:<name>[:dist]  stands in front of one of the board landmarks (region_board.gd), between it and the
				# middle of the land, facing it (the land's edge behind it, as the owner's key art frames them)
				var bk := String(o).split(":")
				var spots: Dictionary = region_3d.get_meta("board_spots", {})
				if spots.has(bk[2]):
					var sp: Vector3 = spots[bk[2]]
					var dd := float(bk[3]) if bk.size() > 3 else maxf(sp.y * 3.0, 40.0)
					var to := Vector2(-sp.x, -sp.z).normalized() if Vector2(sp.x, sp.z).length() > 1.0 else Vector2(0, 1)
					var ex := sp.x + to.x * dd
					var ez := sp.z + to.y * dd
					region_3d.set_eye(ex, ez, atan2(-(sp.x - ex), -(sp.z - ez)))
					region_3d._look_pitch = 4.0
					region_3d._apply_cam()
				print(o, " spots ", spots.keys())
				continue
			if String(o) in ["eye:root", "eye:cave", "eye:corrupt"]:
				# eye:cave stands 12 m off the nearest underwater cave mouth (on the surface, looking down through the water)
				var spots: Array[Vector3] = region_3d.root_spots if String(o) == "eye:root" else (region_3d.sea_caves if String(o) == "eye:cave" else region_3d.corrupt_spots)
				var best := Vector3.INF
				var e: Vector3 = region_3d._eye
				for sp in spots:
					if sp.distance_to(e) < best.distance_to(e):
						best = sp
				if best != Vector3.INF:
					var away := Vector3(e.x - best.x, 0, e.z - best.z).normalized() * (4.0 if String(o) == "eye:root" else (9.0 if String(o) == "eye:corrupt" else 12.0))
					region_3d.set_eye(best.x + away.x, best.z + away.z, atan2(away.x, away.z))
					if String(o) == "eye:cave":
						region_3d._look_pitch = -35.0
						region_3d._apply_cam()
				print(o, " at ", region_3d._eye.round(), " spot ", best.round(), " of ", spots.size())
			else:
				var ev := String(o).substr(4).split(",")
				region_3d.set_eye(float(ev[0]), float(ev[1]), float(ev[2]))
	var times: Array[float] = []
	for f in frames:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
	if street and street.gunplay:
		print("gunplay: shots ", street.gunplay.shots_fired, " hits ", street.gunplay.hits_landed, " kills ", street.gunplay.kills, " mag ", street.gunplay.gun().ammo_text())
	if descent and descent.enemies:
		print("descent: ", descent.progress, " objective '", descent._objective.text.replace("\n", " / "), "' at ", descent.operator.position.round(), " enemies ", descent.enemies.enemies.size(), " hull ", descent.enemies.hull)
	if boss_arena and boss_arena.boss:
		var br: RefCounted = boss_arena.boss.rules
		print("boss: ", br.id, " hull ", br.hull, "/", br.hull_max, " phase ", br.phase, " step ", br.step, " poise ", br.poise, " at ", boss_arena.boss.position.round(), " operator hull ", boss_arena.enemies.hull, " adds ", boss_arena.enemies.enemies.size())
	if skyways and skyways.state:
		var sk := skyways
		print("skyways: ", sk.craft_id, " speed ", sk.state.speed, " y ", sk.hull.position.y, " airborne ", sk.state.airborne, " at ", sk.hull.position.round(), " pad ", sk.pad.round(), " rings ", sk.next_ring, " hull ", sk.hull_hp)
		if sk._gear:
			print("skyways gear: k ", sk._gear_k, " visible ", sk._gear.visible, " legs ", sk._gear.get_child_count(), " first leg at ", (sk._gear.get_child(0) as Node3D).global_position.round() if sk._gear.get_child_count() > 0 else Vector3.ZERO)
	if descent and descent.wildlife:
		var wl: Node3D = descent.wildlife
		var counts := {}
		for c in wl.rules.critters:
			counts[c.species] = int(counts.get(c.species, 0)) + 1
		print("wildlife: ", counts, " alive ", wl.rules.alive(), " catches ", wl.rules.catches, " night ", wl.night)
	if royale and royale.match_state:
		var rv: Control = royale
		print("royale: alive ", rv.match_state.alive, " radius ", int(rv.match_state.radius), " phase ", rv.match_state.phase, " closing ", rv.match_state.closing, " bots ", rv.enemies.enemies.size(), " at ", rv.operator.position.round(), " centre ", rv.centre.round(), " hull ", rv.enemies.hull)
	if killbox and killbox.match_state:
		var kb := killbox
		print("killbox: ", kb.mode_id, " us ", kb.match_state.us, " them ", kb.match_state.them, " clock ", kb.match_state.clock_text(), " zones ", kb.match_state.zones.map(func(z): return [z.id, z.owner]), " rounds ", kb.match_state.us_rounds, "-", kb.match_state.them_rounds, " board ", kb.match_state.board, " at ", kb.operator.position.round(), " bots ", kb.enemies.enemies.size(), " hull ", kb.enemies.hull, " shots ", kb.gunplay.shots_fired, " hits ", kb.gunplay.hits_landed)
	if street and street.driving_car:
		print("driving: ", street.driving_car.node.get_meta("vehicle", ""), " bike ", street._bike, " speed ", street.driving_car.speed, " operator at ", street.operator.position.round(), " rig visible ", street.operator.rig.visible if street.operator.rig else false, " clip ", street.operator.idle_clip)
	if street and street.district:
		print("district: focus ", street.district.focus_k, " counts ", street.district.counts(), " tiles built ", street.tiles.keys(), " operator z ", street.operator.position.z, " boxes ", street.operator.obstacles.size())
	if modes and modes.view and "raid" in modes.view:
		var rd: Control = modes.view
		print("raid: ", rd.raid.encounter, " pylons ", rd.raid.pylons, " wave ", rd.raid.wave, " boss ", rd.raid.boss_hp, " phase ", rd.raid.phase, " lives ", rd.raid.lives, " hostiles ", rd._hostiles_alive(), " hull ", rd.enemies.hull, " shots ", rd.gunplay.shots_fired, " hits ", rd.gunplay.hits_landed)
	if modes and modes.view and "race" in modes.view and modes.view.race:
		var sr: Control = modes.view
		print("street race: t ", sr.race.time, " speed ", sr.player.speed, " place ", sr.race.position_of(sr.race.player()), " at ", sr.player.node.position.round())
	if race_view and race_view.race:
		var rv := race_view
		print("race: t ", rv.race.time, " player ", rv.player.node.position, " speed ", rv.player.speed, " laps ", rv.race.player().laps, " place ", rv.race.position_of(rv.race.player()), " rivals ", rv.rivals.map(func(r: Dictionary) -> String: return "%s@%.2f" % [r.entry.name, r.entry.frac]))
	if street and street.driving_car:
		print("driving: ", street.driving_car.id, " speed ", street.driving_car.speed, " hits ", street.driving_car.hits, " at ", street.driving_car.node.position, " yaw ", street.driving_car.node.rotation.y)
	if street and street.enemies:
		var st: Array = []
		for e in street.enemies.enemies:
			st.append("%s:%d:%.0f@%s" % [e.type, e.state, e.target.hp, str(e.mover.position.round())])
		print("enemies: hull ", street.enemies.hull, " deaths ", street.enemies.deaths, " kills ", street.enemies.kills, " ", ", ".join(st))
	get_viewport().get_texture().get_image().save_png(path)
	if perf != "":
		_write_perf(perf, opts, times)
	get_tree().quit()

## --shot ... perf:<file.json>: what the last frame cost (draw calls, objects, primitives are what limit a phone; frame
## times on a software renderer only compare scenes with each other)
func _write_perf(file: String, opts: Array, times: Array[float]) -> void:
	var tail := times.slice(maxi(0, times.size() - 30))
	tail.sort()
	var out := {
		"scene": " ".join(opts.filter(func(o): return not String(o).begins_with("perf:") and not String(o).begins_with("frames:"))),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"frame_ms_median": tail[tail.size() / 2] if not tail.is_empty() else 0.0,
	}
	out["heaviest"] = _heaviest_geometry()
	out["most_drawn"] = _most_drawn()
	out["on_screen"] = _on_screen()
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out))

## the scene's biggest triangle counts (whole node, before culling), named by the node and its parent's script
func _heaviest_geometry() -> Array:
	var rows: Array = []
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var tris := 0
		var count := 1
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			tris = _mesh_tris(mm.mesh)
			count = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		elif n is MeshInstance3D and (n as MeshInstance3D).mesh:
			tris = _mesh_tris((n as MeshInstance3D).mesh)
		if tris * count < 20000:
			continue
		var gi := n as GeometryInstance3D
		var owner_script: Script = n.get_parent().get_script() if n.get_parent() else null
		rows.append({"node": "%s/%s" % [owner_script.resource_path.get_file() if owner_script else n.get_parent().name, n.name],
			"tris": tris * count, "per": tris, "count": count, "shadow": gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"range": gi.visibility_range_end})
	rows.sort_custom(func(a, b): return a.tris > b.tris)
	return rows.slice(0, 12)

## what the camera actually draws (phone pass, Nov 24): every geometry under a rendering viewport whose box is in the
## current camera's frustum and inside its visibility range, triangles and surfaces summed by model — `heaviest` counts
## whole trees, LOD copies and hidden views included, so it pointed at the wrong things
func _on_screen() -> Array:
	var groups := {}
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is SubViewport and (n as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED:
			continue
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		for c in n.get_children():
			stack.append(c)
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree():
			continue
		var gi := n as GeometryInstance3D
		var cam := gi.get_viewport().get_camera_3d() if gi.get_viewport() else null
		if cam == null:
			continue
		var mesh: Mesh = null
		var count := 1
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh:
			var mm := (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			count = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		if mesh == null:
			continue
		var box := gi.global_transform * gi.get_aabb()
		var d := cam.global_position.distance_to(box.get_center())
		if gi.visibility_range_end > 0.0 and d > gi.visibility_range_end + gi.visibility_range_end_margin:
			continue
		if d < gi.visibility_range_begin - gi.visibility_range_begin_margin:
			continue
		var inside := true
		for pl in cam.get_frustum():
			if pl.distance_to(box.get_support(-pl.normal)) > 0.0:
				inside = false
				break
		if not inside:
			continue
		var key := "%s %s" % [mesh.resource_path.get_file() if mesh.resource_path != "" else (mesh.resource_name if mesh.resource_name != "" else String(n.get_parent().name).left(20)), "(mm)" if gi is MultiMeshInstance3D else ""]
		var row: Dictionary = groups.get(key, { "what": key, "tris": 0, "surfaces": 0, "shadow": gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF })
		row.tris += _mesh_tris(mesh) * count
		row.surfaces += mesh.get_surface_count()
		groups[key] = row
	var rows: Array = groups.values()
	rows.sort_custom(func(a, b): return a.tris > b.tris)
	return rows.slice(0, 20)

## separate (non-instanced) mesh nodes grouped by their parent's name and mesh class: what costs draw calls one by one
func _most_drawn() -> Array:
	var groups := {}
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as Node3D).is_visible_in_tree():
			var mesh := (n as MeshInstance3D).mesh
			var key := "%s/%s x%d surf" % [n.get_parent().name.left(24), mesh.get_class() if mesh.resource_path == "" else mesh.resource_path.get_file(), mesh.get_surface_count()]
			groups[key] = groups.get(key, 0) + mesh.get_surface_count()
	var rows: Array = []
	for k in groups:
		rows.append({"what": k, "draws": groups[k]})
	rows.sort_custom(func(a, b): return a.draws > b.draws)
	return rows.slice(0, 15)

func _mesh_tris(mesh: Mesh) -> int:
	var t := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		t += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t

func _fit_design_size() -> void:
	var r := get_tree().root
	var sz := Vector2(DisplayServer.window_get_size())
	if sz.x <= 0 or sz.y <= 0:
		return
	var want := Vector2i(1170, 540) if sz.x > sz.y else Vector2i(540, 1170)
	if r.content_scale_size != want:
		r.content_scale_size = want


## the unique-claim board (unique_claims.gd): read it at start so lairs and the journal know who claimed what, and send a
## kill made offline; a late kill that still wins is paid now
func _unique_claims() -> void:
	var Claims := preload("res://scripts/mission/unique_claims.gd")
	var Store := preload("res://scripts/gear/gear_store.gd")
	# the network is slow: work on a scratch copy and write only the claim fields onto a fresh read of the profile, so
	# nothing the player did meanwhile is lost
	var scratch := Store.profile_load()
	var pend: Variant = scratch.get("unique_claim_pending")
	var won_id := ""
	if pend is Dictionary:
		var res: Dictionary = await Claims.post_pending(self, scratch)
		if String(res.get("state", "")) == "won":
			won_id = String((pend as Dictionary).get("uniqueId", ""))
	await Claims.fetch(self, scratch)
	var p := Store.profile_load()
	p["unique_claims"] = scratch.get("unique_claims", {})
	if scratch.has("unique_claim_pending"):
		p["unique_claim_pending"] = scratch.unique_claim_pending
	else:
		p.erase("unique_claim_pending")
	if won_id != "":
		preload("res://scripts/mission/encounters.gd").claim_rewards(p, won_id)
	Store.profile_save(p)
