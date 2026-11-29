# Unique Scenarios

Status key: **Implemented** (code) / **Tested** (bun test, deterministic clock) / **Browser** (not verified in this environment).

| Scenario | Location | Encounter | Model | Status |
|---|---|---|---|---|
| Unbroken Glass | Solara | poise/weak-point gimmick (unchanged) | procedural | Implemented, existing tests |
| System Core | Thalassia fallback | poise gimmick (unchanged) | procedural | Implemented, existing tests |
| Rime Alpha | Frostspire | Hunt / Predation / Frostbound / Alpha's Fury | `public/models/bosses/frost-wolf.glb` (no custom animation clips; procedural motion) | Implemented + tested |
| Dark Knight | Wastelands | Warden / Fracture Field / Null Ascendant / Last Oath (+ Null Disruption, Null Sovereign, 25% Mantle) | `dark-knight.glb` | Implemented + tested |
| Drowned Monarch | Thalassia | Abyssal Court / Rising Tide / Broken Throne / Monarch's Fall | **missing** (procedural stand-in) | Implemented + tested |
| Hollow Saint | Shrouded Swamps | Procession / False Saints / Shroud Collapse / Last Benediction | **missing** (procedural stand-in) | Implemented + tested |
| Red Ronin | existing | gimmick (unchanged) | existing | unchanged |

## Contract
`unique-scenarios.ts` (id, name, region, lair, briefing, tell, drop, gimmick, rewardCredits) + `scenario-encounters.ts` (attacks, phases, finale) + `scenario-loot.ts` (reward table). Each summon mints a unique run id; `defeatMachine` attaches one `ScenarioClaim`; `grantScenarioReward` is idempotent per run via `earnedRewards`.

## Attack rules
Every attack: tell (seconds, text, ring), valid boss-to-player range, hit geometry resolved at impact against the player's position (SLAM circle, LUNGE lane, POUNCE landing, FAN cone, FIELD zones, CLONES), recovery, and a trimmed weak-point window. Damage goes through `hurtPlayer` so Rift Dash i-frames, Bastion barrier and armor resistance apply. Boss stuns are capped at 1.4 s; a stagger during a tell interrupts it.

## Finale
The last phase of Dark Knight / Drowned Monarch / Hollow Saint defines a finale attack (Last Oath / The Drowning / Last Benediction). Until a full rotation has been survived the boss cannot drop below `floorHp`; the finale opens a 5 s stagger + weak-point window and lifts the floor. Death during the fight resets the boss (full hp, phase 1, zones/decoys cleared).

## Hollow Saint identification rule
Only the real Saint tells and attacks. False Saints are inert, have 2 hp, never move, give no kill/credit/loot/progress and do not count as boss participation. Shattering all copies exposes the real Saint's weak point. The real boss is the machine with `boss && scenarioId === "hollow-saint"` in sim state.

## Rewards
- Drowned Monarch: Crown of the Drowned Court (helmet, legendary, guaranteed); Tidecaller Trident (secondary, legendary, 20%).
- Hollow Saint: Veil of the Hollow Saint (chest, legendary, guaranteed); Censer of the Hollow Saint (heavy, legendary, 20%).
- Dark Knight / Rime Alpha rewards unchanged. New gear uses existing gear stats only: no perks, models or looks yet.

## Not done / limits
No dedicated Drowned Monarch or Hollow Saint model; no encounter-specific audio/cinematics; no swimming/oxygen/pressure physics; no enemy shields; local single-player only (private fireteam access needs a separate authoritative backend); browser and production build not verified here (registry unreachable).


## One claim, whole game (owner, Nov 28 2026: "only one person or party can claim it ... the whole game will know you did it")
Every lair Unique can be defeated and claimed **once, by one Operator or party, in the whole game**. The first kill the server accepts retires the boss for everyone.
- **Which:** `CLAIMABLE_UNIQUES` in `unique-claims.ts` = scenarios with a lair, not a raid, not story-locked. Vaelith stays replayable (the Ashen Gate story needs it); the Astravore raid is an instance; Unbroken Glass and System Core are region-fallback emergency-quest bosses that return by design.
- **Lock:** table `unique_claims` (`drizzle/migrations/0003_unique_claims.sql`), primary key `unique_id`. `POST /api/unique-claims` inserts; the first insert wins, a later one hits 23505 and gets the existing claim back. Needs a signed-in Bearer token. `GET /api/unique-claims` lists claims (callsign, party, server time; no user ids). Only the service role touches the table.
- **Gate:** `summonScenarioBoss` (sim.ts) refuses a claimed Unique and says who claimed it. The board is refreshed on entering the world and every 60 s.
- **Kill:** `onDropsGated` (GameCanvas.tsx) holds a claimable Unique's reward until the server answers. Won: rewards plus the title "Claimer of <boss>", banner to the claimer. Lost (someone claimed first, even seconds ago): claim rewards are not paid, "TOO LATE" banner. Unreachable (offline or signed out): the kill pays like any scenario and nothing is claimed.
- **Everyone else:** each save sees one WORLD ANNOUNCEMENT per claim, once, on entering the world (`unique-claim-seen:<id>` in earnedRewards).
- **Vyrak:** was once per account with a world-first lookup across saves. He is now on the same board. Kills from before the board existed still show through the old world-first announcement until the board holds his claim.

### Not done / limits
- The migration must be applied to the Supabase project before the route works; until then the board read returns 503 and the game plays as before (nothing is claimed).
- The kill is the client's word (no shared sim), the same trust as the old world-first record; the lock, order and name are the server's.
- Party credit: the route stores up to four callsigns, but the web client has no party roster yet, so it sends the claimer only.
- Godot build: not wired.
- Browser, `vite build` and a full `tsc` were not run here (dependency install is blocked by the egress proxy; `three` and `@tanstack/*` are missing). Unit tests for the rules and the sim gate pass (15); the 9 failing test files in this environment fail identically without these changes (they import `three`).
