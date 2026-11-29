// @ts-ignore bun:test has no types in this project's tsconfig
import { describe, expect, it } from "bun:test";
import { RAID_TRIALS, parseTrialRun, raidTrialById, trialOfRaid, trialRank, trialRunId, tierOfTrialRank } from "./raid-trials";
import { RAID_INSTANCES } from "./raid-instances";
import { buildDescent, dungeonById } from "./fracture-gates";
import { launchGate } from "./director-activities";
import { claimDescentClear } from "./descent-run";
import { attuneRaid, isAttuned, attuneBonus, claimRaidTierClear } from "./raid-claims";
import { applyCantorKill } from "./ashen-choir-raid";
import { applyAstravoreKill } from "./hollow-star-raid";
import { ASHEN_CHOIR_ID } from "./ashen-choir-data";
import { DEFAULT_PROGRESSION } from "./progression";
import { RAID_TIERS } from "./difficulty-ladder";

const NOW = Date.UTC(2026, 10, 30, 12);
const fresh = () => ({ ...DEFAULT_PROGRESSION, pocketClass: "TITAN" as const });

describe("raid approach trials", () => {
  it("every raid instance has one approach: a combat floor, a parkour or puzzle trial, and a boss", () => {
    for (const r of RAID_INSTANCES) {
      const t = trialOfRaid(r.id)!;
      expect(t).toBeTruthy();
      expect(t.kinds[0]).toBe("ENCOUNTER");
      expect(["PARKOUR", "PUZZLE"]).toContain(t.kinds[1]);
      expect(t.kinds[2]).toBe("BOSS");
      expect(dungeonById(t.id)).toBe(t);
    }
    expect(new Set(RAID_TRIALS.map((t) => t.id)).size).toBe(RAID_TRIALS.length);
  });

  it("builds exactly three floors in that order, at the tier's rank", () => {
    for (const t of RAID_TRIALS) {
      const layout = buildDescent(t.id, "C");
      expect(layout.tiers.map((x) => x.kind)).toEqual(["ENCOUNTER", t.kinds[1], "BOSS"]);
    }
    for (const tier of RAID_TIERS) expect(tierOfTrialRank(trialRank(tier.id))).toBe(tier.id);
  });

  it("launches as a gate made for it from `<approach>@<tier>`", () => {
    const t = RAID_TRIALS[0]!;
    expect(parseTrialRun(trialRunId(t.id, "heroic"))).toEqual({ trialId: t.id, tierId: "heroic" });
    expect(parseTrialRun("nope@heroic")).toBeNull();
    const g = launchGate(trialRunId(t.id, "heroic"), NOW)!;
    expect(g.dungeonId).toBe(t.id);
    expect(g.trueRank).toBe(trialRank("heroic"));
    expect(raidTrialById(g.dungeonId)).toBe(t);
  });

  it("a cleared approach attunes you once per tier and week and pays no bounty or gear", () => {
    const t = trialOfRaid(ASHEN_CHOIR_ID)!;
    const g = launchGate(trialRunId(t.id, "normal"), NOW)!;
    const run = { gateId: g.id, dungeonId: t.id, rank: "D", status: "CLEARED", deaths: 0, squad: 1, day: g.day } as never;
    const r = claimDescentClear(fresh(), run, NOW);
    expect(r.nex).toBe(0);
    expect(r.drop).toBeNull();
    expect(isAttuned(r.progression, ASHEN_CHOIR_ID, "normal", NOW)).toBe(true);
    expect(isAttuned(r.progression, ASHEN_CHOIR_ID, "heroic", NOW)).toBe(false);
    expect(attuneRaid(r.progression, ASHEN_CHOIR_ID, "normal", NOW)).toBe(r.progression);
  });

  it("an attuned raid clear pays the bonus once; an unattuned one does not", () => {
    const plain = applyCantorKill(fresh(), NOW, "normal").progress;
    const att = applyCantorKill(attuneRaid(fresh(), ASHEN_CHOIR_ID, "normal", NOW), NOW, "normal").progress;
    expect(att.fractureShards - plain.fractureShards).toBe(attuneBonus("normal"));
    const again = applyCantorKill(att, NOW, "normal").progress;
    expect(again.fractureShards).toBe(att.fractureShards);
    expect(claimRaidTierClear(fresh(), ASHEN_CHOIR_ID, "STANDARD", [], "normal", false, NOW)).toEqual(plain);
  });

  it("attunement is per raid and tier, and the bonus grows with the tier", () => {
    const wrong = applyCantorKill(attuneRaid(fresh(), ASHEN_CHOIR_ID, "heroic", NOW), NOW, "normal").progress;
    expect(wrong.fractureShards).toBe(applyCantorKill(fresh(), NOW, "normal").progress.fractureShards);
    expect(attuneBonus("heroic")).toBeGreaterThan(attuneBonus("normal"));
    const hs = RAID_INSTANCES.find((r) => r.id !== ASHEN_CHOIR_ID)!;
    const a = applyAstravoreKill(attuneRaid(fresh(), hs.id, "normal", NOW), NOW, "normal").progress;
    const b = applyAstravoreKill(fresh(), NOW, "normal").progress;
    expect(a.fractureShards - b.fractureShards).toBe(attuneBonus("normal"));
  });
});
