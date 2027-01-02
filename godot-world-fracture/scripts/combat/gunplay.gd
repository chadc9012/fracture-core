extends Node3D
const CombatFx := preload("res://scripts/vfx/combat_fx.gd")
const Collections := preload("res://scripts/progress/collections.gd")   # ammo synthesis (Jan 2)
const Strikes := preload("res://scripts/combat/strikes.gd")   # call-down strikes (Jan 2)
const Companion := preload("res://scripts/combat/companion.gd")
const Mastery := preload("res://scripts/gear/mastery.gd")      # weapon ranks 0-30, reforges, Mastery Rank (Jan 2)
const Foundry := preload("res://scripts/gear/foundry.gd")      # the parts a kill drops (Jan 2)
const Rivens := preload("res://scripts/gear/rivens.gd")        # Fault Mods: veiled challenges, rolls on the gun (Jan 2)
const Skywing := preload("res://scripts/combat/skywing.gd")    # the flight suit (Jan 2)   # the hound / wolf / fox / drone at your side (Jan 2)   # the shots' flame, light, smoke, sparks (Dec 1)
const Settings := preload("res://scripts/front/settings_store.gd")
const Sound := preload("res://scripts/audio/sound.gd")
## Shooting on foot (the Dec 4 plan, phase 2): the operator's gun in the right hand (the web game's authored rifle GLBs —
## rifle, rifle-sniper, rifle-fusion — on the RightHand bone, barrel along the bone's +Z as OperatorModel.tsx mounts them),
## hitscan bolts from the muzzle toward where the chase camera's crosshair points, stopped by the scene's obstacle boxes,
## landing on `targets` (practice dummies now, enemies next), tracers, a muzzle flash and impact sparks, and the combat clip
## while the trigger is warm. weapons.gd holds the frames and the magazine; this node is the scene side.

## the shot cue per frame (audio/sfx, scripts/build-sfx.py)
const SHOT_CUES := { "AUTO": "rifle", "SNIPER": "sniper", "FUSION": "fusion", "SMG": "smg", "SHOTGUN": "shotgun", "SIDEARM": "sidearm", "LMG": "lmg", "HEAVY": "heavy",
	"PISTOL": "sidearm", "MARKSMAN": "sniper", "ROCKET": "missile_launch", "GL": "launcher", "BOW": "swing", "COMBAT_SHOTGUN": "shotgun",
	"AUTO_SHOTGUN": "shotgun", "PULSE": "rifle", "TRACE": "fusion", "HEAVY_SNIPER": "sniper", "RAILGUN": "heavy", "MINIGUN": "lmg", "GLAIVE": "fusion", "HEAVY_SWORD": "" }
## the reload's sound by frame (Jan 2, the weapons check: only a reload forced by an empty trigger made a sound): the
## launchers and the big guns the heavy clunk, the rest the magazine swap; "" for a sword, a bow or a beam that vents
const RELOAD_CUES := { "ROCKET": "tank_reload", "GL": "tank_reload", "HEAVY": "tank_reload", "RAILGUN": "tank_reload",
	"MINIGUN": "tank_reload", "HEAVY_SWORD": "", "BOW": "" }
## a spent case per frame (Jan 2, "shell cases drop to the ground after fired"): [radius, length, colour]; frames not
## listed (beams, bolts, launchers, blades) throw none
const CASINGS := {
	"AUTO": [0.0055, 0.045, Color(0.86, 0.66, 0.28)], "PULSE": [0.0055, 0.045, Color(0.86, 0.66, 0.28)],
	"MARKSMAN": [0.006, 0.05, Color(0.86, 0.66, 0.28)], "SMG": [0.0048, 0.022, Color(0.86, 0.66, 0.28)],
	"SIDEARM": [0.0058, 0.03, Color(0.86, 0.66, 0.28)], "PISTOL": [0.0048, 0.02, Color(0.86, 0.66, 0.28)],
	"SNIPER": [0.0075, 0.07, Color(0.82, 0.6, 0.24)], "HEAVY_SNIPER": [0.009, 0.09, Color(0.82, 0.6, 0.24)],
	"LMG": [0.0062, 0.05, Color(0.8, 0.6, 0.26)], "MINIGUN": [0.0062, 0.05, Color(0.8, 0.6, 0.26)],
	"SHOTGUN": [0.0095, 0.062, Color(0.7, 0.12, 0.1)], "COMBAT_SHOTGUN": [0.0095, 0.062, Color(0.7, 0.12, 0.1)],
	"AUTO_SHOTGUN": [0.0095, 0.062, Color(0.16, 0.3, 0.6)], "HEAVY": [0.011, 0.08, Color(0.8, 0.6, 0.26)],
}
## the enemies' and allies' guns by model, for their shot's sound
const MODEL_CUES := { "rifle.glb": "rifle", "bullpup.glb": "rifle", "pulse-rifle.glb": "rifle", "rifle-smg.glb": "smg",
	"smg-plasma.glb": "smg", "pistol.glb": "sidearm", "revolver.glb": "sidearm", "shotgun.glb": "shotgun",
	"shotgun-combat.glb": "shotgun", "shotgun-auto.glb": "shotgun", "rifle-sniper.glb": "sniper", "sniper-am.glb": "sniper",
	"lmg.glb": "lmg", "minigun.glb": "lmg", "heavy.glb": "heavy", "rifle-fusion.glb": "fusion", "fusion-rifle.glb": "fusion",
	"trace-rifle.glb": "fusion", "railgun.glb": "heavy" }
## the frame an enemy's model fires like (its casing)
const MODEL_FRAMES := { "rifle.glb": "AUTO", "bullpup.glb": "AUTO", "pulse-rifle.glb": "PULSE", "rifle-smg.glb": "SMG",
	"pistol.glb": "PISTOL", "revolver.glb": "SIDEARM", "shotgun.glb": "SHOTGUN", "shotgun-combat.glb": "COMBAT_SHOTGUN",
	"shotgun-auto.glb": "AUTO_SHOTGUN", "rifle-sniper.glb": "SNIPER", "sniper-am.glb": "HEAVY_SNIPER", "lmg.glb": "LMG",
	"minigun.glb": "MINIGUN", "heavy.glb": "HEAVY", "rifle-fusion.glb": "FUSION", "fusion-rifle.glb": "FUSION", "trace-rifle.glb": "TRACE" }
const Weapons := preload("res://scripts/combat/weapons.gd")
const DebrisRules := preload("res://scripts/fx/debris_rules.gd")
const Fracture := preload("res://scripts/fx/fracture.gd")
const Grenades := preload("res://scripts/combat/grenades.gd")
const CloseCombat := preload("res://scripts/combat/close_combat.gd")
const HeavyWeapons := preload("res://scripts/combat/heavy_weapons.gd")
const VehicleDamage := preload("res://scripts/driving/vehicle_damage.gd")
const Feats := preload("res://scripts/progress/feats.gd")
const Artifact := preload("res://scripts/progress/artifact.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const Gunsmith := preload("res://scripts/gear/gunsmith.gd")
const Feel := preload("res://scripts/combat/feel.gd")
const AimAssist := preload("res://scripts/combat/aim_assist.gd")
## the owner's ADS & recoil controller (Dec 26, ads_recoil_controller.gd): each weapon's learnable recoil pattern, the
## spring back once the trigger rests, the spread's bloom, the sights' slower look; `recoil_ctl` is it
const AdsRecoil := preload("res://scripts/combat/ads_recoil_controller.gd")
## Tracer's mark: a marked Target takes this much more from every bolt and grenade
const MARK_MULT := 1.33
const MODELS := "res://models/weapons/"
const Phone := preload("res://scripts/phone.gd")

## something a bolt can hit: a world box, hull points, and the node that shows it (optional)
class Target:
	var box: AABB
	var hp: float
	var max_hp: float
	var node: Node3D
	var down := 0.0          # seconds until it stands again
	## an energy shield over the hull (asset catalog §5): it takes damage first, recharges SHIELD_RATE a second once
	## SHIELD_DELAY seconds pass without a hit; energy frames (FUSION) strip it x1.5
	var shield := 0.0
	var shield_max := 0.0
	var shield_element := ""   # "" plain, or THERMAL / VOLT / NULL: the matching element hits it ×2 and pops it in a burst
	var since := 99.0        # seconds since the last hit
	## Operator grenades (grenades.gd): seconds stunned (a bot holds still and holds fire) and marked (takes +33% damage)
	var stun := 0.0
	var mark := 0.0
	## hit reactions (close_combat.gd, Nov 22): the shove and the poise damage of the last hits, consumed by whoever moves
	## the body (enemies.gd staggers, knocks down or flinches by them); `heavy` marks a guard-breaking blow
	var knock := Vector3.ZERO
	var impact := 0.0
	var heavy := false
	## elemental states (weapons.gd ELEMENTS, applied by gunplay._element): THERMAL burns, VOID weakens (takes more),
	## CRYO slows and, five hits in, freezes (a stun); enemies.gd reads `slow`
	var burn := 0.0
	var burn_dps := 0.0
	var weaken := 0.0
	var slow := 0.0
	var cryo_hits := 0
	func _init(b: AABB, h: float, n: Node3D = null) -> void:
		box = b; hp = h; max_hp = h; node = n
	func alive() -> bool:
		return hp > 0.0
	## lands `d` damage: the shield first, the rest on the hull. Returns {shield, hull, broke}
	func take(d: float, energy := false, shield_k := 1.5) -> Dictionary:
		since = 0.0
		var on_shield := 0.0
		var broke := false
		if shield > 0.0:
			var k := shield_k if energy else 1.0
			on_shield = minf(shield, d * k)
			shield -= on_shield
			d = maxf(0.0, d - on_shield / k)
			broke = shield <= 0.0
		hp -= d
		return { "shield": on_shield, "hull": d, "broke": broke }

const SHIELD_DELAY := 3.0
const SHIELD_RATE := 18.0
## a destroyed cover box is parked here (index-stable: the obstacle list is shared and indexed)
const GONE_BOX := AABB(Vector3(0, -1000, 0), Vector3(0.01, 0.01, 0.01))

signal hit(target: Target, damage: float, head: bool)
## what landed the hit being emitted, when it was not the gun in hand: "MELEE" (melee_hit), "GRENADE" (grenade_hit), else ""
## (the unique encounters' adaptive and attuned bosses tell damage apart by it: boss.gd `gimmick_mult`)
var hit_kind := ""
signal killed(target: Target)
## a piece of destructible cover went (not a kill: no drop, no scavenge)
signal cover_broken(target: Target)
## a round landed on an obstacle (not a target): where and the face it struck (killbox voxel cover chips there)
signal struck(at: Vector3, normal: Vector3)

var player: Node3D            # operator_player.gd
## the Operator's grenades (grenades.gd), stepped here so every combat view has them; `roster` is enemies.gd (set by its
## setup) for the operator's hull, which the Rift Well heals
var grenades: Node3D
## the call-down strikes (strikes.gd): T + arrows on the desk, CALL and the pad on the phone
var strikes: Node3D
## the companion (companion.gd) that fights beside the operator
var companion: Node3D
## the flight suit (skywing.gd), once it's built
var skywing: Node3D
## Trials' ranked ruleset (killbox/trials.gd): no heavy weapon, no relic perks, no strikes, companion or Skywing
var ranked_rules := false:
	set(v):
		ranked_rules = v
		if v:
			for n in [strikes, companion, skywing]:
				if n:
					n.queue_free()
			strikes = null
			companion = null
			skywing = null
## melee, dodge, block and parry (close_combat.gd), stepped here so every combat view has them with no wiring
var close: Node3D
## the worn hidden class and the known techniques (feats.gd mods), read once at setup
var feats: Dictionary = {}
## sprint-to-fire (feel.gd): the trigger pulled out of a sprint fires after the gun's sprint-out time
var _sprint_out := 0.0
var _trig_was := false
var roster: Node = null
## off while unarmed (holstered) or in a view that wants no grenades
var grenades_on := true
## the on-foot input (touch_controls.gd); unset, the scene's one is found by its group
var controls: Node = null
var obstacles: Array[AABB] = []
var targets: Array[Target] = []
var guns: Array = []
var current := 0
var warm := 0.0               # seconds since the last shot, for the combat clip
var kills := 0
## no weapon in hand: before Mission 01's Fracture arms the operator the street is walked unarmed (owner, Nov 9)
var holstered := false
var _aim_cam: Camera3D     # the camera of the last step: the rifle is pointed again once the skeleton has posed
var _hand_bone := -1
var _posed_sk: Skeleton3D    # the skeleton whose skeleton_updated points the gun (connected once, remounts reuse it)
## aim help (aim_assist.gd, Dec 3): the setting's strength on a thumb or a stick (0 with a mouse, or set OFF), and the
## bullet magnetism that goes with it — a shot goes to a live foe within this many degrees of the crosshair
var assist_s := AimAssist.strength(String(Settings.get_value("aim_assist"))) if AimAssist.device_ok() else 0.0
var assist_deg := 7.0 * minf(assist_s, 1.2)
## the target the assist is on (its Target), its direction from the camera last frame, and the ADS snap left (s)
var _aa_t: Target = null
var _aa_prev := Vector2.ZERO
var _aa_snap := 0.0
var _ads_was := false
var shots_fired := 0
var hits_landed := 0
## aiming down the sights (the ADS button / right mouse / left trigger): eased 0..1 by the gun's handling, it narrows the
## spread, halves the kick, zooms by the frame's `zoom` and slows the walk
var aiming := false
var ads := 0.0
var _base_fov := 0.0
var _still_ads := 0.0
## rockets, grenade-launcher shells and the perks' bursts fly through this (heavy_weapons.gd, the tank's ordnance)
var ordnance: Node3D

var _hand: BoneAttachment3D
var _held: Node3D
var _models := {}
var _tracers: Array = []
var _flash: OmniLight3D
var _flash_t := 0.0
var _rng := RandomNumberGenerator.new()
var _rack: Node3D             # holds the worn (not held) guns in world space
var _slung := {}              # frame -> "back" | "thigh"
var _spine_bone := -1
var _thigh_bone := -1
var _mags := 0

## a kill resupplies: every carried gun gets half a magazine back into its reserve (to the frame's full reserve), so a
## long fight — a Fracture boss, a lockdown — is paced by kills rather than ended by an empty bag
## a kill's ammo back to every carried gun: what that foe took to drop (its hull and shield over the gun's body-shot
## damage), doubled for misses, never less than half a magazine nor more than two (the Nov 22 balance pass
## made troopers tougher; a flat half-mag ran the rifle dry by the second lockdown wave)
func scavenge(t: Target = null) -> void:
	for g in guns:
		# special and heavy ammo comes from bricks (drop_bricks), as in Destiny; a kill feeds the primaries
		if g.ammo != "primary":
			continue
		var f: Dictionary = Weapons.FRAMES.get(g.frame, {})
		var mag := int(f.get("mag", 10))
		var back := maxi(1, mag / 2)
		if t != null and t.max_hp > 0.0:
			var per := Weapons.BASE_DAMAGE * float(f.get("damage", 1.0)) * Weapons.pellets(g.frame, g.arch) * maxf(g.mult, 0.1)
			var needed := (t.max_hp + t.shield_max) / maxf(per, 0.1)
			back = clampi(int(ceil(needed * 2.0)), maxi(1, mag / 2), mag * 2)
		g.reserve = mini(int(g.reserve) + back, int(f.get("reserve", 0)))

# ------------------------------------------------------------------------------------------- ammo bricks (Destiny)
## a downed foe may leave a brick of SPECIAL (green) or HEAVY (purple) ammo on the ground: a trooper now and then, a
## tougher one more often, a boss always both. Walk over it to take it; it fades after BRICK_LIFE seconds.
const BRICK_LIFE := 25.0
const BRICK_REACH := 1.9
const BRICK_SPECIAL := 0.16
const BRICK_HEAVY := 0.05
var bricks: Array = []        # [{node, kind, t}]
## set by a test: every roll comes up (1.0) or never (0.0); -1 rolls the dice
var brick_roll := -1.0
signal ammo_picked(kind: String)

func drop_bricks(t: Target, at: Vector3) -> void:
	if t == null:
		return
	# how tough it was: a trooper ~70 hull, an elite 150+, a boss 500+
	var tough := clampf((t.max_hp + t.shield_max) / 70.0, 1.0, 12.0)
	var r1 := brick_roll if brick_roll >= 0.0 else _rng.randf()
	var r2 := brick_roll if brick_roll >= 0.0 else _rng.randf()
	if r1 < BRICK_SPECIAL * tough or (brick_roll < 0.0 and tough >= 7.0):
		_spawn_brick("special", at + Vector3(0.4, 0, 0))
	if r2 < BRICK_HEAVY * tough or (brick_roll < 0.0 and tough >= 7.0):
		_spawn_brick("heavy", at + Vector3(-0.4, 0, 0.3))

func _spawn_brick(kind: String, at: Vector3) -> void:
	var c: Color = Weapons.AMMO_COLOR[kind]
	var n := Node3D.new()
	n.name = "AmmoBrick"
	n.top_level = true
	add_child(n)
	var y := at.y
	if player and player.get("ground_at") is Callable:
		y = float(player.ground_at.call(at.x, at.z))
	n.global_position = Vector3(at.x, y, at.z)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.18, 0.22)
	box.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.35)
	m.metallic = 0.5
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.2
	box.material_override = m
	box.position.y = 0.35
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(box)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.4
	l.omni_range = 2.4
	l.position.y = 0.45
	n.add_child(l)
	bricks.append({ "node": n, "box": box, "kind": kind, "t": 0.0 })

