extends Control
const Crucible := preload("res://scripts/killbox/crucible.gd")
const Trials := preload("res://scripts/killbox/trials.gd")     # ranked play (Jan 2)
const Progression := preload("res://scripts/progress/progression.gd")
const Sound := preload("res://scripts/audio/sound.gd")
const Phone := preload("res://scripts/phone.gd")
## Killbox in Godot: a match on one of the owner's arenas (arena.gd data) — Kaiju Complex (two blocks of neon-trimmed
## rooftops over a Neon City street, joined by three crossings), Fracture Floor (a plaza between two uplink terraces, data
## pillars that rewrite the sightlines) or Killbox Prime (one big roof round a capture zone, two lower balconies). Clash: your team
## of trooper bots against theirs, every elimination scores, first to 75. The operator, guns, bots and gear are the shared
## stack (scripts/player, scripts/combat, scripts/gear); roofs are the ground (arena.surface_at), the parapets, cover and
## ledges are the obstacle boxes, and falling below the kill plane is a death. Night, wet roofs, neon signs; the Billboard
## Blackout event darkens the signs for 30 s. The scoreboard and the clock sit in the HUD.

signal closed

const Arena := preload("res://scripts/killbox/arena.gd")
const VoxelCover := preload("res://scripts/killbox/voxel_cover.gd")   # rock / concrete cover chipped and blown through (computers)
const Look := preload("res://scripts/killbox/arena_look.gd")
const Materials := preload("res://scripts/city/materials.gd")
const Match := preload("res://scripts/killbox/killbox_match.gd")
const StreetCar := preload("res://scripts/driving/street_car.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const PROFILE := "user://profile.json"
const BOT_TYPES := ["scout", "elite", "marksman", "scout", "executor"]
## the palette per arena `look` (killbox-arenas.ts): neon trim colours, the facade and roof tones, the sign text
const StreetDress := preload("res://scripts/killbox/street_dress.gd")
const CanyonDress := preload("res://scripts/killbox/canyon_dress.gd")
const ForestDress := preload("res://scripts/killbox/forest_dress.gd")
const FrostDress := preload("res://scripts/killbox/frost_dress.gd")
const AzureDress := preload("res://scripts/killbox/azure_dress.gd")
const FractureDress := preload("res://scripts/killbox/fracture_dress.gd")
const LOOKS := {
	"neon-rooftops": { "trim": [Color(1.0, 0.18, 0.62), Color(0.15, 0.85, 1.0), Color(0.62, 0.3, 1.0), Color(1.0, 0.62, 0.15), Color(0.25, 1.0, 0.55)], "facade": Color(0.1, 0.1, 0.14), "roof": Color(0.12, 0.12, 0.15), "sky": Color(0.03, 0.02, 0.07), "fog": Color(0.2, 0.12, 0.35), "sign": "KAIJU", "sign_color": Color(1.0, 0.18, 0.62) },
	"nexus-grid": { "trim": [Color(0.2, 0.9, 1.0), Color(0.6, 0.95, 1.0), Color(0.3, 0.6, 1.0)], "facade": Color(0.08, 0.1, 0.14), "roof": Color(0.1, 0.12, 0.16), "sky": Color(0.01, 0.03, 0.06), "fog": Color(0.08, 0.2, 0.3), "sign": "NEXUS UPLINK", "sign_color": Color(0.2, 0.9, 1.0) },
	"skydock": { "trim": [Color(1.0, 0.75, 0.2), Color(0.9, 0.95, 1.0), Color(0.3, 0.8, 1.0)], "facade": Color(0.12, 0.13, 0.16), "roof": Color(0.16, 0.17, 0.2), "sky": Color(0.05, 0.06, 0.1), "fog": Color(0.3, 0.3, 0.38), "sign": "SKYDOCK", "sign_color": Color(1.0, 0.75, 0.2) },
	"neon-yard": { "trim": [Color(1.0, 0.24, 0.94), Color(0.22, 0.91, 1.0), Color(1.0, 0.69, 0.18)], "facade": Color(0.1, 0.1, 0.13), "roof": Color(0.27, 0.27, 0.31), "sky": Color(0.03, 0.02, 0.07), "fog": Color(0.2, 0.12, 0.32), "sign": "NEON YARD", "sign_color": Color(1.0, 0.24, 0.94) },
	"glass-spire": { "trim": [Color(0.22, 0.91, 1.0), Color(0.77, 0.42, 1.0), Color(0.6, 1.0, 0.78)], "facade": Color(0.11, 0.16, 0.24), "roof": Color(0.23, 0.24, 0.28), "sky": Color(0.02, 0.03, 0.08), "fog": Color(0.12, 0.16, 0.32), "sign": "GLASS SPIRE", "sign_color": Color(0.22, 0.91, 1.0) },
	"riverfront": { "trim": [Color(1.0, 0.24, 0.94), Color(0.22, 0.91, 1.0), Color(1.0, 0.85, 0.63)], "facade": Color(0.1, 0.09, 0.13), "roof": Color(0.29, 0.29, 0.33), "sky": Color(0.03, 0.02, 0.07), "fog": Color(0.18, 0.12, 0.3), "sign": "RIVERFRONT", "sign_color": Color(0.22, 0.91, 1.0) },
	"solara-outpost": { "trim": [Color(1.0, 0.6, 0.2), Color(0.95, 0.95, 0.9), Color(0.3, 0.6, 1.0)], "facade": Color(0.82, 0.72, 0.55), "roof": Color(0.8, 0.68, 0.48), "sky": Color(0.45, 0.68, 0.9), "fog": Color(0.92, 0.84, 0.7), "sign": "SOLARA", "sign_color": Color(1.0, 0.6, 0.2) },
	"frostveil-ring": { "trim": [Color(0.37, 0.88, 1.0), Color(1.0, 0.76, 0.48), Color(0.3, 0.95, 0.6)], "facade": Color(0.23, 0.27, 0.33), "roof": Color(0.75, 0.8, 0.86), "sky": Color(0.05, 0.09, 0.2), "fog": Color(0.55, 0.65, 0.78), "sign": "FROSTVEIL", "sign_color": Color(0.37, 0.88, 1.0) },
	"thalassia-dome": { "trim": [Color(0.16, 1.0, 0.82), Color(0.62, 0.96, 1.0), Color(1.0, 0.23, 0.16)], "facade": Color(0.23, 0.27, 0.31), "roof": Color(0.82, 0.85, 0.88), "sky": Color(0.01, 0.1, 0.15), "fog": Color(0.05, 0.28, 0.36), "sign": "THALASSIA", "sign_color": Color(0.16, 1.0, 0.82) },
	"celestial-span": { "trim": [Color(0.22, 0.85, 1.0), Color(1.0, 0.3, 0.85), Color(1.0, 0.78, 0.5)], "facade": Color(0.12, 0.12, 0.16), "roof": Color(0.3, 0.3, 0.33), "sky": Color(0.32, 0.2, 0.36), "fog": Color(0.55, 0.38, 0.42), "sign": "CELESTIAL SPAN", "sign_color": Color(0.22, 0.85, 1.0) },
	"foundry": { "trim": [Color(1.0, 0.55, 0.15), Color(1.0, 0.85, 0.3), Color(0.95, 0.25, 0.15)], "facade": Color(0.42, 0.33, 0.28), "roof": Color(0.34, 0.33, 0.32), "sky": Color(0.3, 0.46, 0.68), "fog": Color(0.78, 0.76, 0.72), "sign": "FOUNDRY ROW", "sign_color": Color(1.0, 0.55, 0.15) },
	"sanctum": { "trim": [Color(1.0, 0.8, 0.35), Color(0.3, 0.95, 0.85), Color(0.95, 0.9, 1.0)], "facade": Color(0.5, 0.46, 0.42), "roof": Color(0.46, 0.43, 0.42), "sky": Color(0.07, 0.06, 0.26), "fog": Color(0.5, 0.3, 0.42), "sign": "SANCTUM", "sign_color": Color(1.0, 0.8, 0.35) },
	"rig": { "trim": [Color(1.0, 0.5, 0.1), Color(1.0, 0.85, 0.2), Color(0.3, 0.85, 1.0)], "facade": Color(0.25, 0.27, 0.3), "roof": Color(0.3, 0.31, 0.33), "sky": Color(0.12, 0.1, 0.3), "fog": Color(0.95, 0.5, 0.28), "sign": "RIG NINE", "sign_color": Color(1.0, 0.5, 0.1) },
	"void-rift": { "trim": [Color(0.78, 0.42, 1.0), Color(0.5, 0.96, 1.0), Color(1.0, 0.23, 0.85)], "facade": Color(0.23, 0.19, 0.25), "roof": Color(0.17, 0.17, 0.19), "sky": Color(0.05, 0.0, 0.1), "fog": Color(0.2, 0.06, 0.3), "sign": "NULL RIFT", "sign_color": Color(0.78, 0.42, 1.0) },
	"shattered-expanse": { "trim": [Color(0.62, 0.22, 1.0), Color(0.9, 0.85, 1.0), Color(1.0, 0.45, 0.8)], "facade": Color(0.2, 0.18, 0.22), "roof": Color(0.22, 0.2, 0.24), "sky": Color(0.05, 0.03, 0.09), "fog": Color(0.24, 0.16, 0.32), "sign": "SHATTERED EXPANSE", "sign_color": Color(0.62, 0.22, 1.0) },
	"azure-isles": { "trim": [Color(0.2, 0.75, 0.9), Color(0.95, 0.95, 0.9), Color(1.0, 0.6, 0.3)], "facade": Color(0.93, 0.91, 0.87), "roof": Color(0.9, 0.88, 0.84), "sky": Color(0.25, 0.52, 0.85), "fog": Color(0.75, 0.85, 0.92), "sign": "AZURE ISLES", "sign_color": Color(0.2, 0.75, 0.9) },
	"frost-spire": { "trim": [Color(1.0, 0.55, 0.2), Color(0.9, 0.95, 1.0), Color(0.35, 0.75, 1.0)], "facade": Color(0.85, 0.87, 0.9), "roof": Color(0.9, 0.92, 0.95), "sky": Color(0.3, 0.5, 0.78), "fog": Color(0.78, 0.84, 0.92), "sign": "FROST SPIRE", "sign_color": Color(0.35, 0.75, 1.0) },
	"verdant-ruins": { "trim": [Color(0.35, 0.95, 1.0), Color(0.9, 0.95, 0.9), Color(0.95, 0.8, 0.35)], "facade": Color(0.5, 0.5, 0.45), "roof": Color(0.42, 0.42, 0.38), "sky": Color(0.42, 0.56, 0.74), "fog": Color(0.66, 0.72, 0.7), "sign": "VERDANT RUINS", "sign_color": Color(0.35, 0.95, 1.0) },
	"solara-canyon": { "trim": [Color(1.0, 0.6, 0.2), Color(0.95, 0.95, 0.9), Color(0.3, 0.6, 1.0)], "facade": Color(0.82, 0.72, 0.55), "roof": Color(0.74, 0.6, 0.44), "sky": Color(0.36, 0.6, 0.88), "fog": Color(0.9, 0.78, 0.62), "sign": "SOLARA CANYON", "sign_color": Color(1.0, 0.6, 0.2) },
	"neon-skyline": { "trim": [Color(1.0, 0.2, 0.75), Color(0.2, 0.85, 1.0), Color(0.65, 0.35, 1.0), Color(1.0, 0.65, 0.2)], "facade": Color(0.09, 0.09, 0.13), "roof": Color(0.13, 0.13, 0.16), "sky": Color(0.012, 0.016, 0.028), "fog": Color(0.2, 0.16, 0.13), "sign": "NEON SKYLINE", "sign_color": Color(1.0, 0.2, 0.75) },
	"prime-roof": { "trim": [Color(0.75, 0.3, 1.0), Color(1.0, 0.3, 0.5), Color(0.4, 0.5, 1.0)], "facade": Color(0.09, 0.07, 0.13), "roof": Color(0.11, 0.1, 0.15), "sky": Color(0.04, 0.01, 0.07), "fog": Color(0.22, 0.1, 0.32), "sign": "KILLBOX PRIME", "sign_color": Color(0.75, 0.3, 1.0) },
}

## "" opens the arena picker first; a shot sets it before the view is added
var arena_id := ""
var mode_id := "clash"
## the Killbox playlist this match was queued from (crucible.gd PLAYLISTS): its rank and the week's challenges take the
## result; "" (a match picked here, or a shot) records nothing
var playlist := ""
## an online match between players (online_pvp.gd): no bots on either side. Off: VS BOTS, the bot teams as before
var online := false
var net_pvp: Node
## the online identity to use (tests give each view its own); the shared one when unset
var net: Node
var arena: Arena
var match_state: Match
var world: Node3D
var vox: Node3D    # killbox/voxel_cover.gd: the arena's rock and concrete cover, destructible, on computers
var cam: Camera3D
var controls: Control
var operator: Node3D
var gunplay: Node3D
var enemies: Node3D
var hud: Label
var board: Label
var signs: Array = []
var sign_lights: Array = []
var _blackout := false
var _respawn_t := 0.0
var _rng := RandomNumberGenerator.new()
var _done_panel: Control
var _paid := false
## Trials (trials.gd): the last match's SR result (tests)
var trials_result: Dictionary = {}

## leaving a Trials match before it's over is a forfeit: a loss and more SR off
func _forfeit() -> void:
	if playlist != "trials" or _paid or match_state == null or match_state.over:
		return
	_paid = true
	var p := Gear.profile_load()
	trials_result = Trials.record(p, false, int(match_state.player_kills), int(match_state.player_deaths), int(Time.get_unix_time_from_system()), true)
	Gear.profile_save(p)
var _rank_lines: Array = []
var look: Dictionary = LOOKS["neon-rooftops"]
var _shifted := false
var _shifter_nodes: Array = []   # [{node, up_y, down_y, phase}]
var _picker: Control
## bots by board id (ffa) and the zone rings for recolouring
var _bot_ids := {}
var _zone_rings := {}
var _obj_ring: MeshInstance3D
var _obj_label: Label3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if arena_id == "":
		_pick()
	else:
		_start()

## the arena list before the match: name, region blurb, the fracture event
func _pick() -> void:
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picker)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(24, 80)
	box.custom_minimum_size = Vector2(492, 0)
	box.add_theme_constant_override("separation", 14)
	_picker.add_child(box)
	var title := Label.new()
	title.text = "KILLBOX"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Pick the arena, then the mode. Your trooper squad fights beside you; the other team is bots too."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(492, 0)
	sub.modulate = Color(0.8, 0.85, 0.9)
	box.add_child(sub)
	for id in Arena.arena_ids():
		var a := Arena.new(id)
		var b := Button.new()
		b.text = "%s\n%s" % [String(a.def.name).to_upper(), String(a.fracture_name())]
		b.custom_minimum_size = Vector2(0, 64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", (LOOKS.get(String(a.def.look), look) as Dictionary).sign_color)
		b.pressed.connect(func(): arena_id = id; _picker.queue_free(); _picker = null; _pick_mode())
		box.add_child(b)
		var blurb := Label.new()
		blurb.text = String(a.def.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.custom_minimum_size = Vector2(492, 0)
		blurb.add_theme_font_size_override("font_size", 13)
		blurb.modulate = Color(0.65, 0.7, 0.78)
		box.add_child(blurb)
	var back := Button.new()
	back.text = "← BACK"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(func(): closed.emit())
	box.add_child(back)

## the mode list for the chosen arena (pvp.ts PVP_MODES the arena lists; Fracture Royale is not on these maps)
func _pick_mode() -> void:
	var a := Arena.new(arena_id)
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picker)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(24, 80)
	box.custom_minimum_size = Vector2(492, 0)
	box.add_theme_constant_override("separation", 12)
	_picker.add_child(box)
	var title := Label.new()
	title.text = String(a.def.name).to_upper()
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	for mid in a.def.get("modes", ["clash"]):
		var m: Dictionary = Arena.mode(String(mid))
		# Fracture Royale plays on open ground (scripts/killbox/royale_view.gd, from the PvP hub), not in an arena
		if m.is_empty() or String(m.get("kind", "")) == "royale":
			continue
		var b := Button.new()
		b.text = "%s — %s" % [String(m.name).to_upper(), String(m.tagline)]
		b.custom_minimum_size = Vector2(0, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): mode_id = String(mid); _picker.queue_free(); _picker = null; _start())
		box.add_child(b)
		var brief := Label.new()
		brief.text = String(m.brief)
		brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief.custom_minimum_size = Vector2(492, 0)
		brief.add_theme_font_size_override("font_size", 13)
		brief.modulate = Color(0.65, 0.7, 0.78)
		box.add_child(brief)
	var back := Button.new()
	back.text = "← ARENAS"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(func(): _picker.queue_free(); _picker = null; arena_id = ""; _pick())
	box.add_child(back)

