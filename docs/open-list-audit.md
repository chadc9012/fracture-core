# Open-list audit (Jan 1 2027)

Re-check of the Dec 5 "GTA V + Destiny, then past them" list (`docs/gap-audit.md`, 19 rows) against the code on `main`.
Method: file and grep survey plus the test names (`godot-world-fracture/scripts`, `tests`). **"Exists" means the code and a
test are there, not that it feels right on a phone. Only the boss tests were re-run for this audit** (0 failed).

## Built since Dec 5 (do not redo; gap-audit.md still lists them as gaps)
| Row | Evidence |
| --- | --- |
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

## Not found in the code (real gaps)
- **7 Weather that matters**: `region_weather.gd` and `wet_night.gd` exist, but no rain memory, persistence between visits, or
  handling/visibility effect (grep: none).
- **9 Road grammar**: no dirt roads (grep: 0).
- **11 Cave systems and underwater caves**: no cave-system code found.
- **18 GTA-V-style vehicles**: another session's row (Blender vehicles, `docs/vehicles/blender-jan1`); not touched here.

## Suggested order
1. Weather that matters (7): per-region rain state that lasts, wet-road grip, reduced visibility.
2. Cave systems with secrets, above and below water (11).
3. Dirt-road grammar (9).
4. A shot-count audit of cinematics (14).
