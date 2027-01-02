extends RefCounted
## Weapon frames and a magazine (the Dec 4 plan, phase 2): the web game's frames in the web game's units
## (src/game/weapons.ts AUTO and weapon-classes.ts FRAMES — damage is a multiplier on a base bullet, fireRate seconds a
## pull, spread radians from the hip, adsSpread the fraction of it when aiming) with weapon-meta.ts range bands. The
## magazine logic is the web game's too: a pull with an empty mag starts a reload, `burst` bolts a pull spaced `burst_gap`.
## Pure: no nodes, so tests/combat/weapons_test.gd runs it headless.

const Feel := preload("res://scripts/combat/feel.gd")

const FRAMES := {
	"AUTO": { "name": "Auto Rifle", "model": "rifle.glb", "damage": 1.0, "fire_rate": 0.11, "burst": 1, "burst_gap": 0.0, "spread": 0.035, "ads_spread": 0.35, "recoil": 0.006, "mag": 32, "reserve": 192, "reload": 1.6,
		"range_full": 28.0, "range_end": 55.0, "range_floor": 0.7, "precision": 1.5, "muzzle_dz": 0.0, "stability": 62, "handling": 55, "pattern": 78, "zoom": 0.78, "category": "Assault Rifle", "perks": ["rampage", "kill_clip", "rapid_hit", "subsistence"], "label": "Rapid-fire · mid range" },
	"SNIPER": { "name": "Sniper Rifle", "model": "rifle-sniper.glb", "damage": 6.5, "fire_rate": 1.05, "burst": 1, "burst_gap": 0.0, "spread": 0.06, "ads_spread": 0.08, "recoil": 0.07, "mag": 5, "reserve": 30, "reload": 2.6,
		"range_full": 150.0, "range_end": 250.0, "range_floor": 0.9, "precision": 2.4, "muzzle_dz": 0.372, "stability": 40, "handling": 30, "pattern": 92, "zoom": 0.32, "category": "Sniper Rifle", "perks": ["snapshot", "outlaw", "firefly", "box_breathing"], "label": "One shot · aim down sights" },
	"FUSION": { "name": "Fusion Rifle", "model": "rifle-fusion.glb", "damage": 2.2, "fire_rate": 1.1, "burst": 5, "burst_gap": 0.035, "charge": 0.45, "spread": 0.02, "ads_spread": 0.6, "recoil": 0.008, "mag": 20, "reserve": 100, "reload": 2.2,
		"range_full": 18.0, "range_end": 36.0, "range_floor": 0.4, "precision": 1.1, "muzzle_dz": 0.07, "stability": 58, "handling": 45, "pattern": 70, "zoom": 0.75, "category": "Fusion Rifle", "perks": ["backup_plan", "kill_clip", "rampage", "rapid_hit"], "label": "Five-bolt volley · close to mid" },
	# the authored sidearm / shotgun / SMG / LMG / heavy (public/models/weapons via scripts/build-weapons.py), Nov 8
	"SMG": { "name": "Submachine Gun", "model": "rifle-smg.glb", "damage": 0.72, "fire_rate": 0.065, "burst": 1, "burst_gap": 0.0, "spread": 0.026, "ads_spread": 0.55, "recoil": 0.005, "mag": 40, "reserve": 240, "reload": 1.5,
		"range_full": 14.0, "range_end": 32.0, "range_floor": 0.55, "precision": 1.35, "muzzle_dz": 0.0, "stability": 55, "handling": 80, "pattern": 60, "zoom": 0.85, "category": "Submachine Gun", "perks": ["rampage", "subsistence", "kill_clip", "dragonfly"], "label": "Fastest fire · close range" },
	"SHOTGUN": { "name": "Breach Shotgun", "model": "shotgun.glb", "damage": 0.95, "pellets": 8, "fire_rate": 0.8, "burst": 1, "burst_gap": 0.0, "spread": 0.075, "ads_spread": 0.75, "recoil": 0.04, "mag": 6, "reserve": 42, "reload": 2.4,
		"range_full": 8.0, "range_end": 20.0, "range_floor": 0.2, "precision": 1.15, "muzzle_dz": 0.0, "stability": 35, "handling": 60, "pattern": 85, "zoom": 0.9, "category": "Shotgun", "perks": ["trench_barrel", "outlaw", "rampage", "subsistence"], "label": "Close quarters · one-shot inside 8 m" },
	"SIDEARM": { "name": "Hand Cannon", "model": "pistol.glb", "damage": 2.4, "fire_rate": 0.34, "burst": 1, "burst_gap": 0.0, "spread": 0.012, "ads_spread": 0.4, "recoil": 0.03, "mag": 8, "reserve": 64, "reload": 1.3,
		"range_full": 26.0, "range_end": 48.0, "range_floor": 0.6, "precision": 2.0, "muzzle_dz": -0.3, "stability": 45, "handling": 70, "pattern": 88, "zoom": 0.82, "category": "Hand Cannon", "perks": ["outlaw", "firefly", "rapid_hit", "kill_clip"], "label": "Precision · rewards headshots" },
	"LMG": { "name": "Light Machine Gun", "model": "heavy.glb", "damage": 1.05, "fire_rate": 0.095, "burst": 1, "burst_gap": 0.0, "spread": 0.045, "ads_spread": 0.45, "recoil": 0.009, "mag": 80, "reserve": 320, "reload": 3.6,
		"range_full": 32.0, "range_end": 60.0, "range_floor": 0.7, "precision": 1.4, "muzzle_dz": 0.1, "stability": 70, "handling": 25, "pattern": 74, "zoom": 0.8, "category": "Light Machine Gun", "perks": ["rampage", "subsistence", "dragonfly", "kill_clip"], "label": "Big magazine · sustained fire" },
	"HEAVY": { "name": "Heavy Cannon", "model": "heavy.glb", "damage": 6.5, "fire_rate": 0.9, "burst": 1, "burst_gap": 0.0, "spread": 0.01, "ads_spread": 0.5, "recoil": 0.05, "mag": 4, "reserve": 20, "reload": 2.6,
		"range_full": 100.0, "range_end": 160.0, "range_floor": 0.85, "precision": 1.8, "muzzle_dz": 0.1, "stability": 50, "handling": 30, "pattern": 90, "zoom": 0.7, "category": "Heavy Cannon", "perks": ["outlaw", "firefly", "rampage", "box_breathing"], "label": "High impact · long range" },
	# the owner's weapon list (Nov 22, "weapons with distinct personalities"): pistols, marksman rifles, rocket and
	# grenade launchers and bows join the web frames; rockets and grenades fly (gunplay hands them to heavy_weapons.gd)
	"PISTOL": { "name": "Sidearm Pistol", "model": "pistol.glb", "damage": 1.45, "fire_rate": 0.16, "burst": 1, "burst_gap": 0.0, "spread": 0.016, "ads_spread": 0.45, "recoil": 0.012, "mag": 15, "reserve": 105, "reload": 1.1,
		"range_full": 20.0, "range_end": 40.0, "range_floor": 0.6, "precision": 1.6, "muzzle_dz": -0.3, "stability": 68, "handling": 90, "pattern": 80, "zoom": 0.85, "category": "Pistol", "perks": ["rapid_hit", "kill_clip", "subsistence", "dragonfly"], "label": "Quick draw · semi-auto" },
	"MARKSMAN": { "name": "Marksman Rifle", "model": "rifle-sniper.glb", "damage": 3.1, "fire_rate": 0.38, "burst": 1, "burst_gap": 0.0, "spread": 0.02, "ads_spread": 0.2, "recoil": 0.028, "mag": 12, "reserve": 72, "reload": 2.0,
		"range_full": 70.0, "range_end": 120.0, "range_floor": 0.8, "precision": 1.9, "muzzle_dz": 0.372, "stability": 58, "handling": 50, "pattern": 86, "zoom": 0.5, "category": "Marksman Rifle", "perks": ["outlaw", "firefly", "snapshot", "rapid_hit"], "label": "Semi-auto · long range" },
	"ROCKET": { "name": "Rocket Launcher", "model": "launcher.glb", "damage": 20.0, "fire_rate": 1.2, "burst": 1, "burst_gap": 0.0, "spread": 0.004, "ads_spread": 0.6, "recoil": 0.09, "mag": 1, "reserve": 6, "reload": 2.8,
		"range_full": 200.0, "range_end": 300.0, "range_floor": 1.0, "precision": 1.0, "muzzle_dz": 0.3, "stability": 40, "handling": 20, "pattern": 95, "zoom": 0.7, "category": "Rocket Launcher", "perks": ["cluster_bomb", "impact_casing", "backup_plan"],
		"projectile": { "kind": "rocket", "speed": 48.0, "gravity": 0.0, "radius": 6.0 }, "label": "Splash · one big hit" },
	"GL": { "name": "Grenade Launcher", "model": "launcher.glb", "damage": 6.0, "fire_rate": 0.7, "burst": 1, "burst_gap": 0.0, "spread": 0.01, "ads_spread": 0.6, "recoil": 0.05, "mag": 4, "reserve": 20, "reload": 2.4,
		"range_full": 120.0, "range_end": 200.0, "range_floor": 1.0, "precision": 1.0, "muzzle_dz": 0.3, "stability": 50, "handling": 40, "pattern": 92, "zoom": 0.75, "category": "Grenade Launcher", "perks": ["cluster_bomb", "impact_casing", "rampage"],
		"projectile": { "kind": "gl", "speed": 30.0, "gravity": 14.0, "radius": 4.5 }, "label": "Arcing shells · splash" },
	"BOW": { "name": "Combat Bow", "model": "", "damage": 5.2, "fire_rate": 0.25, "burst": 1, "burst_gap": 0.0, "spread": 0.004, "ads_spread": 0.3, "recoil": 0.02, "mag": 1, "reserve": 40, "reload": 0.0,
		"range_full": 60.0, "range_end": 110.0, "range_floor": 0.8, "precision": 2.0, "muzzle_dz": 0.0, "stability": 80, "handling": 65, "pattern": 96, "zoom": 0.6, "category": "Bow", "perks": ["archers_tempo", "firefly", "outlaw"],
		"draw": 0.6, "label": "Draw and release · silent" },
	# the owner's Dec 5 list ("swords lightsabors shotguns combat shotguns automatic shotguns auto rifles light mechine
	# guns rocket launchers grenade launcher rail guns mini guns snipers heavy snipers and other futuristic weapons from
	# destiny"): the frames the game did not have yet. `spin` is a minigun's spool-up (seconds held before it fires);
	# `pierce` is how many bodies one bolt goes through (gunplay.gd _fire_one)
	"COMBAT_SHOTGUN": { "name": "Combat Shotgun", "model": "shotgun-combat.glb", "damage": 0.72, "pellets": 8, "fire_rate": 0.3, "burst": 1, "burst_gap": 0.0, "spread": 0.07, "ads_spread": 0.75, "recoil": 0.032, "mag": 8, "reserve": 48, "reload": 2.6,
		"range_full": 9.0, "range_end": 22.0, "range_floor": 0.2, "precision": 1.15, "muzzle_dz": 0.0, "stability": 42, "handling": 66, "pattern": 80, "zoom": 0.9, "category": "Combat Shotgun", "perks": ["trench_barrel", "rampage", "subsistence", "outlaw"], "label": "Semi-auto · fast follow-ups" },
	"AUTO_SHOTGUN": { "name": "Auto Shotgun", "model": "shotgun-auto.glb", "damage": 0.5, "pellets": 7, "fire_rate": 0.16, "burst": 1, "burst_gap": 0.0, "spread": 0.08, "ads_spread": 0.8, "recoil": 0.026, "mag": 12, "reserve": 48, "reload": 3.0,
		"range_full": 7.0, "range_end": 18.0, "range_floor": 0.2, "precision": 1.1, "muzzle_dz": 0.0, "stability": 38, "handling": 55, "pattern": 70, "zoom": 0.9, "category": "Auto Shotgun", "perks": ["rampage", "subsistence", "kill_clip", "trench_barrel"], "label": "Drum-fed · full auto, close" },
	"PULSE": { "name": "Pulse Rifle", "model": "pulse-rifle.glb", "damage": 0.9, "fire_rate": 0.32, "burst": 3, "burst_gap": 0.06, "spread": 0.022, "ads_spread": 0.3, "recoil": 0.009, "mag": 36, "reserve": 216, "reload": 1.8,
		"range_full": 36.0, "range_end": 64.0, "range_floor": 0.7, "precision": 1.6, "muzzle_dz": 0.0, "stability": 66, "handling": 60, "pattern": 84, "zoom": 0.7, "category": "Pulse Rifle", "perks": ["rapid_hit", "kill_clip", "rampage", "outlaw"], "label": "Three-round burst · mid range" },
	"TRACE": { "name": "Trace Rifle", "model": "trace-rifle.glb", "damage": 0.4, "fire_rate": 0.045, "burst": 1, "burst_gap": 0.0, "spread": 0.004, "ads_spread": 0.5, "recoil": 0.001, "mag": 90, "reserve": 180, "reload": 2.2,
		"range_full": 30.0, "range_end": 55.0, "range_floor": 0.6, "precision": 1.3, "muzzle_dz": 0.0, "stability": 95, "handling": 60, "pattern": 98, "zoom": 0.8, "category": "Trace Rifle", "perks": ["rampage", "subsistence", "dragonfly", "kill_clip"], "label": "Continuous beam · no recoil" },
	"HEAVY_SNIPER": { "name": "Heavy Sniper", "model": "sniper-am.glb", "damage": 11.0, "pierce": 2, "fire_rate": 1.5, "burst": 1, "burst_gap": 0.0, "spread": 0.07, "ads_spread": 0.05, "recoil": 0.11, "mag": 3, "reserve": 12, "reload": 3.2,
		"range_full": 220.0, "range_end": 350.0, "range_floor": 0.95, "precision": 2.6, "muzzle_dz": 0.372, "stability": 30, "handling": 20, "pattern": 94, "zoom": 0.22, "category": "Heavy Sniper", "perks": ["box_breathing", "firefly", "outlaw", "snapshot"], "label": "Anti-materiel · through two bodies" },
	"RAILGUN": { "name": "Railgun", "model": "railgun.glb", "damage": 14.0, "pierce": 4, "charge": 0.7, "fire_rate": 1.4, "burst": 1, "burst_gap": 0.0, "spread": 0.003, "ads_spread": 0.5, "recoil": 0.09, "mag": 3, "reserve": 12, "reload": 3.0,
		"range_full": 300.0, "range_end": 400.0, "range_floor": 1.0, "precision": 1.8, "muzzle_dz": 0.2, "stability": 45, "handling": 25, "pattern": 99, "zoom": 0.45, "category": "Railgun", "perks": ["firefly", "backup_plan", "rampage"], "label": "Charge · a slug through four bodies" },
	"MINIGUN": { "name": "Minigun", "model": "minigun.glb", "damage": 0.55, "spin": 0.6, "fire_rate": 0.035, "burst": 1, "burst_gap": 0.0, "spread": 0.05, "ads_spread": 0.6, "recoil": 0.004, "mag": 240, "reserve": 240, "reload": 4.2,
		"range_full": 30.0, "range_end": 60.0, "range_floor": 0.6, "precision": 1.2, "muzzle_dz": 0.1, "stability": 75, "handling": 10, "pattern": 60, "zoom": 0.85, "category": "Minigun", "perks": ["rampage", "subsistence", "dragonfly"], "label": "Spins up · a wall of lead" },
	# Jan 1 19:13 (owner "Next": the Destiny gaps' later list). GLAIVE: a blade on a pole that fires — slow energy bolts
	# with a small burst on special ammo; with it in hand the melee strikes are the glaive's, harder and longer
	# (close_combat.gd hold_mult / hold_reach). HEAVY_SWORD: a heavy-slot sword whose ammo is swings — the trigger swings
	# it (a heavy strike at three times the damage, close_combat.gd next_mult), no bullets (gunplay.gd _sword_step).
	"GLAIVE": { "name": "Glaive", "model": "spear.glb", "damage": 3.4, "fire_rate": 0.42, "burst": 1, "burst_gap": 0.0, "spread": 0.006, "ads_spread": 0.5, "recoil": 0.03, "mag": 6, "reserve": 18, "reload": 1.8,
		"range_full": 40.0, "range_end": 70.0, "range_floor": 0.8, "precision": 1.3, "muzzle_dz": 0.5, "stability": 70, "handling": 55, "pattern": 95, "zoom": 0.85, "category": "Glaive", "perks": ["rampage", "subsistence", "kill_clip"],
		"projectile": { "kind": "gl", "speed": 46.0, "gravity": 0.6, "radius": 2.2 }, "melee_mult": 1.6, "melee_reach": 0.9, "label": "Energy bolts · the blade up close" },
	"HEAVY_SWORD": { "name": "Sword", "model": "sword.glb", "damage": 0.0, "fire_rate": 0.9, "burst": 1, "burst_gap": 0.0, "spread": 0.0, "ads_spread": 1.0, "recoil": 0.0, "mag": 8, "reserve": 8, "reload": 0.0,
		"range_full": 3.0, "range_end": 4.0, "range_floor": 1.0, "precision": 1.0, "muzzle_dz": 0.0, "stability": 100, "handling": 70, "pattern": 100, "zoom": 1.0, "category": "Sword", "perks": ["whirlwind_blade", "relentless_strikes"],
		"swing_mult": 3.0, "swing_reach": 1.2, "label": "Eight heavy swings · no bullets" },
}
## FAMILIES (owner, Dec 5 21:35: "create more weapons use destiny's weapons list as a reference"). Destiny's guns come in
## frame families inside each type — a hand cannon is Aggressive, Precision, Adaptive or Lightweight, each with its own
## fire rate, hit and handling — and that is most of its variety. Here a gun keeps its TYPE (`frame`: every system that
## asks "is this a SNIPER?" still works) and may carry a FAMILY (`arch`) that changes only the numbers it names:
##   "key": value       sets it                     "*key": k     scales the type's own number
## A family may also move a gun to another ammo (`ammo`) — Destiny's heavy grenade launcher and linear fusion rifle are
## families of the grenade launcher and the fusion rifle on heavy ammo — and a family's `label` is its card line.
## `spec(frame, arch)` is the merged table every stat read goes through; "" (or an unknown family) is the type as it was.
const ARCHETYPES := {
	"AUTO": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.083, "*damage": 0.8, "*range_full": 0.85, "stability": 68, "label": "720 rpm · shreds up close" },
		"adaptive":    { "family": "Adaptive", "fire_rate": 0.1, "*damage": 0.92, "label": "600 rpm · all-rounder" },
		"precision":   { "family": "Precision", "fire_rate": 0.133, "*damage": 1.18, "precision": 1.75, "pattern": 94, "*range_full": 1.15, "label": "450 rpm · straight climb, rewards heads" },
		"high_impact": { "family": "High-Impact", "fire_rate": 0.167, "*damage": 1.42, "*range_full": 1.25, "*recoil": 1.4, "*handling": 0.85, "label": "360 rpm · heavy hits at range" },
	},
	"PULSE": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.26, "*damage": 0.8, "label": "Fast bursts · close-mid" },
		"lightweight": { "family": "Lightweight", "*damage": 0.86, "*handling": 1.35, "label": "Light · moves and draws fast" },
		"high_impact": { "family": "High-Impact", "fire_rate": 0.42, "*damage": 1.3, "*range_full": 1.2, "*recoil": 1.3, "label": "Slow bursts · long reach" },
		"aggressive":  { "family": "Aggressive", "burst": 4, "burst_gap": 0.05, "fire_rate": 0.4, "*damage": 0.95, "*recoil": 1.35, "*mag": 1.0, "label": "Four-round burst · kicks hard" },
	},
	"MARKSMAN": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.29, "*damage": 0.8, "*mag": 1.3, "label": "Fast scout · forgiving" },
		"lightweight": { "family": "Lightweight", "fire_rate": 0.33, "*damage": 0.9, "*handling": 1.4, "label": "Light scout · on the move" },
		"precision":   { "family": "Precision", "fire_rate": 0.43, "*damage": 1.12, "precision": 2.1, "label": "Precision scout · head-taps" },
		"high_impact": { "family": "High-Impact", "fire_rate": 0.5, "*damage": 1.3, "*range_full": 1.2, "label": "Heavy scout · long lanes" },
		"aggressive":  { "family": "Aggressive", "fire_rate": 0.6, "*damage": 1.6, "*recoil": 1.5, "*mag": 0.6, "label": "Slow scout · two to the head" },
	},
	"SIDEARM": {
		"aggressive":  { "family": "Aggressive", "fire_rate": 0.5, "*damage": 1.3, "*range_full": 1.15, "*recoil": 1.45, "*mag": 0.75, "label": "120 rpm · huge kick, huge hit" },
		"precision":   { "family": "Precision", "fire_rate": 0.333, "*damage": 1.0, "pattern": 94, "label": "180 rpm · steady, quick follow-ups" },
		"adaptive":    { "family": "Adaptive", "fire_rate": 0.43, "*damage": 1.15, "label": "140 rpm · the classic" },
		"lightweight": { "family": "Lightweight", "fire_rate": 0.4, "*damage": 1.1, "*handling": 1.3, "label": "150 rpm · fast to draw and move" },
	},
	"SMG": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.06, "*damage": 0.92, "label": "1000 rpm · a hose" },
		"lightweight": { "family": "Lightweight", "fire_rate": 0.07, "*handling": 1.15, "label": "Light · runs and guns" },
		"precision":   { "family": "Precision", "fire_rate": 0.08, "*damage": 1.12, "pattern": 90, "*range_full": 1.2, "label": "750 rpm · holds its line" },
		"aggressive":  { "family": "Aggressive", "fire_rate": 0.1, "*damage": 1.35, "*range_full": 1.15, "*recoil": 1.3, "label": "600 rpm · hits hard" },
	},
	"PISTOL": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.12, "*damage": 0.82, "*mag": 1.3, "label": "Fast trigger · deep mag" },
		"precision":   { "family": "Precision", "fire_rate": 0.22, "*damage": 1.4, "precision": 1.9, "label": "Slow and accurate" },
		"burst":       { "family": "Burst", "burst": 3, "burst_gap": 0.05, "fire_rate": 0.34, "*damage": 0.82, "*mag": 1.2, "label": "Three-round burst sidearm" },
	},
	"LMG": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.067, "*damage": 0.78, "*mag": 1.2, "label": "900 rpm · a wall of fire" },
		"high_impact": { "family": "High-Impact", "fire_rate": 0.125, "*damage": 1.35, "*range_full": 1.2, "*recoil": 1.3, "label": "450 rpm · each round lands" },
	},
	"SHOTGUN": {
		"precision":   { "family": "Precision", "*spread": 0.55, "*range_full": 1.4, "*range_end": 1.3, "label": "Tight spread · reaches further" },
		"aggressive":  { "family": "Aggressive", "fire_rate": 1.0, "*damage": 1.15, "*spread": 1.2, "*recoil": 1.3, "label": "Slow pump · one shot up close" },
		"lightweight": { "family": "Lightweight", "fire_rate": 0.65, "*damage": 0.9, "*handling": 1.35, "label": "Fast pump · slides in quick" },
	},
	"SNIPER": {
		"rapid":       { "family": "Rapid-Fire", "fire_rate": 0.8, "*damage": 0.8, "mag": 7, "*reload": 0.85, "label": "Fast bolt · deep mag" },
		"aggressive":  { "family": "Aggressive", "fire_rate": 1.3, "*damage": 1.22, "mag": 3, "*recoil": 1.3, "label": "Slow bolt · body shots hurt" },
	},
	# Jan 1 19:13: trace rifles get families like the rest
	"TRACE": {
		"focused":     { "family": "Focused", "*damage": 1.25, "fire_rate": 0.06, "range_full": 40.0, "range_end": 70.0, "label": "A tight, longer beam" },
		"rapid":       { "family": "Rapid", "*damage": 0.82, "fire_rate": 0.035, "mag": 110, "label": "Fast, wide-open beam" },
	},
	"FUSION": {
		"rapid":       { "family": "Rapid-Fire", "charge": 0.32, "*damage": 0.86, "label": "Quick charge · close" },
		"precision":   { "family": "Precision", "*spread": 0.6, "*range_full": 1.3, "charge": 0.52, "label": "Tight volley · mid range" },
		"high_impact": { "family": "High-Impact", "charge": 0.62, "*damage": 1.25, "label": "Slow charge · big volley" },
		"linear":      { "family": "Linear", "name": "Linear Fusion Rifle", "category": "Linear Fusion Rifle", "ammo": "heavy", "burst": 1, "burst_gap": 0.0,
			"charge": 0.55, "fire_rate": 1.0, "damage": 9.0, "precision": 2.0, "pierce": 1, "spread": 0.002, "ads_spread": 0.3, "zoom": 0.4, "mag": 6, "reserve": 18,
			"range_full": 120.0, "range_end": 200.0, "range_floor": 0.9, "recoil": 0.05, "pattern": 96, "label": "Charged precision bolt · heavy" },
	},
	"GL": {
		"wave":        { "family": "Wave", "*damage": 0.8, "projectile": { "kind": "gl", "speed": 26.0, "gravity": 18.0, "radius": 6.0 }, "label": "Short lob · wide blast" },
		# Jan 1: two more special-ammo families, so the grenade launcher has a spread like the other types
		"compact":     { "family": "Compact", "fire_rate": 0.55, "*damage": 0.85, "*handling": 1.3, "projectile": { "kind": "gl", "speed": 34.0, "gravity": 14.0, "radius": 3.8 }, "label": "Quick lobs · tight blast" },
		"breach":      { "family": "Breach", "fire_rate": 0.9, "*damage": 1.25, "*recoil": 1.3, "projectile": { "kind": "gl", "speed": 44.0, "gravity": 7.0, "radius": 5.0 }, "label": "Flat, fast shell · hits hard" },
		"drum":        { "family": "Drum", "name": "Heavy Grenade Launcher", "category": "Heavy Grenade Launcher", "ammo": "heavy", "fire_rate": 0.5, "damage": 7.2, "mag": 6, "reserve": 18,
			"projectile": { "kind": "gl", "speed": 34.0, "gravity": 12.0, "radius": 5.5 }, "label": "Six-round drum · heavy" },
	},
	"ROCKET": {
		"aggressive":  { "family": "Aggressive", "*damage": 1.1, "projectile": { "kind": "rocket", "speed": 40.0, "gravity": 0.0, "radius": 7.5 }, "label": "Slow rocket · big blast" },
		"high_velocity": { "family": "High-Velocity", "*damage": 0.9, "projectile": { "kind": "rocket", "speed": 72.0, "gravity": 0.0, "radius": 5.0 }, "label": "Fast rocket · hard to dodge" },
	},
	"BOW": {
		"lightweight": { "family": "Lightweight", "draw": 0.48, "*damage": 0.88, "label": "Quick draw" },
		"precision":   { "family": "Precision", "draw": 0.72, "*damage": 1.18, "precision": 2.3, "label": "Slow draw · deadly" },
	},
}