func _start() -> void:
	_rng.seed = 31
	arena = Arena.new(arena_id)
	look = LOOKS.get(String(arena.def.look), LOOKS["neon-rooftops"])
	var md := Arena.mode(mode_id)
	if playlist == "trials":
		md = md.duplicate(true)
		md.teamSize = Trials.TEAM_SIZE      # ranked is 4 v 4 (trials.gd)
	match_state = Match.new(md, arena.def.get("zones", []))
	if match_state.kind == "extract":
		# the core drops at the arena's objective, each team extracts at the middle of its own spawns (killbox-arenas.ts)
		var obj: Array = arena.def.get("objective", [0, 0])
		match_state.set_sites(Vector2(float(obj[0]), float(obj[1])), _spawn_mid("us"), _spawn_mid("them"))
	if match_state.kind == "convoy":
		match_state.set_route(arena.def.get("convoy", [[0, 20], [0, -20]]))
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	Phone.fit_viewport(vp)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	_environment()
	_street()
	_roofs()
	_walks()
	_cover()
	if _real():
		_dresser().build(self)
	if Look.scene(String(arena.def.look)).get("streets", false):
		StreetDress.build(self)   # the city-street dressing (Neon Skyline, Dec 5)
	_signs()
	_shifters()
	_zones()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.08
	cam.far = 2500.0
	world.add_child(cam)
	cam.current = true
	# the operator on the home roof, the two teams of bots
	controls = TouchControls.new()
	add_child(controls)
	controls.no_hints = true    # owner, Jan 2: "No hint needed" — no "Click to aim" line in the Killbox
	operator = Player.new()
	world.add_child(operator)
	var b := arena.bounds()
	operator.bounds = b
	operator.ground_at = func(x: float, z: float) -> float:
		var s: float = arena.surface_at(x, z)
		return s if s != -INF else -60.0
	operator.obstacles = arena.boxes()
	operator.position = arena.spawn("us")
	operator.heading = PI
	operator.civilian = false   # the armour is for the fights (streetwear in the city)
	operator.build()
	operator.attach_camera(cam)
	# Destiny's Crucible: first person unless the player has picked a view (F5 swaps; the setting keeps it), a Guardian's
	# ~1 m jump and Destiny's strafe in the air
	if not load("res://scripts/front/settings_store.gd").load_all().has("first_person"):
		operator.set_first_person(true)
	operator.jump_mult = 1.4
	operator.air_control = 0.6
	gunplay = Gunplay.new()
	world.add_child(gunplay)
	gunplay.setup(operator, operator.obstacles)
	if playlist == "trials":
		gunplay.ranked_rules = true         # the ranked ruleset (trials.gd): no relic perks, heavies, strikes, companion, Skywing
	gunplay.killed.connect(_on_prop_killed)
	if vox:
		gunplay.struck.connect(func(at: Vector3, nrm: Vector3) -> void: vox.chip(at, nrm))
		gunplay.ordnance.exploded.connect(func(at: Vector3, r: float) -> void: vox.blast(at, r))
		gunplay.grenades.exploded.connect(func(at: Vector3, r: float, _d: float) -> void: vox.blast(at, r))
	for id in _cover_targets:
		gunplay.targets.append(_cover_targets[id])
	enemies = Enemies.new()
	world.add_child(enemies)
	enemies.setup(operator, gunplay)
	enemies.tactics = false     # PvP bots play like players (killbox-bots), not as a squad with fire tokens
	enemies.goal_done.connect(func(line: String): controls.toast(line))
	enemies.operator_team = 1
	enemies.operator_down.connect(_on_operator_down)
	enemies.bot_down.connect(_on_bot_down)
	var gear := Gear.load_save()
	gunplay.set_loadout(Gear.loadout(gear))
	enemies.hull_max = (Enemies.HULL_MAX + Gear.hull_bonus(gear) + Progression.hull_bonus(Gear.profile_load())) * float(enemies.gunplay.feats.get("hull", 1.0) if enemies.gunplay else 1.0)   # armour and level
	OutfitLook.apply(operator.rig, Gear.outfit(str(gear.get("outfit", ""))))
	var size: int = int(match_state.mode.get("teamSize", 6))
	if online:
		# players only: your side from the room (online_pvp.gd), nobody else spawned here
		net_pvp = load("res://scripts/net/online_pvp.gd").new()
		add_child(net_pvp)
		net_pvp.setup(self, net)
	elif match_state.kind == "ffa":
		# everyone for themselves: each bot its own team, half from each side's spawns
		var n: int = int(match_state.mode.get("players", 12)) - 1
		for i in n:
			var side := "them" if i % 2 == 0 else "us"
			var e0: RefCounted = enemies.spawn(BOT_TYPES[i % BOT_TYPES.size()], arena.spawn(side, [], (i / 2) + 1), [], 2 + i)
			e0.state = Enemies.State.ENGAGE
			_bot_ids[e0] = "bot-%d" % (i + 1)
	else:
		for i in size - 1:
			var e: RefCounted = enemies.spawn(BOT_TYPES[i % BOT_TYPES.size()], arena.spawn("us", [], i + 1), [], 1)
			e.state = Enemies.State.ENGAGE
			e.set_meta("slot", i + 1)
			_bot_ids[e] = "ally:%d" % (i + 1)
		for i in size:
			var e2: RefCounted = enemies.spawn(BOT_TYPES[i % BOT_TYPES.size()], arena.spawn("them", [], i), [], 0)
			e2.state = Enemies.State.ENGAGE
			e2.set_meta("slot", i)
			_bot_ids[e2] = "bot:%d" % (i + 1)
	enemies.respawn_enabled = not match_state.is_rounds()
	if match_state.is_rounds():
		_objective_marker()
	if match_state.kind == "extract":
		_extract_props()
	elif match_state.kind == "convoy":
		_convoy_props()
	hud = Label.new()
	hud.position = Vector2(16, 118)   # under the hull bar, the weapon line and the ammo (touch_controls.gd)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 1)
	add_child(hud)
	board = Label.new()
	board.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	board.position = Vector2(-230, 96)
	board.add_theme_font_size_override("font_size", 15)
	board.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(board)
	var back := Button.new()
	back.text = "← LEAVE"
	back.position = Vector2(250, 8)   # right of the hull bar: the top left is the bar, the weapon line and the ammo
	back.pressed.connect(func():
		_forfeit()
		closed.emit())
	add_child(back)
	controls.toast("%s · %s — %s" % [String(arena.def.name), String(match_state.mode.name), String(match_state.mode.brief)])
	if playlist == "trials":
		controls.toast("TRIALS · %s · %s — leaving is a forfeit" % [Trials.rank_name(int(Trials.state(Gear.profile_load(), int(Time.get_unix_time_from_system())).sr)).to_upper(), String(match_state.mode.name)])
	# Destiny's Crucible screen (owner, Jan 1: "remove HUD display and make it look and run like destiny")
	if controls.hud:
		controls.hud.crucible = true
		controls.call("_lay_toast")
		board.position = Vector2(-230, 190)   # under the gun stack
	_leave_button = back
	_hud_off = OS.get_environment("WF_KB_NOHUD") == "1"

