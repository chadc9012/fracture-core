/** Raid 02's live kill (pure): the Cantor of Ash falling in the arena is a clear of the Ashen Choir on the launched tier. It pays through
 * the generic raid claim (raid-claims.ts): every encounter not cleared this week pays and rolls its drops (Cantor's Dirge among them),
 * the raid is locked until Monday, and the tier is recorded so the next one opens. The arena resets when you leave, so a second kill in
 * the same week pays nothing. */
import type { PlayerProgression } from "./progression";
import { ASHEN_CHOIR_ID } from "./ashen-choir-data";
import { claimRaidTierClear } from "./raid-claims";
import { RAID_TIERS } from "./difficulty-ladder";

export const CANTOR_SCENARIO_ID = "cantor";
export function applyCantorKill(p: PlayerProgression, now = Date.now(), tierId: string = RAID_TIERS[0]!.id): { progress: PlayerProgression; firstKill: boolean } {
  const firstKill = (p.dungeonClears?.[ASHEN_CHOIR_ID] ?? 0) === 0;
  return { progress: claimRaidTierClear(p, ASHEN_CHOIR_ID, "STANDARD", [], tierId, false, now), firstKill };
}