static var _spec_cache := {}

## a gun's whole table: its type's numbers with its family's changes (see ARCHETYPES)
static func spec(frame: String, arch := "") -> Dictionary:
	frame = known(frame)
	if arch == "" or not (ARCHETYPES.get(frame, {}) as Dictionary).has(arch):
		return FRAMES[frame]
	var key := frame + ":" + arch
	if _spec_cache.has(key):
		return _spec_cache[key]
	var out: Dictionary = (FRAMES[frame] as Dictionary).duplicate(true)
	var mods: Dictionary = ARCHETYPES[frame][arch]
	for k in mods:
		var ks := String(k)
		if ks.begins_with("*"):
			var base := ks.substr(1)
			var v: Variant = float(out.get(base, 0.0)) * float(mods[k])
			out[base] = int(round(v)) if typeof(out.get(base)) == TYPE_INT else v
		else:
			out[ks] = mods[k]
	out["arch"] = arch
	_spec_cache[key] = out
	return out

## an item's family: the one it names (data/weapon_lines.json), else one fixed by its id among its type's families —
## so the hundreds of catalogue guns are not all the same gun, and a gun keeps its family across saves. A family that
## moves the gun to another ammo (linear fusion, drum launcher) is only ever named, never given this way.
static func arch_for(item: Dictionary) -> String:
	var frame := frame_for(item)
	var fams: Dictionary = ARCHETYPES.get(frame, {})
	var named := String(item.get("arch", ""))
	if named != "":
		return named if fams.has(named) else ""
	# a grenade launcher carried in the heavy slot is the heavy drum kind (its heavy ammo goes with the slot)
	if frame == "GL" and String(item.get("slot", "")) == "heavy":
		return "drum"
	var pool: Array = []
	for k in fams:
		if not (fams[k] as Dictionary).has("ammo"):
			pool.append(k)
	if pool.is_empty():
		return ""
	var id := String(item.get("id", item.get("name", "")))
	if id == "":
		return ""
	return String(pool[absi(id.hash()) % pool.size()])

