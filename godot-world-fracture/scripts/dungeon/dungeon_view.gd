extends Control
## A dungeon run (owner, Nov 28: "Start working on the dungeons" — src/game/dungeons.ts is the design): the set from
## dungeon_sets.gd, the operator on foot with its guns, the stage's objective and its enemies. First stage built:
## Sunken Arcology Vaults · Burial Gates — seal the three flood gates (stand at each console for SEAL_T seconds) before
## the sand pressure reaches 100 %, with raiders coming up the causeway; then the Burial Gate opens and the stage clears
## at its foot. A full pressure gauge buries the causeway: the stage restarts.
signal closed

const Entrances := preload("res://scripts/dungeon/dungeon_entrances.gd")
const LostSectors := preload("res://scripts/dungeon/lost_sectors.gd")     # the lands' lost sectors (Jan 2)
const Foundry := preload("res://scripts/gear/foundry.gd")     # a boss's Neural Core, a clear's Fracture Shards (Jan 2)
const Sets := preload("res://scripts/dungeon/dungeon_sets.gd")
const Kit := preload("res://scripts/dungeon/dungeon_kit.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const TouchControls := preload("res://scripts/player/touch_controls.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Enemies := preload("res://scripts/combat/enemies.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const OutfitLook := preload("res://scripts/gear/outfit_look.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const Phone := preload("res://scripts/phone.gd")

## the three dungeons and their stages in order (src/game/dungeons.ts): set, name, kind of objective, pay; a boss stage
## names its hull (a boss.gd row, used as is), the name it goes by here and the dungeon's own mechanic round it
const DUNGEONS := {
	"arcology_vaults": { "name": "Sunken Arcology Vaults", "region": "Solara Desert", "gauge": "SAND PRESSURE",
		"blurb": "A pre-Fracture city sinking through a live sand-entombment protocol.", "stages": [
		{ "set": "burial_gates", "name": "Burial Gates", "kind": "gates", "nex": 300, "xp": 600 },
		{ "set": "memory_stacks", "name": "Archive Corridors", "kind": "groups", "nex": 350, "xp": 700 },
		{ "set": "synthesis_reservoir", "name": "Data Flood Chambers", "kind": "nodes", "nex": 400, "xp": 800, "gauge": "DATA FLOOD" },
		{ "set": "core_shaft", "name": "Core Shaft Descent", "kind": "shaft", "nex": 400, "xp": 800, "gauge": "SHAFT COLLAPSE" },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 1, "name": "The Sunken Concourse",
			"intro": "The concourse fell into the sinkhole. Climb and jump across what's left to the Buried Index — and look off the path." },
		{ "set": "buried_index", "name": "Archive Warden", "kind": "boss", "boss": "archive-warden", "title": "Archive Warden", "mech": "archive", "nex": 1500, "xp": 1000, "gauge": "ENTOMBMENT" },
	] },
	"glacial-crevasse": { "name": "Glacial Crevasse Network", "region": "Frostspire Mountains", "gauge": "EXPOSURE",
		"blurb": "A thermal network trapped beneath the endgame stronghold.", "stages": [
		{ "set": "heatline", "name": "The Last Heatline", "kind": "vents", "nex": 400, "xp": 800 },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 2, "look": "ice", "name": "The Crevasse Span",
			"intro": "The bridge is gone. Cross the crevasse on the broken ice shelves — the dark ledges below are worth a look." },
		{ "set": "absolute_zero", "name": "Absolute Zero", "kind": "boss", "boss": "rime-alpha", "title": "Rimeheart, the Cold-Adapted", "mech": "rime", "nex": 1200, "xp": 900 },
	] },
	"temple-echoes": { "name": "Sunken Temple of Echoes", "region": "Shrouded Swamps", "gauge": "ECHO DRIFT",
		"blurb": "A drowned sanctuary replaying memories from before the Collapse.", "stages": [
		{ "set": "temple_memory", "name": "What the Temple Remembers", "kind": "sequence", "nex": 350, "xp": 700 },
		{ "set": "drowned_procession", "name": "Drowned Procession", "kind": "procession", "nex": 350, "xp": 700 },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 3, "look": "temple", "name": "The Fallen Nave",
			"intro": "The nave floor is gone. Climb the fallen pillars to the sanctum — the side chapels hide older things." },
		{ "set": "antiphon_sanctum", "name": "Before and After", "kind": "boss", "boss": "harbinger", "title": "The Antiphon, One Beat Apart", "mech": "antiphon", "nex": 1400, "xp": 1000, "gauge": "DESYNC" },
	] },
}
## five more (owner, Dec 1: "Should be more than three dungeons"): one per land that had none, each on the kit's sets
## turned to its land (`theme`, dungeon_sets.gd THEMES), each with its own words for the stage (`intro`) and for its
## boss's mechanic (`text`)
const MORE := {
	"blackout-stacks": { "name": "The Blackout Stacks", "region": "Neon City", "gauge": "OVERHEAT", "theme": "neon",
		"blurb": "A data centre under the neon went dark the night of the Fracture. Something is still running it.", "stages": [
		{ "set": "memory_stacks", "name": "Cold Aisles", "kind": "groups", "nex": 400, "xp": 800,
			"intro": "Four security details hold the server aisles. Clear them, then hold the uplink while it boots." },
		{ "set": "synthesis_reservoir", "name": "Coolant Well", "kind": "nodes", "nex": 450, "xp": 850, "gauge": "COOLANT SURGE",
			"intro": "Reroute the three coolant pumps in the order the board lights; dump pressure at the centre valve." },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 4, "name": "The Cable Drop",
			"intro": "The floor gave way into the cable pit. Climb the racks across to the root — some ducts lead somewhere." },
		{ "set": "buried_index", "name": "Root Directory", "kind": "boss", "boss": "ascendant-construct", "title": "The Overclock, Last Admin", "mech": "archive", "nex": 1600, "xp": 1100,
			"text": { "walls": "FIREWALL · two quarters are about to burn — get out of the lit ones", "adapt": "RECOMPILE · the Overclock has learned your pattern — change it",
				"seal": "LOCKOUT · the Overclock has sealed itself — kill two of its relays", "open": "The lockout is down · finish it" } },
	] },
	"rootvault": { "name": "The Rootvault", "region": "Verdant Forest", "gauge": "SPORE BLIGHT", "theme": "root",
		"blurb": "A pre-Fracture seed vault the forest has swallowed whole. The roots have opinions.", "stages": [
		{ "set": "heatline", "name": "The Grow-Lamps", "kind": "vents", "nex": 400, "xp": 800,
			"intro": "Relight the four grow-lamps in order — their light burns the blight off you." },
		{ "set": "drowned_procession", "name": "The Bog Crossing", "kind": "procession", "nex": 400, "xp": 800,
			"intro": "Follow the seed-light over the root stepping stones; the rotten ones give way." },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 5, "name": "The Canopy Fall",
			"intro": "The vault drops into the root hollow. Climb across on what the roots left standing — not every branch is a dead end." },
		{ "set": "absolute_zero", "name": "The Heartwood", "kind": "boss", "boss": "crystal-stalker", "title": "The Seedwarden", "mech": "rime", "nex": 1500, "xp": 1000,
			"text": { "wake": "A spore vent swells · smother it before it bursts", "choked": "Vent smothered", "blow": "The vent bursts · the blight thickens" } },
	] },
	"pressure-halls": { "name": "The Pressure Halls", "region": "Thalassia", "gauge": "HULL BREACH", "theme": "deep",
		"blurb": "A research station on the sea floor, cracking a little more with every tide.", "stages": [
		{ "set": "burial_gates", "name": "The Flooding Spine", "kind": "gates", "nex": 400, "xp": 800,
			"intro": "Seal the three bulkheads off the spine before the sea comes through the station." },
		{ "set": "core_shaft", "name": "The Ballast Column", "kind": "shaft", "nex": 450, "xp": 850,
			"intro": "Ride the ballast lifts down, break the two clamp locks, reach the deep floor." },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 6, "name": "The Breach Gallery",
			"intro": "The gallery floor flooded out below. Climb the wreck across to the lab — some of it still holds supplies." },
		{ "set": "buried_index", "name": "The Abyssal Lab", "kind": "boss", "boss": "abyssal-leviathan", "title": "The Deep Warden", "mech": "archive", "nex": 1600, "xp": 1100,
			"text": { "walls": "PRESSURE FRONT · two quarters are about to implode — get out of the lit ones", "adapt": "The Warden reads the current — change how you hit it",
				"seal": "The Warden shuts itself in pressure — break two of the clamps", "open": "The pressure shell breaks · finish it" } },
	] },
	"cinder-forge": { "name": "The Cinder Forge", "region": "The Ember Lands", "gauge": "HEAT", "theme": "cinder",
		"blurb": "A war foundry sunk into a live volcano. The furnaces never went out.", "stages": [
		{ "set": "core_shaft", "name": "The Slag Shaft", "kind": "shaft", "nex": 450, "xp": 850,
			"intro": "Ride the crucible lifts down over the magma, break both furnace locks, reach the forge floor." },
		{ "set": "heatline", "name": "The Quench Line", "kind": "vents", "nex": 400, "xp": 800,
			"intro": "Open the four quench vents in order — stand in their steam or cook." },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 7, "name": "The Smelter Gantries",
			"intro": "The gantries hang over the slag. Jump and climb across to the furnace — stray off the line if you dare." },
		{ "set": "absolute_zero", "name": "The Great Furnace", "kind": "boss", "boss": "colossus", "title": "The Forge Colossus", "mech": "rime", "nex": 1700, "xp": 1150,
			"text": { "wake": "A magma vent wells up · cap it before it erupts", "choked": "Vent capped", "blow": "The vent erupts · the heat climbs" } },
	] },
	"stormspire": { "name": "The Stormspire", "region": "Skyhaven", "gauge": "STATIC", "theme": "storm",
		"blurb": "A tower torn off the ground in the Fracture, still hanging in the storm that took it.", "stages": [
		{ "set": "drowned_procession", "name": "The Broken Stair", "kind": "procession", "nex": 400, "xp": 800,
			"intro": "Follow the wind-light over the floating stones; the loose ones fall away." },
		{ "set": "temple_memory", "name": "The Lightning Rods", "kind": "sequence", "nex": 400, "xp": 800,
			"intro": "Watch the storm strike the rods, then ground them in the same order." },
		{ "set": "traverse", "kind": "traverse", "nex": 300, "xp": 600, "seed": 8, "name": "The Shattered Stair",
			"intro": "The stair broke apart in the storm. Leap the floating stones up to the Eye — some drift off to hidden ledges." },
		{ "set": "antiphon_sanctum", "name": "The Eye", "kind": "boss", "boss": "fracture-commander", "title": "The Storm Marshal", "mech": "antiphon", "nex": 1600, "xp": 1100,
			"text": { "sync": "THUNDER · HIT IT NOW", "desync": "…between strikes…" } },
	] },
}
const ORDER := ["arcology_vaults", "glacial-crevasse", "temple-echoes", "blackout-stacks", "rootvault", "pressure-halls", "cinder-forge", "stormspire"]
const BossView := preload("res://scripts/combat/boss_view.gd")
const Boss := preload("res://scripts/combat/boss.gd")
const SYNC_T := 8.0          # seconds at the right node to synchronise it
const FALSE_T := 1.5         # seconds at the wrong node before the false sequence surges the flood
const FLOOD_T := 210.0       # seconds for the data flood to rise from 0 to 100 %
const VENT_T := 2.0          # seconds on the vent to open it
const VENT_COOL := 25.0
const VENT_RELIEF := 25.0
const FLOOD_DPS := 6.0       # hull a second standing in the data
const GROUP_TYPES := [["raider", "brute", "scout"], ["raider", "marksman", "scout", "brute"], ["brute", "raider", "elite"], ["elite", "marksman", "brute", "raider"]]
const RELAY_T := 6.0         # seconds on the memory relay to secure it
const SEAL_T := 3.0          # seconds at a console to seal its gate
const SEAL_R := 2.4          # how close counts as at the console
const PRESSURE_T := 170.0    # seconds for the sand pressure to go from 0 to 100 % with no gate sealed
const SEAL_RELIEF := 18.0    # % the pressure drops when a gate is sealed
const WAVE_T := 15.0
const MAX_HOSTILE := 5
## which dungeon ("" opens the picker) and the stage to start at (tests and checkpoints)
var dungeon_id := ""
var stage := 0
var boss: Node3D
var boss_t := 0.0            # the boss mechanic's clock
var _mech := {}              # the boss mechanic's state
var lifts: Array = []
var anchors: Array = []
var _safe := Vector3.ZERO    # the last place stood on (a fall into the shaft puts you back here)
var _rock_t := 6.0
var _rock := {}
var vents: Array = []
var seq: Array = []
var seq_i := 0
var _on_switch := -1
var _show_t := 1.0
var rows: Array = []
var _echo_t := 0.0
## the traversal course (owner, Dec 1: climbing, mantling, jumping, falls, hidden paths to loot or a dead end, no direct
## route to the boss): checkpoints, falls, caches
const FALL_HURT := 0.12      # of the hull, a fall into the dark
const CACHE_T := 1.0         # seconds stood at a cache to open it
var caches: Array = []
var falls := 0
var checkpoint := Vector3.ZERO
var loot_found := 0
var relics := 0                  # (tests) relics a lost sector's keeper paid
var faults_found := 0            # (tests) Fault Mods a boss dropped
## the course's fights (owner, Dec 1: "Dungeon fights on courses"): a squad on each checkpoint landing, woken as you reach
## the one before and firing across the gap while you climb; the gate landing held by a heavier guard that must fall
## before the gate opens. Each squad holds its landing (kept inside its rect, the edge never walked off).
var course_foes := true          # (the movement test turns them off to drive the climb alone)
var squads: Array = []           # { "li": landing index, "woke": bool, "spawned": [Enemy], "gate": bool }
const SQUAD := ["raider", "scout", "raider"]
const GATE_GUARD := ["brute", "raider", "scout", "raider"]