var _leave_button: Button
## H hides the whole HUD (crosshair too), H again brings it back; WF_KB_NOHUD=1 starts with it hidden for clean captures
var _hud_off := false
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_H and match_state:
		_hud_off = not _hud_off
		get_viewport().set_input_as_handled()

## the Crucible screen each frame: the board draws the score, radar, guns and tiles; the old read-outs and the buttons
## step aside (the buttons come back whenever the cursor is free, so LEAVE, GEAR and pause are a click away)
func _crucible_hud() -> void:
	var bh: Control = controls.hud
	if bh == null:
		return
	var wide: bool = not bh.narrow() and not controls.touch_ui
	var on: bool = wide and not _hud_off
	bh.hud_hidden = _hud_off
	controls.modulate.a = 0.0 if _hud_off else 1.0
	var free: bool = not bool(controls.get("_captured"))
	for n in [hud, board]:
		n.visible = not wide and not _hud_off
	if wide:
		board.visible = free and not _hud_off
	for n in [controls.hull_back, controls.hull_fill, controls.get("_shield_fill"), controls.grenade_label]:
		if n is CanvasItem:
			(n as CanvasItem).self_modulate.a = 0.0 if on else 1.0
	for b in [controls.pause_button, controls.get("character_button"), _leave_button]:
		if b is Control:
			(b as Control).visible = not _hud_off and (not wide or free)
	if not on:
		return
	var m := match_state
	var zs: Array = []
	for z in m.zones:
		zs.append({ "id": String(z.get("id", "")), "owner": int(z.get("owner", -1)) })
	bh.score = { "us": m.us, "them": m.them, "clock": m.clock_text(), "mode": String(m.mode.name), "target": m.target(),
		"zones": zs if m.kind == "zones" else [] }
	var pts: Array = []
	if cam and cam.is_inside_tree():
		var basis := cam.global_transform.basis
		var fwd := Vector3(-basis.z.x, 0, -basis.z.z).normalized()
		var right := Vector3(basis.x.x, 0, basis.x.z).normalized()
		var me := cam.global_position
		for e in enemies.enemies:
			if e.state == Enemies.State.DOWN or e.mover == null:
				continue
			var d: Vector3 = e.mover.global_position - me
			pts.append({ "p": Vector2(d.dot(right), d.dot(fwd)), "foe": int(e.team) != int(enemies.operator_team) })
	bh.radar = pts

# --------------------------------------------------------------------------------------------- the look
func _mat(c: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	world.add_child(mi)
	return mi

func _environment() -> void:
	# the sky, the ambient and the key light per look; what stands around the arena (arena_look.gd)
	Look.environment(world, String(arena.def.look), look)
	Look.backdrop(world, String(arena.def.look), look, arena.bounds(), _rng)

## the street far below between the two blocks, lit by the signs: a reason not to fall
func _street() -> void:
	var city: bool = Look.scene(String(arena.def.look)).kind == "city"
	if city:
		_box(Vector3(140, 0.2, 140), Vector3(0, -0.1, 0), _mat(Color(0.05, 0.05, 0.07), 0.3, 0.2))
		var paint := _mat(Color(0.8, 0.8, 0.75), 0.5)
		var z := -60.0
		while z < 60.0:
			_box(Vector3(0.15, 0.02, 3.0), Vector3(0, 0.01, z), paint)
			z += 9.0
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.15, 0.02, 140), Vector3(s * 6.5, 0.01, 0), paint)
	# the blocks under the roofs: storeys of windows, some lit (few and faint by day)
	var sc := Look.scene(String(arena.def.look))
	var day := bool(sc.get("day", sc.kind == "desert"))
	var facade := Look.facade(look, 0.12 if day else 0.42, 0.5 if day else 1.7)
	# a map on the ground (or a rig's deck on legs) has no block below its floor: only what stands on it is built up
	var base := float(sc.get("ground_y", 0.0))
	if sc.get("legs", false):
		base = INF
		for r0 in arena.def.roofs:
			base = minf(base, float(r0.top))
	var canyon := _real()
	for r in arena.def.roofs:
		var w := float(r.x1) - float(r.x0)
		var d := float(r.z1) - float(r.z0)
		var top := float(r.top)
		if top - base < 0.5:
			continue
		var bm: Material = facade
		if canyon:
			# rock for the mesas, concrete for the culvert dams, nothing under the bridge (canyon_dress.gd)
			bm = _dresser().block_material(String(r.id))
			if bm == null:
				continue
			if top > 21.0:
				continue   # a raised floor (catwalk, command deck) stands on the mesa: its walls are the ledges
		_box(Vector3(w, top - base, d), Vector3((float(r.x0) + float(r.x1)) / 2.0, (top + base) / 2.0, (float(r.z0) + float(r.z1)) / 2.0), bm)