## the families a type has (Destiny's frame list), in order
static func families(frame: String) -> Array:
	return (ARCHETYPES.get(frame, {}) as Dictionary).keys()

## the ammo a gun fires: its family's if it moves it (a linear fusion / drum launcher: heavy), else its type's
static func ammo_for(frame: String, arch := "") -> String:
	return String(spec(frame, arch).get("ammo", ammo_of(frame)))

const ORDER := ["AUTO", "SNIPER", "FUSION", "SMG", "SHOTGUN", "SIDEARM", "LMG", "HEAVY"]
## every frame a gear item can fire as (ORDER is the bare kit a view starts with)
const ALL := ["AUTO", "SNIPER", "FUSION", "SMG", "SHOTGUN", "SIDEARM", "LMG", "HEAVY", "PISTOL", "MARKSMAN", "ROCKET", "GL", "BOW",
	"COMBAT_SHOTGUN", "AUTO_SHOTGUN", "PULSE", "TRACE", "HEAVY_SNIPER", "RAILGUN", "MINIGUN", "GLAIVE", "HEAVY_SWORD"]

## Destiny's three ammo types (owner, Dec 3: "gun load out should be like destiny"), by frame: PRIMARY (white) never
## runs dry, SPECIAL (green) and HEAVY (purple) come from the bricks foes drop (gunplay.gd). The gear's slots follow the
## same split (gear_store.gd SLOT_FRAMES: primary / special / heavy).
const AMMO_OF := { "AUTO": "primary", "SMG": "primary", "SIDEARM": "primary", "PISTOL": "primary", "MARKSMAN": "primary",
	"BOW": "primary", "SHOTGUN": "special", "SNIPER": "special", "FUSION": "special", "GL": "special", "LMG": "heavy",
	"HEAVY": "heavy", "ROCKET": "heavy", "PULSE": "primary", "COMBAT_SHOTGUN": "special", "AUTO_SHOTGUN": "special",
	"TRACE": "special", "HEAVY_SNIPER": "heavy", "RAILGUN": "heavy", "MINIGUN": "heavy", "GLAIVE": "special", "HEAVY_SWORD": "heavy" }