## tests and shots: the operator can't go down
var autopilot := false
## --- what Destiny's and The Exiled Heavy Knight's dungeons had that ours didn't (owner, Dec 2: "compare my dungeons to
## destiny and fix the difference also think about the heavy knight anime"). Mood and structure only, nothing copied:
##  · a chest at every encounter clear, not only the boss (Destiny)
##  · triumphs per dungeon — FLAWLESS (never downed), SWIFT (under par), SECRETS (every hidden cache) — on the finish
##    panel and the board, each paying once (Destiny's Flawless / Solo triumphs)
##  · a recommended power, and MASTER: foes MASTER_LEVELS levels up, a second boss drop (Destiny's Master dungeons; the
##    Heavy Knight's recommended level)
##  · knowing the fight: a boss mechanic you've lived through is learned (profile `dungeon_codex`), and every later run
##    tells you how to beat it as it wakes and keeps it on the boss line (the Heavy Knight wins on game knowledge)
##  · a named guardian before every boss: the course's gate guard is led by one, with its own bar (the Heavy Knight's
##    guardians before a dungeon's lord)
var master := false
var run_t := 0.0
var downs := 0
var secrets_found := 0
var secrets_total := 0
var _from_start := false
var _known := false
var guardian = null
const MASTER_LEVELS := 6
const PAR_STAGE := 210.0
const PAR_BOSS := 330.0
const TRIUMPH_NEX := 300
const GUARDIAN_HULL := 4.0
## what you learn of each boss mechanic once you've faced it
const KNOW := {
	"archive": "Its ward drops only when both anchors break — break the anchors first, and keep off the sand lanes as they surge",
	"rime": "Frost blooms over the cold vents a beat before it lands — read the vents and step off them",
	"antiphon": "It can only be hurt in the beat after its chime — hold fire until the chime, then strike",
}
## the guardian leading each course's gate guard
const GUARDIANS := {
	"arcology_vaults": "Sandbound Warden", "glacial-crevasse": "Rimecut Sentinel", "temple-echoes": "The Echo Keeper",
	"blackout-stacks": "Signal Breaker", "rootvault": "Thornbound Warden", "pressure-halls": "Tidelock Sentinel",
	"cinder-forge": "Slagwright", "stormspire": "The Stormbound Herald",
}
## --- Solo Leveling's dungeon ideas (owner, Dec 3: "add features from solo leveling anime as well"), our own names:
##  · every dungeon a rift RANK, E to S (`rank()`: the board, the entrance)
##  · the CRIMSON RIFT: now and then (CRIMSON_CHANCE a run from the first stage) the dungeon seals behind you — no LEAVE
##    until its boss falls, its world gone red, foes CRIMSON_LEVELS up, an extra boss drop
##  · BINDING: a fallen guardian or boss can be bound (ENTER, BIND_TRIES tries at BIND_CHANCE each, within BIND_T) as a
##    shade (profile `shades`, SHADES_KEPT kept); up to SHADES_MAX of them walk beside you on later runs, your team
##  · the RIFT BREAK (dungeon_entrances.gd): a full clear quiets the rift for three days
const RANKS := ["E", "D", "D", "C", "C", "B", "A", "S"]
const CRIMSON_CHANCE := 0.15
const CRIMSON_LEVELS := 3
const BIND_T := 8.0
const BIND_TRIES := 3
const SHADES_MAX := 2
const SHADES_KEPT := 6
var crimson := false
var force_crimson := -1        # tests: 1 always, 0 never, -1 the dice
var bind_chance := 0.5
var _bind := {}                # { name, type, t, tries }
var shades: Array = []         # the bound walking with you this stage
var _leave: Button

## --- walking it end to end (owner, Dec 3 "next"): a cleared encounter opens its way on — the door at its end (set
## `end`), WAY_OPEN_T after the clear — and you walk on into a passage (dungeon_sets.passage: a descending hall, the
## encounter's chest in an alcove), then through its far door into the next encounter; a short fade over each swap.
## `walk_through` -1: on unless autopilot (the old timed cut stays for the scripted runs); 1 / 0 force it.
const WAY_OPEN_T := 1.5
const WAY_R := 3.2
var walk_through := -1
var in_passage := false
var _way_t := -1.0
var _way_mark: MeshInstance3D
var _pchest := {}
var _fade: ColorRect

func walks() -> bool:
	return walk_through == 1 or (walk_through == -1 and not autopilot)

static func rank(id: String) -> String:
	return RANKS[clampi(ORDER.find(id), 0, RANKS.size() - 1)]

static func shades_kept(profile: Dictionary = {}) -> Array:
	var p := profile if not profile.is_empty() else Gear.profile_load()
	return p.get("shades", [])

## the power a dungeon asks for (the later ones more; MASTER more again)
static func rec_power(id: String, is_master := false) -> int:
	return 100 + maxi(0, ORDER.find(id)) * 10 + (30 if is_master else 0)

static func triumphs(id: String, profile: Dictionary = {}) -> Dictionary:
	var p := profile if not profile.is_empty() else Gear.profile_load()
	return (p.get("dungeon_triumphs", {}) as Dictionary).get(id, {})

func _par() -> float:
	var t := 0.0
	for st in _stages():
		t += PAR_BOSS if String(st.kind) == "boss" else PAR_STAGE
	return t

var world: Node3D
var cam: Camera3D
var controls: Control
var operator: Node3D
var gunplay: Node3D
var enemies: Node3D
var obstacles: Array[AABB] = []
var set_d := {}
var gates: Array = []          # [{gate, console, sealed, t}]
var groups: Array = []         # [{at, spawned: [Enemy], done, shutter}]
var relay_t := 0.0
var _relay_on := false
var nodes: Array = []          # [{at, synced, t, false_t, …set's node}]
var order: Array = []          # the sequence the nodes must be synced in
var vent_t := 0.0
var vent_cool := 0.0
var pressure := 0.0            # %
var cleared := false
var failed := false
var _wave_t := 4.0
var _respawn_t := 0.0
var _end_t := 0.0
var _rng := RandomNumberGenerator.new()
var _title: Label
var _objective: Label
var _gauge_back: ColorRect
var _gauge: ColorRect
var _gauge_label: Label
var _seal_label: Label

func _ready() -> void:
	_rng.seed = 911
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	Phone.fit_viewport(vp)
	world = Node3D.new()
	vp.add_child(world)
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.08
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true
	if dungeon_id == "":
		_picker()
		return
	_start()

## the DUNGEONS board: pick one of the three
func _picker() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-260, -200)
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 10)
	bg.add_child(v)
	var t := _label(24, Color(1.0, 0.8, 0.5))
	t.text = "DUNGEONS"
	v.add_child(t)
	# MASTER: foes MASTER_LEVELS levels up, a second boss drop
	var mt := CheckButton.new()
	mt.text = "MASTER  ·  foes %d levels up, a second boss drop" % MASTER_LEVELS
	mt.button_pressed = master
	mt.toggled.connect(func(on: bool): master = on)
	v.add_child(mt)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	v.position = Vector2(-450, -260)
	v.custom_minimum_size = Vector2(900, 0)
	for id in ORDER:
		var d: Dictionary = dungeon(id)
		var b := Button.new()
		var clears := int((Gear.profile_load().get("dungeon_clears", {}) as Dictionary).get(id, 0))
		# found out in its land (dungeon_entrances.gd): the gateway mark and FOUND; else where its way in waits
		var found: bool = (Gear.profile_load().get("dungeons_found", {}) as Dictionary).has(id)
		var tr := triumphs(id)
		var marks := " ".join(["FLAWLESS" if tr.get("flawless", false) else "", "SWIFT" if tr.get("swift", false) else "", "SECRETS" if tr.get("secrets", false) else ""].filter(func(x): return x != ""))
		b.text = "%s%s  ·  %s  ·  RANK %s · POWER %d\n%s%s" % ["∏ " if found else "", String(d.name).to_upper(), ("FOUND · " if found else "") + String(d.region), rank(id), rec_power(id),
			String(d.blurb) if found else "Its way in is somewhere in %s — find it on foot." % String(d.region),
			("\ncleared ×%d%s" % [clears, ("  ·  ★ " + marks) if marks != "" else ""]) if clears > 0 else ""]
		if found:
			b.add_theme_color_override("font_color", Color(0.85, 0.72, 1.0))
		b.custom_minimum_size = Vector2(445, 84)
		b.clip_text = true
		b.pressed.connect(func():
			dungeon_id = id
			bg.queue_free()
			_start())
		grid.add_child(b)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(900, 44)
	back.pressed.connect(func(): closed.emit())
	v.add_child(back)