func _roofs() -> void:
	var wet := Look.deck(look, String(arena.def.look))   # panels, seams and standing water in the shader
	var trim_k := 0
	for r in arena.def.roofs:
		var w := float(r.x1) - float(r.x0)
		var d := float(r.z1) - float(r.z0)
		var c := Vector3((float(r.x0) + float(r.x1)) / 2.0, float(r.top), (float(r.z0) + float(r.z1)) / 2.0)
		_box(Vector3(w, 0.3, d), c + Vector3(0, -0.15, 0), wet)
		# parapets as drawn walls where the data puts them; neon trim along every edge
		var neon: Color = look.trim[trim_k % (look.trim as Array).size()]
		trim_k += 1
		if _real():
			continue   # a realistic map in daylight has no neon on its edges
		for edge in [[Vector3(c.x, 0, float(r.z0)), Vector3(w, 0.05, 0.08)], [Vector3(c.x, 0, float(r.z1)), Vector3(w, 0.05, 0.08)], [Vector3(float(r.x0), 0, c.z), Vector3(0.08, 0.05, d)], [Vector3(float(r.x1), 0, c.z), Vector3(0.08, 0.05, d)]]:
			var mi := _box(edge[1], Vector3((edge[0] as Vector3).x, float(r.top) + 1.1, (edge[0] as Vector3).z), _mat(neon, 0.4, 0.0, 3.5))
			signs.append(mi)
	var concrete: Material = _cover_mat("concrete_wall_008", Color(0.46, 0.46, 0.5), 4.0, Color(0.3, 0.3, 0.33), 0.8)   # cast concrete, real scan
	var ledge_skin := String(Look.scene(String(arena.def.look)).get("ledge", ""))
	var shed := Look.facade(look, 0.1, 0.5)
	shed.set_shader_parameter("floor_h", 3.6)
	var ribbed: Material = Look.ribbed(Color(0.5, 0.36, 0.14))
	var canyon_walls := _real()
	for b in arena.boxes():
		# the parapets and ledges from the data, drawn as concrete
		# (on the canyon the outpost's sheds are walls only, no block under them, so their full height is drawn here)
		if b.size.y > 0.9 and (b.size.x < 0.5 or b.size.z < 0.5) and (b.size.y < 5.0 or canyon_walls):
			# a tall face is the side of a building on the lane maps: brick and windows (Foundry Row), ribbed steel (Rig Nine)
			var face: Material = concrete
			if b.size.y > 3.0 and ledge_skin == "facade":
				face = shed
			elif b.size.y > 3.0 and ledge_skin == "ribbed":
				face = ribbed
			if canyon_walls:
				face = _dresser().ledge_material(b, concrete)   # each realistic map says what its walls are made of
			_box(b.size, b.get_center(), face)

func _walks() -> void:
	var steel := _mat(Color(0.35, 0.37, 0.4), 0.5, 0.6)
	var grate := Look.grate()
	for w in arena.def.walks:
		if _streets() and absf(float(w.topB) - float(w.top)) > 0.2:
			continue   # a city stair: street_dress.gd draws its treads, stringers and balustrades
		var q := Arena._walk_rect(w)
		var lo := float(w.top)
		var hi := float(w.topB)
		var c := Vector3(q.get_center().x, (lo + hi) / 2.0, q.get_center().y)
		var skin: Material = grate
		if not w.rails and _real():
			skin = _dresser().ramp_material()   # a cast ramp or stone steps, not a grate
		var mi := _box(Vector3(q.size.x, 0.25, q.size.y), c, skin)
		var rise := hi - lo
		var run := q.size.y if w.along == "z" else q.size.x
		if absf(rise) > 0.01:
			var ang := atan2(rise, run)
			mi.rotation = Vector3(-ang, 0, 0) if w.along == "z" else Vector3(0, 0, ang)
		if w.rails:
			for s: float in [-1.0, 1.0]:
				var rp := c + (Vector3(s * q.size.x / 2.0, 0.6, 0) if w.along == "z" else Vector3(0, 0.6, s * q.size.y / 2.0))
				var rail := _box(Vector3(0.06, 0.06, run) if w.along == "z" else Vector3(run, 0.06, 0.06), rp, steel)
				rail.rotation = mi.rotation

## a cover kind's surface: the Poly Haven set in the tint if the build has it, else the flat colour
func _cover_mat(set: String, tint: Color, tile: float, flat_c: Color, rough: float, metal := 0.0) -> Material:
	if Materials.has(set):
		return Materials.pbr(set, tint, tile)
	return _mat(flat_c, rough, metal)

func _cover() -> void:
	# cover wears real surfaces (Poly Haven, textures/pbr/) in the kind's own colour: painted plate, rusted tanks, corrugated vents,
	# weathered timber crates, cast and cracked concrete; the sets are absent on a build without them, the flat colour stays
	var mats := { "hvac": _cover_mat("metal_plate_02", Color(0.8, 0.82, 0.86), 2.0, Color(0.6, 0.62, 0.65), 0.5, 0.5), "tank": _cover_mat("rusty_metal_sheet", Color(0.85, 0.7, 0.6), 2.0, Color(0.5, 0.35, 0.25), 0.7),
		"vent": _cover_mat("corrugated_iron", Color(0.8, 0.82, 0.85), 1.5, Color(0.4, 0.42, 0.45), 0.6, 0.5), "crate": _cover_mat("wood_planks_dirt", Color(0.85, 0.78, 0.65), 1.4, Color(0.45, 0.4, 0.3), 0.8),
		"sign": _mat(Color(0.15, 0.15, 0.18), 0.5, 0.3), "container": Look.ribbed(Color(0.2, 0.35, 0.5)), "console": _mat(Color(0.18, 0.2, 0.25), 0.4, 0.6),
		"barrier": _cover_mat("dirty_concrete", Color(1.0, 0.45, 0.35), 2.0, Color(0.85, 0.3, 0.2), 0.7), "pillar": _cover_mat("concrete_wall_008", Color(0.9, 0.9, 0.95), 3.0, Color(0.5, 0.5, 0.55), 0.7),
		"monolith": _mat(Color(0.1, 0.08, 0.13), 0.35, 0.3), "planter": _cover_mat("dirty_concrete", Color(0.8, 0.8, 0.85), 2.0, Color(0.36, 0.36, 0.4), 0.8),
		"dropship": _cover_mat("metal_plate_02", Color(0.6, 0.65, 0.72), 2.5, Color(0.3, 0.33, 0.38), 0.4, 0.7), "wall": _cover_mat("cracked_concrete_wall", Color(0.95, 0.95, 0.95), 3.0, Color(0.5, 0.5, 0.5), 0.85) }
	if _real():
		_dresser().cover_overrides(mats)
	if VoxelCover.available():
		vox = VoxelCover.new()
		vox.name = "VoxelCover"
		world.add_child(vox)
		vox.setup(arena)
	var dress := String(Look.scene(String(arena.def.look)).get("dress", ""))
	for c in arena.def.cover:
		var top: float = arena.surface_at(float(c.x), float(c.z))
		if top == -INF:
			top = 0.0
		if c.kind == "car" or (_streets() and StreetDress.DRAWN.has(String(c.kind))):
			continue   # drawn by street_dress.gd (a fleet car, a CC0 street-furniture model, the holo statue); the box stays the solid
		var m: Material = mats.get(String(c.kind), mats.crate)
		if vox and VoxelCover.takes(String(c.kind), dress):
			vox.add(c, top, _vox_mat(String(c.kind), m, dress))
			continue
		if Arena.breakable(String(c.kind)):
			_breakable_cover(c, top, m)
			continue
		if _real():
			var holder2 := Node3D.new()
			world.add_child(holder2)
			if _dresser().draw_cover(holder2, String(c.kind), Vector3(float(c.w), float(c.h), float(c.d)), Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z))):
				continue
			holder2.queue_free()
		if c.kind == "tank":
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = float(c.w) / 2.0
			cm.bottom_radius = float(c.w) / 2.0
			cm.height = float(c.h)
			mi.mesh = cm
			mi.position = Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z))
			mi.material_override = m
			world.add_child(mi)
			signs.append_array(Look.dress(world, "tank", mi.position, Vector3(float(c.w), float(c.h), float(c.w)), look))
		else:
			_box(Vector3(float(c.w), float(c.h), float(c.d)), Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z)), m)
			if c.kind == "sign":
				var face := _box(Vector3(float(c.w) - 0.4, float(c.h) - 0.4, 0.05), Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z) + float(c.d) / 2.0 + 0.03), _mat(look.trim[1], 0.4, 0.0, 3.0))
				signs.append(face)
			elif not _real():
				signs.append_array(Look.dress(world, String(c.kind), Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z)), Vector3(float(c.w), float(c.h), float(c.d)), look))