const AMMO_COLOR := { "primary": Color(0.93, 0.93, 0.9), "special": Color(0.35, 0.95, 0.45), "heavy": Color(0.72, 0.42, 1.0) }

static func ammo_of(frame: String) -> String:
	return String(AMMO_OF.get(frame, "primary"))

## the reserve a gun goes out with (and is topped back to at a chapter's start): a primary's full bag; a special gun
## two magazines, a heavy one magazine (a rocket launcher two rockets) — the rest comes from bricks
static func start_reserve(frame: String, arch := "") -> int:
	var f: Dictionary = spec(frame, arch)
	match ammo_for(frame, arch):
		"special":
			return mini(int(f.mag) * 2, int(f.reserve))
		"heavy":
			return mini(maxi(int(f.mag), 2), int(f.reserve))
	return int(f.reserve)

## what one brick of a gun's ammo puts back: a special gun one magazine (at least three rounds), a heavy one a
## magazine (at least two rockets)
static func brick_rounds(frame: String, arch := "") -> int:
	var f: Dictionary = spec(frame, arch)
	return maxi(int(f.mag), 3 if ammo_for(frame, arch) == "special" else 2)

## rays per bolt: a shotgun's pellets, one for everything else
static func pellets(frame: String, arch := "") -> int:
	return int(spec(frame, arch).get("pellets", 1))