func _start() -> void:
	_build()
	controls = TouchControls.new()
	add_child(controls)
	operator = Player.new()
	world.add_child(operator)
	operator.bounds = set_d.bounds
	operator.ground_at = _ground_at
	if set_d.has("ground_below"):
		operator.ground_below = set_d.ground_below
	operator.obstacles = obstacles
	operator.position = set_d.spawn
	operator.heading = PI
	operator.civilian = false
	operator.build()
	operator.attach_camera(cam)
	gunplay = Gunplay.new()
	world.add_child(gunplay)
	gunplay.setup(operator, operator.obstacles)
	enemies = Enemies.new()
	world.add_child(enemies)
	enemies.setup(operator, gunplay)
	enemies.operator_down.connect(_on_operator_down)
	var gear := Gear.load_save()
	gunplay.set_loadout(Gear.loadout(gear))
	var profile := Gear.profile_load()
	enemies.level = Progression.level_for(int(profile.get("xp", 0))) + (MASTER_LEVELS if master else 0)
	_from_start = stage == 0
	run_t = 0.0
	downs = 0
	crimson = force_crimson == 1 or (force_crimson == -1 and _from_start and not autopilot and randf() < CRIMSON_CHANCE)
	if crimson:
		enemies.level += CRIMSON_LEVELS
	enemies.hull_max = Enemies.HULL_MAX + Gear.hull_bonus(gear) + Progression.hull_bonus(profile)
	enemies.hull = enemies.hull_max
	OutfitLook.apply(operator.rig, Gear.outfit(str(gear.get("outfit", ""))))
	_hud()
	_spawn_boss()
	_intro()
	if master:
		controls.toast("MASTER · foes %d levels up · recommended power %d" % [MASTER_LEVELS, rec_power(dungeon_id, true)])
	if crimson:
		_crimson_world()
		if _leave:
			_leave.visible = false
		controls.toast("CRIMSON RIFT · the way out has sealed behind you — its lord must fall")
	_call_shades()

static func dungeon(id: String) -> Dictionary:
	if DUNGEONS.has(id):
		return DUNGEONS[id]
	if MORE.has(id):
		return MORE[id]
	return LostSectors.dungeon(id)

func _d() -> Dictionary:
	return dungeon(dungeon_id)

## the boss mechanic's words: this boss's own, else the first dungeon's
func _tx(key: String, fallback: String) -> String:
	return String((_st().get("text", {}) as Dictionary).get(key, fallback))

func _stages() -> Array:
	return _d().stages

func _st() -> Dictionary:
	return _stages()[stage]

func _dname() -> String:
	return String(_d().name)

func _gauge_name() -> String:
	return String(_st().get("gauge", _d().gauge))

func _intro() -> void:
	if _st().has("intro"):
		controls.toast("%s · %s — %s" % [_dname(), _st().name, String(_st().intro)])
		return
	match String(_st().kind):
		"gates":
			controls.toast("%s · %s — seal the three flood gates before the sand buries the causeway" % [_dname(), _st().name])
		"groups":
			controls.toast("%s · %s — clear the defenders down the stacks and secure the memory relay" % [_dname(), _st().name])
		"nodes":
			controls.toast("%s · %s — synchronise the three nodes in the lit order; vent the flood at the centre" % [_dname(), _st().name])
		"shaft":
			controls.toast("%s · %s — ride the lifts down, break both anchor locks, reach the core floor" % [_dname(), _st().name])
		"vents":
			controls.toast("%s · %s — wake the thermal vents in order; stand in their heat or freeze" % [_dname(), _st().name])
		"sequence":
			controls.toast("%s · %s — watch the memory light the switches, then step on them in the same order" % [_dname(), _st().name])
		"procession":
			controls.toast("%s · %s — follow the echo across the stones, one beat behind; the wrong stones sink" % [_dname(), _st().name])
		"boss":
			controls.toast("%s · %s" % [_dname(), String(_st().title)])

func _build() -> void:
	if set_d.has("root"):
		(set_d.root as Node).queue_free()
	for n in world.get_children():
		if n is WorldEnvironment:
			n.queue_free()
	if String(_st().kind) == "traverse":
		set_d = Sets.traverse(world, int(_st().get("seed", 1)), String(_st().get("look", "sand")))
	else:
		set_d = Sets.build(String(_st().set), world)
	# a course is stood on by its boxes' tops: feet at a height find the top under them (so an enemy, who walks on the
	# ground only, stands on its landing, and no one is lifted onto a top overhead)
	if operator:
		operator.ground_below = (set_d.ground_below as Callable) if set_d.has("ground_below") else Callable()
	if _d().has("theme"):
		Sets.retheme(set_d, String(_d().theme))
	Sets.environment(world, set_d.env)
	if crimson:
		_crimson_world()
	obstacles.assign(set_d.boxes)
	gates.clear()
	for g in set_d.get("gates", []):
		var ring: MeshInstance3D = (g.gate as Node3D).get_node("Ring")
		gates.append({ "gate": g.gate, "ring": ring, "console": g.console, "sealed": false, "t": 0.0 })
	groups.clear()
	var sh: Array = set_d.get("shutters", [])
	for i in set_d.get("groups", []).size():
		groups.append({ "at": set_d.groups[i], "spawned": [], "woke": false, "done": false, "shutter": sh[i] if i < sh.size() else {}, "box": -1 })
	relay_t = 0.0
	_relay_on = false
	nodes.clear()
	for nd in set_d.get("nodes", []):
		var d: Dictionary = (nd as Dictionary).duplicate()
		d.synced = false
		d.t = 0.0
		d.false_t = 0.0
		nodes.append(d)
	order = [0, 1, 2]
	order.shuffle()
	vent_t = 0.0
	vent_cool = 0.0
	_light_nodes()
	lifts = set_d.get("lifts", [])
	for l in lifts:
		l.y = l.top
		l.dir = -1.0
		l.wait = 2.5
	anchors.clear()
	for a in set_d.get("anchors", []):
		var d: Dictionary = (a as Dictionary).duplicate()
		d.broken = false
		d.t = 0.0
		d.guard = false
		anchors.append(d)
	_safe = set_d.spawn
	_rock = {}
	_rock_t = 6.0
	vents.clear()
	for v in set_d.get("vents", []):
		var d: Dictionary = (v as Dictionary).duplicate()
		d.lit = false
		d.t = 0.0
		vents.append(d)
	seq = []
	if set_d.has("switches"):
		var pool := [0, 1, 2, 3]
		pool.shuffle()
		seq = pool
	seq_i = 0
	_on_switch = -1
	_show_t = 1.0
	rows = set_d.get("rows", [])
	for r in rows:
		for stn in r.stones:
			stn.sunk = false
			stn.t = -1.0
	_echo_t = 0.0
	caches = set_d.get("caches", [])
	secrets_total += caches.filter(func(c): return c.kind == "loot").size()
	falls = 0
	loot_found = 0
	checkpoint = set_d.spawn
	squads = []
	guardian = null
	if String(_st().kind) == "traverse":
		var ls: Array = set_d.landings
		for i in range(1, ls.size()):
			squads.append({ "li": i, "woke": false, "spawned": [], "gate": i == ls.size() - 1 })
	boss_t = 0.0
	_mech = {}
	pressure = 0.0
	_wave_t = 4.0

func _ground_at(x: float, z: float) -> float:
	if set_d.has("ground"):
		return (set_d.ground as Callable).call(x, z)
	for r: Rect2 in set_d.floors:
		if r.has_point(Vector2(x, z)):
			return float(set_d.floor)
	return float(set_d.sea)

# --------------------------------------------------------------------------------------------- the stage
func sealed_count() -> int:
	var n := 0
	for g in gates:
		if g.sealed:
			n += 1
	return n

func _step_stage(dt: float) -> void:
	if cleared or failed:
		return
	if String(_st().kind) == "groups":
		_step_groups(dt)
		return
	match String(_st().kind):
		"nodes":
			_step_nodes(dt)
			return
		"shaft":
			_step_shaft(dt)
			return
		"vents":
			_step_vents(dt)
			return
		"sequence":
			_step_sequence(dt)
			return
		"procession":
			_step_procession(dt)
			return
		"traverse":
			_step_traverse(dt)
			return
		"boss":
			_step_boss(dt)
			return
	var open := sealed_count() == gates.size()
	if not open:
		# the sand rises slower with each gate shut
		pressure = minf(100.0, pressure + dt * 100.0 / PRESSURE_T * (1.0 - 0.25 * sealed_count()))
		if pressure >= 100.0:
			_fail()
			return
	var at_console := ""
	for g in gates:
		if g.sealed:
			continue
		var d := Vector2(operator.position.x - g.console.x, operator.position.z - g.console.z).length()
		if d <= SEAL_R and enemies.down <= 0.0:
			g.t += dt
			at_console = "SEALING FLOOD GATE · %d %%" % int(100.0 * g.t / SEAL_T)
			if g.t >= SEAL_T:
				_seal(g)
		else:
			g.t = maxf(0.0, g.t - dt * 0.5)
	_seal_label.text = at_console
	if open:
		var end: Vector3 = set_d.end
		if Vector2(operator.position.x - end.x, operator.position.z - end.z).length() < 4.0:
			_clear()
	# raiders up the causeway, more as the pressure rises
	_wave_t -= dt
	if _wave_t <= 0.0:
		_wave_t = WAVE_T * (1.0 - pressure / 250.0)
		var n := 2 if pressure < 50.0 else 3
		for i in n:
			if _hostiles() >= MAX_HOSTILE:
				break
			var at := Vector3(_rng.randf_range(-3.0, 3.0), 0.0, -56.0 + _rng.randf_range(-2.0, 2.0))
			_spawn("raider" if _rng.randf() < 0.6 else "scout", at, [], 0)

