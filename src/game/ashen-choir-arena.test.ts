// @ts-ignore bun:test has no types in this project's tsconfig
import { describe, expect, it } from "bun:test";
import { ENCOUNTERS, encounterFor, phaseIndexFor } from "./scenario-encounters";
import { scenarioById } from "./unique-scenarios";
import { RAID_INSTANCES, offMap, raidAt, raidById, raidArrival } from "./raid-instances";
import { ASHEN_CHOIR_SITE } from "./ashen-choir-site";
import { HOLLOW_STAR_SITE } from "./hollow-star-site";
import { ASHEN_CHOIR, ASHEN_CHOIR_ID } from "./ashen-choir-data";
import { CANTOR_SCENARIO_ID, applyCantorKill } from "./ashen-choir-raid";
import { ashenChoirGroundLevel, ashenChoirWeight, hollowStarWeight, walkHeight } from "./terrain";
import { DEFAULT_PROGRESSION } from "./progression";
import { lockedOut } from "./raid-lockout";
import { raidBrief } from "./director-activities";
import { raidTierUnlocked, canClaimRaidTier } from "./raid-claims";
import { raidBossHealthScale, raidBossDamageScale, setRaidLaunchTier, getRaidLaunchTier } from "./raid-launch";

const NOW = Date.UTC(2026, 10, 30, 12);
const fresh = () => ({ ...DEFAULT_PROGRESSION, pocketClass: "TITAN" as const });