## a frame name the gear may carry; unknown ones fire as AUTO
static func known(frame: String) -> String:
	return frame if FRAMES.has(frame) else "AUTO"
## one base bullet's damage in hull points (the web game's troopers have 10)
const BASE_DAMAGE := 10.0

## damage falloff with distance: full inside range_full, down to range_floor at range_end (weapon-meta.ts)
static func falloff(frame: String, dist: float, arch := "") -> float:
	var f: Dictionary = spec(frame, arch)
	if dist <= f.range_full:
		return 1.0
	var t: float = clampf((dist - f.range_full) / maxf(f.range_end - f.range_full, 0.01), 0.0, 1.0)
	return lerpf(1.0, f.range_floor, t)

## the hit's damage: base × frame × falloff × precision on a head
static func damage(frame: String, dist: float, head := false, arch := "") -> float:
	var f: Dictionary = spec(frame, arch)
	return BASE_DAMAGE * float(f.damage) * falloff(frame, dist, arch) * (float(f.precision) if head else 1.0)

## which frame a gear item fires as. The gear export (export-godot-gear.ts) gives the web's coarse frame; the item's class
## and name pick the owner's categories: bows and crossbows draw, grenade launchers and rockets fly, a "pistol" class that
## is not a hand cannon is a pistol, a scout / marksman rifle fires semi-auto
static func frame_for(item: Dictionary) -> String:
	var cls := String(item.get("cls", "")).to_lower()
	var name := String(item.get("name", "")).to_lower()
	var f := known(String(item.get("frame", "AUTO")))
	if cls in ["bow", "crossbow"]:
		return "BOW"
	if f == "ROCKET":
		return "ROCKET"
	# a heavy launcher named for rockets fires rockets (Jan 1: Cataclysm, World Ender, Tankbuster RL and Swarm Pod had been
	# lobbing grenades on special ammo out of the heavy slot); any other heavy launcher is a drum grenade launcher
	# (arch_for gives it the drum family, so it keeps heavy ammo)
	var words := name.replace("-", " ").split(" ", false)
	if String(item.get("slot", "")) == "heavy" and (cls == "launcher" or f == "HEAVY") \
			and (name.contains("rocket") or "rl" in words or name.contains("cataclysm") or name.contains("ender") or name.contains("swarm")):
		return "ROCKET"
	if cls == "launcher" or "gl" in words:
		return "GL"
	if cls == "pistol" and not (name.contains("cannon") or name.contains("slugger") or name.contains("magnum") or name.contains("revolver")):
		return "PISTOL"
	if (cls in ["ar", "auto"] or f == "AUTO") and (name.contains("marksman") or name.contains("scout") or name.contains("dmr") or name.contains("longshot")):
		return "MARKSMAN"
	return f