## Archive Corridors: each defender line wakes as you come within 12 m (an ambush drops the shutter behind you until it
## is cleared); with all four down, hold the memory relay for RELAY_T while the last wave comes. The sand keeps rising.
func _step_groups(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / (PRESSURE_T * 1.6))
	if pressure >= 100.0:
		_fail()
		return
	for i in groups.size():
		var g: Dictionary = groups[i]
		if g.done:
			continue
		if not g.woke:
			if operator.position.z < (g.at as Vector3).z + 12.0:
				_wake(i)
			continue
		var alive := 0
		for e in g.spawned:
			if e.target.alive() and not e.has_meta("gone"):
				alive += 1
		if alive == 0:
			g.done = true
			_lift_shutter(g)
			var left := groups.size() - groups_done()
			controls.toast(("Defenders cleared · %d lines to go" % left) if left > 0 else "The stacks are clear · secure the memory relay")
			_refresh()
	if groups_done() < groups.size():
		return
	var relay: Vector3 = set_d.relay
	var near := Vector2(operator.position.x - relay.x, operator.position.z - relay.z).length() < 3.2
	if near and not _relay_on:
		_relay_on = true
		for t in ["elite", "raider", "raider"]:
			_spawn(t, relay + Vector3(_rng.randf_range(-4.0, 4.0), 0, 14.0 + _rng.randf_range(0.0, 6.0)), [], 0)
	if near and enemies.down <= 0.0:
		relay_t += dt
	else:
		relay_t = maxf(0.0, relay_t - dt * 0.5)
	_seal_label.text = ("SECURING THE RELAY · %d %%" % int(100.0 * relay_t / RELAY_T)) if relay_t > 0.0 else ""
	if relay_t >= RELAY_T:
		(set_d.root.get_node("RelayCore") as MeshInstance3D).material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 4.0)
		_clear()

## a dungeon's enemies stay down when beaten (no standing back up) and hunt you when they lose sight
func _spawn(type: String, at: Vector3, beat: Array = [], team := 0):
	var e = enemies.spawn(type, at, beat, team)
	e.stays_down = true
	return e

## Data Flood Chambers: the nodes must be synchronised in the order the lit one shows (standing at it SYNC_T while a
## suppressor pair comes, an adaptive elite after the second); standing at another one surges the flood (the false
## sequence). The flood rises the whole time and lifts the water; the vent in the middle drains it, then cools.
func _step_nodes(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / FLOOD_T)
	var flood: MeshInstance3D = set_d.flood
	flood.position.y = lerpf(-0.9, -0.12, pressure / 100.0)
	if pressure >= 100.0:
		_fail()
		return
	if operator.position.y < -0.4 and not autopilot:
		enemies.hull = maxf(0.0, enemies.hull - FLOOD_DPS * dt)     # the data burns
	var next := next_node()
	var line := ""
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		if nd.synced:
			continue
		var at: Vector3 = nd.at
		var on: bool = Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 3.2 and enemies.down <= 0.0
		if i == next:
			if on:
				if nd.t <= 0.0:
					for t in ["marksman", "marksman"] + (["elite"] if nodes_synced() == 1 else []):
						# they come up the spokes and the ring toward the node
						var a := _rng.randf() * TAU
						_spawn(String(t), Vector3(sin(a), 0, cos(a)) * 23.0)
				nd.t += dt
				line = "SYNCHRONISING NODE · %d %%" % int(100.0 * nd.t / SYNC_T)
				if nd.t >= SYNC_T:
					_sync(i)
			else:
				nd.t = maxf(0.0, nd.t - dt * 0.3)
		elif on:
			nd.false_t += dt
			line = "WRONG NODE"
			if nd.false_t >= FALSE_T:
				nd.false_t = 0.0
				pressure = minf(100.0, pressure + 15.0)
				controls.toast("FALSE SEQUENCE · the flood surges")
		else:
			nd.false_t = 0.0
	# the vent
	vent_cool = maxf(0.0, vent_cool - dt)
	var vent: Vector3 = set_d.vent
	var at_vent := Vector2(operator.position.x - vent.x, operator.position.z - vent.z).length() < 3.0
	if at_vent and vent_cool <= 0.0:
		vent_t += dt
		line = "OPENING THE VENT · %d %%" % int(100.0 * vent_t / VENT_T)
		if vent_t >= VENT_T:
			vent_t = 0.0
			vent_cool = VENT_COOL
			pressure = maxf(0.0, pressure - VENT_RELIEF)
			controls.toast("Pressure vented · the flood drops")
	else:
		vent_t = 0.0
	var vr: MeshInstance3D = set_d.root.get_node("VentRing")
	vr.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 2.6) if vent_cool <= 0.0 else Kit.glyph(Color(0.3, 0.32, 0.4), 0.6)
	_seal_label.text = line
	if nodes_synced() == nodes.size():
		_clear()

func next_node() -> int:
	if nodes.size() != order.size():
		return -1
	for i in order:
		if not nodes[i].synced:
			return int(i)
	return -1

func nodes_synced() -> int:
	var n := 0
	for nd in nodes:
		if nd.synced:
			n += 1
	return n

func _sync(i: int) -> void:
	nodes[i].synced = true
	pressure = maxf(0.0, pressure - 10.0)
	var left := nodes.size() - nodes_synced()
	controls.toast(("Node synchronised · %d to go" % left) if left > 0 else "All three nodes in sync")
	_light_nodes()
	_refresh()

## synced nodes burn cyan, the next one in the sequence pulses white-gold, the rest are dim amber
func _light_nodes() -> void:
	var next := next_node()
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		var col := Color(1.0, 0.55, 0.2)
		var p := 1.2
		if nd.synced:
			col = Color(0.35, 0.85, 1.0)
			p = 3.4
		elif i == next:
			col = Color(1.0, 0.9, 0.65)
			p = 4.0
		var m := Kit.glyph(col, p)
		(nd.core as MeshInstance3D).material_override = m
		for r in nd.rings:
			(r as MeshInstance3D).material_override = m
		(nd.light as OmniLight3D).light_color = col

# --------------------------------------------------------------------------------------------- Core Shaft Descent
const LIFT_SPEED := 1.8      # m/s
const LIFT_WAIT := 2.5
const ANCHOR_T := 4.0
const SHAFT_T := 240.0       # seconds for SHAFT COLLAPSE from 0 to 100 %
const ROCK_EVERY := 7.0
const ROCK_WARN := 1.6

## lifts shuttle between their walkways (the last waits at the top until both anchors are broken); an anchor breaks
## after ANCHOR_T at it, a brute guard comes when you near it; stones fall at marked spots near you; a fall into the
## shaft puts you back where you last stood. Both anchors down and the core floor reached clears it.
func _step_shaft(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / SHAFT_T)
	if pressure >= 100.0:
		_fail()
		return
	var all_broken := anchors_broken() == anchors.size()
	for l in lifts:
		var locked: bool = l.locked and not all_broken
		if l.wait > 0.0:
			l.wait -= dt
		elif not locked:
			l.y = clampf(float(l.y) + float(l.dir) * LIFT_SPEED * dt, float(l.bot), float(l.top))
			if l.y <= l.bot or l.y >= l.top:
				l.dir = -float(l.dir)
				l.wait = LIFT_WAIT
		(l.node as Node3D).position.y = l.y
		var edge: MeshInstance3D = (l.node as Node3D).get_node("Edge")
		edge.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 3.0) if l.wait > 0.0 and not locked else Kit.glyph(Color(1.0, 0.4, 0.25) if locked else Color(0.3, 0.4, 0.5), 1.2)
	# where the operator stands: remember it; a fall of more than 6 m puts them back there
	# (a lift's rider counts as standing: it is carried down, not falling)
	if operator.grounded:
		_safe = operator.position
	if operator.position.y < _safe.y - 6.0:
		operator.position = _safe
		operator.velocity = Vector3.ZERO
		if not autopilot:
			enemies.burn(enemies.hull_max * 0.15)
		controls.toast("You fell · back on the ledge")
	# anchors
	var line := ""
	for a in anchors:
		if a.broken:
			continue
		var at: Vector3 = a.at
		var near := Vector2(operator.position.x - at.x, operator.position.z - at.z).length()
		var level := absf(operator.position.y - at.y) < 1.6
		if level and near < 12.0 and not a.guard:
			a.guard = true
			_spawn("brute", at + Vector3(0, 0, 3.0 if at.z <= 0.0 else -3.0))
			_spawn("scout", at + Vector3(0, 0, -5.0))
		if level and near < 2.8 and enemies.down <= 0.0:
			a.t += dt
			line = "BREAKING THE ANCHOR · %d %%" % int(100.0 * a.t / ANCHOR_T)
			if a.t >= ANCHOR_T:
				a.broken = true
				(a.core as MeshInstance3D).material_override = Kit.glyph(Color(0.2, 0.2, 0.22), 0.4)
				(a.light as OmniLight3D).light_energy = 0.0
				pressure = minf(100.0, pressure + 8.0)    # the shaft shudders
				var left := anchors.size() - anchors_broken()
				controls.toast(("Anchor broken · %d to go" % left) if left > 0 else "Both anchors broken · the last lift wakes")
				_refresh()
		else:
			a.t = maxf(0.0, a.t - dt * 0.5)
	_seal_label.text = line
	# falling stones round the operator
	_rock_t -= dt
	if _rock.is_empty() and _rock_t <= 0.0 and operator.grounded:
		_rock_t = ROCK_EVERY * (1.0 - pressure / 200.0)
		var at := operator.position + Vector3(_rng.randf_range(-1.5, 1.5), 0.02, _rng.randf_range(-1.5, 1.5))
		_rock = { "at": at, "t": ROCK_WARN, "mark": _ring_mark(at, 2.0, Color(1.0, 0.45, 0.2)) }
	if not _rock.is_empty():
		_rock.t -= dt
		if _rock.t <= 0.0:
			var at: Vector3 = _rock.at
			(_rock.mark as Node).queue_free()
			Kit.rubble(set_d.root, at, 1.2, 4, Kit.stone(Color(0.74, 0.6, 0.45), 3.0), _rng, 0.8)
			if Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 2.0 and absf(operator.position.y - at.y) < 2.0 and not autopilot:
				enemies.burn(enemies.hull_max * 0.2)
			_rock = {}
	# a tracker swarm every so often, on the walkway you are on
	_wave_t -= dt
	if _wave_t <= 0.0:
		_wave_t = 20.0
		for k in 3:
			if _hostiles() < MAX_HOSTILE:
				_spawn("scout", _safe + Vector3(_rng.randf_range(-2.0, 2.0), 0, 0) + (Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * 6.0))
	# the last lift carries you down to the core floor: arriving there clears the descent
	var last: Dictionary = lifts[lifts.size() - 1]
	if all_broken and (last.rect as Rect2).has_point(Vector2(operator.position.x, operator.position.z)) and operator.position.y < float(set_d.bottom) + 0.6:
		_clear()

func anchors_broken() -> int:
	var n := 0
	for a in anchors:
		if a.broken:
			n += 1
	return n

