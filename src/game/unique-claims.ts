/** One-claim Uniques (Shangri-La Frontier rule): a Unique can be defeated and claimed by exactly one Operator or party in the whole
 * game. The first kill the server accepts retires the boss for everyone, names the claimer to every player, and pays the claim title.
 *
 * The game has no shared simulation, so the only authority is a first-writer-wins table (`unique_claims`, primary key = unique id,
 * written by src/routes/api/unique-claims.ts). This file is the pure side: which Uniques are claimable, what a claim looks like,
 * how the board is read from untrusted JSON, the gate the summon path asks, and the words every player sees. */
import { UNIQUE_SCENARIOS, scenarioById } from "./unique-scenarios";

/** Uniques that stay replayable because the campaign needs them (Vaelith is the Ashen Gate story). */
export const STORY_LOCKED_UNIQUES: readonly string[] = ["vaelith"];

/** A claimable Unique has its own lair (the hidden Vyrak watch counts) and is not a raid instance or story-locked.
 * The region-fallback anomalies (Unbroken Glass, System Core) are emergency-quest bosses that come back by design. */
export const CLAIMABLE_UNIQUES: readonly string[] = UNIQUE_SCENARIOS
  .filter((s) => (s.lair || s.lairAt) && !s.raid && !STORY_LOCKED_UNIQUES.includes(s.id))
  .map((s) => s.id);
export const isClaimable = (id: string): boolean => CLAIMABLE_UNIQUES.includes(id);

export type UniqueClaim = {
  uniqueId: string;
  /** the claimer's callsign (the party leader's, for a party) */
  callsign: string;
  /** everyone credited with the kill, claimer first (1 to 4 callsigns) */
  party: string[];
  /** server clock, ms since epoch */
  at: number;
};
export type ClaimBoard = Record<string, UniqueClaim>;
export const EMPTY_BOARD: ClaimBoard = {};

export const MAX_PARTY = 4;
/** the same callsign rule the Vyrak stamp uses: upper case, A-Z 0-9 space _ -, 16 characters */
export const cleanCallsign = (raw: unknown): string => String(raw ?? "").trim().toUpperCase().replace(/[^A-Z0-9 _-]/g, "").slice(0, 16) || "OPERATOR";
export const cleanParty = (claimer: string, raw: unknown): string[] => {
  const names = Array.isArray(raw) ? raw.map(cleanCallsign) : [];
  return [claimer, ...names.filter((n) => n !== claimer)].filter((n, i, a) => a.indexOf(n) === i).slice(0, MAX_PARTY);
};

/** Reads `{ claims: [...] }` from the wire. Unknown or non-claimable ids, bad times and malformed rows are dropped, never thrown on. */
export function parseBoard(json: unknown): ClaimBoard {
  const rows = (json as { claims?: unknown } | null)?.claims;
  const board: ClaimBoard = {};
  if (!Array.isArray(rows)) return board;
  for (const r of rows as Record<string, unknown>[]) {
    const id = typeof r?.["uniqueId"] === "string" ? (r["uniqueId"] as string) : "";
    const at = Number(r?.["at"]);
    if (!isClaimable(id) || !Number.isFinite(at) || at <= 0 || board[id]) continue;
    const callsign = cleanCallsign(r["callsign"]);
    board[id] = { uniqueId: id, callsign, party: cleanParty(callsign, r["party"]), at };
  }
  return board;
}

export const claimOf = (board: ClaimBoard, id: string): UniqueClaim | null => board[id] ?? null;
export const isClaimed = (board: ClaimBoard, id: string): boolean => !!board[id];

/** The summon gate: false once somebody has claimed it. An unknown board (offline) never blocks: the server decides at the kill. */
export const canSummon = (board: ClaimBoard, id: string): boolean => !isClaimable(id) || !isClaimed(board, id);

const bossName = (id: string): string => scenarioById(id)?.bossName ?? id;
const partyText = (c: UniqueClaim): string => (c.party.length > 1 ? `${c.callsign} and ${c.party.length - 1} ${c.party.length === 2 ? "ally" : "allies"}` : c.callsign);

/** what the lair says to anyone who walks in after the claim */
export const emptyLairText = (board: ClaimBoard, id: string): string => {
  const c = claimOf(board, id);
  return c ? `The lair is empty. ${bossName(id)} was claimed by ${partyText(c)} and will not return.` : "";
};
/** the banner the claimer sees */
export const claimWonBanner = (c: UniqueClaim): string => `UNIQUE CLAIMED · ${partyText(c)} defeated ${bossName(c.uniqueId)} — the whole game knows`;
/** the banner a party sees when someone else's kill was accepted first */
export const claimLostBanner = (c: UniqueClaim): string => `TOO LATE · ${partyText(c)} claimed ${bossName(c.uniqueId)} first`;
/** what every other player sees once, on entering the world */
export const claimAnnouncement = (c: UniqueClaim): string => `WORLD ANNOUNCEMENT · ${partyText(c)} defeated a Unique: ${bossName(c.uniqueId)}. It is gone for good.`;

/* ---------------- the save side: titles and "announcement seen" keys (earnedRewards, union-merged by the cloud save) ---------------- */
type Store = { earnedRewards: string[] };
export const claimTitleKey = (id: string): string => `title:unique-claimer:${id}`;
export const seenKey = (id: string): string => `unique-claim-seen:${id}`;
export const claimTitle = (id: string): string => `Claimer of ${bossName(id)}`;
export const hasClaimTitle = (p: Pick<Store, "earnedRewards">, id: string): boolean => p.earnedRewards.includes(claimTitleKey(id));

export const awardClaimTitle = <T extends Store>(p: T, id: string): T => (hasClaimTitle(p, id) ? p : { ...p, earnedRewards: [...p.earnedRewards, claimTitleKey(id), seenKey(id)] });
export const markClaimSeen = <T extends Store>(p: T, id: string): T => (p.earnedRewards.includes(seenKey(id)) ? p : { ...p, earnedRewards: [...p.earnedRewards, seenKey(id)] });
/** announcements this save has not shown yet, oldest claim first; the claimer's own are already seen */
export function pendingAnnouncements(p: Pick<Store, "earnedRewards">, board: ClaimBoard): UniqueClaim[] {
  return Object.values(board).filter((c) => !p.earnedRewards.includes(seenKey(c.uniqueId))).sort((a, b) => a.at - b.at);
}

/* ---------------- the board the game holds in memory (the summon gate reads it synchronously) ---------------- */
let live: ClaimBoard = EMPTY_BOARD;
export const setLiveBoard = (b: ClaimBoard): void => { live = b; };
export const getLiveBoard = (): ClaimBoard => live;