## the ten numbers on a weapon card (0-100 bars, the rest as read), from the frame and the item's power multiplier
static func stats(frame: String, mult := 1.0, element := "BALLISTIC", perks: Array = [], arch := "") -> Dictionary:
	var f: Dictionary = spec(frame, arch)
	var per_shot := BASE_DAMAGE * float(f.damage) * mult * pellets(frame, arch)
	var rpm := 60.0 / maxf(float(f.fire_rate) / maxf(float(f.burst), 1.0), 0.01) if float(f.burst) <= 1 else 60.0 / float(f.fire_rate)
	return {
		"category": String(f.get("category", f.name)) + ((" · " + String(f.family)) if f.has("family") and not String(f.get("category", "")).contains(String(f.family)) else ""),
		"family": String(f.get("family", "")),
		"damage": clampi(int(round(per_shot / 1.4)), 1, 100),
		"range": clampi(int(round(float(f.range_full) / 1.5)), 5, 100),
		"fire_rate": int(round(rpm)),
		"accuracy": clampi(int(round(100.0 - float(f.spread) * 900.0)), 5, 100),
		"stability": int(f.stability),
		"reload": clampi(int(round(100.0 - float(f.reload) * 22.0)), 5, 100) if float(f.reload) > 0.0 else 100,
		"magazine": int(f.mag),
		"handling": int(f.handling),
		"element": element,
		"perks": perks.map(func(k): return String(PERKS.get(k, {}).get("name", k))),
	}

## the gun's kick for shot `i` of a string (Destiny's recoil direction): up by `recoil` less what stability holds, and a
## sideways wander that follows the frame's own pattern — a high `pattern` climbs straight, a low one snakes. Seeded by
## the frame so a gun always kicks the same way and can be learnt. Aiming down sights halves it. (yaw, pitch) radians.
static func recoil_kick(frame: String, i: int, ads := false, stability_bonus := 0.0, arch := "") -> Vector2:
	var f: Dictionary = spec(frame, arch)
	var hold := clampf((float(f.stability) + stability_bonus) / 100.0, 0.0, 1.0)
	var up := float(f.recoil) * (1.25 - 0.75 * hold) * (0.55 if ads else 1.0)
	var seed := float((frame + arch).hash() % 997) * 0.013
	var wander := (1.0 - float(f.pattern) / 100.0) * 1.4
	var side := (sin(i * 0.85 + seed) * 0.7 + sin(i * 2.3 + seed * 3.0) * 0.3) * wander * up
	# the first shots climb hardest (the bloom settles once the string is going)
	var climb := up * (1.15 if i < 3 else 0.9)
	return Vector2(side, climb)

## the elements (data/gear.json items carry one): what a hit does past its damage. gunplay.gd applies them to Targets.
const ELEMENTS := {
	"BALLISTIC": { "color": Color(0.95, 0.9, 0.8), "unshielded": 1.15, "shield": 1.0 },
	"THERMAL": { "color": Color(1.0, 0.5, 0.15), "unshielded": 1.0, "shield": 1.5, "burn": 9.0, "burn_s": 3.0 },
	"VOLT":     { "color": Color(0.45, 0.85, 1.0), "unshielded": 1.0, "shield": 1.5, "chain": 0.35, "chain_r": 5.0, "chain_n": 2 },
	"NULL":    { "color": Color(0.7, 0.35, 1.0), "unshielded": 1.0, "shield": 1.5, "weaken": 1.2, "weaken_s": 4.0 },
	"CRYO":    { "color": Color(0.6, 0.9, 1.0), "unshielded": 1.0, "shield": 1.5, "slow": 0.5, "slow_s": 2.0, "freeze_at": 5, "freeze_s": 1.5 },
	"PLASMA":  { "color": Color(1.0, 0.35, 0.7), "unshielded": 1.0, "shield": 2.2 },
}
## the elements' names before the original-names pass (Dec 2), as older saves and data still carry them
const ELEMENT_RENAMED := { "KINETIC": "BALLISTIC", "VOID": "NULL", "ARC": "VOLT" }

static func element_of(e: String) -> Dictionary:
	var k := e.to_upper()
	return ELEMENTS.get(String(ELEMENT_RENAMED.get(k, k)), ELEMENTS.BALLISTIC)