## the voxel cover's surface for a kind: the arena's own (concrete wall, planter, barrier), a rock set for the rocks by the
## arena's dress (the dressers' rock models wear these sets too)
func _vox_mat(kind: String, m: Material, dress: String) -> Material:
	if kind == "rock":
		var rs: Array = {"forest": ["rock_face_03", Color(0.85, 0.88, 0.82)], "fracture": ["dark_rock", Color(0.8, 0.78, 0.85)],
			"frost": ["rock_wall_08", Color(0.86, 0.9, 0.98)], "canyon": ["rock_wall_08", Color(1.0, 0.78, 0.6)],
			"azure": ["rock_face_03", Color(0.95, 0.9, 0.82)]}.get(dress, ["rock_wall_08", Color(0.9, 0.88, 0.85)])
		if Materials.has(String(rs[0])):
			return Materials.pbr(String(rs[0]), rs[1], 1.0)
		return _mat(Color(0.45, 0.42, 0.4), 0.9)
	if kind == "barrier" and dress in ["canyon", "frost"]:
		# those arenas' barriers are the Poly Haven grey road barrier: plain cast concrete
		if Materials.has("brushed_concrete"):
			return Materials.pbr("brushed_concrete", Color(0.92, 0.92, 0.9), 1.0)
	return m

## destructible cover (asset catalog §5): a crate, barrier, vent, HVAC unit, console or sign is a Gunplay target with the
## arena's hull for its kind; the operator's bolts chip it and the last one breaks it — the mesh goes, chips fly, the
## box leaves `arena.boxes()` so the operator, the bots' sight lines and their movers all pass through the gap at once
var _cover_targets: Dictionary = {}   # cover id → Gunplay.Target

func _breakable_cover(c: Dictionary, top: float, m: Material) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	var size := Vector3(float(c.w), float(c.h), float(c.d))
	var pos := Vector3(float(c.x), top + float(c.h) / 2.0, float(c.z))
	if _real() and _dresser().draw_cover(holder, String(c.kind), size, pos):
		pass   # a real model (CanyonDress.COVER_MODELS); it breaks with the holder
	else:
		var mi := _box(size, pos, m)
		mi.reparent(holder)
	if _real() and _dresser().has_model(String(c.kind)):
		pass
	elif c.kind == "sign":
		var face := _box(Vector3(float(c.w) - 0.4, float(c.h) - 0.4, 0.05), pos + Vector3(0, 0, float(c.d) / 2.0 + 0.03), _mat(look.trim[1], 0.4, 0.0, 3.0))
		face.reparent(holder)
		signs.append(face)
	elif c.kind == "crate":
		# strapping across the lid
		var strap := _box(Vector3(size.x + 0.02, 0.06, 0.08), pos + Vector3(0, size.y / 2.0, 0), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6))
		strap.reparent(holder)
	elif c.kind == "barrier":
		var stripe := _box(Vector3(size.x + 0.02, 0.18, size.z + 0.02), pos + Vector3(0, size.y * 0.2, 0), _mat(Color(0.95, 0.95, 0.9), 0.6))
		stripe.reparent(holder)
	if c.kind != "sign" and not _real():
		signs.append_array(Look.dress(holder, String(c.kind), pos, size, look))
	var t := Gunplay.Target.new(arena.cover_box(c), float(Arena.BREAKABLE[String(c.kind)]), holder)
	t.set_meta("prop", String(c.kind))
	t.set_meta("cover", String(c.get("id", "")))
	t.set_meta("blood", (m as StandardMaterial3D).albedo_color if m is StandardMaterial3D else Color(0.3, 0.4, 0.5))
	_cover_targets[String(c.get("id", ""))] = t   # registered with gunplay once it exists (_build)

func _on_prop_killed(t: Gunplay.Target) -> void:
	if not t.has_meta("cover"):
		return
	var id := String(t.get_meta("cover"))
	if arena.break_cover(id):
		_sync_obstacles()
		controls.toast("%s destroyed" % String(t.get_meta("prop")).to_upper())

## the obstacle list in place (the bots share the array by reference)
func _sync_obstacles() -> void:
	var nb: Array[AABB] = arena.boxes(_shifted)
	operator.obstacles.clear()
	operator.obstacles.append_array(nb)

## the arena's sign over the north roof, the sign lights
func _signs() -> void:
	if _real():
		return   # no floating name board over a realistic outpost
	var r: Dictionary = arena.def.roofs[0]
	for cand in arena.def.roofs:
		if float(cand.z1) > float(r.z1) or (float(cand.z1) == float(r.z1) and absf(float(cand.x0) + float(cand.x1)) < absf(float(r.x0) + float(r.x1))):
			r = cand
	var mi := _box(Vector3(26, 6, 0.4), Vector3((float(r.x0) + float(r.x1)) / 2.0, float(r.top) + 8.0, float(r.z1) + 0.5), _mat(Color(0.08, 0.08, 0.1), 0.5, 0.3))
	# a dark screen, the name in the arena's neon, a lit frame round it — on both sides, so the board reads from the
	# fight and from the city behind (a glowing slab with white letters washed the name out on the pale looks)
	var sc: Color = look.sign_color
	var glass := _mat(Color(sc.r * 0.1 + 0.01, sc.g * 0.1 + 0.01, sc.b * 0.1 + 0.02), 0.25, 0.4)
	var neon := _mat(sc, 0.4, 0.0, 3.5)
	var text := String(look.sign)
	for side: float in [-1.0, 1.0]:
		var face := _box(Vector3(25, 5, 0.1), mi.position + Vector3(0, 0, side * 0.3), glass)
		for sy: float in [-1.0, 1.0]:
			signs.append(_box(Vector3(25.3, 0.22, 0.14), face.position + Vector3(0, sy * 2.5, side * 0.03), neon))
		for sx: float in [-1.0, 1.0]:
			signs.append(_box(Vector3(0.22, 5.2, 0.14), face.position + Vector3(sx * 12.55, 0, side * 0.03), neon))
		var l3 := Label3D.new()
		l3.text = text
		l3.font_size = 220 if text.length() <= 6 else (170 if text.length() <= 9 else 140)
		l3.pixel_size = 0.02
		l3.modulate = sc.lerp(Color.WHITE, 0.35)
		l3.outline_size = 20
		l3.outline_modulate = Color(sc.r * 0.25, sc.g * 0.25, sc.b * 0.25)
		l3.shaded = false
		l3.position = face.position + Vector3(0, 0, side * 0.2)
		l3.rotation_degrees.y = 180.0 if side < 0.0 else 0.0
		world.add_child(l3)
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = look.trim[i % (look.trim as Array).size()]
		l.light_energy = 2.5
		l.omni_range = 40.0
		l.position = Vector3(-30.0 + i * 20.0, 26.0, 0.0)
		world.add_child(l)
		sign_lights.append(l)

## the moving cover: data pillars (Fracture Floor) / glass walls (Killbox Prime) that stand in one phase of the event
## a realistic map (owner, Dec 5: "look like COD and realistic"): its scene names the dressing that draws it
func _real() -> bool:
	return Look.scene(String(arena.def.look)).has("dress")

func _dresser() -> GDScript:
	match String(Look.scene(String(arena.def.look)).get("dress", "")):
		"forest":
			return ForestDress
		"frost":
			return FrostDress
		"azure":
			return AzureDress
		"fracture":
			return FractureDress
	return CanyonDress

func _streets() -> bool:
	return bool(Look.scene(String(arena.def.look)).get("streets", false))