func _step_bricks(dt: float) -> void:
	if bricks.is_empty():
		return
	var at: Vector3 = (player as Node3D).global_position if player and player is Node3D and (player as Node3D).is_inside_tree() else Vector3.INF
	var keep: Array = []
	for b in bricks:
		var n: Node3D = b.node
		if not is_instance_valid(n):
			continue
		b.t = float(b.t) + dt
		var box: Node3D = b.box
		box.rotation.y += dt * 1.6
		box.position.y = 0.35 + sin(float(b.t) * 3.0) * 0.06
		var near := at != Vector3.INF and Vector2(at.x - n.global_position.x, at.z - n.global_position.z).length() < BRICK_REACH and absf(at.y - n.global_position.y) < 2.5
		if near and take_brick(String(b.kind)):
			n.queue_free()
			continue
		if float(b.t) > BRICK_LIFE:
			n.queue_free()
			continue
		keep.append(b)
	bricks = keep

## a brick's rounds into the carried guns of its kind (to each frame's full reserve); false when none of them has room,
## so the brick stays on the ground for later
func take_brick(kind: String) -> bool:
	var took := false
	for g in guns:
		if g.ammo != kind:
			continue
		var cap := int(g.def().reserve)
		if g.reserve < cap:
			g.reserve = mini(cap, g.reserve + Weapons.brick_rounds(g.frame, g.arch))
			took = true
	if took:
		Sound.sfx("pickup", -6.0)
		ammo_picked.emit(kind)
	return took

## a full restock (a chapter's start, standing back up after going down — Destiny refills there too): every carried
## gun's reserve to its frame's full load and a fresh magazine
func resupply() -> void:
	for g in guns:
		var f: Dictionary = Weapons.FRAMES.get(g.frame, {})
		# special and heavy back up to what they go out with, never down from more
		g.reserve = maxi(int(g.reserve), Weapons.start_reserve(g.frame, g.arch)) if g.ammo != "primary" else int(f.get("reserve", g.reserve))
		if not f.has("draw"):
			g.mag = int(f.get("mag", g.mag))
		g.cancel_reload()

func gun() -> Weapons.Gun:
	return guns[current]

func setup(p: Node3D, boxes: Array[AABB]) -> void:
	add_to_group("gunplay")
	player = p
	if "gunplay_holster" in player:
		player.gunplay_holster = set_holstered     # the gun goes away on a ladder (operator_player.gd)
	obstacles = boxes
	for f in Weapons.ORDER:
		guns.append(Weapons.Gun.new(f))
	_rng.seed = 7
	feats = Feats.mods(Feats.profile())
	Gear.apply_mods(feats, Gear.load_save())     # the worn armour's mods (gear_store.gd MODS)
	Artifact.apply(feats, Feats.profile())       # the season's artifact perks (progress/artifact.gd)
	feats.melee_rank = _melee_mult(Gear.load_save())     # the worn blade's ranks (mastery.gd) and Fault Mod (rivens.gd)
	if "speed_mult" in p:
		p.speed_mult = float(feats.get("speed", 1.0))
	if "slide_mult" in p:
		p.slide_mult = float(feats.get("slide", 1.0))
	_mount()
	grenades = Grenades.new()
	add_child(grenades)
	grenades.setup(self)
	strikes = Strikes.new()
	add_child(strikes)
	strikes.setup(self, Feats.profile())
	companion = Companion.new()
	add_child(companion)
	companion.setup(self, Feats.profile())
	skywing = Skywing.new()
	add_child(skywing)
	skywing.setup(self, Feats.profile())
	close = CloseCombat.new()
	add_child(close)
	close.setup(self)
	ordnance = HeavyWeapons.new()
	add_child(ordnance)
	ordnance.gunplay = self
	# a rocket or a shell going off takes the vehicles near it too (driving/vehicle_damage.gd)
	ordnance.exploded.connect(func(at: Vector3, r: float) -> void:
		if is_inside_tree():
			VehicleDamage.blast_all(get_tree(), at, r))
	ordnance.obstacles = obstacles
	ordnance.ground_at = p.ground_at
	ordnance.listener = func() -> Vector3: return player.position if player else Vector3.ZERO
	ordnance.shake = func(a: float) -> void:
		if player and player.has_method("add_shake"):
			player.add_shake(a)
	recoil_ctl = AdsRecoil.new()
	recoil_ctl.ads_source = self
	recoil_ctl.drive_camera = false
	add_child(recoil_ctl)
	hit.connect(_hit_feedback)
	killed.connect(func(t: Target) -> void:
		if not (t.has_meta("cover_box") or t.has_meta("prop")):
			_marker("kill")
			Sound.sfx("kill_confirm", -3.0, 0.02))

## the character menu changed the worn weapons: a view armed from the gear (set_loadout) takes the new loadout
var _from_gear := false
func reload_gear() -> void:
	# the armour's mods may have changed: the feats again, in place (close_combat / grenades hold this dictionary)
	var f := Feats.mods(Feats.profile())
	Gear.apply_mods(f, Gear.load_save())
	Artifact.apply(f, Feats.profile())
	f.melee_rank = _melee_mult(Gear.load_save())
	feats.clear()
	feats.merge(f)
	if player and "speed_mult" in player:
		player.speed_mult = float(feats.get("speed", 1.0))     # Stride (gear_store.gd apply_stats)
	if player and "slide_mult" in player:
		player.slide_mult = float(feats.get("slide", 1.0))     # an armour set's slide bonus (apply_sets)
	# the subclass sheet may have changed the light: the kit and the grenade family again
	if close and close.get("abilities"):
		close.abilities.refresh_kit()
	if grenades and grenades.persist:
		var cls := String(close.cls) if close else "goliath"
		var Sub := preload("res://scripts/combat/subclass.gd")
		var fr := Sub.grenade_frame(Sub.load_choice(cls))
		if fr != grenades.frame or Grenades.load_choice(fr) != String(grenades.pouch.get("kind", "")):
			grenades.set_frame(fr)
	if _from_gear:
		var G := preload("res://scripts/gear/gear_store.gd")
		set_loadout(G.loadout(G.load_save()))
		_from_gear = true

## the operator's rig was rebuilt (new clothes): the guns go back on the new skeleton
func remount() -> void:
	if _rack:
		_rack.queue_free()
		_rack = null
	_models.clear()
	_spine_bone = -1
	_thigh_bone = -1
	_mount()

## the gun models ride the body's RightHand bone; only the current frame's is visible
func _mount() -> void:
	if _hand:
		_hand.queue_free()
		_hand = null
	var rig: Node3D = player.rig
	if not rig or not rig.skeleton:
		return
	var sk: Skeleton3D = rig.skeleton
	var hb := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("RightHand"):
			hb = i
			break
	if hb < 0:
		return
	_hand = BoneAttachment3D.new()
	_hand.bone_idx = hb
	sk.add_child(_hand)
	# the bone's world scale is undone so the gun stays metric (OperatorModel.tsx attachWeapons)
	var ws := _hand.global_transform.basis.get_scale().y
	_held = Node3D.new()
	_held.set_meta("fp_keep", true)    # the gun stays in a first-person view (operator_player.gd set_first_person)
	_held.scale = Vector3.ONE / maxf(ws, 1e-4)
	_held.rotation.y = PI
	_hand.add_child(_held)
	# aimed in world space once the skeleton has the frame's pose (enemies.gd `_aim_gun` does the same): aimed before the
	# walk / run moved the hand, the rifle swung with the arm (owner, Nov 28: "guns are still rendering backwards")
	_held.top_level = true
	_hand_bone = hb
	if _posed_sk != sk:
		_posed_sk = sk
		sk.skeleton_updated.connect(func() -> void: _point_gun(_aim_cam))
	_rack = Node3D.new()
	_rack.top_level = true
	add_child(_rack)
	for bone in sk.get_bone_count():
		var bn := sk.get_bone_name(bone)
		if bn.ends_with("Spine2") or (_spine_bone < 0 and bn.ends_with("Spine1")):
			_spine_bone = bone
		elif bn.ends_with("RightUpLeg"):
			_thigh_bone = bone
	for f in Weapons.ORDER:
		_ensure_model(f)
	_mount_melee()
	_show_current()

## a frame's model in the hand node (loaded once, when a view's kit or the worn gear first carries it)
func _ensure_model(f: String) -> void:
	if _models.has(f) or not _held:
		return
	var m: Node3D
	if f == "BOW":
		m = _make_bow()
	else:
		var path: String = Phone.model_path(MODELS + String(Weapons.FRAMES[f].model))
		if not ResourceLoader.exists(path):
			return
		m = (load(path) as PackedScene).instantiate() as Node3D
	_held.add_child(m)
	_models[f] = m
	m.set_meta("frame", f)
	m.set_meta("mid", _model_box(m).get_center())   # before the attachments: a laser beam's mesh would swell the box
	_attach(m, f)

## an item's own model (gear_store.gd model_for: data/weapon_models.json, the Meshy guns) beside the frames' — loaded
## once, kept by file; a file that is not there leaves the item on its frame's model
func _ensure_item_model(g: Weapons.Gun) -> void:
	if g.model == "" or _models.has(g.model) or not _held:
		return
	var path: String = Phone.model_path(MODELS + g.model)
	if not ResourceLoader.exists(path):
		return
	var m := (load(path) as PackedScene).instantiate() as Node3D
	_held.add_child(m)
	_models[g.model] = m
	m.set_meta("frame", g.frame)
	m.set_meta("mid", _model_box(m).get_center())
	_attach(m, g.frame)

## the key a gun's model is kept under: its own file when loaded, else its frame
func key_of(g: Weapons.Gun) -> String:
	return g.model if g.model != "" and _models.has(g.model) else g.frame

## the worn melee weapon's model (gear_store.gd model_for of the melee slot), slung across the back while the guns are out
var melee_model := ""
var _melee: Node3D
func set_melee(file: String) -> void:
	melee_model = file
	_mount_melee()

func _mount_melee() -> void:
	if _melee and is_instance_valid(_melee):
		_melee.queue_free()
	_melee = null
	if melee_model == "" or not _rack:
		return
	var path: String = Phone.model_path(MODELS + melee_model)
	if not ResourceLoader.exists(path):
		return
	_melee = (load(path) as PackedScene).instantiate() as Node3D
	_rack.add_child(_melee)

## the combat bow (no authored model yet): a dark recurve — riser, two limbs swept back at the tips, a glowing string —
## held upright with the arrow along +Z like a barrel; the nocked arrow shows while the string is drawn
func _make_bow() -> Node3D:
	var root := Node3D.new()
	root.name = "Bow"
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.13, 0.14, 0.16)
	metal.metallic = 0.7
	metal.roughness = 0.35
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.4, 0.9, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.4, 0.9, 1.0)
	glow.emission_energy_multiplier = 2.5
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var riser := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(0.035, 0.26, 0.05)
	riser.mesh = rb
	riser.material_override = metal
	root.add_child(riser)
	var tips: Array[Vector3] = []
	for sgn in [1.0, -1.0]:
		# each limb in two pieces: out from the riser, then the recurved tip bent forward
		var a := Vector3(0, 0.13 * sgn, 0.0)
		var b := Vector3(0, 0.44 * sgn, -0.1)
		var c := Vector3(0, 0.56 * sgn, -0.04)
		for seg in [[a, b, 0.018], [b, c, 0.012]]:
			var p0: Vector3 = seg[0]
			var p1: Vector3 = seg[1]
			var limb := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = float(seg[2]) * 0.8
			cm.bottom_radius = float(seg[2])
			cm.height = p0.distance_to(p1)
			cm.radial_segments = 8
			cm.rings = 1
			limb.mesh = cm
			limb.material_override = metal
			limb.position = (p0 + p1) * 0.5
			limb.basis = Basis(Quaternion(Vector3.UP, (p1 - p0).normalized()))
			root.add_child(limb)
		tips.append(c)
		var trim := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.012, 0.2, 0.006)
		trim.mesh = tb
		trim.material_override = glow
		trim.position = Vector3(0.0, 0.3 * sgn, -0.05 + 0.025)
		trim.rotation.x = 0.33 * sgn
		root.add_child(trim)
	var string := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.004, tips[0].y - tips[1].y, 0.004)
	string.mesh = sm
	string.material_override = glow
	string.position = Vector3(0, 0, -0.06)
	string.name = "String"
	root.add_child(string)
	var arrow := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.006
	am.bottom_radius = 0.006
	am.height = 0.75
	arrow.mesh = am
	arrow.material_override = glow
	arrow.rotation.x = PI * 0.5
	arrow.position = Vector3(0, 0, 0.2)
	arrow.name = "Arrow"
	arrow.visible = false
	root.add_child(arrow)
	return root

## aim help on a touch screen while the trigger is held: the camera eases toward the nearest live foe within 14° of the
## crosshair, faster the closer it already is (a thumb cannot track a strafing trooper the way a mouse can)
## the assist (aim_assist.gd): the look slowed over a target, the view following a tracked target's motion, the sights
## snapping on as they rise. Only live, hostile targets in plain sight count — never one behind a wall or a crate.
## the setting changed (settings_view.gd): the strength and the magnetism follow at once
func refresh_assist() -> void:
	assist_s = AimAssist.strength(String(Settings.get_value("aim_assist"))) if AimAssist.device_ok() else 0.0
	assist_deg = 7.0 * minf(assist_s, 1.2)

func _assist(dt: float, cam: Camera3D, moving_speed: float) -> void:
	if player and "look_scale" in player:
		player.look_scale = 1.0
	var raising := aiming and not _ads_was
	_ads_was = aiming
	if assist_s <= 0.0 or holstered or not cam or not is_instance_valid(cam) or not player or dt <= 0.0:
		_aa_t = null
		return
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var cands: Array = []
	var owners: Array[Target] = []
	for t in targets:
		if not t.alive():
			continue
		if t.has_meta("cover") or t.has_meta("prop") or t.has_meta("cover_box") or (t.has_meta("roster") and t.get_meta("enemy").team == t.get_meta("roster").operator_team):
			continue
		var c: Vector3 = t.box.get_center() + Vector3(0, t.box.size.y * 0.15, 0)
		var to := c - from
		var d := to.length()
		if d > AimAssist.MAX_DIST or d < 0.8:
			continue
		# a quick cone test before the sight line (the snap's cone is the widest the assist looks)
		if dir.angle_to(to) > maxf(AimAssist.SNAP_CONE, AimAssist.BUBBLE_MAX) * 1.05:
			continue
		if not _in_sight(from, c):
			continue
		cands.append({ "p": c, "r": maxf(t.box.size.x, t.box.size.z) * 0.5 })
		owners.append(t)
	var pick := AimAssist.pick(from, dir, cands)
	# the ADS snap: the sights coming up with a target near the crosshair
	if raising:
		_aa_snap = 0.0
		for i in cands.size():
			if dir.angle_to((cands[i].p as Vector3) - from) < AimAssist.SNAP_CONE:
				_aa_t = owners[i]
				_aa_snap = maxf(gun().ads_time(), 0.3)
				break
	if _aa_snap > 0.0 and _aa_t != null and _aa_t.alive() and aiming:
		_aa_snap -= dt
		var to_s: Vector3 = _aa_t.box.get_center() + Vector3(0, _aa_t.box.size.y * 0.15, 0) - from
		# the chase camera orbits the shoulder: turning it by δ swings the view on a target d metres out by only about
		# δ·(1 − r/d) (r the camera's reach), so the step is scaled back up to land on it
		var reach := cam.global_position.distance_to(player.eye())
		var k := minf(1.0, AimAssist.snap_k(dt, assist_s) / maxf(0.45, 1.0 - reach / maxf(to_s.length(), 0.1)))
		if to_s.normalized().angle_to(dir) < 0.004:
			_aa_snap = 0.0     # on it
		player.cam_yaw += wrapf(AimAssist.yaw_of(to_s) - AimAssist.yaw_of(dir), -PI, PI) * k
		player.cam_pitch = clampf(player.cam_pitch + (AimAssist.pitch_of(to_s) - AimAssist.pitch_of(dir)) * k, -0.9, 0.45)
	else:
		_aa_snap = 0.0
	if int(pick.i) < 0:
		_aa_t = null
		return
	var t2: Target = owners[int(pick.i)]
	var to2: Vector3 = cands[int(pick.i)].p - from
	var now := Vector2(AimAssist.yaw_of(to2), AimAssist.pitch_of(to2))
	player.look_scale = AimAssist.slowdown(float(pick.ratio), ads, assist_s)
	# the follow: only on the same target as last frame, and only while the thumb is working (moving or looking)
	var engaged: bool = moving_speed > 0.5 or ("look_in" in player and (player.look_in as Vector2).length() > 0.05)
	if t2 == _aa_t:
		var f := AimAssist.follow(now.x - _aa_prev.x, now.y - _aa_prev.y, engaged, ads, assist_s)
		player.cam_yaw += f.x
		player.cam_pitch = clampf(player.cam_pitch + f.y, -0.9, 0.45)
	_aa_t = t2
	_aa_prev = now