## perks: what each does is in Gun (damage_mult / reload_mult / stability_bonus / on_hit / on_kill) or, for the ones that
## spawn something, in gunplay.gd (`firefly`, `dragonfly`, `cluster_bomb`)
const PERKS := {
	"rampage":       { "name": "Rampage", "text": "Kills stack +10% damage (×3) for 4.5 s" },
	"kill_clip":     { "name": "Kill Clip", "text": "Reload after a kill: +25% damage for 5 s" },
	"rapid_hit":     { "name": "Rapid Hit", "text": "Precision hits speed reloads and steady the gun" },
	"subsistence":   { "name": "Subsistence", "text": "Kills refill part of the magazine" },
	"outlaw":        { "name": "Outlaw", "text": "Precision kills: reloads 40% faster for 6 s" },
	"firefly":       { "name": "Firefly", "text": "Precision kills explode" },
	"dragonfly":     { "name": "Dragonfly", "text": "Precision kills burst in an elemental blast" },
	"snapshot":      { "name": "Snapshot Sights", "text": "Aims down sights much faster" },
	"box_breathing": { "name": "Box Breathing", "text": "Aiming still for 1 s: the next precision hit +30%" },
	"backup_plan":   { "name": "Backup Plan", "text": "Faster handling, a little less damage" },
	"trench_barrel": { "name": "Trench Barrel", "text": "A melee kill: +50% damage for 5 s" },
	"cluster_bomb":  { "name": "Cluster Bomb", "text": "The blast throws three bomblets" },
	"impact_casing": { "name": "Impact Casing", "text": "+10% impact damage" },
	"archers_tempo": { "name": "Archer's Tempo", "text": "Precision hits: the next draw is faster" },
	# exotic perks (rarity "exotic" items carry one of these as their signature)
	"overcharge":    { "name": "Overcharge", "text": "Every 6th hit lands ×3", "exotic": true },
	"tempest":       { "name": "Tempest", "text": "Hits jolt: chain arcs to two more foes", "exotic": true },
	"devour":        { "name": "Devour", "text": "Kills restore shield and hull", "exotic": true },
}
const EXOTIC_PERKS := ["overcharge", "tempest", "devour"]
## the named exotics' own signature (Nov 28): arc and plasma weapons chain (Tempest), void and cryo ones feed on kills (Devour),
## thermal and kinetic ones build to the big hit (Overcharge); an exotic not named here rolls one by its id
const SIGNATURE := {
	"Vanta Repeater": "devour", "Skitter": "tempest", "Final Verdict": "overcharge", "Hush": "devour", "Gravedigger": "overcharge", "Avalanche": "devour",
	"Prism Breaker": "tempest", "Solstice Cannon": "overcharge", "Redline": "overcharge",
	"Lightbringer": "tempest", "Eclipse SMG": "overcharge", "Doombringer": "overcharge", "Soulpiercer": "devour", "Dominator": "tempest",
	"Worldbreaker": "overcharge", "Light of Solara": "tempest", "Silent Horizon": "devour", "Storm Sovereign": "tempest", "Gravity Pike": "devour",
	"World Ender": "overcharge", "Aether Rifle": "tempest", "Reality-Shift Carbine": "devour", "Echo Lance": "tempest", "Fracture Core Shard": "devour",
}

## a worn item's perks, fixed by its id (so the same rifle always rolls the same): two from the frame's pool, and an
## exotic's signature perk first
static func item_perks(item_id: String, frame: String, rarity := "", item_name := "") -> Array:
	var pool: Array = (FRAMES[known(frame)].get("perks", []) as Array).duplicate()
	var out: Array = []
	var h := absi(item_id.hash())
	if rarity == "exotic":
		out.append(String(SIGNATURE.get(item_name, EXOTIC_PERKS[h % EXOTIC_PERKS.size()])))
	for k in 2:
		if pool.is_empty():
			break
		out.append(pool.pop_at((h >> (k * 5)) % pool.size()))
	return out