describe("the Ashen Choir's live arena", () => {
  it("is a raid instance far off the map, away from the Hollow Star, with the Cantor as its scenario", () => {
    const raid = raidById(ASHEN_CHOIR_ID)!;
    expect(raid.scenarioId).toBe(CANTOR_SCENARIO_ID);
    expect(RAID_INSTANCES.length).toBeGreaterThanOrEqual(2);
    expect(offMap(raid)).toBe(true);
    expect(Math.hypot(ASHEN_CHOIR_SITE.x - HOLLOW_STAR_SITE.x, ASHEN_CHOIR_SITE.z - HOLLOW_STAR_SITE.z)).toBeGreaterThan(ASHEN_CHOIR_SITE.r * 3);
    const a = raidArrival(raid);
    expect(raidAt(a.x, a.z)?.id).toBe(ASHEN_CHOIR_ID);
    expect(raidAt(HOLLOW_STAR_SITE.x, HOLLOW_STAR_SITE.z)?.id).not.toBe(ASHEN_CHOIR_ID);
    const sc = scenarioById(CANTOR_SCENARIO_ID)!;
    expect(sc.raid).toBe(true);
    expect(sc.lairAt).toEqual({ x: ASHEN_CHOIR_SITE.x, z: ASHEN_CHOIR_SITE.z });
    expect(sc.bossName).toBe(ASHEN_CHOIR.boss);
  });
  it("its ground is graded level inside the arena and only there", () => {
    expect(ashenChoirWeight(ASHEN_CHOIR_SITE.x, ASHEN_CHOIR_SITE.z)).toBe(1);
    expect(ashenChoirWeight(ASHEN_CHOIR_SITE.x + ASHEN_CHOIR_SITE.r + ASHEN_CHOIR_SITE.fade + 1, ASHEN_CHOIR_SITE.z)).toBe(0);
    expect(hollowStarWeight(ASHEN_CHOIR_SITE.x, ASHEN_CHOIR_SITE.z)).toBe(0);
    const level = ashenChoirGroundLevel();
    for (const [dx, dz] of [[0, 0], [30, 10], [-40, 20], [10, -50]]) expect(Math.abs(walkHeight(ASHEN_CHOIR_SITE.x + dx, ASHEN_CHOIR_SITE.z + dz) - level)).toBeLessThan(0.5);
  });
  it("the Cantor's fight matches the raid's four phases, in order, and every attack it names exists", () => {
    const enc = encounterFor(CANTOR_SCENARIO_ID)!;
    expect(ENCOUNTERS[CANTOR_SCENARIO_ID]).toBe(enc);
    const names = ASHEN_CHOIR.stages.find((s) => s.id === "cantor-boss")!.bossPhases!.map((p) => p.name.replace(/^Phase [IV]+ · /, ""));
    expect(enc.phases.map((p) => p.name)).toEqual(names);
    const below = enc.phases.map((p) => p.below);
    expect(below).toEqual([...below].sort((a, b) => b - a));
    for (const ph of enc.phases) { expect(ph.attacks.length).toBeGreaterThan(1); for (const id of ph.attacks) expect(enc.attacks[id]).toBeDefined(); }
    const last = enc.phases[enc.phases.length - 1]!;
    expect(last.finale && enc.attacks[last.finale.attack]).toBeTruthy();
    expect(phaseIndexFor(enc, 1)).toBe(0);
    expect(phaseIndexFor(enc, 0.5)).toBe(1);
    expect(phaseIndexFor(enc, 0.1)).toBe(3);
  });
  it("every telegraph gives the player time and every hazard lands inside the walkable disc", () => {
    const enc = encounterFor(CANTOR_SCENARIO_ID)!;
    for (const a of Object.values(enc.attacks)) {
      expect(a.tellTime).toBeGreaterThanOrEqual(1.2);
      if (a.zones && a.zones.place === "RING") expect(a.zones.ringRadius + a.zones.radius).toBeLessThanOrEqual(ASHEN_CHOIR_SITE.r + 4);
    }
  });
  it("the live kill is a clear: it pays once a week, records the tier and locks the raid", () => {
    const p0 = fresh();
    const r = applyCantorKill(p0, NOW);
    expect(r.firstKill).toBe(true);
    expect(r.progress.dungeonClears[ASHEN_CHOIR_ID]).toBe(1);
    expect(lockedOut(r.progress, "normal", NOW, ASHEN_CHOIR_ID)).toBe(true);
    const again = applyCantorKill(r.progress, NOW + 3_600_000);
    expect(again.firstKill).toBe(false);
    expect(again.progress).toBe(r.progress);
    expect(applyCantorKill(r.progress, NOW + 8 * 86_400_000).progress.dungeonClears[ASHEN_CHOIR_ID]).toBe(2);
  });
  it("the Raid tab brief is the Ashen Choir's own, not the Hollow Star's", () => {
    const b = raidBrief(fresh(), ASHEN_CHOIR_ID)!;
    expect(b.boss).toBe(ASHEN_CHOIR.boss);
    expect(b.encounters.map((e) => e.id)).toEqual(ASHEN_CHOIR.stages.map((s) => s.id));
  });
});

// the fight itself, run through the real sim (the same harness as astravore-fight.test.ts)
// @ts-ignore bun:test has no types in this project's tsconfig
import { afterEach, beforeEach, spyOn } from "bun:test";
import { createSim, defeatMachine, stepSim, summonScenarioBoss } from "./sim";
import { encounterHpFloor } from "./encounter-sim";

