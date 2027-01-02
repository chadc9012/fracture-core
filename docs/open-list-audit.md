# Open-list audit (Jan 1 2027)

Re-check of the Dec 5 "GTA V + Destiny, then past them" list (`docs/gap-audit.md`, 19 rows) against the code on `main`.
Method: file and grep survey plus the test names (`godot-world-fracture/scripts`, `tests`). **"Exists" means the code and a
test are there, not that it feels right on a phone. Only the boss tests were re-run for this audit** (0 failed).

## Built since Dec 5 (do not redo; gap-audit.md still lists them as gaps)
| Row | Evidence |
| --- | --- |
| 7 Weather that matters | `world/weather.gd` (ground wetness from the last day's rain, `grip`, `crosswind`, `sight`), `region_weather.gd`, cars and enemies read them; `weather_test` and `weather_effects_test` pass (re-run Jan 1) |
| 11 Caves, tunnels, underwater caves | `explore/caves.gd` (9 sites: 2 tunnels, 5 caves, the flooded Drowned Grotto, the Undervault; keys, caches, relics, lore), `cave_build.gd`, `cave_mouths.gd`; `caves_test`, `cave_mouth_play` pass (re-run Jan 1) |
| 9 Dirt roads and trails | `roads/road_presets.gd` DIRT_ROAD and TRAIL presets (grip 0.55-0.85), `driving/car_mud.gd` |
| 4 Player cover | `combat/cover.gd`, `tests/combat/cover_test.gd`, `cover_wiring_test.gd`, used by `player/operator_player.gd` |
| 5 Boss learning | `combat/player_habits.gd` + `boss.gd`; `boss_learning_test`, `boss_watch_test` pass |
| 6 Free-flow combat | `combat/freeflow.gd`, `tests/combat/freeflow_test.gd`; `close_combat.gd` |
| 8 Traffic weaving | `driving/weaving.gd`, `tests/driving/weaving_test.gd` |
| 10 Activities | `sports/`: tennis, volleyball, workout (gym), skate, boat race, hoops |
| 13 Missions flow | `tests/mission/campaign_flow_test.gd` checks the whole chain and hand-offs; `cutscene_blend_test` |
| 15 Smoke, fog, debris | `combat/smoke_field.gd`, `fog_banks.gd`; `smoke_field_test`, `fog_banks_test`, `debris_rules_test`, `blast_debris_test` |
| 16 Drive-by, heists, photo mode | `street_slice.gd` (drive-by), `mission/heist_play`, `front/photo_mode.gd` + `photo_rules.gd` |
| 12 The hood | `city/hood.gd` |
| Sound: engines, tyres, underwater | `audio/vehicle_sound.gd`, `engine_bank.gd`, `audio.gd set_underwater`, tests in `tests/audio` |

## Partly there (worth a closer look before building)
- **14 Cinematics**: runner has letterbox, grade, comic-panel cutaways (`cinema/cutscene.gd`); gap-audit's "few shots" is not
  re-measured. Check the shot count in `cinema/scenes.gd` / `shots.gd` against the story's 156 missions.
- **19 Retro-future Thalassia**: `thalassia_retro.gd`, `thalassia_skyline.gd` exist; tube transport and flying traffic not confirmed.
- **Sound for aircraft, tanks**: `audio.gd` has rotor and engine loops; per-craft tank and jet loops not checked one by one.
- **1 Voices**: 15,848+ lines exist and the Dec casting moved them to Kokoro; the owner's opinion of them is not recorded since.

## Not found in the code
Nothing left from rows 7, 9 and 11 (all three turned out to be built). Row 18 (GTA-V-style vehicles) is another session's Blender row (`docs/vehicles/blender-jan1`).

## Suggested order
The Dec 5 list has no real code gap left that this audit could find. What is still open is judgement, not missing code:
1. Cinematics: count shots against the story's 156 missions (row 14).
2. Retro-future Thalassia transport (row 19) and per-craft aircraft and tank sounds.
3. Play-testing on the S22 Ultra (the owner's own open item: frame time in a Nexus firefight, cloud save, release keystore).

**Correction, Jan 1 20:25:** rows 7, 9 and 11 were first listed as gaps from word searches; reading the code showed all three built.