## a warning ring on the ground at `at`
func _ring_mark(at: Vector3, r: float, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - 0.12
	t.outer_radius = r
	t.rings = 48
	t.ring_segments = 4
	m.mesh = t
	m.material_override = Kit.glyph(col, 3.0)
	m.position = at + Vector3(0, 0.05, 0)
	set_d.root.add_child(m)
	return m

# --------------------------------------------------------------------------------------------- The Last Heatline
const HEAT_T := 3.0          # seconds at the next vent to wake it
const COLD_T := 120.0        # seconds of cold from 0 to 100 % exposure
const WARM := 9.0            # % a second a lit vent takes off within WARM_R
const WARM_R := 3.8

func _step_vents(dt: float) -> void:
	var warm := false
	for v in vents:
		if v.lit and Vector2(operator.position.x - v.at.x, operator.position.z - v.at.z).length() < WARM_R:
			warm = true
	pressure = clampf(pressure + dt * (-WARM if warm else 100.0 / COLD_T), 0.0, 100.0)
	if pressure >= 100.0:
		_fail()
		return
	var next := -1
	for i in vents.size():
		if not vents[i].lit:
			next = i
			break
	var line := ""
	if next >= 0:
		var v: Dictionary = vents[next]
		var d := Vector2(operator.position.x - v.at.x, operator.position.z - v.at.z).length()
		(v.glow as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.6, 0.3) if fmod(boss_t, 1.0) < 0.5 else Color(0.35, 0.3, 0.3), 1.6)
		if d < 2.2 and enemies.down <= 0.0:
			v.t += dt
			line = "WAKING THE VENT · %d %%" % int(100.0 * v.t / HEAT_T)
			if v.t >= HEAT_T:
				v.lit = true
				(v.glow as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.45, 0.15), 3.2)
				(v.light as OmniLight3D).light_energy = 3.0
				var left := vents.size() - vents_lit()
				controls.toast(("Vent burning · %d to go" % left) if left > 0 else "The heatline is alive · the gate thaws")
				_refresh()
		else:
			v.t = maxf(0.0, v.t - dt)
	boss_t += dt
	_seal_label.text = line
	_wave_t -= dt
	if _wave_t <= 0.0:
		_wave_t = 18.0
		for t in ["scout", "raider"]:
			if _hostiles() < MAX_HOSTILE:
				_spawn(t, Vector3(_rng.randf_range(-3.0, 3.0), 0, operator.position.z - 22.0))
	if next < 0:
		var end: Vector3 = set_d.end
		if operator.position.z < end.z + 3.0:
			_clear()

func vents_lit() -> int:
	var n := 0
	for v in vents:
		if v.lit:
			n += 1
	return n

# --------------------------------------------------------------------------------------------- What the Temple Remembers
const SHOW_EVERY := 12.0
const DRIFT_T := 240.0

## the memory lights the switches in its order every SHOW_EVERY s; step onto them in that order (a wrong one slips the
## memory: drift +15 and you start again)
func _step_sequence(dt: float) -> void:
	pressure = minf(100.0, pressure + dt * 100.0 / DRIFT_T)
	if pressure >= 100.0:
		_fail()
		return
	var sw: Array = set_d.switches
	_show_t -= dt
	var showing := -1
	if _show_t <= 0.0:
		var into := -_show_t
		var step := int(into / 1.0)
		if step < seq.size():
			showing = int(seq[step])
		if into > SHOW_EVERY:
			_show_t = 0.0
	for i in sw.size():
		var lit := i == showing or (seq_i > 0 and seq.slice(0, seq_i).has(i))
		(sw[i].top as MeshInstance3D).material_override = Kit.glyph(Color(0.5, 1.0, 0.85), 3.2) if lit else Kit.stone(Color(0.3, 0.36, 0.33), 1.0, 0.7)
	# stepping onto a switch (edge-triggered)
	var on := -1
	for i in sw.size():
		var at: Vector3 = sw[i].at
		if Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 1.5:
			on = i
	if on >= 0 and on != _on_switch:
		if on == int(seq[seq_i]):
			seq_i += 1
			if seq_i >= seq.size():
				controls.toast("The temple remembers · the way opens")
				_clear()
				return
			controls.toast("Remembered · %d of %d" % [seq_i, seq.size()])
		else:
			seq_i = 0
			pressure = minf(100.0, pressure + 15.0)
			controls.toast("The memory slips · start again")
		_refresh()
	_on_switch = on
	_wave_t -= dt
	if _wave_t <= 0.0:
		_wave_t = 25.0
		if _hostiles() < 3:
			_spawn("scout", Vector3(_rng.randf_range(-12.0, 12.0), 0, -14.0))

# --------------------------------------------------------------------------------------------- Drowned Procession
const BEAT := 1.4
const SINK_T := 0.6
const RISE_T := 6.0

## the echo walks the safe stones one row a beat, near landing to far, then waits and walks again; a wrong stone sinks
## under you after SINK_T (and comes back up after RISE_T); the water drifts you. The far landing clears it.
func _step_procession(dt: float) -> void:
	var wet: bool = operator.position.y < -0.6
	pressure = minf(100.0, pressure + dt * (100.0 / 200.0 + (6.0 if wet else 0.0)))
	if pressure >= 100.0:
		_fail()
		return
	if wet and not autopilot:
		enemies.burn(dt * enemies.hull_max * 0.02)
	_echo_t += dt
	var path: Array = [Vector3(0, 0, 1.0)]
	for r in rows:
		path.append((r.stones[int(r.safe)].at as Vector3))
	path.append(set_d.end)
	var cycle := (path.size() + 2) * BEAT
	var tt := fmod(_echo_t, cycle) / BEAT
	var i0 := mini(int(tt), path.size() - 1)
	var i1 := mini(i0 + 1, path.size() - 1)
	var f := clampf(tt - i0, 0.0, 1.0)
	var hop := sin(f * PI) * 0.6
	var echo: Node3D = set_d.echo
	echo.position = (path[i0] as Vector3).lerp(path[i1], smoothstep(0.2, 0.8, f)) + Vector3(0, 0.9 + hop, 0)
	for r in rows:
		for c in r.stones.size():
			var stn: Dictionary = r.stones[c]
			var at: Vector3 = stn.at
			var on_it := absf(operator.position.x - at.x) < 1.45 and absf(operator.position.z - at.z) < 1.45 and operator.position.y > -0.3
			if c != int(r.safe) and on_it and not stn.sunk and stn.t < 0.0:
				stn.t = 0.0
			if stn.t >= 0.0:
				stn.t += dt
				if not stn.sunk and stn.t >= SINK_T:
					stn.sunk = true
					create_tween().tween_property(stn.node, "position:y", -2.2, 0.4)
				if stn.sunk and stn.t >= SINK_T + RISE_T:
					stn.sunk = false
					stn.t = -1.0
					create_tween().tween_property(stn.node, "position:y", -0.8, 0.8)
	if operator.position.z < (set_d.end as Vector3).z + 1.0 and operator.grounded and operator.position.y > -0.3:
		_clear()

# --------------------------------------------------------------------------------------------- the bosses
const BOSS_FAIL_T := 300.0   # seconds of the stage gauge from 0 to 100 % in a boss fight
const SAND_EVERY := 9.0
const VENT_EVERY := 12.0
const VENT_BLOW := 8.0
const BEAT_T := 4.0
const SYNC_W := 1.3

# --------------------------------------------------------------------------------------------- the traversal course
## Cross the course to the far gate. Standing on a checkpoint landing makes it the one you come back to; dropping below
## the course (`kill_y`) puts you back there, a little hurt. A loot cache at the end of a hidden side path opens after
## CACHE_T stood at it: Nex and a roll on the elite table (the second one found, the boss table). A dead end says so.
func _step_traverse(dt: float) -> void:
	var p: Vector3 = operator.position
	var on_landing := -1
	if operator.grounded:
		for li in (set_d.landings as Array).size():
			var l: Dictionary = set_d.landings[li]
			var r: Rect2 = l.rect
			if r.has_point(Vector2(p.x, p.z)) and absf(p.y - float(l.y)) < 0.6:
				on_landing = li
				var c := Vector3(r.get_center().x, float(l.y), r.get_center().y)
				if c.distance_to(checkpoint) > 1.0:
					checkpoint = c
					if c.distance_to(set_d.spawn) > 6.0:
						controls.toast("Checkpoint")
	_step_squads(on_landing)
	if p.y < float(set_d.kill_y):
		falls += 1
		operator.position = checkpoint
		operator.velocity = Vector3.ZERO
		if not autopilot:
			enemies.hull = maxf(1.0, enemies.hull - enemies.hull_max * FALL_HURT)
		controls.toast("You fell · back at the last checkpoint")
		return
	for c in caches:
		var at: Vector3 = c.at
		var near := Vector2(p.x - at.x, p.z - at.z).length() < 1.8 and absf(p.y - at.y) < 1.2
		if c.kind == "dead_end":
			if near and not c.get("seen", false):
				c.seen = true
				controls.toast("Dead end · nothing down here but the drop")
			continue
		if c.taken:
			continue
		c.t = (float(c.t) + dt) if near else 0.0
		_seal_label.text = ("OPENING CACHE · %d %%" % int(100.0 * c.t / CACHE_T)) if near else ""
		if c.t >= CACHE_T:
			_open_cache(c)
	var end: Vector3 = set_d.end
	if Vector2(p.x - end.x, p.z - end.z).length() < 3.5 and absf(p.y - end.y) < 1.0:
		if gate_held():
			if not _mech.get("gate_told", false):
				_mech.gate_told = true
				controls.toast("The gate's guard still stands")
			return
		_clear()

## standing on landing `li` wakes the squad on the next one; every squad is kept on its landing (a body knocked off it
## goes down into the dark); a woken squad all down → its landing is quiet
func _step_squads(li: int) -> void:
	if not course_foes:
		return
	var ls: Array = set_d.landings
	if li >= 0:
		for sq in squads:
			if not sq.woke and int(sq.li) <= li + 1:
				_wake_squad(sq)
	for sq in squads:
		if not sq.woke:
			continue
		var l: Dictionary = ls[sq.li]
		var r: Rect2 = (l.rect as Rect2).grow(-0.6)
		for e in sq.spawned:
			if not e.target.alive():
				continue
			var m: Node3D = e.mover
			if m.position.y < float(set_d.kill_y) or m.position.y < float(l.y) - 3.0:
				e.target.take(99999)
				continue
			m.position.x = clampf(m.position.x, r.position.x, r.end.x)
			m.position.z = clampf(m.position.z, r.position.y, r.end.y)
	if guardian:
		_refresh()      # its bar
		if not guardian.target.alive() and not guardian.has_meta("bind_offered"):
			guardian.set_meta("bind_offered", true)
			_offer_bind(String(guardian.get_meta("guardian")), "brute")

func _wake_squad(sq: Dictionary) -> void:
	sq.woke = true
	var l: Dictionary = set_d.landings[sq.li]
	var r: Rect2 = l.rect
	var c := Vector3(r.get_center().x, float(l.y), r.get_center().y)
	var types: Array = GATE_GUARD if sq.gate else SQUAD.slice(0, 2 + (int(sq.li) % 2))
	for k in types.size():
		var a := TAU * k / types.size() + _rng.randf_range(-0.3, 0.3)
		var at := c + Vector3(cos(a), 0, sin(a)) * minf(r.size.x, r.size.y) * 0.28
		var e = _spawn(String(types[k]), at, [at, c], 0)
		sq.spawned.append(e)
		if sq.gate and k == 0:
			# the guardian leads the gate's guard: four times the hull, a name and its own bar
			e.target.max_hp *= GUARDIAN_HULL
			e.target.hp = e.target.max_hp
			e.set_meta("guardian", String(GUARDIANS.get(dungeon_id, "The Guardian")))
			guardian = e
	if sq.gate:
		controls.toast("GUARDIAN · %s holds the gate" % String(GUARDIANS.get(dungeon_id, "The Guardian")))