## nothing solid between the camera and a point (the obstacle boxes; the operator's own spot does not count)
func _in_sight(from: Vector3, to: Vector3) -> bool:
	var lo := Vector3(minf(from.x, to.x), minf(from.y, to.y), minf(from.z, to.z))
	var hi := Vector3(maxf(from.x, to.x), maxf(from.y, to.y), maxf(from.z, to.z))
	var eye: Vector3 = player.eye() if player else from
	for b in obstacles:
		var box := b as AABB
		if box.end.x < lo.x or box.position.x > hi.x or box.end.z < lo.z or box.position.z > hi.z or box.end.y < lo.y or box.position.y > hi.y:
			continue
		if box.has_point(from) or box.has_point(eye) or box.has_point(to):
			continue   # the camera backed into it, or the target stands in it (a doorway's frame box)
		if box.intersects_segment(from, to) != null:
			return false
	return true

## the gun rides the right hand but points where the crosshair does. Hung off the hand bone at a fixed angle it followed
## the unarmed walk and run clips' arm swing, so it pointed at the sky, behind the back or hung upside down (owner's phone
## test, Nov 9: "my gun was upside down"); now the barrel aims at the crosshair's point from wherever the hand is
## past this (cos ~55°) between the chest and the crosshair the gun stays along the chest
const READY_DOT := 0.57

## the way the body's chest faces, flat (the rig's +Z: operator_player.gd sets rig.rotation.y = heading), or zero
func _body_forward() -> Vector3:
	if not player:
		return Vector3.ZERO
	var rig: Variant = player.get("rig")
	if not (rig is Node3D) or not is_instance_valid(rig):
		return Vector3.ZERO
	var f: Vector3 = (rig as Node3D).global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.ZERO

func _point_gun(cam: Camera3D) -> void:
	if not _held or not _hand or holstered or not cam or not is_instance_valid(cam):
		return
	# a swing, a dodge or a fall: the gun in hand goes out of sight (Destiny's melee does the same), back when it ends
	var stow: bool = (close != null and close.phase != "") or (player != null and player.has_method("dodging") and player.dodging()) or (roster != null and float(roster.down) > 0.0)
	var lm0: Node3D = _models.get(key_of(gun()))
	if lm0:
		lm0.visible = not stow
	if stow:
		return
	var sk := _hand.get_parent() as Skeleton3D
	var at: Vector3 = (sk.global_transform * sk.get_bone_global_pose(_hand_bone).origin) if sk and _hand_bone >= 0 else _hand.global_position
	var dir := aim_point(cam) - at
	if dir.length() < 2.5:
		# a wall or a body right in front: aiming at that point from the hand swung the rifle across the chest (Killbox
		# run, Nov 24); this close the barrel just follows the camera
		dir = -cam.global_transform.basis.z
	dir = dir.normalized()
	# the barrel goes where the BODY faces unless the body faces the shot (owner, Dec 3: the weapons "still show up
	# backwards while shooting and holding them"): only in a fight or down the sights does the body square up to the
	# camera (operator_player.gd); walking toward the camera, sideways or sprinting it faces where it goes, and a gun still
	# aimed at the crosshair pointed back through the chest. Off the aim, or past a wide angle from the chest (the body
	# still turning to the shot), it is carried at the low ready along the body's own heading.
	var fwd := _body_forward()
	if fwd != Vector3.ZERO:
		var flat := Vector3(dir.x, 0.0, dir.z)
		var ch: Variant = player.get("combat_hold") if player else null
		var aimed: bool = (ch != null and float(ch) > 0.0) or (player != null and player.get("sights") == true)
		if not aimed or flat.length() < 0.05 or flat.normalized().dot(fwd) < READY_DOT:
			dir = (fwd + Vector3(0, -0.32 if not aimed else 0.0, 0)).normalized()
	if absf(dir.y) > 0.98:
		return
	var b := Basis.looking_at(dir, Vector3.UP)
	var g: Weapons.Gun = gun()
	if g.reloading > 0.0:
		# the reload tilt: the gun rolls onto its side and dips (the LMG lifts) while the hands work, out and back in
		var u := maxf(g.reload_progress(), 0.0)
		var w := smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.85, 1.0, u))
		var pitch := (-0.35 if g.frame == "LMG" else (0.2 if g.frame == "SIDEARM" else 0.45)) * w
		var roll := (0.15 if g.frame in ["HEAVY", "LMG"] else 0.7) * w
		b = b * Basis(Vector3(0, 0, 1), roll) * Basis(Vector3(1, 0, 0), pitch)
	if g.frame == "BOW":
		b = b * Basis(Vector3.UP, PI)     # the built bow faces +Z (string drawn back down -Z); the GLB guns face -Z
	var fw := -cam.global_transform.basis.z
	var dt := clampf(get_process_delta_time(), 0.001, 0.1)
	if _sway_prev != Vector3.ZERO:
		var d_yaw := atan2(_sway_prev.x, _sway_prev.z) - atan2(fw.x, fw.z)
		d_yaw = wrapf(d_yaw, -PI, PI)
		var d_pitch := asin(clampf(fw.y, -1.0, 1.0)) - asin(clampf(_sway_prev.y, -1.0, 1.0))
		_sway += Vector2(d_yaw, -d_pitch) * 0.6
	_sway_prev = fw
	_sway = _sway.limit_length(0.12).lerp(Vector2.ZERO, 1.0 - exp(-12.0 * dt))
	if g.frame != "BOW":
		var ads_k := 1.0 - 0.75 * ads
		b = Basis(Vector3.UP, _sway.x * ads_k) * b * Basis(Vector3(1, 0, 0), _sway.y * ads_k) * Basis(Vector3(0, 0, 1), -_sway.x * 1.6 * ads_k)
	var feel: Variant = player.get("feel_rig") if player else null
	if feel != null and g.frame != "BOW":
		# the owner's rig: his spring kick (back along the barrel, muzzle up, a little yaw and roll) and his walk / sprint bob
		var fg: Transform3D = player.feel_gun()
		b = b * fg.basis
		at += b * fg.origin
	elif _gun_kick > 0.001 and g.frame != "BOW":
		# the visual kick: muzzle up, the gun back into the hand
		b = b * Basis(Vector3(1, 0, 0), 0.14 * _gun_kick)
		at += b.z * 0.07 * _gun_kick
	_held.global_transform = Transform3D(b, at)
	if g.frame == "BOW" and lm0:
		var pull: float = g.draw_frac()
		var st: Node3D = lm0.get_node_or_null("String")
		var ar: Node3D = lm0.get_node_or_null("Arrow")
		if st:
			st.position.z = -0.06 - 0.32 * pull
		if ar:
			ar.visible = pull > 0.05
			ar.position.z = 0.2 - 0.32 * pull
	# the laser on the gun in hand reaches to where it points, while the gun is in the fight
	var lm: Node3D = _models.get(key_of(gun()))
	if lm and lm.has_meta("laser"):
		var beam: Node3D = lm.get_meta("laser")
		beam.visible = warm < 2.0
		if beam.visible:
			var reach := clampf(beam.global_position.distance_to(aim_point(cam)), 0.3, 60.0)
			beam.scale = Vector3(1.0, 1.0, reach)

## the gun in hand and the rest worn (asset catalog §5 holsters): the first other long gun slung across the back, a
## sidearm or SMG in the right thigh holster; guns not carried are hidden. Unarmed, nothing shows.
func _show_current() -> void:
	_slung.clear()
	var carried := {}
	for g in guns:
		_ensure_model(g.frame)
		_ensure_item_model(g)
		carried[key_of(g)] = true
	# your guns' colour set (gear/colour_sets.gd, Jan 1): every gun carried, re-tinted when the set changes
	var CS = load("res://scripts/gear/colour_sets.gd")
	var wset: Dictionary = CS.chosen(Gear.profile_load(), "weapons")
	# a gun wearing an ornament takes the ornament's finish instead (gear_store.gd ornaments)
	var finish := {}
	for g in guns:
		if g.orn != "":
			var o := Gear.ornament(g.orn)
			if not o.is_empty():
				finish[key_of(g)] = { "id": "orn:" + String(o.id), "main": o.main, "second": o.second, "metal": o.metal, "glow": o.get("glow", "") }
	for f in _models:
		var gm: Node3D = _models[f]
		var want: Dictionary = finish.get(f, wset)
		if String(gm.get_meta("colour_set", "factory")) != String(want.id):
			CS.tint(gm, want)
	var back_taken := false
	var thigh_taken := false
	for f in _models:
		var m: Node3D = _models[f]
		var place := ""
		var fr := String(m.get_meta("frame", f))
		if not holstered and carried.has(f):
			if f == key_of(gun()):
				place = "hand"
			elif fr in ["SIDEARM", "SMG", "PISTOL"] and not thigh_taken and _thigh_bone >= 0:
				place = "thigh"
				thigh_taken = true
			elif not (fr in ["SIDEARM", "SMG", "PISTOL"]) and not back_taken and _spine_bone >= 0:
				place = "back"
				back_taken = true
		var parent: Node3D = _held if place == "hand" or place == "" else _rack
		if m.get_parent() != parent:
			m.get_parent().remove_child(m)
			parent.add_child(m)
			m.transform = Transform3D.IDENTITY
		m.visible = place != ""
		if place == "back" or place == "thigh":
			_slung[f] = place
		if m.has_meta("laser"):
			(m.get_meta("laser") as Node3D).visible = false
	_place_holsters()

func set_holstered(on: bool) -> void:
	holstered = on
	_show_current()

## the worn weapons from the gear (gear_store.gd loadout): one gun per worn slot, its item's name and power multiplier
func set_loadout(list: Array) -> void:
	if ranked_rules:
		list = list.filter(func(w) -> bool: return String(w.get("slot", "")) != "heavy")     # Trials: no heavy weapon
	if list.is_empty():
		return
	_from_gear = true     # every caller passes gear_store.gd loadout (reload_gear)
	var was := gun().frame if not guns.is_empty() else ""
	guns.clear()
	for w in list:
		var f := Weapons.frame_for(w)
		var g := Weapons.Gun.new(f, Weapons.arch_for(w))
		g.label = String(w.name)
		g.mult = float(w.mult)
		g.element = String(w.get("element", "BALLISTIC")).to_upper()
		g.rarity = String(w.get("rarity", ""))
		g.perks = Weapons.item_perks(String(w.get("id", w.name)), f, g.rarity, String(w.name))
		g.item_id = String(w.get("id", ""))
		# the piece's mod and the legs' Nimble Hands (gear_store.gd MODS, folded into feats by apply_mods)
		var md: Dictionary = Gear.MODS.get(String(w.get("mod", "")), {})
		g.mod = String(w.get("mod", ""))
		g.mag_bonus = float(md.get("mag", 1.0))
		g.reload_bonus = float(md.get("reload", 1.0))
		g.damage_bonus = float(md.get("damage", 1.0))
		g.handling_bonus = float(md.get("handling", 0.0)) + float(feats.get("handling", 0.0))
		g.reload_bonus *= float((feats.get("frame_reload", {}) as Dictionary).get(f, 1.0))     # the artifact's reload perks
		# a relic gun's finished catalyst: its second relic perk, masterworked (gear_store.gd catalysts)
		var full := Gear.find_any(Gear.load_save(), g.item_id) if g.item_id != "" and g.rarity == "exotic" else {}
		# the gun's ranks and reforges (mastery.gd)
		var ranked := Gear.find_any(Gear.load_save(), g.item_id) if g.item_id != "" else {}
		if not ranked.is_empty():
			g.damage_bonus *= Mastery.damage_mult(ranked.item)
			g.set_meta("rank_mult", Mastery.damage_mult(ranked.item))
			# its Fault Mod's rolls (rivens.gd)
			var fb := Rivens.bonus(Gear.load_save(), ranked.item)
			g.damage_bonus *= float(fb.damage)
			g.mag_bonus *= float(fb.mag)
			g.reload_bonus /= maxf(0.2, float(fb.reload))
			g.handling_bonus += float(fb.handling)
		if not full.is_empty() and Gear.catalyzed(full.item):
			var cp := Gear.catalyst_perk(full.item)
			if cp != "" and cp not in g.perks:
				g.perks.append(cp)
			g.handling_bonus += 15.0
			g.damage_bonus *= 1.05
		g.mag = g.mag_max()
		g.reserve = Weapons.start_reserve(f, g.arch)
		g.model = String(w.get("model", ""))
		g.orn = String(w.get("orn", ""))
		g.runes = (w.get("runes", []) as Array).duplicate()
		g.evo = int(w.get("evo", 0))
		guns.append(g)
	if ranked_rules:
		for g in guns:
			g.perks = (g.perks as Array).filter(func(x) -> bool: return not bool(Weapons.PERKS.get(x, {}).get("exotic", false)))
	# the worn melee weapon rides the back (gear_store.gd model_for); the save is read here so every view gets it
	var mw := Gear.worn(Gear.load_save(), "melee")
	melee_model = Gear.model_for(mw)
	_cat_melee = String(mw.id) if Gear.has_catalyst(mw) else ""
	_rank_melee = String(mw.get("id", ""))
	_mount_melee()
	current = 0
	for i in guns.size():
		if guns[i].frame == was:
			current = i
			break
	_show_current()

## draw weapon `i` (the weapon wheel, front/weapon_wheel.gd)
func select_weapon(i: int) -> void:
	if i < 0 or i >= guns.size() or i == current:
		return
	if player and player.rig and player.rig.action and player.rig.action.current() == "reload":
		player.rig.action.stop()
	gun().cancel_reload()
	if gun().ammo != "heavy":
		_last_light = current
	current = i
	gun().draw()
	_show_current()
	_card()

## SWAP tapped. Destiny's three (a gear loadout, at most three guns): back and forth between the primary and the special
## — from the heavy, back to the one held before it; with no second gun it goes to the heavy. A bigger kit (a test's
## bare frames) steps through in order.
func next_weapon() -> void:
	if guns.size() <= 1:
		return
	if guns.size() > 3:
		select_weapon((current + 1) % guns.size())
		return
	var here: String = gun().ammo
	var pick := -1
	if here == "heavy":
		pick = _last_light if _last_light >= 0 and _last_light < guns.size() and _last_light != current else -1
		if pick < 0:
			pick = _first_of(["primary", "special"])
	else:
		# the other of the two light guns (two primaries swap with each other too, as in Destiny)
		pick = _first_of(["special" if here == "primary" else "primary", here])
		if pick < 0:
			pick = _first_of(["heavy"])
	if pick >= 0:
		select_weapon(pick)

## SWAP held: the heavy weapon out (Destiny); held again on it, back to the gun before
func draw_heavy() -> void:
	var h := _first_of(["heavy"])
	if h < 0:
		return
	if h == current:
		next_weapon()
	else:
		select_weapon(h)

## the last primary / special held: where SWAP goes back to from the heavy
var _last_light := -1

func _first_of(kinds: Array) -> int:
	for k in kinds:
		for i in guns.size():
			if i != current and guns[i].ammo == k:
				return i
	return -1

## the three for the HUD (board_hud.gd): [{name, ammo, mag, reserve, current, empty}] in slot order
func hud_weapons() -> Array:
	var out: Array = []
	for k in ["primary", "special", "heavy"]:
		for i in guns.size():
			var g: Weapons.Gun = guns[i]
			if g.ammo == k:
				out.append({ "i": i, "name": g.display_name(), "ammo": k, "mag": g.mag, "reserve": g.reserve, "current": i == current,
					"empty": g.mag + g.reserve <= 0, "category": String(g.def().get("category", g.frame)) })
	return out

## where a round leaves from: the muzzle, or the eye when the muzzle is pushed into a wall (shouldered up against a
## building's corner every round went into the wall at 0 m while the target stood in plain view 10 m off — the Lockdown
## Warden, Nov 29)
func _shot_origin() -> Vector3:
	var from := muzzle()
	if player and player.has_method("eye"):
		var eye: Vector3 = player.eye()
		for b in obstacles:
			if (b as AABB).has_point(from) or (b as AABB).intersects_segment(eye, from):
				return eye
	return from

## the muzzle, world space: 0.8 m down the barrel (-Z: every weapon GLB points its muzzle down -Z), further for the sniper
func muzzle() -> Vector3:
	if _held:
		var dz := 0.8 + float(gun().def().muzzle_dz)
		return _held.global_transform * Vector3(0, 0.07, dz if gun().frame == "BOW" else -dz)
	return player.eye() + Vector3(0, -0.2, 0)

## where the crosshair points: the camera's forward ray, stopped by the first obstacle or target, else far away
func aim_point(cam: Camera3D) -> Vector3:
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	# only what lies past the operator counts: a box between the camera and the operator's shoulder (a wall the camera
	# backed against, a parked car behind) pulled the aim point to the camera and every shot went sideways
	var near := from.distance_to(player.eye()) + 0.4 if player else 1.5
	var best := 400.0
	for b in obstacles:
		var p: Variant = b.intersects_ray(from, dir)
		if p != null:
			var dd := from.distance_to(p)
			if dd > near:
				best = minf(best, dd)
			elif b.has_point(from + dir * (near + 0.1)):
				best = minf(best, near + 0.1)     # the box reaches past the operator: it is the first thing hit
	for t in targets:
		if t.alive():
			var p2: Variant = t.box.intersects_ray(from, dir)
			if p2 != null and from.distance_to(p2) > near:
				best = minf(best, from.distance_to(p2))
	# aim help on a touch screen: a live target within `assist_deg` of the crosshair, nearer than what the ray hits, is
	# where the shot goes (thumbs cannot hold a crosshair on a strafing trooper the way a mouse can)
	if assist_deg > 0.0:
		var pick: Target = null
		var pick_a := deg_to_rad(assist_deg)
		for t in targets:
			if not t.alive():
				continue
			if t.has_meta("cover") or t.has_meta("prop") or t.has_meta("cover_box") or (t.has_meta("roster") and t.get_meta("enemy").team == t.get_meta("roster").operator_team):
				continue     # an ally bot, or a crate
			var c: Vector3 = t.box.get_center()
			var to_c := c - from
			var dc := to_c.length()
			if dc <= near or dc > minf(best + 1.0, 120.0):
				continue
			var a := dir.angle_to(to_c)
			if a < pick_a:
				pick_a = a
				pick = t
		if pick:
			return pick.box.get_center() + Vector3(0, pick.box.size.y * 0.15, 0)
	return from + dir * maxf(best, near + 0.1)

