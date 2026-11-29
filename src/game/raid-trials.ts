/** Raid approach trials (pure data + helpers). Every raid arena has an optional climb-and-drop approach in front of it: the descent
 * engine with exactly three floors, a parkour floor, a puzzle floor and a gatekeeper. They launch from the Raid tab on the raid's own
 * difficulty tier (Normal → Heroic → Mastery → Contest map to gate ranks D → C → B → A). A clear pays no dungeon or strike bounty: it
 * attunes you to that raid on that tier for the week, and the raid's claim on that tier then pays a shard bonus (raid-claims.ts). */
import type { SignatureDungeon, RiftRank, TierKind } from "./fracture-gates";
import { HOLLOW_STAR_ID } from "./hollow-star-raid";
import { ASHEN_CHOIR_ID } from "./ashen-choir-data";

export type RaidTrial = SignatureDungeon & { raidId: string; kinds: readonly [TierKind, TierKind, TierKind] };
const trial = (raidId: string, trialKind: "PARKOUR" | "PUZZLE", s: Omit<SignatureDungeon, "regionId" | "sealed" | "floors" | "rank">): RaidTrial =>
  ({ ...s, raidId, regionId: null, sealed: true, rank: "D", floors: [3, 3], kinds: ["ENCOUNTER", trialKind, "BOSS"] });

export const RAID_TRIALS: readonly RaidTrial[] = [
  trial(HOLLOW_STAR_ID, "PARKOUR", { id: "approach-hollow-star", name: "The Hollow Star · Approach", place: "Nexus City · Subterranean Fracture",
    look: "Collapsed service shafts and shifting platforms over the dark: you climb down to the star's chamber.",
    theme: { fog: "#05050f", stone: "#232638", trim: "#3d4266", glow: "#a970ff", light: "#8a5aff" },
    gatekeeper: "Shaft Warden", boss: "Shaft Warden", bossMechanic: "Break the warden's plating while the platforms hold.", depth: 150, areas: ["The Shafts", "Falling Platforms", "The Lock", "The Threshold"], roster: ["Sentinels", "Brutes"] }),
  trial(ASHEN_CHOIR_ID, "PUZZLE", { id: "approach-ashen-choir", name: "The Ashen Choir · Approach", place: "The Cinderfall · Burned Cathedral",
    look: "Charred rafters and a bell loft over a drop: you climb, then fall, into the nave.",
    theme: { fog: "#140805", stone: "#33241c", trim: "#5b3a28", glow: "#ff8a3a", light: "#ff6a20" },
    gatekeeper: "Bell Warden", boss: "Bell Warden", bossMechanic: "Ring the bells in order, then break the warden.", depth: 150, areas: ["The Rafters", "Bell Loft", "The Lock", "The Nave Door"], roster: ["Cinder husks", "Brutes"] }),
];
export const raidTrialById = (id: string): RaidTrial | null => RAID_TRIALS.find((t) => t.id === id) ?? null;
export const trialOfRaid = (raidId: string): RaidTrial | null => RAID_TRIALS.find((t) => t.raidId === raidId) ?? null;

/** raid difficulty tier → the gate rank the approach is built at */
export const TRIAL_RANK: Readonly<Record<string, RiftRank>> = { normal: "D", heroic: "C", mastery: "B", contest: "A" };
export const trialRank = (tierId: string): RiftRank => TRIAL_RANK[tierId] ?? "D";
export const tierOfTrialRank = (rank: RiftRank): string => Object.entries(TRIAL_RANK).find(([, r]) => r === rank)?.[0] ?? "normal";

/** the id a run is launched under: `<approach>@<tier>` */
export const trialRunId = (trialId: string, tierId: string) => `${trialId}@${tierId}`;
export function parseTrialRun(id: string): { trialId: string; tierId: string } | null {
  const [trialId, tierId] = id.split("@");
  return trialId && raidTrialById(trialId) ? { trialId, tierId: tierId ?? "normal" } : null;
}