## the gate's guard still has someone standing
func gate_held() -> bool:
	if not course_foes:
		return false
	for sq in squads:
		if sq.gate:
			if not sq.woke:
				return true
			for e in sq.spawned:
				if e.target.alive():
					return true
	return false

func _open_cache(c: Dictionary) -> void:
	c.taken = true
	loot_found += 1
	secrets_found += 1
	_seal_label.text = ""
	if c.node:
		var seam = (c.node as Node3D).get_node_or_null("Seam")
		if seam:
			seam.visible = false
	var gear := Gear.load_save()
	var p := Gear.profile_load()
	var res := Progression.grant(p, "cache", 150, 150, "%s · hidden cache" % _dname())
	var it := Gear.roll_drop(gear, "boss" if loot_found >= 2 else "elite", randf(), Gear.operator_power(gear, int(p.get("level", 1))), randi())
	Gear.profile_save(p)
	if not it.is_empty():
		Gear.save(gear)
		controls.toast("CACHE · %s" % Gear.drop_text(it))
	else:
		controls.toast("CACHE · Nex")
	for line in res.get("lines", []):
		controls.toast(String(line))
	_refresh()

func _spawn_boss() -> void:
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if String(_st().kind) != "boss" or operator == null:
		return
	boss = BossView.new()
	world.add_child(boss)
	boss.setup(String(_st().boss), set_d.boss_at, operator, gunplay, enemies, _ground_at)
	boss.toast = func(t: String) -> void: controls.toast(t)
	boss.killed.connect(_on_boss_killed)
	var mech := String(_st().get("mech", ""))
	_known = KNOW.has(mech) and (Gear.profile_load().get("dungeon_codex", {}) as Dictionary).has(mech)
	if _known and controls:
		controls.toast("KNOWN · %s" % String(KNOW[mech]))

## the boss's mechanic goes in the codex (the first time: LEARNED, and how to beat it)
func _learn() -> void:
	var mech := String(_st().get("mech", ""))
	if not KNOW.has(mech):
		return
	var p := Gear.profile_load()
	var cx: Dictionary = p.get("dungeon_codex", {})
	if cx.has(mech):
		return
	cx[mech] = true
	p["dungeon_codex"] = cx
	Gear.profile_save(p)
	controls.toast("LEARNED · %s" % String(KNOW[mech]))

func _step_boss(dt: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	boss.step(dt)
	var r = boss.rules
	if r.dead:
		return
	boss_t += dt
	var frac: float = r.hull / r.hull_max
	var rate := 100.0 / BOSS_FAIL_T
	var line := ""
	match String(_st().mech):
		"archive":
			# I Index · II Redaction: sand walls fall on two marked quarters · III Revision: it adapts once ·
			# IV Final Record: the index is warded until two anchors break, and the entombment quickens
			if frac < 0.75:
				var t := float(_mech.get("sand_t", 3.0)) - dt
				if not _mech.has("lanes") and t <= 0.0:
					var qs := [0, 1, 2, 3]
					qs.shuffle()
					_mech.lanes = [qs[0], qs[1]]
					_mech.warn = 2.5
					_mech.marks = []
					for q in _mech.lanes:
						var a := TAU * (int(q) + 0.5) / 4.0
						_mech.marks.append(_ring_mark(Vector3(sin(a), 0, cos(a)) * 11.0, 6.0, Color(1.0, 0.7, 0.3)))
					controls.toast(_tx("walls", "REDACTION · sand walls coming — get out of the lit quarters"))
				if _mech.has("lanes"):
					_mech.warn = float(_mech.warn) - dt
					if _mech.warn <= 0.0:
						var mine := _quarter(operator.position)
						if (_mech.lanes as Array).has(mine) and not autopilot:
							enemies.burn(enemies.hull_max * 0.25)
						for m in _mech.marks:
							(m as Node).queue_free()
						_mech.erase("lanes")
						t = SAND_EVERY
				_mech.sand_t = t
			if frac < 0.45 and not _mech.get("revised", false):
				_mech.revised = true
				r.gimmick = "adaptive"
				controls.toast(_tx("adapt", "REVISION · the Warden calibrates to you — change how you hit it"))
			if frac < 0.15:
				rate *= 3.0
				if not _mech.has("final"):
					_mech.final = true
					_mech.broken = []
					r.warded = true
					controls.toast(_tx("seal", "FINAL RECORD · the index is sealed — break two anchors to expose it"))
				if r.warded:
					for i in [0, 2]:
						if (_mech.broken as Array).has(i):
							continue
						var at: Vector3 = anchors[i].at
						if Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 3.0:
							_mech["t%d" % i] = float(_mech.get("t%d" % i, 0.0)) + dt
							line = "BREAKING THE ANCHOR · %d %%" % int(100.0 * float(_mech["t%d" % i]) / 3.0)
							if float(_mech["t%d" % i]) >= 3.0:
								(_mech.broken as Array).append(i)
								(anchors[i].core as MeshInstance3D).material_override = Kit.glyph(Color(0.2, 0.2, 0.22), 0.4)
								if (_mech.broken as Array).size() >= 2:
									r.warded = false
									controls.toast(_tx("open", "The index is exposed · finish it"))
					if r.warded:
						for i in [0, 2]:
							if not (_mech.broken as Array).has(i):
								(anchors[i].core as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.4, 0.2), 3.0 if fmod(boss_t, 0.6) < 0.3 else 1.2)
		"rime":
			# a cold vent wakes every VENT_EVERY s; stand at it to choke it, or it blows and the cold bites
			rate = 100.0 / 150.0
			if not _mech.has("vent"):
				_mech.vent_t = float(_mech.get("vent_t", 6.0)) - dt
				if _mech.vent_t <= 0.0:
					var i := _rng.randi_range(0, anchors.size() - 1)
					_mech.vent = i
					_mech.blow = VENT_BLOW
					_mech.hold = 0.0
					(anchors[i].core as MeshInstance3D).material_override = Kit.glyph(Color(0.8, 0.95, 1.0), 4.0)
					controls.toast(_tx("wake", "A cold vent wakes · choke it before it blows"))
			else:
				var i := int(_mech.vent)
				var at: Vector3 = anchors[i].at
				_mech.blow = float(_mech.blow) - dt
				if Vector2(operator.position.x - at.x, operator.position.z - at.z).length() < 3.0 and enemies.down <= 0.0:
					_mech.hold = float(_mech.hold) + dt
					line = "CHOKING THE VENT · %d %%" % int(100.0 * float(_mech.hold) / 2.5)
				if float(_mech.hold) >= 2.5:
					pressure = maxf(0.0, pressure - 12.0)
					controls.toast(_tx("choked", "Vent choked"))
					_vent_off(i)
				elif float(_mech.blow) <= 0.0:
					pressure = minf(100.0, pressure + 20.0)
					if not autopilot:
						enemies.burn(enemies.hull_max * 0.1)
					controls.toast(_tx("blow", "The vent blows · the cold bites"))
					_vent_off(i)
		"antiphon":
			# a beat every BEAT_T s; for SYNC_W after it the Antiphon is in step with its echo and can be hurt
			rate = 100.0 / 200.0
			var into := fmod(boss_t, BEAT_T)
			var open := into < SYNC_W
			r.warded = not open
			# the centre ring flares on the beat
			var ring_on := open
			if ring_on != bool(_mech.get("ring", false)):
				_mech.ring = ring_on
				for a in anchors:
					(a.core as MeshInstance3D).material_override = Kit.glyph(Color(0.6, 1.0, 0.85) if open else Color(0.85, 0.6, 1.0), 4.0 if open else 1.2)
			line = _tx("sync", "IN SYNC · HIT IT NOW") if open else _tx("desync", "…out of step…")
			var last := float(_mech.get("hull", r.hull))
			if open and r.hull < last:
				pressure = maxf(0.0, pressure - (last - r.hull) / r.hull_max * 100.0 * 0.6)
			_mech.hull = r.hull
	pressure = minf(100.0, pressure + dt * rate)
	_seal_label.text = line
	_boss_line(r)
	if pressure >= 100.0:
		_fail()

func _vent_off(i: int) -> void:
	(anchors[i].core as MeshInstance3D).material_override = Kit.glyph(Color(0.5, 0.85, 1.0), 2.4)
	_mech.erase("vent")
	_mech.vent_t = VENT_EVERY

## which quarter of the arena a point is in (0..3, the sand walls' lanes)
func _quarter(p: Vector3) -> int:
	return int(floor(fposmod(atan2(p.x, p.z), TAU) / (TAU / 4.0))) % 4

func _boss_line(r) -> void:
	var blocks := int(round(r.hull / r.hull_max * 20.0))
	var state := "STAGGERED" if r.staggered() else ("WEAK POINT" if r.weak_point() else ("WARDED" if r.warded else "ENGAGED"))
	_objective.text = "%s\n%s %d%%  ·  %s" % [String(_st().title), "█".repeat(blocks) + "░".repeat(20 - blocks), int(r.hull / r.hull_max * 100.0), state]
	if _known:
		_objective.text += "\n" + String(KNOW[String(_st().mech)])

func _on_boss_killed(_id: String, _reward: Dictionary) -> void:
	if cleared:
		return
	var gear := Gear.load_save()
	var p := Gear.profile_load()
	var it := Gear.roll_drop(gear, "boss", 0.0, Gear.operator_power(gear, int(p.get("level", 1))), randi())
	if not it.is_empty():
		Gear.save(gear)
		controls.toast("LOOT · %s" % Gear.drop_text(it))
	if master:
		var it2 := Gear.roll_drop(gear, "boss", 0.0, Gear.operator_power(gear, int(p.get("level", 1))) + 10.0, randi())
		if not it2.is_empty():
			Gear.save(gear)
			controls.toast("MASTER LOOT · %s" % Gear.drop_text(it2))
	if crimson:
		var it3 := Gear.roll_drop(gear, "boss", 0.0, Gear.operator_power(gear, int(p.get("level", 1))) + 15.0, randi())
		if not it3.is_empty():
			Gear.save(gear)
			controls.toast("CRIMSON LOOT · %s" % Gear.drop_text(it3))
		if _leave:
			_leave.visible = true
	# a lost sector's keeper: the relic (today's first clear always, else a chance)
	if LostSectors.is_sector(dungeon_id):
		var g2 := Gear.load_save()
		var p2 := Gear.profile_load()
		var rel := LostSectors.relic_drop(g2, p2, dungeon_id, randf(), randi())
		if not rel.is_empty():
			Gear.save(g2)
			Gear.profile_save(p2)
			relics += 1
			controls.toast("RELIC · %s" % Gear.drop_text(rel))
	_learn()
	_offer_bind(String(_st().title), "elite")
	# the foundry's parts: the boss's Neural Core; the last boss's clear, Fracture Shards
	var gp := Gear.load_save()
	Foundry.add_part(gp, "neural_core", 1)
	# a veiled Fault Mod, now and then (rivens.gd)
	var Rv := load("res://scripts/gear/rivens.gd")
	if randf() < (Rv.DROP_KEEPER if LostSectors.is_sector(dungeon_id) else Rv.DROP_BOSS):
		Rv.grant(gp, randi())
		faults_found += 1
		controls.toast("VEILED FAULT MOD — unveil it with kills")
	if stage + 1 >= _stages().size():
		Foundry.add_part(gp, "fracture_shard", 1 if LostSectors.is_sector(dungeon_id) else 3)
	Gear.save(gp)
	if stage + 1 >= _stages().size():
		Entrances.cleared(dungeon_id)
	p = Gear.profile_load()
	var clears: Dictionary = p.get("dungeon_clears", {})
	clears[dungeon_id] = int(clears.get(dungeon_id, 0)) + 1
	p.dungeon_clears = clears
	Gear.profile_save(p)
	controls.toast("%s DEFEATED" % String(_st().title).to_upper())
	_clear()