## the weapon card on a swap: name, category, element, perks
func _card() -> void:
	var c := _controls()
	if not c or not c.has_method("toast") or guns.is_empty() or holstered:
		return
	var g: Weapons.Gun = gun()
	var st := Weapons.stats(g.frame, g.mult, g.element, g.perks, g.arch)
	var line := "%s · %s" % [g.display_name().to_upper(), st.category]
	if g.element != "BALLISTIC":
		line += " · " + g.element
	if not (st.perks as Array).is_empty():
		line += " · " + ", ".join(st.perks)
	if not g.runes.is_empty():
		var names: Array = []
		for r in g.runes:
			names.append(String(Gunsmith.RUNES[r].name).replace(" Rune", "").to_upper())
		line += " · RUNES " + " ".join(names)
	c.toast(line)

## aiming: the eased blend, the camera's zoom and the body's slower walk (the stance itself is operator_player.sights)
func _step_ads(dt: float, cam: Camera3D) -> void:
	var c := _controls()
	var want := c != null and c.has_method("ads") and bool(c.ads())
	var g: Weapons.Gun = gun()
	aiming = want and not holstered and g.drawing <= 0.0 and g.reloading <= 0.0 and not (close and close.busy())
	ads = move_toward(ads, 1.0 if aiming else 0.0, dt / maxf(g.ads_time(), 0.05))
	_still_ads = _still_ads + dt if ads >= 1.0 else 0.0
	if player:
		player.ads_blend = ads
		if "sights" in player:
			player.sights = ads > 0.5
	if cam and is_instance_valid(cam):
		if _base_fov <= 0.0:
			_base_fov = cam.fov
		# the mover's pace kick (operator_player.gd fov_kick: sprint / tactical sprint / slide) rides under the sights' zoom
		var kick := 0.0
		if player and "fov_kick" in player:
			player.fov_by_gun = true
			kick = float(player.fov_kick)
		cam.fov = lerpf(_base_fov, _base_fov * float(g.def().get("zoom", 0.8)), ads) + kick

var recoil_ctl: Node3D
var _recoil_frame := ""
var _recoil_yaw_applied := 0.0

## the owner's controller each frame: the drawn gun's pattern loaded when it changes; its recoil added to the mover's
## pitch (`recoil`, an offset over the player's own aim) and yaw (by the change, so it springs back too); the look
## slowed down the sights; the HUD fed (the crosshair reads the spread, the hit feedback the camera)
func _step_recoil(dt: float, cam: Camera3D) -> void:
	if recoil_ctl == null:
		return
	var g: Weapons.Gun = gun()
	var key := g.frame + "/" + g.arch
	if key != _recoil_frame:
		_recoil_frame = key
		var d: Dictionary = g.def()
		# the gun's own cone (its shots' spread is a normal spread of `spread` rad: ~2 sigma holds most of them)
		var hip := rad_to_deg(float(d.spread) * 2.0)
		recoil_ctl.configure(g.frame, hip, hip * float(d.ads_spread))
	recoil_ctl.step(dt)
	if player:
		var cur: Vector2 = recoil_ctl._current_recoil
		if "recoil" in player:
			player.recoil = deg_to_rad(cur.y)
		if "cam_yaw" in player:
			var y := deg_to_rad(cur.x)
			player.cam_yaw -= y - _recoil_yaw_applied     # + yaw is to the right; the mover's yaw turns left
			_recoil_yaw_applied = y
		if "ads_look" in player:
			player.ads_look = recoil_ctl.get_look_sensitivity_multiplier()
	var c := _controls()
	if c and c.has_method("feed_weapon"):
		c.feed_weapon(recoil_ctl, cam if cam and is_instance_valid(cam) else null)

func step(dt: float, cam: Camera3D, trigger: bool, reload: bool, moving_speed: float) -> void:
	warm += dt
	_momentum_t = maxf(0.0, _momentum_t - dt)
	# Slide Load (a set's 4-piece perk): a slide's start reloads the gun in hand from its reserve
	var sliding := player != null and "slide_t" in player and float(player.slide_t) > 0.0
	if sliding and not _was_sliding and has_set_perk("slide_reload"):
		_top_up(gun(), 1.0)
	_was_sliding = sliding
	_brass_wait = maxf(_brass_wait - dt, 0.0)
	# primary ammo never runs dry (Destiny): the bag holds at least a magazine behind the one loaded
	for pg in guns:
		if pg.ammo == "primary" and pg.reserve < pg.mag_max():
			pg.reserve = pg.mag_max()
	_step_bricks(dt)
	_gun_kick = move_toward(_gun_kick, 0.0, dt * 9.0)
	_step_ads(dt, cam)
	_step_recoil(dt, cam)
	if player and "armed_pose" in player:
		player.armed_pose = not holstered
	_assist(dt, cam, moving_speed)
	_aim_cam = cam
	_point_gun(cam)
	if holstered:
		trigger = false
		reload = false
	if reload and gun().reload():
		_reload_heard()
	for t in targets:
		t.since += dt
		t.stun = maxf(0.0, t.stun - dt)
		t.mark = maxf(0.0, t.mark - dt)
		t.weaken = maxf(0.0, t.weaken - dt)
		t.slow = maxf(0.0, t.slow - dt)
		if t.slow <= 0.0:
			t.cryo_hits = 0
		if t.burn > 0.0:
			t.burn -= dt
			if t.alive():
				t.take(t.burn_dps * dt, true)
				if t.hp <= 0.0:
					_down_target(t, t.box.get_center(), false)
		if t.shield_max > 0.0 and t.alive() and t.since > SHIELD_DELAY and t.shield < t.shield_max:
			t.shield = minf(t.shield_max, t.shield + SHIELD_RATE * dt)
	# a glaive in hand makes the melee its blade's; a heavy sword's trigger swings it (Jan 1 19:13)
	if close:
		var gs := Weapons.spec(gun().frame, gun().arch)
		close.hold_mult = float(gs.get("melee_mult", 1.0))
		close.hold_reach = float(gs.get("melee_reach", 0.0))
	if gun().frame == "HEAVY_SWORD":
		_sword_step(trigger)
		trigger = false
	var was_reloading := gun().reloading > 0.0
	var empty_before := gun().mag <= 0
	if close and close.busy():
		trigger = false     # a swing, a dodge or the guard holds the trigger
	trigger = _sprint_to_fire(dt, trigger)
	var n := gun().step(dt, trigger)
	if trigger and empty_before and not was_reloading and gun().reloading > 0.0:
		Sound.sfx("dry", -6.0)
	if not was_reloading and gun().reloading > 0.0:
		# every reload is heard (the button, an empty trigger, the auto-reload), the big guns with the heavy clunk
		_reload_heard()
		_drop_mag()
		var cc := _controls()
		if cc and cc.has_method("drop_ads"):
			cc.drop_ads()
		# the gun's own reload on the body (combat_clips.gd RELOADS), stretched to its reload time
		if player and player.rig and player.rig.has_method("act_reload") and not (player.rig.action and player.rig.action.busy() and player.rig.action.current() != "reload"):
			player.rig.act_reload(gun().frame, gun().reload_full)
	# ammo synthesis used from the character screen (collections.gd): a brick's rounds into the carried guns of its kind
	if not Collections.pending.is_empty():
		var left: Array = []
		for kind in Collections.pending:
			if take_brick(String(kind)):
				synthesized += 1
			else:
				left.append(kind)          # the guns are full: it waits until they have room
		Collections.pending = left
	# the magazine seating as the reload finishes
	if _reload_seat and gun().reloading <= 0.0:
		_reload_seat = false
		if RELOAD_CUES.get(gun().frame, "reload") != "":
			Sound.sfx("gun_mech", -8.0, 0.05)
	_place_holsters()
	if ordnance:
		ordnance.step(dt)
	_step_grenades(dt, cam)
	_step_grapple(cam)
	if close:
		close.step(dt, cam)
	for i in n:
		var cue: String = SHOT_CUES.get(gun().frame, "rifle")
		if cue != "":
			if gun().frame == "BOW":
				Sound.sfx(cue, -8.0, 0.05)
			else:
				Sound.gun(cue, -2.0)      # the shot with the action cycling under it (audio.gd)
				# the brass: every spent case rings on the ground a beat later (_eject), one ring at a time
				if CASINGS.has(gun().frame) and _brass_wait <= 0.0 and is_inside_tree():
					_brass_wait = 0.11
					brass += 1
					get_tree().create_timer(0.38 + _rng.randf() * 0.12).timeout.connect(func(): Sound.sfx("shell_drop", -19.0, 0.12))
		if gun().frame != "BOW":
			_muzzle_flash(cam)
		if gun().def().has("projectile"):
			_launch(cam)
			continue
		for k in Weapons.pellets(gun().frame, gun().arch):
			_fire_one(cam, moving_speed)
		if not gun().def().has("draw"):
			_eject(cam)
	# tracers and the flash fade
	var keep: Array = []
	for tr in _tracers:
		tr.t -= dt
		if tr.t <= 0.0:
			if tr.has("casing"):
				_casings -= 1
			if tr.has("mag"):
				_mags -= 1
			if tr.has("debris"):
				_debris_n -= 1
			tr.node.queue_free()
		else:
			if tr.has("vel"):
				# a droplet falls; a casing tumbles, lands and lies there; a splash just fades over its life
				var v: Vector3 = tr.vel
				var nd := tr.node as Node3D
				if v != Vector3.ZERO:
					v.y -= 9.8 * dt
					nd.global_position += v * dt
					if tr.has("spin"):
						nd.rotation += Vector3(tr.spin) * dt
						if nd.global_position.y <= float(tr.floor) + 0.02 and v.y < 0.0:
							nd.global_position.y = float(tr.floor) + 0.02
							v = Vector3(v.x * 0.4, -v.y * 0.25, v.z * 0.4) if absf(v.y) > 0.6 else Vector3.ZERO
							if v == Vector3.ZERO:
								nd.rotation = Vector3(PI * 0.5, nd.rotation.y, 0)
					tr.vel = v
				(tr.node as MeshInstance3D).transparency = 1.0 - clampf(tr.t / float(tr.life), 0.0, 1.0) if not tr.has("spin") else (0.0 if tr.t > 1.2 else 1.0 - tr.t / 1.2)
			else:
				(tr.node as MeshInstance3D).transparency = 1.0 - clampf(tr.t / 0.09, 0.0, 1.0)
			keep.append(tr)
	_tracers = keep
	if _flash:
		_flash_t -= dt
		_flash.visible = _flash_t > 0.0
	for t in targets:
		if not t.alive() and not (t.has_meta("cover_box") or t.has_meta("prop")):
			t.down -= dt
			if t.down <= 0.0:
				t.hp = t.max_hp
				t.shield = t.shield_max
				if t.node:
					t.node.visible = true
func _fire_one(cam: Camera3D, moving_speed: float) -> void:
	shots_fired += 1
	warm = 0.0
	player.combat_hold = 1.5
	var d: Dictionary = gun().def()
	var from := _shot_origin()
	var to := aim_point(cam)
	var dir := (to - from).normalized()
	if grenades and not grenades.live.is_empty():
		grenades.part_smoke_line(from, to)     # a bullet through smoke leaves a thread of clear air
	# standing still steadies the gun toward its aimed spread; running opens it to the hip spread
	var steady := clampf(moving_speed / 5.4, 0.0, 1.0)
	var spread := float(d.spread) * lerpf(float(d.ads_spread), 1.0, steady)
	# down the sights the gun holds its aimed spread (a little looser on the move); the string's bloom opens it a touch
	spread = lerpf(spread, float(d.spread) * float(d.ads_spread) * (1.0 + 0.4 * steady), ads)
	spread *= lerpf(1.0, float(feats.get("ads_spread", 1.0)), ads)    # the Deadeye holds steadier down the sights
	if player and bool(player.get("blind_fire")):
		spread = spread * 2.5 + 0.03      # fired blind over the cover: wide
	# the string's bloom (the owner's controller): each shot opens the cone, it settles once the trigger rests
	if recoil_ctl:
		spread += deg_to_rad(recoil_ctl.bloom_deg()) * 0.5
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir)
	dir = (dir + side * _rng.randfn(0.0, spread) + up * _rng.randfn(0.0, spread)).normalized()
	_kick()
	# (the body squares up to where it shoots through combat_hold: operator_player.gd turns it to the camera's aim at its
	# own rate. It used to be yanked 60% of the way to each bullet's line here — a line from the muzzle off the shoulder,
	# with the shot's spread in it — so every shot of a burst twitched the body ~25° and it eased back: the owner's Dec 26
	# "stiff … shooting")
	# the first thing along the bolt: an obstacle or a target
	var dist := 400.0
	var hit_t: Target = null
	var hit_box := AABB()
	for b in obstacles:
		var p: Variant = b.intersects_ray(from, dir)
		if p != null and from.distance_to(p) < dist:
			dist = from.distance_to(p)
			hit_box = b
	for t in targets:
		if not t.alive():
			continue
		var p2: Variant = t.box.intersects_ray(from, dir)
		# a tie goes to the target: destructible cover sits in the obstacle list too (the bots' sight lines), with the
		# very same box
		if p2 != null and from.distance_to(p2) <= dist + (0.02 if t.has_meta("cover_box") else 0.001):
			dist = from.distance_to(p2)
			hit_t = t
			hit_box = t.box
	var end := from + dir * dist
	_hit_normal = box_normal(hit_box, end) if hit_box.size != Vector3.ZERO else -dir
	# no bullet line (owner, Jan 2: "drop the bullet line"): the muzzle flash, the case and the impact tell the shot
	# destructible cover: the street's (`cover_box`, gunplay.add_cover) and Killbox's props (`prop`, arena_view.gd)
	var cover := hit_t != null and (hit_t.has_meta("cover_box") or hit_t.has_meta("prop"))
	if cover:
		material_hit(cover_material(hit_t), end, _hit_normal, hit_t.get_meta("cover_color", hit_t.get_meta("blood", Color(0.5, 0.5, 0.5))))
		_mark(hit_t, end, _hit_normal)
	elif hit_t == null or hit_t.shield <= 0.0:
		spark(end, hit_t != null, Color(hit_t.get_meta("blood", Color(0.85, 0.1, 0.08))) if hit_t != null else Color.WHITE)
	if hit_t == null and dist < 399.0:
		struck.emit(end, _hit_normal)
	if hit_t == null and gun().frame == "HEAVY":
		_debris(end, 6, Color(0.42, 0.4, 0.38), 0.12)     # a cannon round throws up chunks of whatever it hit
	# the round's sound where it lands (Dec 30 sound pass): a wall, a car, a tree, the dirt, the water, glass, a body
	if dist < 399.0:
		var mat := impact_surface(hit_t, hit_box, end, _hit_normal)
		# a vehicle the round struck: its tyre, its glass or its body (driving/vehicle_damage.gd, owner Jan 1)
		if hit_t == null and is_inside_tree():
			var vd: RefCounted = VehicleDamage.find_at(get_tree(), end)
			if vd:
				var what: String = vd.shot(end, Weapons.damage(gun().frame, dist, false, gun().arch) * gun().damage_mult())
				mat = "glass" if what == "glass" else ("" if what == "tyre" else "metal")
		if mat != "":
			last_impact = mat
			Sound.sfx_at("impact_" + mat, end, from, -6.0 if mat != "flesh" else -9.0)
	if hit_t:
		# cover has no head, counts no kill and scavenges nothing; it stays down once broken
		var head := not cover and end.y > hit_t.box.position.y + hit_t.box.size.y * 0.82
		var g: Weapons.Gun = gun()
		var el := Weapons.element_of(g.element)
		var dmg: float = Weapons.damage(g.frame, dist, head, g.arch) * g.damage_mult() * (MARK_MULT if hit_t.mark > 0.0 else 1.0)
		if g.def().has("draw"):
			dmg *= g.last_charge
		if not cover:
			if hit_t.shield <= 0.0:
				dmg *= float(el.unshielded)
			if hit_t.weaken > 0.0:
				dmg *= 1.2
			if head and g.has_perk("box_breathing") and _still_ads >= 1.0:
				dmg *= 1.3
				_still_ads = 0.0
			dmg *= g.on_hit(head)
			dmg *= _runes(hit_t, g, end)
			# the hidden class / techniques (feats.gd): Deadeye and Crown Shot on the head, Last Stand and the Bulwark's weight
			if head:
				dmg *= float(feats.get("head", 1.0))
			dmg *= feat_out() * float(feats.get("weapon_damage", 1.0))     # the armour sets' bonus (gear_store.gd apply_sets)
			dmg *= float((feats.get("frame_damage", {}) as Dictionary).get(gun().frame, 1.0))     # the artifact's weapon perks
			if _momentum_t > 0.0:
				dmg *= 1.15     # Momentum (a set's 4-piece perk): a kill's damage surge
		var energy: bool = g.frame == "FUSION" or g.element != "BALLISTIC"
		var shield_k: float = float(el.shield) if g.element != "BALLISTIC" else 1.5
		var matched := shield_matches(hit_t, g.element)
		if matched:
			energy = true
			shield_k *= 2.0     # the shield's own element strips it twice as fast (owner's spec, Dec 25)
		var res: Dictionary = hit_t.take(dmg, energy, shield_k)
		if not cover:
			_element(hit_t, g, end)
		if float(res.shield) > 0.0:
			_shield_flash(hit_t, bool(res.broke))
			if hit_t.has_meta("shield_fx") and is_instance_valid(hit_t.get_meta("shield_fx")):
				hit_t.get_meta("shield_fx").flash_at(end, hit_t.shield / maxf(hit_t.shield_max, 0.001))
			if bool(res.broke) and matched:
				shield_burst(hit_t, g.element)
		if cover:
			if hit_t.alive() and hit_t.has_meta("cover_box"):
				fracture_hit(hit_t, end, dmg, Fracture.SPLASH, dir)
			if not hit_t.alive():
				if hit_t.has_meta("cover_box"):
					_break_cover(hit_t)
				else:
					# a Killbox prop: arena_view.gd takes it out of arena.boxes() on `killed`
					hit_t.hp = 0.0
					hit_t.down = INF
					if hit_t.node:
						hit_t.node.visible = false
					debris(hit_t.box.get_center(), hit_t.box.size, Color(hit_t.get_meta("blood", Color(0.7, 0.65, 0.55))))
					Sound.sfx_at("debris", end, from, -4.0)
					killed.emit(hit_t)
			return
		hits_landed += 1
		hit.emit(hit_t, dmg, head)
		Sound.sfx_at("headshot" if head else "hit", end, from, -3.0)
		if hit_t.hp <= 0.0:
			_down_target(hit_t, end, head)
		# a railgun slug or a heavy sniper round goes on through: the next bodies along the same line, short of a wall
		var pierce := int(g.def().get("pierce", 0))
		if pierce > 0:
			_pierce(from, dir, hit_t, pierce, dmg * 0.85)