## A loaded weapon: its magazine, reserve, the cooldown between pulls, a burst in flight and a reload under way.
class Gun:
	var frame: String
	var arch := ""               # its family (ARCHETYPES), "" = the type as it is
	## the merged table, read once per gun (a nested class cannot call weapons.gd's own static funcs by name)
	var _def: Dictionary = {}
	static var _w: GDScript
	static func _weapons() -> GDScript:
		if _w == null:
			_w = load("res://scripts/combat/weapons.gd")
		return _w
	var mag: int
	var reserve: int
	var cool := 0.0
	var reloading := 0.0
	var _burst_left := 0
	var _burst_cool := 0.0
	## the worn item's name and damage multiplier (gear_store.gd loadout); the frame's own when bare
	var label := ""
	var item_id := ""            # the gear item it was loaded from (a relic's catalyst counts its kills)
	var orn := ""                # the ornament it wears (gear_store.gd ornaments): its finish in place of the colour set
	var mult := 1.0
	## the item's element and perks (gear), the perks' live state, the recoil string and the draw after a swap
	var element := "BALLISTIC"
	var perks: Array = []
	var rarity := ""
	## the piece's mod (gear_store.gd MODS: mag / reload / handling / damage) and the legs' Nimble Hands, set by gunplay's loadout
	var mod := ""
	var mag_bonus := 1.0
	var reload_bonus := 1.0
	var handling_bonus := 0.0
	var damage_bonus := 1.0
	## the gunsmith's runes (gear/gunsmith.gd) and the evolution stage; `rune_hits` counts this gun's landed bolts
	var runes: Array = []
	var evo := 0
	var rune_hits := 0
	var shot_i := 0              # shots in the current string (recoil pattern index)
	var since_shot := 9.0
	var drawing := 0.0           # seconds until a just-drawn gun can fire
	var tactical := false        # the reload under way started with rounds still in the mag (shorter)
	var reload_full := 0.0       # this reload's whole length, for its animation
	var charge := 0.0            # a bow's draw, seconds
	var spool := 0.0             # a fusion rifle's charge, seconds
	var spin := 0.0              # a minigun's barrels, seconds of spool (0..def.spin)
	var last_charge := 1.0       # the released draw, 0..1 (damage scales with it)
	var _was_trigger := false
	var _stacks := 0             # rampage
	var _stack_t := 0.0
	var _boost_t := 0.0          # kill clip / trench barrel
	var _boost := 1.0
	var _fast_t := 0.0           # outlaw
	var _rapid := 0              # rapid hit stacks
	var _rapid_t := 0.0
	var _kill_t := 9.0           # seconds since the last kill (kill clip)
	var hits := 0                # every hit (overcharge)
	## the item's own model (models/weapons/<file>, gear_store.gd model_for); "" = the frame's
	var model := ""
	## its ammo type: primary / special / heavy (AMMO_OF)
	var ammo := "primary"
	func _init(f: String, a := "") -> void:
		frame = f
		arch = a if (ARCHETYPES.get(f, {}) as Dictionary).has(a) else ""
		mag = int(def().mag)
		reserve = int(def().reserve)
		ammo = _weapons().ammo_for(f, arch)
	func has_perk(k: String) -> bool:
		return perks.has(k)
	## draw the gun (a swap): it fires after its handling time
	func draw() -> void:
		var h := float(def().get("handling", 50)) + (25.0 if has_perk("backup_plan") else 0.0) + handling_bonus
		drawing = Feel.draw_time(h)      # feel.gd (Destiny × CoD): quicker than it was
		charge = 0.0
		_was_trigger = false
	## seconds to raise the sights (ADS), by handling
	func ads_time() -> float:
		var h := float(def().get("handling", 50)) + (45.0 if has_perk("snapshot") else 0.0) + handling_bonus
		return Feel.ads_time(h)          # feel.gd: CoD-snappy sights
	## the perks' damage factor right now
	func damage_mult() -> float:
		var m := mult * damage_bonus * (1.0 + 0.1 * _stacks) * (_boost if _boost_t > 0.0 else 1.0)
		if has_perk("backup_plan"):
			m *= 0.85
		if has_perk("impact_casing"):
			m *= 1.1
		return m
	func reload_mult() -> float:
		return (0.6 if _fast_t > 0.0 else 1.0) * (1.0 - 0.06 * _rapid) * reload_bonus
	func stability_bonus() -> float:
		return 6.0 * _rapid
	## a hit landed: rapid hit / overcharge. Returns an extra factor for this hit (overcharge ×3)
	func on_hit(head: bool) -> float:
		hits += 1
		if head and has_perk("rapid_hit"):
			_rapid = mini(_rapid + 1, 5)
			_rapid_t = 2.0
		if has_perk("overcharge") and hits % 6 == 0:
			return 3.0
		return 1.0
	## a kill: rampage, kill clip's window, outlaw, trench barrel, subsistence
	func on_kill(head: bool, melee := false) -> void:
		_kill_t = 0.0
		if has_perk("rampage"):
			_stacks = mini(_stacks + 1, 3)
			_stack_t = 4.5
		if head and has_perk("outlaw"):
			_fast_t = 6.0
		if melee and has_perk("trench_barrel"):
			_boost = 1.5
			_boost_t = 5.0
		if has_perk("subsistence"):
			var back := maxi(1, mag_max() / 5)
			var take := mini(back, mini(reserve, mag_max() - mag))
			mag += take
			reserve -= take
	## the perks running right now, for the HUD's buff row (owner, Dec 25: "timed buffs appear on the HUD"): each
	## {name, t (seconds left), max, stacks}
	func active_buffs() -> Array:
		var out: Array = []
		if _stacks > 0 and _stack_t > 0.0:
			out.append({ "name": "Rampage", "t": _stack_t, "max": 4.5, "stacks": _stacks })
		if _boost_t > 0.0:
			out.append({ "name": "Trench Barrel" if _boost >= 1.5 else "Kill Clip", "t": _boost_t, "max": 5.0, "stacks": 0 })
		if _fast_t > 0.0:
			out.append({ "name": "Outlaw", "t": _fast_t, "max": 6.0, "stacks": 0 })
		if _rapid > 0 and _rapid_t > 0.0:
			out.append({ "name": "Rapid Hit", "t": _rapid_t, "max": 2.0, "stacks": _rapid })
		return out
	## the perk clocks
	func _tick(dt: float) -> void:
		since_shot += dt
		_kill_t += dt
		if since_shot > 0.32:
			shot_i = 0
		_stack_t -= dt
		if _stack_t <= 0.0:
			_stacks = 0
		_boost_t = maxf(0.0, _boost_t - dt)
		_fast_t = maxf(0.0, _fast_t - dt)
		_rapid_t -= dt
		if _rapid_t <= 0.0:
			_rapid = 0
	## how far a reload has got, 0..1 (-1 when none): the animation and the "mag in" moment read it
	func reload_progress() -> float:
		if reloading <= 0.0 or reload_full <= 0.0:
			return -1.0
		return 1.0 - reloading / reload_full
	func def() -> Dictionary:
		if _def.is_empty():
			_def = _weapons().spec(frame, arch)
		return _def
	## the magazine's size with its mod (Deep Magazine)
	func mag_max() -> int:
		return maxi(1, int(round(int(def().mag) * mag_bonus)))
	## advances timers; returns how many bolts leave the barrel this step (the rest of a burst, or the first of a new pull)
	func step(dt: float, trigger: bool) -> int:
		var shots := 0
		_tick(dt)
		if drawing > 0.0:
			drawing = maxf(0.0, drawing - dt)
			_was_trigger = trigger
			return 0
		# a bow: holding draws the string, letting go looses the arrow (the draw sets its damage)
		if def().has("draw"):
			return _bow(dt, trigger)
		if reloading > 0.0:
			reloading -= dt
			if reloading <= 0.0:
				var want: int = mag_max() - mag
				var take := mini(want, reserve)
				mag += take
				reserve -= take
				reloading = 0.0
			return 0
		cool = maxf(0.0, cool - dt)
		if _burst_left > 0:
			_burst_cool -= dt
			while _burst_left > 0 and _burst_cool <= 0.0 and mag > 0:
				shots += 1
				mag -= 1
				_burst_left -= 1
				_burst_cool += float(def().burst_gap)
			if mag == 0:
				_burst_left = 0
			return shots
		if trigger and mag <= 0:
			reload()
			return 0
		# a fusion rifle charges first (Destiny's charge time): hold the trigger through it and the volley goes; let go
		# early and the charge drains
		if def().has("charge") and _burst_left <= 0:
			if trigger and cool <= 0.0 and mag > 0:
				spool += dt
				if spool < float(def().charge):
					return shots
				spool = 0.0
			else:
				spool = 0.0
				return shots
		# a minigun spools up while the trigger is held and only fires once the barrels are up to speed; it spools down
		# twice as fast when let go
		if def().has("spin"):
			spin = clampf(spin + (dt if trigger else -dt * 2.0), 0.0, float(def().spin))
			if spin < float(def().spin):
				return shots
		if trigger and cool <= 0.0:
			cool = float(def().fire_rate)
			shots = 1
			mag -= 1
			_burst_left = int(def().burst) - 1
			_burst_cool = float(def().burst_gap)
		if shots > 0:
			shot_i += 1
			since_shot = 0.0
		return shots
	func _bow(dt: float, trigger: bool) -> int:
		var full := float(def().draw)
		var out := 0
		cool = maxf(0.0, cool - dt)
		if trigger and reserve > 0 and cool <= 0.0:
			charge = minf(charge + dt, full * 1.6)
		elif _was_trigger and charge > 0.12 and reserve > 0:
			# an early release is weak, a full draw lands fully; held past 1.4× the draw the aim tires a little
			last_charge = clampf(charge / full, 0.3, 1.0) * (0.92 if charge > full * 1.4 else 1.0)
			reserve -= 1
			out = 1
			cool = float(def().fire_rate)
			since_shot = 0.0
			charge = 0.0
		else:
			charge = 0.0
		_was_trigger = trigger
		return out
	## the bow's draw 0..1 for the HUD and the body
	func draw_frac() -> float:
		return clampf(charge / maxf(float(def().get("draw", 1.0)), 0.01), 0.0, 1.0)
	func reload() -> bool:
		if def().has("draw"):
			return false
		if reloading > 0.0 or mag >= mag_max() or reserve <= 0:
			return false
		# a tactical reload (rounds still in) skips the chambering: 85% of the empty reload
		tactical = mag > 0
		reloading = float(def().reload) * (0.85 if tactical else 1.0) * reload_mult()
		reload_full = reloading
		_burst_left = 0
		if _kill_t < 3.0 and has_perk("kill_clip"):
			_boost = 1.25
			_boost_t = 5.0
		return true
	## a swap mid-reload throws it away (the mag stays where it was)
	func cancel_reload() -> void:
		reloading = 0.0
		reload_full = 0.0
	func display_name() -> String:
		return label if label != "" else String(def().name)
	func ammo_text() -> String:
		if def().has("draw"):
			return "ARROWS %d" % reserve
		return "%d / %d" % [mag, reserve]