func groups_done() -> int:
	var n := 0
	for g in groups:
		if g.done:
			n += 1
	return n

func _wake(i: int) -> void:
	var g: Dictionary = groups[i]
	g.woke = true
	var at: Vector3 = g.at
	var types: Array = GROUP_TYPES[i % GROUP_TYPES.size()]
	for k in types.size():
		var e = _spawn(String(types[k]), at + Vector3((k - types.size() * 0.5) * 1.8, 0, -_rng.randf_range(2.0, 7.0)), [], 0)
		g.spawned.append(e)
	if i > 0 and not (g.shutter as Dictionary).is_empty():
		_drop_shutter(g)
		controls.toast("AMBUSH · the shutter drops behind you")

## the shutter behind the line drops to the floor (a wall in the aisle) until the line is cleared
func _drop_shutter(g: Dictionary) -> void:
	var sh: Dictionary = g.shutter
	var node: Node3D = sh.node
	var z: float = sh.z + 14.0
	node.position.z = z
	var tw := create_tween()
	tw.tween_property(node, "position:y", 3.5, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	obstacles.append(AABB(Vector3(-3.3, 0, z - 0.45), Vector3(6.6, 7.0, 0.9)))
	g.box = obstacles.size() - 1

func _lift_shutter(g: Dictionary) -> void:
	if int(g.box) < 0:
		return
	obstacles[int(g.box)] = AABB(Vector3(0, -500, 0), Vector3(0.1, 0.1, 0.1))   # parked, never removed (indexes hold)
	var node: Node3D = (g.shutter as Dictionary).node
	create_tween().tween_property(node, "position:y", 17.5, 1.2)
	g.box = -1

func _seal(g: Dictionary) -> void:
	g.sealed = true
	g.ring.material_override = Kit.glyph(Color(0.35, 0.85, 1.0), 3.2)
	pressure = maxf(0.0, pressure - SEAL_RELIEF)
	var left := gates.size() - sealed_count()
	if left > 0:
		controls.toast("Flood gate sealed · %d to go" % left)
		# a brute comes for the next console
		_spawn("brute", Vector3(_rng.randf_range(-2.0, 2.0), 0.0, -52.0), [], 0)
	else:
		controls.toast("All three gates sealed · the Burial Gate is opening")
		var bg: Node3D = set_d.root.get_node("BurialGate")
		(bg.get_node("Ring") as MeshInstance3D).material_override = Kit.glyph(Color(1.0, 0.85, 0.5), 5.0)
	_refresh()

func _clear() -> void:
	cleared = true
	var st := _st()
	var p := Gear.profile_load()
	var res := Progression.grant(p, "dungeon", int(st.nex), int(st.xp), "%s · %s" % [_dname(), st.name])
	Gear.profile_save(p)
	for line in res.get("lines", []):
		controls.toast(String(line))
	controls.toast("STAGE CLEAR · %s" % st.name)
	if String(st.kind) != "boss" and not (walks() and stage + 1 < _stages().size()):
		# the encounter chest (the boss pays its own; walking through, it waits in the passage)
		var gear := Gear.load_save()
		var pp := Gear.profile_load()
		var it := Gear.roll_drop(gear, "elite", 0.0, Gear.operator_power(gear, int(pp.get("level", 1))), randi())
		if not it.is_empty():
			Gear.save(gear)
			controls.toast("ENCOUNTER CHEST · %s" % Gear.drop_text(it))
	if stage + 1 < _stages().size():
		_objective.text = "Stage clear · on to %s" % String(_stages()[stage + 1].name)
	else:
		_objective.text = "%s CLEARED" % _dname().to_upper()
		_finish_panel()
	if walks() and stage + 1 < _stages().size():
		_way_t = WAY_OPEN_T
		return
	_end_t = 5.0

## the dungeon is done: what it paid, and the way out
func _finish_panel() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-190, -70)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var t := _label(22, Color(1.0, 0.85, 0.55))
	var nex := 0
	var xp := 0
	for st in _stages():
		nex += int(st.nex)
		xp += int(st.xp)
	t.text = "%s CLEARED%s\n%d stages  ·  +%d Nex  +%d XP in all  ·  %d:%02d" % [_dname().to_upper(), ("  ·  MASTER" if master else "") + ("  ·  CRIMSON" if crimson else ""), _stages().size(), nex, xp, int(run_t) / 60, int(run_t) % 60]
	v.add_child(t)
	var tri := _label(15, Color(0.86, 0.9, 1.0))
	tri.text = _award_triumphs()
	v.add_child(tri)
	var b := Button.new()
	b.text = "LEAVE THE DUNGEON"
	b.custom_minimum_size = Vector2(340, 48)
	b.pressed.connect(func(): closed.emit())
	v.add_child(b)
	add_child(panel)

## the way on: open a beat after the clear (its ring lit at the stage's end), into the passage when you reach it; in the
## passage, its chest (stood at CACHE_T) and its far door (on into the next encounter)
func _step_walk(dt: float) -> void:
	if not walks():
		return
	if _way_t > 0.0:
		_way_t -= dt
		if _way_t <= 0.0:
			_way_t = 0.0
			var e: Vector3 = set_d.end
			_way_mark = _ring_mark(e + Vector3(0, 0.05, 0), WAY_R, Color(0.45, 0.9, 1.0))
			controls.toast("The way on is open · %s lies ahead" % String(_stages()[stage + 1].name))
			_objective.text = "Go on · through the open way"
		return
	if _way_t == 0.0 and not in_passage:
		var e: Vector3 = set_d.end
		if operator.position.distance_to(e) < WAY_R + 0.6 or Vector2(operator.position.x - e.x, operator.position.z - e.z).length() < WAY_R:
			_into_passage()
		return
	if in_passage:
		var p: Vector3 = operator.position
		if not _pchest.is_empty() and not _pchest.get("open", false):
			var ca: Vector3 = _pchest.at
			var near := Vector2(p.x - ca.x, p.z - ca.z).length() < 2.0 and absf(p.y - ca.y) < 1.2
			_pchest.t = (float(_pchest.t) + dt) if near else 0.0
			_seal_label.text = ("OPENING CHEST · %d %%" % int(100.0 * _pchest.t / CACHE_T)) if near else ""
			if _pchest.t >= CACHE_T:
				_open_passage_chest()
		var e2: Vector3 = set_d.end
		if Vector2(p.x - e2.x, p.z - e2.z).length() < 2.4 and absf(p.y - e2.y) < 1.5:
			in_passage = false
			_seal_label.text = ""
			_fade_in()
			_advance()

## the passage on: this encounter's set gone, the hall in its place (in the dungeon's look), you at its top
func _into_passage() -> void:
	_way_t = -1.0
	in_passage = true
	_fade_in()
	for e in enemies.enemies:
		if e.team == 0:
			e.target.hp = 0.0
			e.set_meta("gone", true)
			e.mover.visible = false
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if set_d.has("root"):
		(set_d.root as Node).queue_free()
	for n in world.get_children():
		if n is WorldEnvironment:
			n.queue_free()
	var region := String(_d().get("region", ""))
	var look := "ice" if region.contains("Frost") else ("temple" if region.contains("Swamp") else "sand")
	set_d = Sets.passage(world, stage + 1, look)
	if _d().has("theme"):
		Sets.retheme(set_d, String(_d().theme))
	Sets.environment(world, set_d.env)
	if crimson:
		_crimson_world()
	obstacles.assign(set_d.boxes)
	operator.ground_below = Callable()
	operator.bounds = set_d.bounds
	operator.position = set_d.spawn
	operator.velocity = Vector3.ZERO
	operator.heading = PI
	_pchest = { "at": set_d.chest_at, "node": set_d.chest, "t": 0.0, "open": false }
	_title.text = "%s  ·  THE WAY ON" % _dname().to_upper()
	_objective.text = "Down to %s" % String(_stages()[stage + 1].name)
	for e in shades:
		if is_instance_valid(e.mover):
			e.mover.position = operator.position + Vector3(1.5, 0, 1.0)

func _open_passage_chest() -> void:
	_pchest.open = true
	_seal_label.text = ""
	var seam = (_pchest.node as Node3D).get_node_or_null("Seam")
	if seam:
		seam.visible = false
	var gear := Gear.load_save()
	var pp := Gear.profile_load()
	var it := Gear.roll_drop(gear, "elite", 0.0, Gear.operator_power(gear, int(pp.get("level", 1))), randi())
	if not it.is_empty():
		Gear.save(gear)
		controls.toast("ENCOUNTER CHEST · %s" % Gear.drop_text(it))
	else:
		controls.toast("ENCOUNTER CHEST · empty")

## a short fade from black over a swap
func _fade_in() -> void:
	if _fade == null:
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 0)
		_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fade)
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 0.7)

## the red world of a crimson rift: its fog and light gone to blood (over whatever land's look the stage has)
func _crimson_world() -> void:
	for n in world.get_children():
		if n is WorldEnvironment and (n as WorldEnvironment).environment:
			var env: Environment = (n as WorldEnvironment).environment
			env.fog_light_color = Color(0.55, 0.08, 0.06)
			env.ambient_light_color = env.ambient_light_color.lerp(Color(0.9, 0.15, 0.1), 0.6)
			if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
				var sm: ProceduralSkyMaterial = env.sky.sky_material
				sm.sky_top_color = Color(0.25, 0.02, 0.03)
				sm.sky_horizon_color = Color(0.7, 0.12, 0.08)
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).light_color = Color(1.0, 0.45, 0.35)

## a fallen guardian or boss can be bound as a shade: ENTER within BIND_T, BIND_TRIES tries
func _offer_bind(name: String, type: String) -> void:
	_bind = { "name": name, "type": type, "t": BIND_T, "tries": BIND_TRIES }
	controls.toast("BIND · %s lies still — ENTER to bind its shade (%d tries)" % [name, BIND_TRIES])