## the bodies behind the first one along a piercing bolt, up to `n` more, each taking `dmg` (body shots), stopping at a wall
func _pierce(from: Vector3, dir: Vector3, first: Target, n: int, dmg: float) -> void:
	var wall := 400.0
	for b in obstacles:
		var p: Variant = b.intersects_ray(from, dir)
		if p != null and not (first and b == first.box):
			var dd := from.distance_to(p)
			if dd > from.distance_to(first.box.get_center()) + 0.5:
				wall = minf(wall, dd)
	var along: Array = []
	for t in targets:
		if t == first or not t.alive() or t.has_meta("cover_box") or t.has_meta("prop"):
			continue
		var p2: Variant = t.box.intersects_ray(from, dir)
		if p2 != null and from.distance_to(p2) < wall:
			along.append([from.distance_to(p2), t])
	along.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(n, along.size()):
		var t2: Target = along[k][1]
		t2.take(dmg, false, 1.5)
		hits_landed += 1
		hit.emit(t2, dmg, false)
		var at: Vector3 = from + dir * float(along[k][0])
		spark(at, true, Color(t2.get_meta("blood", Color(0.85, 0.1, 0.08))))
		if t2.hp <= 0.0:
			_down_target(t2, at, false)

## a foe down to a gun: the count, the sound, the resupply, the perks that feed on kills (and burst on precision ones)
func _down_target(t: Target, at: Vector3, head: bool) -> void:
	t.hp = 0.0
	t.down = 5.0
	t.burn = 0.0
	if t.node:
		t.node.visible = false
	kills += 1
	Sound.sfx_at("down", at, player.position if player else at, -4.0)
	scavenge(t)
	drop_bricks(t, at)
	if not guns.is_empty():
		var g: Weapons.Gun = gun()
		g.on_kill(head)
		if head and ordnance and (g.has_perk("firefly") or g.has_perk("dragonfly")):
			ordnance.pop(t.box.get_center(), 3.0 if g.has_perk("firefly") else 4.0, 40.0)
		if g.runes.has("REAP") and roster and float(roster.down) <= 0.0:
			roster.hull = minf(float(roster.hull_max), float(roster.hull) + Gunsmith.REAP_HEAL)
		if g.has_perk("devour") and roster and float(roster.down) <= 0.0:
			roster.hull = minf(float(roster.hull_max), float(roster.hull) + 25.0)
			roster.shield = float(roster.shield_max)
	_feat_kill(t, "GUN", head)
	killed.emit(t)

## the gun's kick (weapons.gd recoil_kick): up into the camera's pitch, which settles back, and a sideways drift into
## its yaw, which stays (the pattern to learn and pull against)
##
## Recoil control (Dec 3): crouched the kick is a fifth less (CoD's crouch-spray); and on top of the aim's kick a VISUAL
## kick that never moves the aim — the gun in hand punches back and its muzzle rises (`_gun_kick`), the camera rolls a
## hair (operator_player.gd visual_kick) — so a gun feels heavy without being harder to hold on target
const GUN_PUNCH := { "HEAVY_SNIPER": 1.0, "RAILGUN": 1.0, "COMBAT_SHOTGUN": 0.9, "AUTO_SHOTGUN": 0.7, "MINIGUN": 0.4, "PULSE": 0.5, "TRACE": 0.15, "SNIPER": 1.0, "SHOTGUN": 1.0, "HEAVY": 1.0, "FUSION": 0.8, "LMG": 0.55, "AUTO": 0.45, "SMG": 0.35, "SIDEARM": 0.6, "PISTOL": 0.6 }
var _gun_kick := 0.0
## the gun's sway (owner, Dec 5, after an ADS-sway sketch): turning the camera, the gun in hand trails the turn a touch
## and tilts into it, then springs back; a quarter of that down the sights so the aim stays steady
var _sway := Vector2.ZERO        # x: yaw lag, y: pitch lag (radians)
var _sway_prev := Vector3.ZERO   # last frame's camera forward

func _kick() -> void:
	var g: Weapons.Gun = gun()
	# the camera's kick is the owner's controller's pattern (_step_recoil adds it to the aim); without one, the old kick
	if recoil_ctl:
		var before: Vector2 = recoil_ctl._target_recoil
		recoil_ctl.register_shot()
		# kept from before: crouched the kick is a fifth less (Dec 3), and a stability perk steadies it
		var m := 1.0 - clampf(g.stability_bonus(), 0.0, 40.0) / 100.0
		if "crouched" in player and bool(player.crouched):
			m *= 0.8
		recoil_ctl._target_recoil = before + (recoil_ctl._target_recoil - before) * m
	else:
		var k := Weapons.recoil_kick(g.frame, g.shot_i, ads > 0.5, g.stability_bonus(), g.arch)
		if "crouched" in player and bool(player.crouched):
			k *= 0.8
		player.recoil = minf(player.recoil + k.y, 0.25)
		player.cam_yaw += k.x * 0.6
	var punch := float(GUN_PUNCH.get(g.frame, 0.5))
	_gun_kick = minf(1.0, _gun_kick + punch)
	# the owner's rig (Dec 26, player/game_feel_rig.gd): the gun kicks back and its muzzle rises on his springs, a touch of
	# trauma shakes the view — his defaults scaled by the frame's punch, the shake far smaller down the sights (his notes:
	# "Shots feel punchy without making sustained ADS/aiming nauseating")
	var rig: Variant = player.get("feel_rig")
	if rig != null:
		rig.add_shot_recoil(0.06 * punch, 0.045 * punch, 0.015 * punch, 0.18 * punch * (0.3 if ads > 0.5 else 1.0))
	if player.has_method("visual_kick"):
		player.visual_kick((0.004 + 0.008 * punch) * (1.0 if randf() < 0.5 else -1.0) * (0.6 if ads > 0.5 else 1.0))

## a rocket or a grenade-launcher shell: launched along the crosshair from the muzzle, flown by the ordnance node
func _launch(cam: Camera3D) -> void:
	shots_fired += 1
	warm = 0.0
	player.combat_hold = 1.5
	var g: Weapons.Gun = gun()
	var from := _shot_origin()
	var dir := (aim_point(cam) - from).normalized()
	var proj: Dictionary = g.def().projectile
	if String(proj.kind) == "gl":
		dir = (dir + Vector3(0, 0.12, 0)).normalized()     # a lob over the crosshair, the shell drops onto it
	_kick()
	var dmg: float = Weapons.BASE_DAMAGE * float(g.def().damage) * g.damage_mult()
	ordnance.fire_launch(from, dir, proj, dmg, { "cluster": g.has_perk("cluster_bomb") })

## the element's mark on a hit (weapons.gd ELEMENTS): burn, a jolt arcing on, weaken, chill → freeze; Tempest arcs too
func _element(t: Target, g: Weapons.Gun, at: Vector3) -> void:
	var el := Weapons.element_of(g.element)
	if el.has("burn"):
		t.burn = float(el.burn_s)
		t.burn_dps = float(el.burn)
	if el.has("weaken"):
		t.weaken = float(el.weaken_s)
	if el.has("slow"):
		t.slow = float(el.slow_s)
		t.cryo_hits += 1
		if t.cryo_hits >= int(el.freeze_at):
			t.cryo_hits = 0
			t.stun = maxf(t.stun, float(el.freeze_s))
			_dot(at, Color(0.7, 0.95, 1.0), 0.45, 0.6)
	var jumps := int(el.get("chain_n", 0)) if el.has("chain") and randf() < 0.35 else 0
	if g.has_perk("tempest"):
		jumps = maxi(jumps, 2)
	if jumps > 0:
		_chain(t, Weapons.BASE_DAMAGE * float(g.def().damage) * g.damage_mult() * 0.35, jumps, float(el.get("chain_r", 5.0)))

## the gun's runes on a bolt that landed (gear/gunsmith.gd hit): returns the extra damage factor and sets off the
## chain, burst, freeze, spores or flash they call for
func _runes(t: Target, g: Weapons.Gun, at: Vector3) -> float:
	if g.runes.is_empty():
		return 1.0
	g.rune_hits += 1
	var tough := t.max_hp >= 150.0 or t.has_meta("boss")
	var r := Gunsmith.hit(g.runes, g.rune_hits, t.slow > 0.0 or t.stun > 0.0, tough)
	var base := Weapons.BASE_DAMAGE * float(g.def().damage) * g.damage_mult()
	if int(r.chain) > 0:
		_chain(t, base * 0.45, int(r.chain), 7.0)
	if bool(r.burst):
		if ordnance:
			ordnance.pop(at, 3.0, base * 1.2)
		_dot(at, Color(1.0, 0.5, 0.2), 0.7, 0.5)
	if bool(r.freeze):
		t.stun = maxf(t.stun, 1.2)
		t.slow = maxf(t.slow, 2.5)
		_dot(at, Color(0.7, 0.95, 1.0), 0.5, 0.6)
	if bool(r.bloom) or bool(r.stun):
		var reach := 3.0 if bool(r.bloom) else 4.0
		for o in targets:
			if not o.alive() or o.has_meta("cover_box") or o.has_meta("prop") or o.box.get_center().distance_to(at) > reach:
				continue
			if o.has_meta("roster") and o.get_meta("enemy").team == o.get_meta("roster").operator_team:
				continue
			if bool(r.bloom):
				o.burn = maxf(o.burn, 3.0)
				o.burn_dps = maxf(o.burn_dps, base * 0.25)
			if bool(r.stun):
				o.stun = maxf(o.stun, 1.0)
		_dot(at, Color(0.55, 1.0, 0.4) if bool(r.bloom) else Color(1.0, 0.92, 0.5), reach * 0.3, 0.5)
	return float(r.mult)

## an arc leaps from `from` to the nearest live foes in reach, one after another
func _chain(from: Target, dmg: float, jumps: int, reach: float) -> void:
	var at := from.box.get_center()
	var done := [from]
	for j in jumps:
		var best: Target = null
		var bd := reach
		for t in targets:
			if done.has(t) or not t.alive() or t.has_meta("cover_box") or t.has_meta("prop"):
				continue
			if t.has_meta("roster") and t.get_meta("enemy").team == t.get_meta("roster").operator_team:
				continue
			var d := t.box.get_center().distance_to(at)
			if d < bd:
				bd = d
				best = t
		if best == null:
			return
		var to := best.box.get_center()
		tracer(at, to, Color(0.5, 0.9, 1.0))
		best.take(dmg, true)
		best.stun = maxf(best.stun, 0.4)
		hit.emit(best, dmg, false)
		if best.hp <= 0.0:
			_down_target(best, to, false)
		done.append(best)
		at = to

## the grenades: J / K on the desk, GRENADE / ⟳ on the phone (touch_controls.gd, found by its group), and the HUD line
func _step_grenades(dt: float, cam: Camera3D) -> void:
	if not grenades:
		return
	var c: Node = controls
	if c == null and is_inside_tree():
		c = get_tree().get_first_node_in_group("touch_controls")
	var throw := false
	var cyc := false
	if c:
		throw = c.take_grenade() and grenades_on and not holstered
		cyc = c.take_cycle_grenade()
	grenades.step(dt, cam, throw, cyc)
	if strikes and not holstered:
		strikes.step(dt)
	if companion:
		companion.step(dt)
	if skywing:
		skywing.step(dt)
	if c:
		c.show_grenade(grenades.hud() if grenades_on and not holstered else {})

## the grapple (operator_player.gd grapple_to): the GRAPPLE button / G anchors it on the first box within
## GRAPPLE_RANGE along the crosshair (never on a trooper) and reels the operator there; the cable is drawn from the
## hand while it pulls
const GRAPPLE_RANGE := 34.0
var _cable: MeshInstance3D

func _step_grapple(cam: Camera3D) -> void:
	var c: Node = controls
	if c == null and is_inside_tree():
		c = get_tree().get_first_node_in_group("touch_controls")
	if c and c.has_method("take_grapple") and c.take_grapple() and player and player.has_method("grapple_to"):
		var anchor := _grapple_anchor(cam)
		if anchor == Vector3.INF or not player.grapple_to(anchor):
			if c.has_method("toast"):
				c.toast("No anchor in reach" if anchor == Vector3.INF else "")
	if player and player.has_method("grappling") and player.grappling():
		if _cable == null:
			_cable = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.03, 0.03, 1.0)
			_cable.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.9, 0.95, 1.0)
			m.emission_enabled = true
			m.emission = Color(0.5, 0.8, 1.0)
			m.emission_energy_multiplier = 2.0
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_cable.material_override = m
			_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_cable)
		var from: Vector3 = player.global_position + Vector3(0, 1.3, 0)
		var to: Vector3 = player.grapple_anchor
		var len := from.distance_to(to)
		_cable.visible = len > 0.1
		if len > 0.1:
			_cable.global_position = (from + to) * 0.5
			_cable.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
			_cable.scale = Vector3(1, 1, len)
	elif _cable:
		_cable.visible = false

## the first box face the crosshair ray meets within range, past the operator; INF when nothing is in reach
func _grapple_anchor(cam: Camera3D) -> Vector3:
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var near := from.distance_to(player.eye()) + 0.4 if player else 1.5
	var best := GRAPPLE_RANGE + near
	var hit := Vector3.INF
	for b in obstacles:
		var p: Variant = b.intersects_ray(from, dir)
		if p != null:
			var dd := from.distance_to(p)
			if dd > near and dd < best:
				best = dd
				hit = p
	return hit

## grenade damage on a Target (grenades.gd): the same hit / killed path as a bolt, so tallies, kills and drops follow
func grenade_hit(t: Target, dmg: float, at: Vector3) -> void:
	if not t.alive():
		return
	dmg *= MARK_MULT if t.mark > 0.0 else 1.0
	dmg *= float(feats.get("grenade_damage", 1.0)) * feat_out()
	var res: Dictionary = t.take(dmg, false)
	if float(res.shield) > 0.0:
		_shield_flash(t, bool(res.broke))
	hit_kind = "GRENADE"
	hit.emit(t, dmg, false)
	hit_kind = ""
	if t.hp <= 0.0:
		t.hp = 0.0
		t.down = 5.0
		if t.node:
			t.node.visible = false
		kills += 1
		Sound.sfx_at("down", at, player.position if player else at, -4.0)
		scavenge(t)
		_feat_kill(t, "GRENADE", false)
		killed.emit(t)

## a melee blow (close_combat.gd): the same hit / killed path as a bolt, plus the shove and the poise it carries
func melee_hit(t: Target, dmg: float, at: Vector3, knock_v: Vector3, poise: float, heavy_blow := false, energy := false) -> void:
	if not t.alive():
		return
	dmg *= MARK_MULT if t.mark > 0.0 else 1.0
	dmg *= feat_out()
	var res: Dictionary = t.take(dmg, energy)
	if float(res.shield) > 0.0:
		_shield_flash(t, bool(res.broke))
	t.knock += knock_v
	t.impact += poise
	t.heavy = t.heavy or heavy_blow
	hits_landed += 1
	hit_kind = "MELEE"
	hit.emit(t, dmg, false)
	hit_kind = ""
	spark(at, true, Color(t.get_meta("blood", Color(0.85, 0.1, 0.08))))
	Sound.sfx_at("hit", at, player.position if player else at, -2.0)
	if t.hp <= 0.0:
		t.hp = 0.0
		t.down = 5.0
		if t.node:
			t.node.visible = false
		kills += 1
		Sound.sfx_at("down", at, player.position if player else at, -4.0)
		scavenge(t)
		if not guns.is_empty():
			gun().on_kill(false, true)
		_feat_kill(t, "FINISHER" if close and close.phase == "finisher" else "MELEE", false)
		killed.emit(t)