func _shifters() -> void:
	var glass: Material = _mat(Color(0.5, 0.85, 1.0, 0.4), 0.1, 0.2, 0.25)
	(glass as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shutter: Material = glass
	if _real() and _dresser() == FractureDress:
		glass = FractureDress.shard_material()   # the Fracture's shard walls are dark crystal
		shutter = glass
	if _streets():
		# on a city street: a scanning hologram wall, and a ribbed steel security shutter
		glass = StreetDress.holo_wall(look.trim[1])
		shutter = Look.ribbed(Color(0.42, 0.44, 0.48))
	for sh in arena.def.get("shifters", []):
		var top: float = arena.surface_at(float(sh.x), float(sh.z))
		if top == -INF:
			top = 0.0
		var h := float(sh.h)
		var up := String(sh.phase) == "up"
		var mi := _box(Vector3(float(sh.w), h, float(sh.d)), Vector3(float(sh.x), top + h / 2.0, float(sh.z)), glass if up else shutter)
		var lid := _box(Vector3(float(sh.w), 0.06, float(sh.d)), Vector3(0, h / 2.0, 0), _mat(look.trim[0], 0.4, 0.0, 2.5))
		lid.reparent(mi)
		lid.position = Vector3(0, h / 2.0, 0)
		var down_y := top - h / 2.0 - 0.1
		if not up:
			mi.position.y = down_y
		_shifter_nodes.append({ "node": mi, "up_y": top + h / 2.0, "down_y": down_y, "up": up })

## the capture zones (Dominion's A / B / C) drawn as faint rings on the decks — a landmark for every mode
func _zones() -> void:
	for z in arena.def.get("zones", []):
		var x := float(z.dx)
		var zz := float(z.dz)
		var top: float = arena.surface_at(x, zz)
		if top == -INF:
			continue
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 3.6
		tm.outer_radius = 4.0
		ring.mesh = tm
		ring.position = Vector3(x, top + 0.05, zz)
		ring.material_override = _mat(look.trim[1], 0.5, 0.0, 1.5)
		world.add_child(ring)
		_zone_rings[String(z.id)] = ring
		var l3 := Label3D.new()
		l3.text = String(z.id)
		l3.font_size = 160
		l3.pixel_size = 0.01
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l3.modulate = look.trim[1]
		l3.position = Vector3(x, top + 3.0, zz)
		world.add_child(l3)

## the fracture event on / off: the signs go dark where the event dims visibility (Billboard Blackout); the shifters swap
func _set_event(on: bool) -> void:
	_blackout = on
	var f: Dictionary = arena.def.fracture
	if float(f.get("visibility", 1.0)) < 1.0:
		for s in signs:
			if is_instance_valid(s):   # a broken crate's lights went with it
				(s as Node3D).visible = not on
		for l in sign_lights:
			(l as OmniLight3D).light_energy = 0.3 if on else 2.5
	if not _shifter_nodes.is_empty():
		_shifted = on
		_sync_obstacles()
	controls.toast((String(f.name).to_upper() + " — " + String(f.brief)) if on else "The %s ends" % String(f.name))
	Sound.sfx("portal" if on else "stagger", -6.0)

func _slide_shifters(dt: float) -> void:
	for sh in _shifter_nodes:
		var mi: MeshInstance3D = sh.node
		var standing: bool = (sh.up as bool) != _shifted
		var want: float = (sh.up_y as float) if standing else (sh.down_y as float)
		mi.position.y = move_toward(mi.position.y, want, 2.5 * dt)

# --------------------------------------------------------------------------------------------- the match
func _on_bot_down(e: RefCounted, by_team: int, by_player: bool) -> void:
	var en := e as Enemies.Enemy
	if match_state.kind == "ffa":
		# the kill goes on the killer's board line; a fall is nobody's
		var killer := ""
		if not by_player:
			for o in enemies.enemies:
				if o.team == by_team and _bot_ids.has(o):
					killer = String(_bot_ids[o])
					break
		if by_player or killer != "":
			match_state.score(0, by_player, killer)
	elif en.team == 0:
		match_state.score(1, by_player)
	else:
		match_state.score(0)
	if match_state.kind == "harvest":
		match_state.drop_shard(en.mover.position.x, en.mover.position.z, int(en.team), String(_bot_ids.get(en, "")))
	if not match_state.is_rounds():
		_respawn_bot(e)

func _respawn_bot(e: RefCounted) -> void:
	var en := e as Enemies.Enemy
	var threats: Array = []
	for o in enemies.enemies:
		if o.team != en.team and o.target.alive():
			threats.append(o.mover.position)
	if en.team == 0:
		threats.append(operator.position)
	if match_state.kind == "ffa":
		en.spawn = arena.spawn("them" if en.team % 2 == 0 else "us", threats)
	else:
		en.spawn = arena.spawn("us" if en.team == 1 else "them", threats)
	en.timer = 4.0

func _on_operator_down() -> void:
	if online:
		if net_pvp:
			net_pvp.my_down()
		match_state.score(0)
		match_state.player_died()
		_respawn_t = 4.0
		return
	if match_state.kind == "ffa":
		# the rival who shot you last takes the point
		var killer := ""
		for o in enemies.enemies:
			if o.has_meta("hit_operator") and _bot_ids.has(o):
				killer = String(_bot_ids[o])
		if killer == "" and not _bot_ids.is_empty():
			killer = String(_bot_ids.values()[_rng.randi() % _bot_ids.size()])
		match_state.score(0, false, killer)
	elif match_state.kind != "rounds":
		match_state.score(0)
	if match_state.kind == "harvest":
		match_state.drop_shard(operator.position.x, operator.position.z, 1, "player")
	match_state.player_died()
	if not match_state.is_rounds():
		_respawn_t = 4.0

## who stands in each zone (Dominion) or on the objective (rounds): counts of us / them within ZONE_RADIUS
func _presence() -> Dictionary:
	var out := {}
	var spots: Array = []
	if match_state.kind == "zones":
		for z in match_state.zones:
			spots.append([String(z.id), Vector3(float(z.dx), 0, float(z.dz))])
	elif match_state.is_rounds():
		spots.append(["obj", _objective_point()])
	for sp in spots:
		var c := { "us": 0, "them": 0 }
		var at: Vector3 = sp[1]
		if enemies.down <= 0.0 and Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < Match.ZONE_RADIUS:
			c.us += 1
		for e in enemies.enemies:
			if not e.target.alive():
				continue
			if Vector2(e.mover.position.x - at.x, e.mover.position.z - at.z).length() < Match.ZONE_RADIUS:
				if e.team == 1:
					c.us += 1
				else:
					c.them += 1
		out[sp[0]] = c
	return out

## the rounds objective: the arena's middle zone (zone B when there is one, else the centre)
func _objective_point() -> Vector3:
	var zs: Array = arena.def.get("zones", [])
	for z in zs:
		if String(z.id) == "B":
			return Vector3(float(z.dx), 0, float(z.dz))
	if not zs.is_empty():
		return Vector3(float(zs[0].dx), 0, float(zs[0].dz))
	return Vector3.ZERO

func _objective_marker() -> void:
	var at := _objective_point()
	var top: float = arena.surface_at(at.x, at.z)
	if top == -INF:
		top = 20.0
	_obj_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Match.ZONE_RADIUS - 0.5
	tm.outer_radius = Match.ZONE_RADIUS
	_obj_ring.mesh = tm
	_obj_ring.position = Vector3(at.x, top + 0.08, at.z)
	_obj_ring.material_override = _mat(Color(1.0, 0.85, 0.2), 0.5, 0.0, 2.0)
	world.add_child(_obj_ring)
	_obj_label = Label3D.new()
	_obj_label.text = "OBJECTIVE"
	_obj_label.font_size = 120
	_obj_label.pixel_size = 0.012
	_obj_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_obj_label.modulate = Color(1.0, 0.85, 0.2)
	_obj_label.position = Vector3(at.x, top + 4.0, at.z)
	world.add_child(_obj_label)

## where the bots go when nothing is in sight: zones they don't hold (Dominion), the objective (rounds), nowhere (Clash / FFA)
func _steer_bots() -> void:
	for e in enemies.enemies:
		if match_state.kind == "zones":
			var best: Variant = null
			var best_d := INF
			for z in match_state.zones:
				if int(z.owner) == e.team:
					continue
				var at := Vector3(float(z.dx), e.mover.position.y, float(z.dz))
				var d: float = e.mover.position.distance_to(at)
				if d < best_d:
					best_d = d
					best = at
			e.goal = best
		elif match_state.is_rounds():
			var p := _objective_point()
			var attack: bool = ((e.team == 1) == match_state.attacking) if String(match_state.mode.id) == "lockdown" else match_state.objective_open()
			e.goal = Vector3(p.x, e.mover.position.y, p.z) if attack else null
		elif match_state.kind == "extract":
			# the core's field: the carrier runs for its pad, the carrier's team screens it, the other team hunts the carrier
			# or the loose core
			var c: Dictionary = match_state.core
			var at := Vector2(float(c.x), float(c.z))
			var pad: Vector2 = c.pad_us if e.team == 1 else c.pad_them
			if int(c.holder) < 0:
				e.goal = Vector3(at.x, e.mover.position.y, at.y)
			elif String(c.carrier) == String(_bot_ids.get(e, "")):
				e.goal = Vector3(pad.x, e.mover.position.y, pad.y)
			elif int(c.holder) == e.team:
				e.goal = Vector3(at.x, e.mover.position.y, at.y) + Vector3(randf() - 0.5, 0, randf() - 0.5) * 8.0 if randf() < 0.2 else e.goal
			else:
				e.goal = Vector3(at.x, e.mover.position.y, at.y)
		elif match_state.kind == "harvest":
			# the nearest shard within reach (theirs to score, their own to deny); none near, they fight
			var best: Variant = null
			var best_d := HARVEST_REACH
			for sh in match_state.shards:
				var at2 := Vector3(float(sh.x), e.mover.position.y, float(sh.z))
				var d2: float = e.mover.position.distance_to(at2)
				if d2 < best_d:
					best_d = d2
					best = at2
			e.goal = best
		elif match_state.kind == "convoy":
			# most of each team works the truck (the pushers stand by it, the defenders in its way); the rest roam and fight
			var tat: Vector2 = match_state.truck_at()
			var ahead: Vector2 = tat + match_state.truck_dir() * (2.0 if e.team == match_state.attackers else 5.0)
			var slot := int(e.get_meta("slot", 0))
			if slot % 3 != 2:
				var jitter := Vector2(cos(slot * 2.1), sin(slot * 2.1)) * 2.5
				e.goal = Vector3(ahead.x + jitter.x, e.mover.position.y, ahead.y + jitter.y)
			else:
				e.goal = null
		else:
			e.goal = null

func _new_round() -> void:
	if vox:
		vox.reset()     # the chipped and blown cover stands whole again
	enemies.revive_all()
	for e in enemies.enemies:
		e.spawn = arena.spawn("us" if e.team == 1 else "them", [], int(e.get_meta("slot", 0)))
		e.mover.position = e.spawn
	enemies.hull = enemies.hull_max
	enemies.down = 0.0
	operator.position = arena.spawn("us")
	operator.velocity = Vector3.ZERO
	if match_state.kind == "convoy":
		controls.toast("%s · Half 2 — %s" % [match_state.reason, "ESCORT the convoy" if match_state.attackers == 1 else "STOP their convoy"])
		return
	var role := ""
	if String(match_state.mode.id) == "lockdown":
		role = " — ATTACK the objective" if match_state.attacking else " — DEFEND the objective"
	controls.toast("%s · Round %d%s" % [match_state.reason, match_state.round, role])

func _process(dt: float) -> void:
	if not match_state:
		return
	dt = minf(dt, 0.05)
	var alive_us: int = enemies.alive_on(1) + (1 if enemies.down <= 0.0 and enemies.hull > 0.0 else 0)
	var owners_before: Array[int] = []
	for z in match_state.zones:
		owners_before.append(int(z.owner))
	var was_over: bool = match_state.over
	var pres := _presence()
	if match_state.kind == "convoy":
		pres["truck_blocked"] = _truck_blocked()
	match_state.tick(dt, pres, alive_us, enemies.alive_on(0), _units() if match_state.kind in ["extract", "harvest", "convoy"] else [])
	if match_state.kind == "extract":
		_extract_frame()
	elif match_state.kind == "harvest":
		_harvest_frame(dt)
	elif match_state.kind == "convoy":
		_convoy_frame(dt)
	for i in match_state.zones.size():
		if int(match_state.zones[i].owner) != owners_before[i]:
			Sound.sfx("capture" if int(match_state.zones[i].owner) == 1 else "buzzer", -6.0)
	if match_state.over and not was_over:
		Sound.sfx("confirm", -2.0)
	if match_state.round_reset:
		Sound.sfx("buzzer", -4.0)
		_new_round()
	if vox and vox.changed:
		vox.changed = false
		_sync_obstacles()   # the cover's holes: the bolts, the bots' sight lines and the movers go through at once
	var paused: bool = (match_state.is_rounds() or match_state.kind == "convoy") and match_state.round_over > 0.0
	if not paused:
		enemies.step(dt)
	_steer_bots()
	for zid in _zone_rings:
		for z in match_state.zones:
			if String(z.id) == zid:
				var ring: MeshInstance3D = _zone_rings[zid]
				var c: Color = Color(0.25, 0.6, 1.0) if int(z.owner) == 1 else (Color(1.0, 0.3, 0.3) if int(z.owner) == 0 else look.trim[1])
				(ring.material_override as StandardMaterial3D).albedo_color = c
				(ring.material_override as StandardMaterial3D).emission = c
	if _obj_ring:
		_obj_ring.visible = match_state.objective_open()
		_obj_label.visible = _obj_ring.visible
	controls.show_hull(enemies.hull / enemies.hull_max, enemies.hurt, enemies.down, enemies.shield_frac(), enemies.hull_max, enemies.shield_max)
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			var threats: Array = []
			for o in enemies.enemies:
				if o.team == 0 and o.target.alive():
					threats.append(o.mover.position)
			operator.position = arena.spawn(net_pvp.spawn_side() if net_pvp else "us", threats)
			operator.velocity = Vector3.ZERO
	# the fall
	if operator.position.y < arena.kill_plane() and enemies.down <= 0.0:
		enemies.hull = 0.0
		enemies.down = 4.0
		enemies.deaths += 1
		_on_operator_down()
		controls.toast("You fell to the street")
	for e in enemies.enemies:
		if e.state == Enemies.State.PATROL:
			e.state = Enemies.State.ENGAGE
		if e.state != Enemies.State.DOWN and e.mover.position.y < arena.kill_plane():
			e.target.hp = 0.0
	if not match_state.over and not paused:
		operator.step(dt, controls.move, controls.take_look(), controls.take_jump(), controls.sprint, controls.crouch)
		if controls.take_next():
			gunplay.next_weapon()
		gunplay.step(dt, cam, controls.fire, controls.take_reload(), Vector2(operator.velocity.x, operator.velocity.z).length())
	# the fracture event
	var f: Dictionary = arena.def.fracture
	var t := match_state.clock
	var since := t - float(f.first)
	var running := since >= 0.0 and fmod(since, float(f.every)) < float(f.length)
	if running != _blackout:
		_set_event(running)
	_slide_shifters(dt)
	if net_pvp:
		net_pvp.step(dt)
	var g = gunplay.gun()
	controls.weapon_name.text = g.display_name()
	controls.ammo.text = ("RELOADING" if g.reloading > 0.0 else g.ammo_text())
	hud.text = _hud_line()
	board.text = _board_text()
	_crucible_hud()
	if match_state.over and not _paid:
		_finish()

func _hud_line() -> String:
	var m := match_state
	match m.kind:
		"zones":
			return "US %d   THEM %d   ·   zones %d / %d   ·   %s" % [m.us, m.them, m.held(1), m.held(0), m.clock_text()]
		"ffa":
			return "YOU %d   BEST %d   ·   %s" % [m.us, m.them, m.clock_text()]
		"rounds":
			var alive: String = "%d v %d" % [enemies.alive_on(1) + (1 if enemies.down <= 0.0 and enemies.hull > 0.0 else 0), enemies.alive_on(0)]
			return "ROUNDS %d – %d   ·   %s   ·   %s" % [m.us_rounds, m.them_rounds, alive, m.clock_text()]
		"extract":
			return "US %d   THEM %d   ·   %s   ·   %s" % [m.us, m.them, m.core_text(), m.clock_text()]
		"harvest":
			return "US %d   THEM %d   ·   %s   ·   %s" % [m.us, m.them, m.harvest_text(), m.clock_text()]
		"convoy":
			return "US %d m   THEM %d m   ·   %s   ·   %s" % [m.us, m.them, m.convoy_text(), m.clock_text()]
	return "US %d   THEM %d   ·   %s" % [m.us, m.them, m.clock_text()]

func _board_text() -> String:
	var m := match_state
	var head := "%s · first to %d" % [String(m.mode.name), m.target()]
	if net_pvp:
		return "%s\n%s\nyou: %d kills · %d deaths" % [head, "\n".join(net_pvp.board_lines()), m.player_kills, m.player_deaths]
	if m.kind == "ffa":
		var rows: Array = []
		for k in m.board:
			rows.append([int(m.board[k]), String(k)])
		rows.sort_custom(func(a, b): return a[0] > b[0])
		var lines := head
		for i in mini(5, rows.size()):
			lines += "\n%s  %d" % [rows[i][1], rows[i][0]]
		return lines
	if m.kind == "zones":
		var owned := ""
		for z in m.zones:
			owned += "%s:%s " % [String(z.id), "us" if int(z.owner) == 1 else ("them" if int(z.owner) == 0 else "—")]
		return "%s\n%s\nyou: %d kills · %d deaths" % [head, owned, m.player_kills, m.player_deaths]
	if m.kind == "convoy":
		return "Convoy · half %d\n%s\nyou: %d kills · %d deaths" % [m.half, "you escort" if m.attackers == 1 else "you defend", m.player_kills, m.player_deaths]
	if m.kind == "harvest":
		return "%s\nyou: %d kills · %d deaths\nshards: %d taken · %d denied" % [head, m.player_kills, m.player_deaths, m.player_taken, m.player_denied]
	if m.kind == "rounds":
		var role := ("ATTACK" if m.attacking else "DEFEND") if String(m.mode.id) == "lockdown" else ("ZONE OPEN" if m.objective_open() else "wipe them")
		return "%s\n%s\nyou: %d kills" % [head, role, m.player_kills]
	return "%s\nyou: %d kills · %d deaths" % [head, m.player_kills, m.player_deaths]

func _finish() -> void:
	_paid = true
	var won := match_state.winner == "us"
	# the purse: a win pays 250 + 25 a kill (to 600), a loss 100 + 15 a kill (to 300); XP likewise
	var kills := int(match_state.player_kills)
	if match_state.kind == "harvest":
		kills += int(match_state.player_taken)   # a shard taken counts like a kill in the purse
	var nex := mini(250 + 25 * kills, 600) if won else mini(100 + 15 * kills, 300)
	var xp := mini(200 + 20 * kills, 450) if won else mini(80 + 10 * kills, 220)
	var p := Gear.profile_load()
	# the playlist's rank (Valor / Glory), rank-up purse and the week's challenges (crucible.gd)
	var rank := Crucible.record(p, playlist, won, kills, int(Time.get_unix_time_from_system()))
	nex += int(rank.nex)
	xp += int(rank.xp)
	# Trials' SR (trials.gd): the win or the loss, how you played, the streak, the floors
	if playlist == "trials":
		trials_result = Trials.record(p, won, int(match_state.player_kills), int(match_state.player_deaths), int(Time.get_unix_time_from_system()))
		for l in trials_result.lines:
			(rank.lines as Array).append(String(l))
	var res := Progression.grant(p, "killbox_win" if won else "killbox", nex, xp, "Killbox · %s" % String(match_state.mode.name))
	Gear.profile_save(p)
	# loot: a win rolls the elite pool, a loss the common one; a new rank adds an elite drop; it lands in the inventory
	var gear := Gear.load_save()
	var rolls: Array = ["elite" if won else "enemy"]
	for i in int(rank.drops):
		rolls.append("elite")
	var got_loot := false
	for pool in rolls:
		var it := Gear.roll_drop(gear, String(pool), randf(), Gear.operator_power(gear, int(p.level)), randi())
		if not it.is_empty():
			got_loot = true
			res.lines.append("LOOT · %s" % Gear.drop_text(it))
	if got_loot:
		Gear.save(gear)
	for l in rank.lines:
		res.lines.push_front(String(l))
	_rank_lines = rank.lines
	for l in res.lines:
		controls.toast(String(l))
	_done_panel = PanelContainer.new()
	_done_panel.set_anchors_preset(Control.PRESET_CENTER)
	_done_panel.position = Vector2(-170, -90)
	var v := VBoxContainer.new()
	_done_panel.add_child(v)
	var t := Label.new()
	t.text = "%s\n%d – %d\n+%d Nex   +%d XP" % ["VICTORY" if won else ("DRAW" if match_state.winner == "draw" else "DEFEAT"), match_state.us, match_state.them, nex, xp]
	if not _rank_lines.is_empty():
		t.text += "\n" + "\n".join(_rank_lines.slice(0, 3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	v.add_child(t)
	var b := Button.new()
	b.text = "BACK TO THE KILLBOX"
	b.custom_minimum_size = Vector2(300, 48)
	b.pressed.connect(func(): closed.emit())
	v.add_child(b)
	add_child(_done_panel)

# --------------------------------------------------------------------------------------------- Extraction
var _core_node: Node3D
var _core_light: OmniLight3D

func _spawn_mid(side: String) -> Vector2:
	var list: Array = arena.def.spawns[side]
	var m := Vector2.ZERO
	for p in list:
		m += Vector2(float(p[0]), float(p[1]))
	return m / maxf(1.0, list.size())

## everyone on the field for the rules: the operator is "player", bots by their ids
func _units() -> Array:
	var out: Array = [{ "id": "player", "team": 1, "x": operator.position.x, "z": operator.position.z, "alive": enemies.down <= 0.0 and enemies.hull > 0.0 }]
	for e in enemies.enemies:
		out.append({ "id": String(_bot_ids.get(e, "bot")), "team": int(e.team), "x": e.mover.position.x, "z": e.mover.position.z, "alive": e.target.alive() })
	return out

## the data core (a spinning lit cube) and the two extraction pads
func _extract_props() -> void:
	var c: Dictionary = match_state.core
	for pair in [[c.pad_us, look.trim[0]], [c.pad_them, Color(1.0, 0.45, 0.3)]]:
		var pad: Vector2 = pair[0]
		var top: float = arena.surface_at(pad.x, pad.y)
		if top == -INF:
			top = 0.0
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = Match.PAD_RADIUS - 0.4
		tm.outer_radius = Match.PAD_RADIUS
		ring.mesh = tm
		ring.position = Vector3(pad.x, top + 0.05, pad.y)
		ring.material_override = _mat(pair[1], 0.5, 0.0, 1.5)
		world.add_child(ring)
		var l3 := Label3D.new()
		l3.text = "EXTRACT"
		l3.font_size = 120
		l3.pixel_size = 0.01
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l3.modulate = pair[1]
		l3.position = Vector3(pad.x, top + 2.6, pad.y)
		world.add_child(l3)
	_core_node = Node3D.new()
	world.add_child(_core_node)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.7, 0.7)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.3, 0.95, 1.0), 0.3, 0.6, 3.0)
	mi.position.y = 0.9
	_core_node.add_child(mi)
	_core_light = OmniLight3D.new()
	_core_light.light_color = Color(0.3, 0.95, 1.0)
	_core_light.light_energy = 3.0
	_core_light.omni_range = 12.0
	_core_light.position.y = 1.4
	_core_node.add_child(_core_light)
	_extract_frame()