describe("the Cantor in the sim", () => {
  let clock = 1000;
  let spy: { mockRestore: () => void };
  beforeEach(() => { clock = 1000; spy = spyOn(performance, "now").mockImplementation(() => clock * 1000); });
  afterEach(() => spy.mockRestore());
  const BX = 3000, BZ = 3000;
  function arena(dist = 20) {
    const sim = createSim();
    for (const m of sim.machines) m.alive = false;
    expect(summonScenarioBoss(sim, scenarioById("cantor")!, BX, BZ)).toBe(true);
    const boss = sim.machines.find((m) => m.alive && m.boss)!;
    boss.cool = 0;
    const step = (secs: number) => {
      for (let i = 0; i < Math.max(1, Math.round(secs / 0.05)); i++) {
        clock += 0.05;
        stepSim(sim, { px: BX + dist, pz: BZ, dt: 0.05, night: 0.5, inVehicle: false });
        sim.hp = 100;
        if (boss.alive) { boss.x = BX; boss.z = BZ; boss.kx = 0; boss.kz = 0; }
      }
    };
    step(0.05);
    return { sim, boss, step };
  }
  it("wakes, telegraphs its verses and moves through its four phases as it is hurt", () => {
    const { sim, boss, step } = arena();
    expect(boss.scenarioId).toBe("cantor");
    expect(boss.encounter!.phase).toBe(0);
    step(8);
    expect(sim.encounterEvents.some((e) => e.kind === "TELL")).toBe(true);
    boss.hp = boss.maxHp! * 0.65; step(0.1); expect(boss.encounter!.phase).toBe(1);
    boss.hp = boss.maxHp! * 0.35; step(0.1); expect(boss.encounter!.phase).toBe(2);
    boss.hp = boss.maxHp! * 0.1; step(0.1); expect(boss.encounter!.phase).toBe(3);
  });
  it("cannot be killed before the last verse; its window opens, one hit ends the fight exactly once with a claim", () => {
    const { sim, boss, step } = arena(45);
    boss.hp = boss.maxHp! * 0.1; step(0.1);
    boss.hp = -50; defeatMachine(sim, boss);
    expect(boss.alive).toBe(true);
    expect(sim.drops.filter((d) => d.scenarioClaim)).toHaveLength(0);
    boss.hp = boss.maxHp! * 0.1;
    boss.encounter!.sinceFinale = 99; boss.encounter!.state = "IDLE"; boss.encounter!.timer = 0; boss.cool = 0;
    step(0.1);
    expect(boss.encounter!.atk).toBe("last-verse");
    step(3);
    expect(sim.encounterEvents.some((e) => e.kind === "FINALE")).toBe(true);
    expect(encounterHpFloor(boss, clock)).toBe(0);
    boss.hp = -1; defeatMachine(sim, boss);
    expect(boss.alive).toBe(false);
    defeatMachine(sim, boss);
    const claims = sim.drops.filter((d) => d.scenarioClaim);
    expect(claims).toHaveLength(1);
    expect(claims[0]!.scenarioClaim!.scenarioId).toBe("cantor");
  });

  it("Heroic opens after a Normal clear, pays its own bonus and has its own weekly lockout", () => {
    const base = fresh();
    expect(raidTierUnlocked(base, ASHEN_CHOIR_ID, "heroic")).toBe(false);
    // a tier that is not open pays nothing, even if the kill claims it
    expect(applyCantorKill(base, NOW, "heroic").progress).toEqual(base);
    const n = applyCantorKill(base, NOW, "normal").progress;
    expect(raidTierUnlocked(n, ASHEN_CHOIR_ID, "heroic")).toBe(true);
    expect(canClaimRaidTier(n, ASHEN_CHOIR_ID, "heroic", NOW)).toBe(true);
    expect(canClaimRaidTier(n, ASHEN_CHOIR_ID, "normal", NOW)).toBe(false);
    const h = applyCantorKill(n, NOW, "heroic");
    expect(h.firstKill).toBe(false);
    expect(h.progress.fractureShards).toBeGreaterThan(n.fractureShards);
    expect(canClaimRaidTier(h.progress, ASHEN_CHOIR_ID, "heroic", NOW)).toBe(false);
    expect(raidTierUnlocked(h.progress, ASHEN_CHOIR_ID, "mastery")).toBe(true);
  });

  it("the launch tier scales the Cantor's health and the damage you take", () => {
    expect(raidBossHealthScale("heroic")).toBeGreaterThan(1);
    expect(raidBossDamageScale("heroic")).toBeGreaterThan(1);
    setRaidLaunchTier("mastery");
    expect(getRaidLaunchTier()).toBe("mastery");
    expect(raidBossHealthScale(getRaidLaunchTier())).toBeGreaterThan(raidBossHealthScale("heroic"));
    setRaidLaunchTier("normal");
  });
});