## CoD's sprint-to-fire: a trigger pulled at a sprint drops the sprint (and a tactical sprint) and fires once the gun is up —
## the gun's sprint-out time by its handling (feel.gd), longer out of a tactical sprint
func _sprint_to_fire(dt: float, trigger: bool) -> bool:
	var pressed := trigger and not _trig_was
	_trig_was = trigger
	if trigger and player and "fire_hold" in player and not holstered:
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		if pressed and speed > 6.0:
			_sprint_out = Feel.sprint_out(float(gun().def().get("handling", 50)), bool(player.tactical))
		player.fire_hold = 0.35
		player.tac_stop()
	if _sprint_out > 0.0:
		_sprint_out = maxf(0.0, _sprint_out - dt)
		return false
	return trigger

## leaving a fight: what the hidden classes / techniques counted is written down, and the next view reads the profile fresh
func _exit_tree() -> void:
	flush_catalysts()
	# the companion's ranks from this fight
	if companion and companion.xp != companion._saved_xp:
		var pr := Gear.profile_load()
		if companion.save_xp(pr):
			Gear.profile_save(pr)
	Feats.forget()

## what the hidden class / techniques add to everything the operator deals now (feats.gd out_mult: Last Stand under
## 20% hull, the Bulwark's 6% per 100 hull carried)
func feat_out() -> float:
	if feats.is_empty() or roster == null:
		return 1.0
	var hm := maxf(float(roster.hull_max), 1.0)
	return Feats.out_mult(feats, float(roster.hull) / hm, hm)

## a hostile downed by the operator: the hidden classes and techniques count it (feats.gd), and it may salvage alloy.
## Only real foes count — a Killbox prop, broken cover or a range target does not.
## relic catalysts' kills not yet written to the gear save: {item id: n} (flushed every ten, and on leaving)
var _cat_kills := {}
var _cat_melee := ""     # the worn relic blade's id, when it has a catalyst
var _cat_unsaved := 0

func _melee_mult(d: Dictionary) -> float:
	var mw := Gear.worn(d, "melee")
	return Mastery.damage_mult(mw) * float(Rivens.bonus(d, mw).damage)

## a kill ranks the weapon that made it (mastery.gd); written with the catalysts' kills
var _rank_kills := {}
var _parts := {}           # foundry parts picked up, not yet in the save
var _fault_kills: Array = []     # [frame, head] kills not yet counted on the Fault Mods
var unveiled := 0          # (tests)
var _rank_melee := ""
var rank_ups := 0          # (tests)
func _rank_kill(kind: String) -> void:
	var id := ""
	if kind == "GUN" and not guns.is_empty():
		id = gun().item_id
	elif kind in ["MELEE", "FINISHER"]:
		id = _rank_melee
	if id == "":
		return
	_rank_kills[id] = int(_rank_kills.get(id, 0)) + 1
	_cat_unsaved += 1

func _catalyst_kill(kind: String) -> void:
	_rank_kill(kind)
	var id := ""
	if kind == "GUN" and not guns.is_empty() and gun().rarity == "exotic":
		id = gun().item_id
	elif kind in ["MELEE", "FINISHER"]:
		id = _cat_melee
	if id != "":
		_cat_kills[id] = int(_cat_kills.get(id, 0)) + 1
		_cat_unsaved += 1
	if _cat_unsaved >= 10:
		flush_catalysts()

## writes the pending catalyst kills to the gear save; a catalyst finished shows a toast and the gun reloads with it
func flush_catalysts() -> void:
	if _cat_kills.is_empty() and _rank_kills.is_empty() and _parts.is_empty() and _fault_kills.is_empty():
		return
	var d := Gear.load_save()
	var fault_done: Array = []
	for fk in _fault_kills:
		for fid in Rivens.note_kill(d, String(fk[0]), bool(fk[1])):
			fault_done.append(Rivens.text(Rivens.find(d, fid)))
	_fault_kills.clear()
	unveiled += fault_done.size()
	for k in _parts:
		Foundry.add_part(d, String(k), int(_parts[k]))
	_parts.clear()
	var done: Array = []
	for id in _cat_kills:
		if Gear.add_catalyst_kills(d, String(id), int(_cat_kills[id])):
			done.append(String(Gear.find_any(d, String(id)).item.name))
	# the ranks: a rank gained shows, rank 30 says it can be reforged
	var ups: Array = []
	if not _rank_kills.is_empty():
		var pr := Gear.profile_load()
		for id in _rank_kills:
			var r := Mastery.add_kills(d, pr, String(id), int(_rank_kills[id]))
			if not r.is_empty() and int(r.rank) > int(r.rank_before):
				rank_ups += 1
				ups.append("%s · RANK %d%s" % [String(r.name).to_upper(), int(r.rank), "  —  MAX: it can be reforged" if r.maxed else ""])
		Gear.profile_save(pr)
	Gear.save(d)
	_cat_kills.clear()
	_rank_kills.clear()
	_cat_unsaved = 0
	var cc := _controls()
	for n in ups:
		if cc and cc.has_method("toast"):
			cc.toast(n)
	for n in fault_done:
		if cc and cc.has_method("toast"):
			cc.toast("UNVEILED · " + n)
	for n in done:
		if cc and cc.has_method("toast"):
			cc.toast("CATALYST COMPLETE · %s" % n)
	# a ranked gun's damage in hand at once (not a reload of the gear: the magazines stay as they are)
	if not ups.is_empty():
		for g in guns:
			var f := Gear.find_any(d, g.item_id) if g.item_id != "" else {}
			if not f.is_empty():
				var m := Mastery.damage_mult(f.item)
				var was: float = float(g.get_meta("rank_mult", 1.0))
				g.damage_bonus *= m / was
				g.set_meta("rank_mult", m)
		if close:
			close.feats.melee_rank = _melee_mult(d)
	if not done.is_empty() and has_method("reload_gear"):
		call_deferred("reload_gear")

func _feat_kill(t: Target, kind: String, head: bool) -> void:
	if t.has_meta("enemy") or t.has_meta("boss"):
		# the foundry's parts off the kill (foundry.gd), written with the ranks
		for k in Foundry.kill_parts([randf(), randf()], t.has_meta("boss")).keys():
			_parts[k] = int(_parts.get(k, 0)) + 1
		# toward a veiled Fault Mod's challenge: the weapon type and whether it was a headshot
		_fault_kills.append(["MELEE" if kind in ["MELEE", "FINISHER"] else (gun().frame if not guns.is_empty() else ""), head])
		_catalyst_kill(kind)
		Feats.note_kill(kind, head, Feats.now_s(), randf())
		# the kill confirmed (feel.gd, CoD): ELIMINATED <who> · HEADSHOT under the crosshair
		var cc := _controls()
		if cc and cc.has_method("kill_confirm"):
			var who := "Target"
			if t.has_meta("enemy"):
				var e = t.get_meta("enemy")
				who = String(e.def.get("name", e.type)) if e and "def" in e else who
			elif t.has_meta("boss"):
				who = String(t.get_meta("boss_name", "Boss")) if t.has_meta("boss_name") else "Boss"
			cc.kill_confirm(Feel.confirm_text(who, head, kind), head)
		# the kill lands in the camera too (beta feel pass, Dec 3): a small punch, a firmer one on a headshot
		if player and player.has_method("punch_fov"):
			player.punch_fov(-2.6 if head else -1.6)
		if close and bool(feats.get("dodge_refund", false)) and Feats.now_s() - float(Feats.live.dodge_at) <= 2.0:
			close.refund_dodge()
		_set_perk_kill(kind, head)

## a heavy sword: each pull of the trigger is one swing (one round of its heavy ammo), a heavy strike through
## close_combat at the sword's multiple; an empty blade takes its next eight from the reserve
var _sword_held := false
func _sword_step(trigger: bool) -> void:
	var g := gun()
	if g.mag <= 0 and g.reserve > 0:
		var take := mini(g.mag_max(), g.reserve)
		g.mag = take
		g.reserve -= take
	if trigger and not _sword_held and g.mag > 0 and close:
		var gs := Weapons.spec(g.frame, g.arch)
		if close.sword_swing(float(gs.get("swing_mult", 3.0)), float(gs.get("swing_reach", 1.0))):
			g.mag -= 1
	_sword_held = trigger

# --- the armour sets' 4-piece perks (gear_store.gd set_perks; owner Jan 1 15:26: Armor 3.0's triggered set perks) -------
var _momentum_t := 0.0
var _was_sliding := false

func has_set_perk(id: String) -> bool:
	return feats is Dictionary and id in (feats.get("set_perks", []) as Array)

## a magazine topped up by `frac` of a full one, out of the reserve
func _top_up(g: Weapons.Gun, frac: float) -> void:
	if g == null:
		return
	var want := mini(g.mag_max() - g.mag, int(ceil(float(g.mag_max()) * frac)))
	var take := mini(want, g.reserve)
	if take > 0:
		g.mag += take
		g.reserve -= take

## what each perk does on a kill: kind is GUN, GRENADE, MELEE or FINISHER
func _set_perk_kill(kind: String, head: bool) -> void:
	if not (feats is Dictionary) or (feats.get("set_perks", []) as Array).is_empty():
		return
	var r: Node = roster
	if has_set_perk("rearm") and kind == "GUN" and head and grenades:
		Grenades.step_pouch(grenades.pouch, float(grenades.def().cooldown) * 0.25)
	if has_set_perk("blast_echo") and kind == "GRENADE" and grenades:
		Grenades.step_pouch(grenades.pouch, float(grenades.def().cooldown) * 0.4)
	if has_set_perk("bloodline") and kind in ["MELEE", "FINISHER"] and r and float(r.down) <= 0.0:
		r.hull = minf(float(r.hull_max), float(r.hull) + 30.0)
	if has_set_perk("resupply") and kind == "FINISHER":
		for g in guns:
			if g.ammo == "special":
				g.reserve = maxi(g.reserve, Weapons.start_reserve(g.frame, g.arch))
	if has_set_perk("second_skin") and r and float(r.hull) < float(r.hull_max) * 0.3:
		r.shield = float(r.shield_max)
	if has_set_perk("momentum"):
		_momentum_t = 4.0
	if has_set_perk("chain_reload") and kind == "GUN":
		_top_up(gun(), 1.0 / 3.0)

## a shot's trace, as Destiny draws it (owner, Jan 1: "i dont like the yellow bullet line"): no line from the muzzle to
## the hit any more — only the round itself, a short thin bolt with a hot core running down the line at bullet speed and
## gone at the hit. Your kinetic rounds are a pale near-white, a hostile's red-orange (enemies.gd), allies' cyan.
const BOLT_LEN := 1.3           # m of bolt at most
const BOLT_W := 0.016           # m across
func tracer(from: Vector3, to: Vector3, col := Color(1.0, 0.93, 0.8)) -> void:
	var len := from.distance_to(to)
	if len > 1.5:
		var st := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(BOLT_W, BOLT_W, minf(BOLT_LEN, len * 0.25))
		st.mesh = sb
		st.material_override = _streak_mat(col)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(st)
		st.global_position = from
		st.look_at(to, Vector3.UP if absf((to - from).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT)
		_streaks.append({ "node": st, "from": from, "to": to, "d": 0.0, "len": len })
		bolts += 1
	if not _flash:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.8, 0.5)
		_flash.light_energy = 3.0
		_flash.omni_range = 4.0
		add_child(_flash)
	if col.r > 0.9:
		_flash.global_position = from
		_flash_t = 0.05

## a hit's spark. On a body the colour is the target's `blood` meta (troopers red, machines cyan coolant, Fracture
## creatures violet, wildlife green) and the amount follows the gore setting: off — a grey puff; reduced — one spark;
## full — a spray of droplets that fall and a splash that lingers a few seconds
## the face of `box` that `p` lies on, as its outward normal (the impact's sparks fly off it)
static func box_normal(box: AABB, p: Vector3) -> Vector3:
	var lo := p - box.position
	var hi := box.end - p
	var best := lo.x
	var n := Vector3.LEFT
	for c in [[hi.x, Vector3.RIGHT], [lo.y, Vector3.DOWN], [hi.y, Vector3.UP], [lo.z, Vector3.FORWARD], [hi.z, Vector3.BACK]]:
		if float(c[0]) < best:
			best = float(c[0])
			n = c[1]
	return n

var _hit_normal := Vector3.UP
## what a round hit, for its sound: a target's `material` meta when it has one ("metal", "wood", "glass", "flesh", …),
## a body ("flesh", or "metal" for the machines, whose blood is coolant blue), cover ("wood" unless it says), the
## world's `surface_of` (a host's own rule: the street says which boxes are cars and glass) or the scene's `surface`
## ("concrete" in the city; the ground under the shot "dirt" when the scene says so); "" for a shield, which flashes
var surface := "concrete"
var brass := 0                 # cases dropped (tests)
var bullets := 0               # other shooters' rounds shown (tests)
var synthesized := 0           # ammo synths taken (tests)
var _brass_wait := 0.0
var surface_of: Callable = Callable()
var last_impact := ""
func impact_surface(t: Target, box: AABB, at: Vector3, normal: Vector3) -> String:
	if t != null:
		if t.has_meta("material"):
			return String(t.get_meta("material"))
		if t.has_meta("cover_box") or t.has_meta("prop"):
			return "wood"
		if t.shield > 0.0:
			return ""
		var b: Color = t.get_meta("blood", Color(0.85, 0.1, 0.08))
		return "metal" if b.b > b.r + 0.2 else "flesh"
	if surface_of.is_valid():
		var m := String(surface_of.call(box, at, normal))
		if m != "":
			return m
	return surface_by_shape(box, normal, surface)

## the obstacles are only boxes; their shape says enough: a car-sized box is a vehicle (metal), a thin column is a post
## or a pole (metal) in the city and a trunk (wood) in the wild, the top of a low box the ground's own surface
static func surface_by_shape(box: AABB, normal: Vector3, ground_kind: String) -> String:
	var s := box.size
	var long := maxf(s.x, s.z)
	var short := minf(s.x, s.z)
	if s.y > 1.0 and s.y < 2.2 and long > 3.4 and long < 6.5 and short > 1.4 and short < 2.6:
		return "metal"
	if long < 0.7 and s.y > 2.0:
		return "metal" if ground_kind == "concrete" else "wood"
	return ground_kind

func spark(at: Vector3, flesh: bool, blood := Color(0.85, 0.1, 0.08)) -> void:
	var gore := String(Settings.get_value("gore"))
	if not (flesh and gore == "off"):
		CombatFx.impact(self, at, _hit_normal, flesh, blood)
	if flesh and gore == "off":
		_dot(at, Color(0.6, 0.6, 0.6, 0.6), 0.08, 0.15)
		return
	_dot(at, blood if flesh else Color(1.0, 0.9, 0.6), 0.06, 0.12)
	if not flesh:
		# the bullet's mark on the surface (asset catalog §5 bullet impacts): a scorched disc that fades over a few seconds
		_dot(at, Color(0.08, 0.07, 0.06, 0.9), 0.07, 5.0, Vector3.ZERO, true)
	if flesh and gore == "full":
		for i in 6:
			var v := Vector3(randf() - 0.5, randf() * 0.8, randf() - 0.5) * 3.0
			_dot(at, blood, 0.03 + randf() * 0.03, 0.45 + randf() * 0.3, v)
		_dot(at - Vector3(0, 0.02, 0), Color(blood.r, blood.g, blood.b, 0.85), 0.16, 4.0, Vector3.ZERO, true)

## a shell casing out of the ejection port (asset catalog §5): a brass sliver thrown to the right and up, falling and
## tumbling for a moment; the fusion frame throws none. Capped so a long burst on the phone stays a few draws.
## Jan 2 ("shell cases drop to the ground after fired"): they lie where they land for CASING_LIFE seconds (the last one
## fading), up to CASINGS_MAX at once (the oldest goes first)
const CASINGS_MAX := 48
const CASING_LIFE := 14.0
var _casings := 0
var casings_thrown := 0          # (tests)
var _reload_seat := false
var _casing_mats := {}
func _eject(cam: Camera3D) -> void:
	var right := cam.global_transform.basis.x
	eject_at(muzzle() - (-cam.global_transform.basis.z) * 0.5 + right * 0.12, right, -cam.global_transform.basis.z, player.position.y, gun().frame)