## the core follows the rules' position (on the ground when loose, over the carrier's head when carried); events toast
func _extract_frame() -> void:
	if _core_node == null:
		return
	var at: Vector2 = match_state.core_at()
	var top: float = arena.surface_at(at.x, at.y)
	if top == -INF:
		top = 0.0
	var carried: bool = int(match_state.core.holder) >= 0
	_core_node.position = Vector3(at.x, top + (1.6 if carried else 0.0), at.y)
	_core_node.rotation.y += 0.03
	_core_light.light_color = Color(0.3, 0.95, 1.0) if not carried else (look.trim[0] if int(match_state.core.holder) == 1 else Color(1.0, 0.45, 0.3))
	if match_state.core_event != "":
		controls.toast(match_state.core_event)
		var ev := String(match_state.core_event)
		if ev.begins_with("Core extracted"):
			Sound.sfx("capture", -4.0)
		elif ev.begins_with("They extracted"):
			Sound.sfx("buzzer", -4.0)
		elif ev == "Core taken" or ev == "They have the core":
			Sound.sfx("pickup", -6.0)
		match_state.core_event = ""

# --------------------------------------------------------------------------------------------- Shard Harvest
## how far a bot will run for a shard instead of fighting
const HARVEST_REACH := 22.0
## shard id → its node: a spinning crystal, red for a rival's (take it: a point), your trim colour for your team's (deny it)
var _shard_nodes := {}

