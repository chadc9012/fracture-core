# Gap audit: World Fracture against GTA V, Destiny 2, CoD, Forza, Spider-Man, Arkham

Owner list, Dec 5 19:34 (item 1). Written Dec 5 from the code and assets in `godot-world-fracture/` (file and grep survey, plus the
board and docs). **Not play-tested on a phone**; "exists" means the code and assets are there, not that it feels as good as the
reference. Names of real guns, cars and brands stay fictional; vehicles are Meshy only and pass the pixelation gate.

## What is already at big-game level (do not redo)
- Gunplay breadth: ~20 weapon families, three sound variants plus a "far" report each (`audio/sfx`), grenades, heavy weapons,
  aim assist, hit markers, class abilities and subclasses (`scripts/combat/`).
- Melee: per-class 3-hit chains, dodge, guard, parry, counters at double damage (`close_combat.gd`).
- Enemy roles: hold-range, cover-and-peek, flank, poise and evade stats (`enemies.gd`); bosses with phases, telegraphs, staggers (`boss.gd`).
- Worlds: 21 lands with baked terrain (erosion bake, LOD chunks, cube-sphere planet), PBR sets (240 in `textures/pbr`), interiors,
  Thalassia (walkable rooms, rides, shops, theatre), crowds, wanted level, police, casino (44 files), hoops.
- Vehicles: handling classes, damage, traffic, garage, racing (`scripts/driving`, `scripts/racing`), tyre roll/skid and engine loops.
- Voices: 15,848 recorded lines in `audio/voices/lines`, radio, TV station.

## Gaps, ranked (impact on "feels like a big game" x how much of the list depends on it)
Each row: the gap, the evidence, where it lands.

| # | Gap | Evidence | Lands in |
| --- | --- | --- | --- |
| 1 | **Voices** — owner dislikes every voice; the whole bank is one generated set | 15,848 files in `audio/voices/lines` | `audio/voices/`, `scripts/audio/audio.gd` (id -> file map) |
| 2 | ~~Engine and vehicle sound~~ **Corrected Dec 5:** street cars already have gear-stepped engine notes, tyre roll and skid loops, aircraft have per-craft loops (`street_slice.gd`, `skyways_view.gd`). What was missing — tank treads, exhaust pops, turbo blow-off — landed in the sound row (`scripts/audio/vehicle_sound.gd`, `tools/audio/make_vehicle_sfx.py`). Still open: per-class engine banks (a V8 does not sound like a four-pot) and doppler on traffic | `street_slice.gd` | `scripts/audio/` |
| 3 | ~~Underwater sound~~ **Done Dec 5:** Master low-pass that closes with depth plus a bubble bed (`audio.gd` `set_underwater`, driven by `region_3d.gd` when the camera is under the sea) | `audio.gd` | done |
| 4 | **Cover system** — enemies use cover; the player has none (no take-cover, peek, blind-fire) | no cover code outside `enemies.gd` | `scripts/player/operator_player.gd`, `gunplay.gd` |
| 5 | **Boss learning** — bosses have phases and patterns but do not track the player's habits (dodge side, cover use, range, weapon) | `boss.gd` has phase/telegraph events only | `boss.gd` (a `PlayerHabits` tracker + counters), `boss_view.gd` |
| 6 | **Free-flow combat** — chains and counters exist but are per-weapon-class and single target; no target-switching flow, no counter prompt, no environment takedowns | `close_combat.gd` | `close_combat.gd`, `feel.gd` |
| 7 | **Weather that matters** — wet look exists as a style flag; no per-day rain memory, no weather persistence across visits, no handling or visibility effect | `wet`/`wet_night.gd`, no `rained_today` state | `region_weather.gd`, `city_weather.gd`, `drive_physics.gd` |
| 8 | **Traffic weaving** — civilians react to near misses, but there is no near-miss score, combo or crash penalty for sloppy lines | `reactions.gd`, `civilians.gd` only | `traffic.gd`, `drive_stats.gd`, `drive_hud.gd` |
| 9 | **Road network realism** — highways, ramps, alleys exist in places; no dirt roads, no consistent divider/ramp grammar | grep: highway 13 files, dirt road 0 | `drive_road.gd`, `city_intersections.gd`, `street_slice.gd` |
| 10 | **Activities missing** — tennis, beach volleyball, parkour courses, gym (stub), skating as a sport; racing has street, skate, air; no water-race class | tennis 0, volleyball 0, gym 2 files | `scripts/sports/` (new `tennis_game.gd`, `volley_game.gd`), `racing/` |
| 11 | **Underground and underwater exploration** — caves exist as props; no layered, searchable cave systems, tunnels or underwater caves with secrets | `dungeon_*.gd` exist; underwater caves only as props in `region_flora.gd` | `scripts/dungeon/`, `thalassia_reef.gd` |
| 12 | **The hood** — no slums district south of Nexus or on each continent | no slum districts in `city/` | `scripts/city/nexus_districts.gd`, region builders |
| 13 | **Missions flow** — missions exist (`campaign.gd`, `m01_*`); hand-offs and cutscene-to-gameplay transitions have not been audited end to end | `docs/campaign-tracker.md` | `mission/`, `cinema/` |
| 14 | **Cinematics** — cutscene runner exists; few shots, no cutaway-camera grammar | `cinema/cutscene.gd`, `scenes.gd` | `cinema/` |
| 15 | **Interactive smoke, fog, debris** — grenade/fx smoke is sprite-based; nothing the player or bullets disturb | no FogVolume use | `vfx/combat_fx.gd`, `heavy_weapons.gd` |
| 16 | **Drive-by, heists, photo mode** — none of these three GTA staples exist | grep: 0 each | `street_slice.gd`, `mission/`, a new `photo_mode.gd` |
| 17 | **Character and fabric** — fabric/sheen are used in props; player character render is being redone by another session (board) | other session's rows | not this row |
| 18 | **Vehicles from the owner's GTA V list** — Meshy only; silhouettes of luxury saloon / boxy 4x4 etc. under fake brands | owner's list | `vehicle_registry`, Meshy pipeline (credits, pixelation gate) |
| 19 | **Underwater city in a retro-future style** — Thalassia is built; the flying-car / tube-transport / retro-future tower pass is not | `thalassia_*` | `thalassia_skyline.gd`, `thalassia_streets.gd` |

## Order of work (proposed)
1. Sound pack: gaps 2 and 3 (small, high feel) then 1 (voices; needs the owner's pick of a voice source).
2. Combat feel: 4, 5, 6.
3. Driving: 7, 8, 9 together (weather -> handling -> traffic scoring).
4. Activities and exploration: 10, 11, 12.
5. Story: 13, 14. Then 15, 16, 18, 19.

## Not verifiable from here
Frame rate on the phone (gate: 30 fps in a Nexus firefight), how the voices actually sound, and how any of the above feels
in the hand. Each row, when claimed, should say how it was checked.