func _step_bind(dt: float) -> void:
	if _bind.is_empty():
		return
	_bind.t = float(_bind.t) - dt
	controls.prompt("BIND  %s  ·  %d" % [String(_bind.name).to_upper(), int(_bind.tries)])
	if controls.take_enter():
		try_bind()
	if not _bind.is_empty() and float(_bind.t) <= 0.0:
		controls.toast("The shade of %s fades" % String(_bind.name))
		_bind = {}
		controls.prompt("")

## one try at the open binding: true when it took
func try_bind() -> bool:
	if _bind.is_empty():
		return false
	_bind.tries = int(_bind.tries) - 1
	if randf() < bind_chance:
		var p := Gear.profile_load()
		var sh: Array = p.get("shades", [])
		sh.push_front({ "name": String(_bind.name), "type": String(_bind.type), "from": dungeon_id })
		while sh.size() > SHADES_KEPT:
			sh.pop_back()
		p["shades"] = sh
		Gear.profile_save(p)
		controls.toast("BOUND · the shade of %s is yours" % String(_bind.name))
		_bind = {}
		controls.prompt("")
		return true
	if int(_bind.tries) <= 0:
		controls.toast("The shade of %s slips away" % String(_bind.name))
		_bind = {}
		controls.prompt("")
	else:
		controls.toast("It resists · %d tries left" % int(_bind.tries))
	return false

## your bound shades (the first SHADES_MAX) rise beside you: your team, following you, a shadow on their plating; not on
## a course (they'd walk off its tops)
func _call_shades() -> void:
	shades = []
	if String(_st().kind) == "traverse":
		return
	var kept := shades_kept()
	for k in mini(SHADES_MAX, kept.size()):
		var sd: Dictionary = kept[k]
		var at: Vector3 = operator.position + Vector3(cos(k * 2.4 + 0.6), 0, sin(k * 2.4 + 0.6)) * 2.5
		var e = enemies.spawn(String(sd.get("type", "raider")), at, [], 1)
		if e == null:
			continue
		e.set_meta("squad", true)
		e.set_meta("shade", String(sd.get("name", "Shade")))
		e.state = Enemies.State.ENGAGE
		enemies._tint(e, Color(0.32, 0.18, 0.62))
		shades.append(e)
	if not shades.is_empty():
		controls.toast("Your shades rise · %s" % ", ".join(shades.map(func(e): return String(e.get_meta("shade")))))

## FLAWLESS / SWIFT / SECRETS for this run (a run from the first stage only), each paying TRIUMPH_NEX the first time;
## the panel's lines
func _award_triumphs() -> String:
	if not _from_start:
		return "Triumphs count only on a run from the first stage"
	var got := { "flawless": downs == 0, "swift": run_t <= _par(), "secrets": secrets_total > 0 and secrets_found >= secrets_total }
	var p := Gear.profile_load()
	var all: Dictionary = p.get("dungeon_triumphs", {})
	var had: Dictionary = all.get(dungeon_id, {})
	var lines := []
	var pay := 0
	for k in ["flawless", "swift", "secrets"]:
		var label: String = { "flawless": "FLAWLESS · never downed", "swift": "SWIFT · under %d:%02d" % [int(_par()) / 60, int(_par()) % 60], "secrets": "SECRETS · every hidden cache (%d of %d)" % [secrets_found, secrets_total] }[k]
		var new: bool = got[k] and not had.get(k, false)
		lines.append(("✓ " if got[k] else "✗ ") + label + ("  NEW +%d Nex" % TRIUMPH_NEX if new else ""))
		if got[k]:
			if new:
				pay += TRIUMPH_NEX
			had[k] = true
	if master and got.flawless:
		had["master"] = true
	all[dungeon_id] = had
	p["dungeon_triumphs"] = all
	if pay > 0:
		Progression.grant(p, "triumph", pay, 0, "%s · triumphs" % _dname())
	Gear.profile_save(p)
	return "\n".join(lines)

## the next stage: its set replaces this one, the operator starts at its spawn
func _advance() -> void:
	stage += 1
	cleared = false
	_way_t = -1.0
	in_passage = false
	_pchest = {}
	for e in enemies.enemies:
		e.target.hp = 0.0
		e.set_meta("gone", true)
		e.mover.visible = false
	_build()
	operator.bounds = set_d.bounds
	operator.position = set_d.spawn
	operator.velocity = Vector3.ZERO
	_spawn_boss()
	_title.text = "%s  ·  %s" % [_dname().to_upper(), String(_st().name).to_upper()]
	_refresh()
	_intro()
	_call_shades()

func _fail() -> void:
	failed = true
	controls.toast("The sand buried the causeway · the stage restarts")
	_end_t = 4.0

func _restart() -> void:
	failed = false
	for e in enemies.enemies:
		e.target.hp = 0.0
		e.set_meta("gone", true)
		e.mover.visible = false
	_build()
	operator.position = set_d.spawn
	operator.velocity = Vector3.ZERO
	enemies.hull = enemies.hull_max
	_spawn_boss()
	_refresh()

func _hostiles() -> int:
	var n := 0
	for e in enemies.enemies:
		if e.team == 0 and e.target.alive() and not e.has_meta("gone"):
			n += 1
	return n

func _on_operator_down() -> void:
	downs += 1
	if String(_st().kind) == "boss":
		_learn()      # you've lived through what it does now
	_respawn_t = 4.0
	controls.toast("You're down · back up at the causeway steps")

# --------------------------------------------------------------------------------------------- hud
func _hud() -> void:
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-260, 118)
	top.custom_minimum_size = Vector2(520, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_title = _label(13, Color(1.0, 0.8, 0.5))
	_title.text = "%s  ·  %s" % [_dname().to_upper(), String(_st().name).to_upper()]
	top.add_child(_title)
	_objective = _label(17, Color(0.95, 0.97, 1.0))
	top.add_child(_objective)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(520, 14)
	top.add_child(bar)
	_gauge_back = ColorRect.new()
	_gauge_back.color = Color(0, 0, 0, 0.5)
	_gauge_back.size = Vector2(300, 8)
	_gauge_back.position = Vector2(110, 3)
	bar.add_child(_gauge_back)
	_gauge = ColorRect.new()
	_gauge.color = Color(1.0, 0.62, 0.25)
	_gauge.size = Vector2(0, 8)
	_gauge.position = Vector2(110, 3)
	bar.add_child(_gauge)
	_gauge_label = _label(11, Color(1.0, 0.85, 0.65))
	top.add_child(_gauge_label)
	_seal_label = _label(15, Color(0.45, 0.9, 1.0))
	top.add_child(_seal_label)
	var leave := Button.new()
	_leave = leave
	leave.text = "LEAVE"
	leave.position = Vector2(250, 8)
	leave.pressed.connect(func(): closed.emit())
	add_child(leave)
	_refresh()

func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _refresh() -> void:
	if cleared:
		return
	match String(_st().kind):
		"shaft":
			var left := anchors.size() - anchors_broken()
			_objective.text = ("Break the anchor locks · %d of %d" % [anchors_broken(), anchors.size()]) if left > 0 else "Ride the last lift to the core floor"
			return
		"vents":
			_objective.text = ("Wake the thermal vents · %d of %d" % [vents_lit(), vents.size()]) if vents_lit() < vents.size() else "Through the thawed gate"
			return
		"sequence":
			_objective.text = "Repeat the memory · %d of %d" % [seq_i, seq.size()]
			return
		"procession":
			_objective.text = "Follow the echo across the stones"
			return
		"traverse":
			_objective.text = "Cross to the far gate" + ("  ·  caches %d" % loot_found if loot_found > 0 else "")
			if guardian and is_instance_valid(guardian.mover) and guardian.target.alive():
				var f: float = guardian.target.hp / guardian.target.max_hp
				var blocks := int(round(f * 16.0))
				_objective.text += "\n%s  %s" % [String(guardian.get_meta("guardian")).to_upper(), "█".repeat(blocks) + "░".repeat(16 - blocks)]
			return
		"boss":
			return
	if String(_st().kind) == "nodes":
		_objective.text = "Synchronise the nodes in order · %d of %d" % [nodes_synced(), nodes.size()]
		return
	if String(_st().kind) == "groups":
		var left := groups.size() - groups_done()
		_objective.text = ("Clear the defenders · %d of %d" % [groups_done(), groups.size()]) if left > 0 else "Secure the memory relay"
		return
	var left := gates.size() - sealed_count()
	_objective.text = ("Seal the flood gates · %d of %d" % [sealed_count(), gates.size()]) if left > 0 else "Reach the Burial Gate"

# --------------------------------------------------------------------------------------------- frame
func _process(dt: float) -> void:
	if operator == null:
		return    # still on the picker
	dt = minf(dt, 0.05)
	enemies.step(dt)
	if autopilot:
		enemies.hull = enemies.hull_max
		enemies.down = 0.0
	controls.show_hull(enemies.hull / enemies.hull_max, enemies.hurt, enemies.down, enemies.shield_frac(), enemies.hull_max, enemies.shield_max)
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			operator.position = set_d.spawn
			operator.velocity = Vector3.ZERO
	if _end_t > 0.0:
		_end_t -= dt
		if _end_t <= 0.0 and failed:
			_restart()
		elif _end_t <= 0.0 and cleared and stage + 1 < _stages().size():
			_advance()
	for e in enemies.enemies:
		if e.state == Enemies.State.PATROL and e.team == 0:
			e.state = Enemies.State.ENGAGE
	if not cleared or (walks() and (in_passage or _way_t >= 0.0)):
		run_t += dt
		operator.step(dt, controls.move, controls.take_look(), controls.take_jump(), controls.sprint, controls.crouch)
		if controls.take_next():
			gunplay.next_weapon()
		gunplay.step(dt, cam, controls.fire, controls.take_reload(), Vector2(operator.velocity.x, operator.velocity.z).length())
	var g = gunplay.gun()
	controls.weapon_name.text = g.display_name()
	controls.ammo.text = ("RELOADING" if g.reloading > 0.0 else g.ammo_text())
	_step_stage(dt)
	_step_walk(dt)
	_step_bind(dt)
	_gauge.size.x = 300.0 * pressure / 100.0
	_gauge.color = Color(1.0, 0.62, 0.25).lerp(Color(1.0, 0.25, 0.15), pressure / 100.0)
	var hz := _gauge_name()
	_gauge_label.text = "%s  %d %%" % [hz, int(pressure)] if (gates.is_empty() or sealed_count() < gates.size()) else "%s HELD" % hz
	# a course has no gauge (its danger is the fall): the bar and its label stay hidden there
	var gauged := String(_st().kind) != "traverse"
	_gauge_label.visible = gauged
	_gauge_back.visible = gauged
	_gauge.visible = gauged

## the guns' echo while this view is open (audio.gd SPACES, Dec 3)
func _enter_tree() -> void:
	load("res://scripts/audio/sound.gd").space_push(self, "interior")

func _exit_tree() -> void:
	load("res://scripts/audio/sound.gd").space_pop(self)