## a spent case out of a gun at `at` — thrown to its right and up, tumbling, bouncing once or twice and lying on the
## floor at `floor_y`; any shooter (the player, an enemy, an ally, a remote player)
func eject_at(at: Vector3, right: Vector3, fwd: Vector3, floor_y: float, frame: String) -> void:
	if not CASINGS.has(frame) or not is_inside_tree():
		return
	if _casings >= CASINGS_MAX:
		for tr in _tracers:
			if tr.has("casing") and float(tr.t) > 0.5:
				tr.t = 0.5          # the oldest lying case fades to make room
				break
	var spec: Array = CASINGS[frame]
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = float(spec[0])
	cm.bottom_radius = float(spec[0])
	cm.height = float(spec[1])
	cm.radial_segments = 6
	cm.rings = 1
	mi.mesh = cm
	var key := String(spec[2].to_html())
	if not _casing_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = spec[2]
		m.metallic = 0.9 if (spec[2] as Color).g > 0.4 else 0.1
		m.roughness = 0.3 if (spec[2] as Color).g > 0.4 else 0.6
		_casing_mats[key] = m
	mi.material_override = _casing_mats[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	var vel := right * (1.6 + randf() * 0.8) + Vector3.UP * (2.2 + randf()) + fwd * (randf() - 0.5) * 0.6
	_casings += 1
	casings_thrown += 1
	_tracers.append({ "node": mi, "t": CASING_LIFE, "vel": vel, "life": CASING_LIFE, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 20.0, "floor": floor_y, "casing": true })

## a reload starting, heard by its frame (the heavy clunk for launchers and big guns); the magazine seats at its end
func _reload_heard() -> void:
	var rc: String = RELOAD_CUES.get(gun().frame, "reload")
	if rc != "":
		Sound.sfx(rc, -4.0, 0.04)
	_reload_seat = true

## another shooter's round (an enemy's, an ally's, a remote player's, a turret's): no bullet line (owner, Jan 2) — a
## muzzle flash at the gun, its case thrown out, and the spark where it lands is the caller's
func bullet(from: Vector3, to: Vector3, frame := "AUTO", floor_y := NAN, big := 0.7) -> void:
	var dir := (to - from).normalized()
	if dir == Vector3.ZERO or not is_inside_tree():
		return
	CombatFx.muzzle(self, from, dir, big)
	var right := dir.cross(Vector3.UP).normalized()
	if right == Vector3.ZERO:
		right = Vector3.RIGHT
	eject_at(from - dir * 0.35 + right * 0.08, right, dir, from.y - 1.3 if is_nan(floor_y) else floor_y, frame)
	bullets += 1

func _dot(at: Vector3, col: Color, r: float, life: float, vel := Vector3.ZERO, flat := false) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * (0.25 if flat else 2.0)
	s.radial_segments = 8
	s.rings = 4
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	add_child(mi)
	mi.global_position = at
	_tracers.append({ "node": mi, "t": life, "vel": vel, "life": life })

## a prop coming apart (destructible cover, asset catalog §5): a dozen chips of its own colour thrown out of its centre,
## tumbling, landing at its base and fading over a few seconds; a dust puff above
func debris(at: Vector3, size: Vector3, col: Color, n := 12) -> void:
	var floor_y := at.y - size.y * 0.5
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var k := 0.08 + randf() * 0.16
		bm.size = Vector3(k * (0.6 + randf()), k * 0.5, k * (0.6 + randf()))
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = col.darkened(randf() * 0.35)
		m.roughness = 0.9
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		add_child(mi)
		mi.global_position = at + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * size * 0.6
		var vel := Vector3(randf() - 0.5, 0.4 + randf() * 0.5, randf() - 0.5).normalized() * (2.5 + randf() * 3.0)
		_tracers.append({ "node": mi, "t": 3.0 + randf() * 2.0, "vel": vel, "life": 3.0, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 16.0, "floor": floor_y })
	for i in 4:
		_dot(at + Vector3(randf() - 0.5, randf() * 0.5, randf() - 0.5) * size * 0.5, Color(col.r, col.g, col.b, 0.5), 0.25 + randf() * 0.25, 0.7, Vector3(0, 0.6, 0))

## a practice dummy: a post with a plate, standing on the ground at `at`
func add_dummy(at: Vector3, hp := 30.0) -> Target:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.21, 0.23)
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color(0.85, 0.45, 0.12)
	for spec in [[Vector3(0.12, 0.9, 0.12), Vector3(0, 0.45, 0), dark], [Vector3(0.6, 0.9, 0.08), Vector3(0, 1.3, 0), plate], [Vector3(0.3, 0.3, 0.1), Vector3(0, 1.9, 0), plate]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = spec[0]
		mi.mesh = b
		mi.position = spec[1]
		mi.material_override = spec[2]
		n.add_child(mi)
	var t := Target.new(AABB(at + Vector3(-0.3, 0, -0.1), Vector3(0.6, 2.05, 0.2)), hp, n)
	targets.append(t)
	return t

## turns the chase camera so the crosshair sits on the target's plate (tests and shots; the player does this by looking)
func aim_at(t: Target, cam: Camera3D) -> void:
	for i in 3:
		var centre := t.box.get_center() + Vector3(0, t.box.size.y * 0.15, 0)
		var dir := (centre - cam.global_position).normalized()
		player.cam_yaw = atan2(-dir.x, -dir.z)
		player.cam_pitch = asin(clampf(dir.y, -1.0, 1.0))
		player._place_camera(1.0)

# --------------------------------------------------------------------------------------------- combat details (§5)
## worn guns follow the body: the back's gun diagonal across the shoulder blades, barrel up; the thigh's barrel down
func _place_holsters() -> void:
	if (_slung.is_empty() and _melee == null) or not player or not player.rig or not player.rig.skeleton:
		return
	var sk: Skeleton3D = player.rig.skeleton
	var fwd: Vector3 = player.rig.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	if _melee and is_instance_valid(_melee) and _spine_bone >= 0:
		# across the back the other way from a slung long gun: grip over the right shoulder, blade down to the left hip
		var mat: Vector3 = sk.global_transform * sk.get_bone_global_pose(_spine_bone).origin - fwd * 0.24
		var mdir := (Vector3.UP * 0.8 + right * 0.6).normalized()
		_melee.global_transform = Transform3D(Basis.looking_at(-mdir, -fwd), mat + mdir * 0.3)
	for f in _slung:
		var m: Node3D = _models[f]
		if _slung[f] == "back":
			# centred on the upper back, clear of the armour (owner, Nov 22: the slung rifle cut through the body in a fight):
			# the model's own middle sits 0.3 m behind the spine, steep across the shoulder blades, so a long sniper's stock
			# stops at the hip instead of the knee and a swing's bend no longer pushes it through the chest
			var spine: Transform3D = sk.global_transform * sk.get_bone_global_pose(_spine_bone)
			var back := -fwd
			var up := (spine.basis.y).normalized() if spine.basis.y.length() > 0.1 else Vector3.UP
			var at: Vector3 = spine.origin - up * 0.06 + back * 0.28
			var dir := (up * 0.78 - right * 0.62).normalized()
			var bs := Basis.looking_at(dir, -fwd)
			var mid: Vector3 = m.get_meta("mid", Vector3.ZERO)
			m.global_transform = Transform3D(bs, at - bs * mid)
		else:
			var at2: Vector3 = sk.global_transform * sk.get_bone_global_pose(_thigh_bone).origin + right * 0.17 - Vector3.UP * 0.14
			var dir2 := (-Vector3.UP + fwd * 0.12).normalized()
			m.global_transform = Transform3D(Basis.looking_at(dir2, fwd), at2)

## the model's own box (its meshes, in the model's space)
static func _model_box(m: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		if not inst.mesh:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = inst
		while n and n != m:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * inst.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## the laser's beam under the barrel of the rifle, SMG and sidearm (it shows while the gun is in the fight)
const LASER := ["AUTO", "SMG", "SIDEARM", "PISTOL"]
func _attach(m: Node3D, f: String) -> void:
	# the Meshy guns carry their own sights, rails and muzzles: the grey boxes that used to be bolted on (a red-dot block,
	# a laser module, a pistol "suppressor" that landed on the grip end) read as toy parts floating off a real gun (owner,
	# Dec 3: "the weapons in players hands need to look real"). Only the laser's beam stays, from under the barrel's front.
	var b := _model_box(m)
	if b.size.z < 0.1:
		return
	if f in LASER:
		var z_front := b.position.z + b.size.z * 0.22     # the front: the models point their barrel down -Z
		var y_low := b.position.y + b.size.y * 0.32
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.006, 0.006, 1.0)
		beam.mesh = bm
		var lmat := StandardMaterial3D.new()
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lmat.albedo_color = Color(1.0, 0.1, 0.1, 0.45)
		beam.material_override = lmat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a pivot at the barrel's front: scaling its z stretches the beam forward along the barrel
		var pivot := Node3D.new()
		pivot.position = Vector3(0, y_low, z_front - 0.035)
		m.add_child(pivot)
		beam.position = Vector3(0, 0, -0.5)
		pivot.add_child(beam)
		pivot.visible = false
		m.set_meta("laser", pivot)

## the spent magazine out of the gun as a reload starts (asset catalog §5): it drops, bounces once and lies a few
## seconds; the fusion rifle's is a glowing cell, the shotgun has none. At most MAGS_MAX on the ground.
const MAGS_MAX := 4
func _drop_mag() -> void:
	if holstered or not _hand or _mags >= MAGS_MAX:
		return
	var f := gun().frame
	if f == "SHOTGUN":
		return
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.035, 0.11 if f in ["LMG", "HEAVY"] else 0.16, 0.14 if f == "LMG" else 0.08)
	mi.mesh = bx
	var mat := StandardMaterial3D.new()
	if f == "FUSION":
		mat.albedo_color = Color(0.2, 0.8, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.8, 1.0)
		mat.emission_energy_multiplier = 2.0
	else:
		mat.albedo_color = Color(0.1, 0.1, 0.11)
		mat.metallic = 0.6
		mat.roughness = 0.5
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = _hand.global_position - Vector3(0, 0.12, 0)
	_mags += 1
	_tracers.append({ "node": mi, "t": 6.0, "vel": Vector3(randf() - 0.5, -0.5, randf() - 0.5) * 0.8, "life": 6.0, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 6.0, "floor": player.position.y, "mag": true })

## chunks thrown off a hit (asset catalog §5 combat debris): small blocks that fly, tumble, land and lie a few seconds
const DEBRIS_MAX := 64
var _debris_n := 0
func _debris(at: Vector3, n: int, col: Color, size := 0.08) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.9
	var floor_y: float = player.position.y
	if player.ground_at.is_valid():
		floor_y = float(player.ground_at.call(at.x, at.z))
	for i in n:
		if _debris_n >= DEBRIS_MAX:
			break
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		var k := size * (0.6 + randf() * 0.8)
		bx.size = Vector3(k, k * (0.5 + randf()), k * (0.6 + randf() * 0.6))
		mi.mesh = bx
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = at
		var v := Vector3(randf() - 0.5, 0.4 + randf() * 0.8, randf() - 0.5) * (3.0 + size * 20.0)
		_debris_n += 1
		_tracers.append({ "node": mi, "t": 4.0, "vel": v, "life": 4.0, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 14.0, "floor": floor_y, "debris": true })
	# a puff of dust where it struck
	_dot(at, Color(col.r, col.g, col.b, 0.35), size * 4.0, 0.5)

## a bolt on an energy shield: the shell lights up round the body (cyan); a collapsing shield bursts in sparks
# ------------------------------------------------------------------------------------------------ shot feel
## (owner, Nov 11: "should feel like call of duty fort nite") the hit marker on the crosshair, the floating damage number,
## the muzzle flash star and the travelling round. Stepped in _process so they run while driving too (a tank kill
## counts through grenade_hit and shows its number).
const STREAK_SPEED := 420.0
var _streaks: Array = []
var bolts := 0                  # shots traced (the tests)
var _numbers: Array = []
var _streak_mats := {}
var _flash_mat: StandardMaterial3D
var _flash_mesh: QuadMesh

func _streak_mat(col: Color) -> StandardMaterial3D:
	var key := col.to_html()
	if not _streak_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# the hot core: near white, tinted by the round's colour; added on, so it glows without a solid edge
		m.albedo_color = Color(1.0, 0.98, 0.94).lerp(col, 0.55)
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 4.0
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_streak_mats[key] = m
	return _streak_mats[key]

func _controls() -> Node:
	if controls:
		return controls
	return get_tree().get_first_node_in_group("touch_controls") if is_inside_tree() else null

func _marker(kind: String) -> void:
	var c := _controls()
	if c and c.has_method("hit_marker"):
		c.hit_marker(kind)

func _hit_feedback(t: Target, dmg: float, head: bool) -> void:
	var shielded := t.shield > 0.0
	_marker("head" if head else ("shield" if shielded else "hit"))
	Sound.sfx("hitmarker_head" if head else "hitmarker", -6.0 if head else -9.0, 0.04)
	if not is_inside_tree() or dmg < 0.5:
		return
	# the number pops off the target: white, yellow on a head, blue into a shield; bigger for big hits
	var l := Label3D.new()
	l.text = str(int(round(dmg)))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 46 if dmg < 60.0 else 60
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	var sh_col: Color = Weapons.element_of(t.shield_element).color if t.shield_element != "" else Color(0.45, 0.85, 1.0)
	l.modulate = Color(1.0, 0.86, 0.2) if head else (sh_col if shielded else Color.WHITE)
	l.render_priority = 10
	add_child(l)
	var top := t.box.get_center() + Vector3(0, t.box.size.y * 0.55, 0)
	l.global_position = top + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(0.0, 0.3), _rng.randf_range(-0.35, 0.35))
	_numbers.append({ "node": l, "t": 0.0, "drift": Vector3(_rng.randf_range(-0.4, 0.4), 1.4, _rng.randf_range(-0.4, 0.4)) })

## a four-point star and a lick of fire at the muzzle for one frame or two
func _muzzle_flash(cam: Camera3D) -> void:
	if not _flash_mat:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.albedo_color = Color(1.0, 0.8, 0.45)
		_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_flash_mat.albedo_texture = _star_texture()
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mesh = QuadMesh.new()
		_flash_mesh.size = Vector2(0.55, 0.55)
	var mi := MeshInstance3D.new()
	mi.mesh = _flash_mesh
	mi.material_override = _flash_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var big := 1.8 if gun().frame in ["SHOTGUN", "HEAVY", "SNIPER", "LMG"] else 1.0
	mi.global_position = muzzle() + (-cam.global_transform.basis.z) * 0.12
	mi.scale = Vector3.ONE * _rng.randf_range(0.7, 1.15) * big
	mi.rotation.z = _rng.randf() * TAU
	_streaks.append({ "node": mi, "flash": 0.045 })
	CombatFx.muzzle(self, muzzle(), -cam.global_transform.basis.z, big)

var _star_tex: ImageTexture
func _star_texture() -> ImageTexture:
	if _star_tex:
		return _star_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var spikes := maxf(exp(-absf(u) * 14.0) * (1.0 - absf(v)), exp(-absf(v) * 14.0) * (1.0 - absf(u)))
			var a := clampf(maxf(exp(-r * r * 9.0), spikes * 1.2), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, lerpf(0.75, 1.0, a), lerpf(0.4, 0.95, a * a), a))
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex

func _process(dt: float) -> void:
	if _streaks.is_empty() and _numbers.is_empty():
		return
	dt = minf(dt, 0.05)
	var keep: Array = []
	for s in _streaks:
		var nd: Node3D = s.node
		if s.has("flash"):
			s.flash = float(s.flash) - dt
			if float(s.flash) <= 0.0:
				nd.queue_free()
				continue
			keep.append(s)
			continue
		s.d = float(s.d) + STREAK_SPEED * dt
		if float(s.d) >= float(s.len):
			nd.queue_free()
			continue
		nd.global_position = (s.from as Vector3).lerp(s.to, float(s.d) / float(s.len))
		keep.append(s)
	_streaks = keep
	var nk: Array = []
	for d in _numbers:
		d.t = float(d.t) + dt
		var l: Label3D = d.node
		if float(d.t) >= 0.9:
			l.queue_free()
			continue
		# a pop (big, then settles), a rise that slows, a fade at the end
		var k := float(d.t) / 0.9
		l.global_position += (d.drift as Vector3) * dt * (1.0 - k)
		var pop := 1.0 + 0.6 * exp(-float(d.t) * 18.0)
		l.scale = Vector3.ONE * pop
		l.modulate.a = 1.0 - smoothstep(0.6, 1.0, k)
		l.outline_modulate.a = 0.85 * l.modulate.a
		nk.append(d)
	_numbers = nk

## the shield's element answers to the gun's (old names too: ARC / VOID / SOLAR)
static func shield_matches(t: Target, element: String) -> bool:
	if t.shield_element == "" or t.shield <= 0.0:
		return false
	var e := element.to_upper()
	e = String(Weapons.ELEMENT_RENAMED.get(e, e))
	if e == "SOLAR":
		e = "THERMAL"
	return e == t.shield_element

## a shield popped by its own element bursts (owner's spec, Dec 25): the blast hurts everything near it — burns with
## Thermal, stuns with Volt, weakens with Null — in a ring of the element's colour
const BURST_R := 4.5
const BURST_DMG := 30.0
var bursts := 0
func shield_burst(t: Target, element: String) -> void:
	bursts += 1
	var c := t.box.get_center()
	var col: Color = Weapons.element_of(t.shield_element).color
	var dmg := BURST_DMG * (gun().damage_mult() if not guns.is_empty() else 1.0)
	for o in targets:
		if o == t or not o.alive() or o.has_meta("cover_box") or o.down > 0.0:
			continue
		if o.box.get_center().distance_to(c) <= BURST_R:
			o.take(dmg, true, 1.5)
			match t.shield_element:
				"THERMAL":
					o.burn = 3.0
					o.burn_dps = 8.0
				"VOLT":
					o.stun = maxf(o.stun, 0.8)
				"NULL":
					o.weaken = maxf(o.weaken, 4.0)
			hit.emit(o, dmg, false)
			if o.hp <= 0.0:
				_down_target(o, o.box.get_center(), false)
	if is_inside_tree():
		_dot(c, Color(col.r, col.g, col.b, 0.5), BURST_R * 0.6, 0.35)
		for i in 18:
			var a := TAU * i / 18.0
			_dot(c, col, 0.07, 0.5, Vector3(cos(a), randf() * 0.4, sin(a)) * 9.0)
		Sound.sfx_at("shield_break", c, player.position if player else c, 0.0)
		if has_method("shake"):
			call("shake", 0.15)