func _harvest_frame(dt: float) -> void:
	var live := {}
	for sh in match_state.shards:
		var id := int(sh.id)
		live[id] = true
		var n: Node3D = _shard_nodes.get(id)
		if n == null:
			n = _shard_node(int(sh.team) == 0)
			world.add_child(n)
			_shard_nodes[id] = n
		var top: float = arena.surface_at(float(sh.x), float(sh.z))
		if top == -INF:
			top = 0.0
		var t := float(sh.age)
		n.position = Vector3(float(sh.x), top + 0.9 + sin(t * 3.0) * 0.12, float(sh.z))
		n.rotation.y += dt * 2.4
		# the last five seconds it blinks before it fades
		n.visible = t < Match.SHARD_LIFE - 5.0 or fmod(t, 0.4) < 0.25
	for id in _shard_nodes.keys():
		if not live.has(id):
			_shard_nodes[id].queue_free()
			_shard_nodes.erase(id)
	for ev in match_state.harvest_events:
		match String(ev.kind):
			"taken":
				if String(ev.by) == "player":
					controls.toast("Shard taken +1")
				Sound.sfx("pickup", -6.0)
			"lost":
				Sound.sfx("buzzer", -14.0)
			"denied":
				if String(ev.by) == "player":
					controls.toast("Denied")
				Sound.sfx("pickup", -10.0)
	match_state.harvest_events.clear()

func _shard_node(theirs: bool) -> Node3D:
	var root := Node3D.new()
	var col: Color = Color(1.0, 0.35, 0.3) if theirs else look.trim[0]
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.45, 0.6, 0.45)
	mi.mesh = pm
	mi.material_override = _mat(col, 0.2, 0.3, 3.0)
	root.add_child(mi)
	var low := MeshInstance3D.new()
	low.mesh = pm
	low.material_override = mi.material_override
	low.rotation.z = PI
	low.position.y = -0.6
	root.add_child(low)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.6
	light.omni_range = 5.0
	root.add_child(light)
	return root

# --------------------------------------------------------------------------------------------- Convoy
const FLEET := "res://models/fleet/"
var _truck: Node3D
var _truck_ring: MeshInstance3D

## the convoy truck (the fleet's War Rig, 9 m long, not a model of our own) and the ring that shows who holds it
func _convoy_props() -> void:
	var path: String = FLEET + "war-rig.glb"
	_truck = Node3D.new()
	world.add_child(_truck)
	if ResourceLoader.exists(path):
		var n := (load(path) as PackedScene).instantiate() as Node3D
		_truck.add_child(n)
		StreetCar.face_forward(n)
		var box := AABB()
		var first := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = n.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var longest := maxf(box.size.x, box.size.z)
		if longest > 0.01:
			n.scale = Vector3.ONE * (9.0 / longest)
	_truck_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Match.CONVOY_RADIUS - 0.25
	tm.outer_radius = Match.CONVOY_RADIUS
	tm.rings = 64
	_truck_ring.mesh = tm
	_truck_ring.material_override = _mat(look.trim[1], 0.5, 0.0, 1.6)
	world.add_child(_truck_ring)
	var l3 := Label3D.new()
	l3.text = "CONVOY"
	l3.font_size = 110
	l3.pixel_size = 0.01
	l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l3.position.y = 5.2
	l3.modulate = look.trim[1]
	_truck.add_child(l3)
	_convoy_frame(0.0)

## the truck follows the rules down the route; the ring shows its state (rolling in the pushers' colour, red when held)
func _convoy_frame(_dt: float) -> void:
	if _truck == null:
		return
	var at: Vector2 = match_state.truck_at()
	var dir: Vector2 = match_state.truck_dir()
	var top: float = arena.surface_at(at.x, at.y)
	if top == -INF:
		top = 0.0
	_truck.position = Vector3(at.x, top, at.y)
	_truck.rotation.y = atan2(dir.x, dir.y)
	_truck_ring.position = Vector3(at.x, top + 0.06, at.y)
	_truck_ring.rotation.y = _truck.rotation.y
	var st := String(match_state.truck_state)
	var ours: bool = match_state.attackers == 1
	var c: Color = (Color(0.25, 0.6, 1.0) if ours else Color(1.0, 0.45, 0.3)) if st == "rolling" else (Color(1.0, 0.85, 0.3) if st in ["contested", "blocked"] else Color(0.6, 0.62, 0.68))
	(_truck_ring.material_override as StandardMaterial3D).albedo_color = c
	(_truck_ring.material_override as StandardMaterial3D).emission = c
	if match_state.convoy_event != "":
		controls.toast(match_state.convoy_event)
		Sound.sfx("capture" if match_state.convoy_event.begins_with("Checkpoint") or match_state.convoy_event.begins_with("The convoy") else "buzzer", -6.0)
		match_state.convoy_event = ""

## the Span Collapse's wreckage (or any raised shifter) standing just ahead of the truck holds it
func _truck_blocked() -> bool:
	# anything standing in the next 2-7 m of its way (the truck's nose is ~4.5 m ahead of its middle)
	for b in arena.shifter_boxes(_shifted):
		var g: AABB = b.grow(1.0)
		for k in 6:
			var ahead: Vector2 = match_state.truck_at() + match_state.truck_dir() * (2.0 + k)
			if ahead.x >= g.position.x and ahead.x <= g.end.x and ahead.y >= g.position.z and ahead.y <= g.end.z:
				return true
	return false