func _shield_flash(t: Target, broke: bool) -> void:
	var c := t.box.get_center()
	var sc: Color = Weapons.element_of(t.shield_element).color if t.shield_element != "" else Color(0.35, 0.8, 1.0)
	_dot(c, Color(sc.r, sc.g, sc.b, 0.28), maxf(t.box.size.y, t.box.size.x) * 0.55, 0.16)
	Sound.sfx_at("shield_break" if broke else "shield", c, player.position, -4.0)
	if broke:
		_marker("break")     # the shield popped: its own marker (touch_controls.gd), over a plain hit's
		for i in 10:
			_dot(c, Color(0.4, 0.9, 1.0), 0.04, 0.4, Vector3(randf() - 0.5, randf() * 0.7, randf() - 0.5) * 6.0)

## a piece of destructible cover (asset catalog §5): a solid box in the shared obstacle list (at `box_index`) that bolts
## chip and finally break — what shows it hides, the box is parked out of the world, and it falls into debris
## `material`: wood, concrete, metal or glass (fx/fracture.gd MATERIALS): how it breaks, what it throws, how it sounds
func add_cover(box: AABB, node: Node3D, hp: float, box_index: int, col := Color(0.45, 0.45, 0.45), material := "concrete") -> Target:
	var t := Target.new(box, hp, node)
	t.set_meta("cover_box", box_index)
	t.set_meta("cover_color", col)
	t.set_meta("material", material)
	targets.append(t)
	return t

func _break_cover(t: Target, origin := Vector3.INF) -> void:
	t.hp = 0.0
	t.down = INF
	var idx := int(t.get_meta("cover_box"))
	if idx >= 0 and idx < obstacles.size():
		obstacles[idx] = GONE_BOX
	if t.node:
		t.node.visible = false
	var c := t.box.get_center()
	if t.has_meta("fracture"):
		# pre-fractured: what is left of its own chunks comes down, then the material's dust and bits
		var f = t.get_meta("fracture")
		var rest := PackedInt32Array()
		for i in f.total:
			if f.alive(i):
				rest.append(i)
				f.hp[i] = 0.0
		for i in rest:
			_throw_cell(t, f, i, origin if origin != Vector3.INF else c + Vector3(0, -0.5, 0), origin != Vector3.INF)
		if t.has_meta("chunks_mm"):
			(t.get_meta("chunks_mm") as Node3D).visible = false
	else:
		_chunks(t.box, t.get_meta("cover_color", Color(0.45, 0.45, 0.45)), origin)
	material_hit(cover_material(t), c, Vector3.UP, t.get_meta("cover_color", Color(0.45, 0.45, 0.45)), 2.5)
	_clear_marks(t)
	Sound.sfx_at("debris", c, player.position, -2.0)
	cover_broken.emit(t)

## the cover's material: its own `material` meta, else a Killbox prop's kind read as one, else concrete
static func cover_material(t: Target) -> String:
	if t.has_meta("material"):
		return String(t.get_meta("material"))
	if t.has_meta("prop"):
		var k := String(t.get_meta("prop"))
		if k in ["crate", "pallet", "door", "table", "shelf"]:
			return "wood"
		if k in ["car", "container", "drum", "barrel", "locker", "sign", "vending"]:
			return "metal"
		if k in ["window", "screen", "glass"]:
			return "glass"
	return "concrete"

## Control's layered break on one hit (fx/fracture.gd): the first hit cuts the cover into its chunks (the data; the look
## swaps to the chunks once one comes loose), the damage round `at` breaks chunks loose, then the chunks left with no
## support fall. The cover's box, and the movers' and bolts' copy of it, shrink to what is left; too little left and the
## rest gives way. `dir`: the round's line, so loose chunks are knocked along it.
func fracture_hit(t: Target, at: Vector3, dmg: float, radius := Fracture.SPLASH, dir := Vector3.ZERO) -> void:
	if not t.has_meta("fracture"):
		t.set_meta("fracture", Fracture.new(t.box, t.max_hp, cover_material(t)))
	var f = t.get_meta("fracture")
	var broke: PackedInt32Array = f.hit(at, dmg, radius)
	var fell: PackedInt32Array = f.unsupported()
	if broke.is_empty() and fell.is_empty():
		return
	_chunk_look(t, f)
	var push := at - dir * 0.8 if dir != Vector3.ZERO else at
	for i in broke:
		_throw_cell(t, f, i, push, true)
	for i in fell:
		_throw_cell(t, f, i, at, false)
	_drop_marks(t, f)
	if f.gone():
		_break_cover(t, at)
		return
	var left: AABB = f.bounds()
	t.box = left
	var idx := int(t.get_meta("cover_box"))
	if idx >= 0 and idx < obstacles.size():
		obstacles[idx] = left

## the cover drawn as its chunks: one multimesh of the chunks, each tinted off the cover's colour (the hazard band or
## slat row where `bands` says), hairline gaps between them so the cracks read; the cover's own node hides
func _chunk_look(t: Target, f) -> void:
	var mm_node: MultiMeshInstance3D = t.get_meta("chunks_mm") if t.has_meta("chunks_mm") else null
	if mm_node == null:
		var col: Color = t.get_meta("cover_color", Color(0.45, 0.45, 0.45))
		var bands: Array = t.get_meta("bands", [])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var bm := BoxMesh.new()
		bm.size = f.cell_size() * 0.985
		mm.mesh = bm
		mm.instance_count = f.total
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.6 if f.material == "metal" else 0.9
		m.metallic = 0.6 if f.material == "metal" else 0.0
		if f.material == "glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(t.box.position)
		for i in f.total:
			mm.set_instance_color(i, col.darkened(rng.randf() * 0.12))
			mm.set_instance_transform(i, Transform3D(Basis(), f.centre(i)))
		mm_node = MultiMeshInstance3D.new()
		mm_node.multimesh = mm
		mm_node.material_override = m
		add_child(mm_node)
		t.set_meta("chunks_mm", mm_node)
		# the trim (a barrier's hazard band, a crate's slat row) as a stripe on each chunk it crosses: [chunk, stripe]
		var cs: Vector3 = f.cell_size()
		var stripes: Array = []
		for bd in bands:
			var y0: float = t.box.position.y + float(bd[0]) - float(bd[1])
			var y1: float = t.box.position.y + float(bd[0]) + float(bd[1])
			for i in f.total:
				var cb: AABB = f.cell_box(i)
				var lo := maxf(y0, cb.position.y)
				var hi := minf(y1, cb.end.y)
				if hi - lo < 0.01:
					continue
				# only the chunks on the cover's skin carry it
				var c3: Vector3i = f.coords(i)
				if not (c3.x == 0 or c3.z == 0 or c3.x == f.n.x - 1 or c3.z == f.n.z - 1):
					continue
				stripes.append([i, Vector3(cb.get_center().x, (lo + hi) * 0.5, cb.get_center().z), hi - lo, bd[2]])
		if not stripes.is_empty():
			var sm := MultiMesh.new()
			sm.transform_format = MultiMesh.TRANSFORM_3D
			sm.use_colors = true
			var sb := BoxMesh.new()
			sb.size = Vector3(cs.x * 0.985 + 0.02, 1.0, cs.z * 0.985 + 0.02)
			sm.mesh = sb
			sm.instance_count = stripes.size()
			for k in stripes.size():
				var st: Array = stripes[k]
				sm.set_instance_color(k, st[3])
				sm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(1, float(st[2]), 1)), st[1]))
			var sn := MultiMeshInstance3D.new()
			sn.multimesh = sm
			var smat := StandardMaterial3D.new()
			smat.vertex_color_use_as_albedo = true
			smat.roughness = 0.6
			sn.material_override = smat
			mm_node.add_child(sn)
			sn.set_meta("stripes", stripes)
			t.set_meta("stripes_mm", sn)
		if t.node:
			t.node.visible = false
	var mmr: MultiMesh = mm_node.multimesh
	for i in f.total:
		if not f.alive(i):
			mmr.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), f.centre(i)))
	if t.has_meta("stripes_mm"):
		var sn: MultiMeshInstance3D = t.get_meta("stripes_mm")
		var stripes: Array = sn.get_meta("stripes")
		for k in stripes.size():
			if not f.alive(int(stripes[k][0])):
				sn.multimesh.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), stripes[k][1]))

## one chunk thrown: knocked away from `from` when the hit broke it, or dropping with a nudge when it lost its support
func _throw_cell(t: Target, f, i: int, from: Vector3, knocked: bool) -> void:
	if _debris_n >= DEBRIS_MAX:
		return
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = f.cell_size() * 0.95
	mi.mesh = bx
	var m := StandardMaterial3D.new()
	var col: Color = t.get_meta("cover_color", Color(0.45, 0.45, 0.45))
	if t.has_meta("chunks_mm"):
		col = (t.get_meta("chunks_mm") as MultiMeshInstance3D).multimesh.get_instance_color(i)
	m.albedo_color = col
	m.roughness = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var at: Vector3 = f.centre(i)
	mi.global_position = at
	var rnd := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0
	var v: Vector3
	if knocked:
		v = DebrisRules.launch(at, f.box.get_center(), from, 3.0, rnd) * 0.6
	else:
		v = Vector3(rnd.x * 0.5, 0.2, rnd.z * 0.5)
	var floor_y: float = f.box.position.y
	_debris_n += 1
	_tracers.append({ "node": mi, "t": 6.0, "vel": v, "life": 6.0, "spin": rnd * (8.0 if knocked else 3.0), "floor": floor_y, "debris": true })

## the small layer of a hit (the reel's particles): the material's bits thrown off the surface (wood as splinters),
## metal's sparks, concrete's dust; `big` scales it for a break
func material_hit(mname: String, at: Vector3, normal: Vector3, col: Color, big := 1.0) -> void:
	var md: Dictionary = Fracture.mat(mname)
	var nrm := normal if normal != Vector3.ZERO else Vector3.UP
	if int(md.sparks) > 0:
		spark(at, false)
		for i in int(round(float(md.sparks) * big)):
			var sv := (nrm + Vector3(randf() - 0.5, randf() * 0.6, randf() - 0.5)).normalized() * (5.0 + randf() * 6.0)
			_dot(at, Color(1.0, 0.75 + randf() * 0.2, 0.35), 0.015 + randf() * 0.012, 0.18 + randf() * 0.15, sv)
	else:
		CombatFx.impact(self, at, nrm, false, Color.WHITE)
	var bit_col: Color = md.bit_col if md.bit_col != null else col
	var bits := int(round(float(md.bits) * big))
	for i in bits:
		# the bits are short-lived sparks of material, not chunks: they don't count against (or as) the debris chunks
		if _tracers.size() >= 260:
			break
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		var k: float = float(md.bit) * (0.6 + randf() * 0.8)
		bx.size = Vector3(k, k, k * float(md.long) * (0.6 + randf() * 0.8))
		mi.mesh = bx
		var m := StandardMaterial3D.new()
		m.albedo_color = bit_col.darkened(randf() * 0.25)
		m.roughness = 0.3 if mname in ["metal", "glass"] else 0.9
		if bit_col.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = at + nrm * 0.03
		var v := (nrm * 1.2 + Vector3(randf() - 0.5, randf() * 0.9, randf() - 0.5)).normalized() * (2.0 + randf() * 3.5)
		var fy: float = at.y - 2.0
		if player and player.ground_at.is_valid():
			fy = float(player.ground_at.call(at.x, at.z))
		_tracers.append({ "node": mi, "t": 1.6, "vel": v, "life": 1.6, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 20.0, "floor": fy })
	var dust: float = float(md.dust) * minf(big, 2.0)
	if dust > 0.0:
		var dc: Color = md.dust_col
		for i in int(ceil(dust * 3.0)):
			_dot(at + nrm * 0.15 + Vector3(randf() - 0.5, randf() * 0.3, randf() - 0.5) * 0.25 * big, dc,
				0.12 + dust * 0.22 * (0.7 + randf() * 0.6) * big, 0.7 + dust * 0.8, nrm * 0.4 + Vector3(0, 0.35, 0))

## the surface layer: a round's mark stays on the cover (its material's colour: a splintered hole, a chipped pit, a
## bright scrape on metal, a starred chip on glass) until the chunk under it breaks away; 20 a cover at most
const MARKS_MAX := 20
func _mark(t: Target, at: Vector3, normal: Vector3) -> void:
	if not is_inside_tree() or normal == Vector3.ZERO:
		return
	var md: Dictionary = Fracture.mat(cover_material(t))
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	var r := 0.07 + randf() * 0.05
	q.size = Vector2(r, r)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = md.mark
	m.roughness = 0.95
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.85
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD
	mi.global_transform = Transform3D(Basis.looking_at(-normal, up).rotated(normal, randf() * TAU), at + normal * 0.006)
	var marks: Array = t.get_meta("marks", [])
	marks.append(mi)
	if marks.size() > MARKS_MAX:
		var old: Node = marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	t.set_meta("marks", marks)

## marks whose chunk came away go with it
func _drop_marks(t: Target, f) -> void:
	var marks: Array = t.get_meta("marks", [])
	var keep: Array = []
	for mk in marks:
		if not is_instance_valid(mk):
			continue
		var p: Vector3 = (mk as Node3D).global_position
		var on := -1
		var best := INF
		for i in f.total:
			var d: float = f.cell_box(i).grow(0.02).get_center().distance_to(p)
			if f.cell_box(i).grow(0.02).has_point(p) and d < best:
				best = d
				on = i
		if on >= 0 and not f.alive(on):
			(mk as Node).queue_free()
		else:
			keep.append(mk)
	t.set_meta("marks", keep)

func _clear_marks(t: Target) -> void:
	for mk in t.get_meta("marks", []):
		if is_instance_valid(mk):
			(mk as Node).queue_free()
	t.set_meta("marks", [])

## a box coming apart (fx/debris_rules.gd): as many chunks as its size says, starting where they were in it, thrown away
## from a blast (`origin`) or slumping out of its heart when it just gives way
func _chunks(box: AABB, col: Color, origin := Vector3.INF, radius := 8.0) -> void:
	var n := DebrisRules.count(box.size)
	var edge := DebrisRules.chunk_edge(box.size, n)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.9
	var c := box.get_center()
	var floor_y := box.position.y
	if player.ground_at.is_valid():
		floor_y = float(player.ground_at.call(c.x, c.z))
	for i in n:
		if _debris_n >= DEBRIS_MAX:
			break
		var rnd := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		var k := edge * (0.6 + randf() * 0.8)
		bx.size = Vector3(k, k * (0.5 + randf()), k * (0.6 + randf() * 0.6))
		mi.mesh = bx
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var at := DebrisRules.start_in(box, i, n, rnd * 0.5)
		mi.global_position = at
		var v := DebrisRules.launch(at, c, origin, radius, rnd)
		_debris_n += 1
		_tracers.append({ "node": mi, "t": 6.0, "vel": v, "life": 6.0, "spin": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 14.0, "floor": floor_y, "debris": true })
	_dot(c, Color(col.r, col.g, col.b, 0.35), clampf(box.size.length() * 0.8, 0.4, 2.5), 0.6)

## a blast at `at`: breaks the destructible cover and props in its radius (the closer, the harder) and throws the debris
## already lying about (grenades.gd and heavy_weapons.gd call this where they go off)
func blast_cover(at: Vector3, radius: float, dmg: float) -> void:
	for t in targets.duplicate():
		if not t.alive() or not (t.has_meta("cover_box") or t.has_meta("prop")):
			continue
		var b: AABB = t.box
		var q := Vector3(clampf(at.x, b.position.x, b.end.x), clampf(at.y, b.position.y, b.end.y), clampf(at.z, b.position.z, b.end.z))
		var d := q.distance_to(at)
		if d >= radius:
			continue
		t.take(dmg * (1.0 - 0.6 * d / radius), true, 1.0)
		if t.hp > 0.0:
			if t.has_meta("cover_box"):
				# a blast that leaves it standing still tears a bite out of the near side
				fracture_hit(t, q, dmg * (1.0 - 0.6 * d / radius), minf(radius * 0.35, 1.4))
			continue
		if t.has_meta("cover_box"):
			_break_cover(t, at)
		else:
			t.hp = 0.0
			t.down = INF
			if t.node:
				t.node.visible = false
			_chunks(t.box, t.get_meta("blood", Color(0.7, 0.65, 0.55)), at, radius)
			Sound.sfx_at("debris", t.box.get_center(), player.position, -2.0)
			killed.emit(t)
	for tr in _tracers:
		if tr.has("debris") and tr.node and is_instance_valid(tr.node):
			var pos: Vector3 = (tr.node as Node3D).global_position
			var nv := DebrisRules.shove(pos, tr.vel, at, radius)
			if nv != tr.vel:
				tr.vel = nv
				tr.t = maxf(float(tr.t), 3.0)
