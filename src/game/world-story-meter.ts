/** The World Story meter (owner, Nov 29: Shangri-La Frontier's shared world progress). One meter for the whole game, summed from
 * every save: the Godot build keeps what each profile gave in `data.godot.profile.data.world_story.points` and stamps the
 * first Legendary it forges of a blueprint in `data.godot.profile.data.forge.firsts[bp] = { at, callsign, name }`
 * (godot-world-fracture/scripts/progress/world_story.gd, forge.gd). /api/world-story reads them all through these rules.
 * Stage thresholds mirror world_story.gd STAGES. */

export const STAGE_AT = [0, 1000, 5000, 20000, 60000] as const;
/** a profile can give at most this much (a forged save can't flip the world on its own) */
export const MAX_GIVEN = 20000;

export type First = { callsign: string; at: number; name: string };

export function stageOf(points: number): number {
  let s = 0;
  STAGE_AT.forEach((at, i) => {
    if (points >= at) s = i;
  });
  return s;
}

/** one save's share: a whole number within 0..MAX_GIVEN, anything else counts nothing */
export function cleanGiven(v: unknown): number {
  const raw = v && typeof v === "object" ? (v as { points?: unknown }).points : v;
  const n = Math.floor(Number(raw));
  return Number.isFinite(n) && n > 0 ? Math.min(n, MAX_GIVEN) : 0;
}

/** folds one save's forge firsts into the world's: the earliest per blueprint wins */
export function foldFirsts(world: Record<string, First>, save: unknown): Record<string, First> {
  if (!save || typeof save !== "object") return world;
  for (const [bp, raw] of Object.entries(save as Record<string, unknown>)) {
    if (!/^bp:[a-z0-9:-]{1,80}$/.test(bp) || !raw || typeof raw !== "object") continue;
    const r = raw as { at?: unknown; callsign?: unknown; name?: unknown };
    const at = Number(r.at);
    if (!Number.isFinite(at) || at <= 0) continue;
    const f: First = {
      at,
      callsign: String(r.callsign ?? "OPERATOR").toUpperCase().slice(0, 16) || "OPERATOR",
      name: String(r.name ?? "").slice(0, 28),
    };
    const was = world[bp];
    if (!was || f.at < was.at) world[bp] = f;
  }
  return world;
}

/** the world's total and firsts from every save's two fields */
export function summarize(rows: { ws?: unknown; ff?: unknown }[]): { points: number; stage: number; contributors: number; firsts: Record<string, First> } {
  let points = 0;
  let contributors = 0;
  const firsts: Record<string, First> = {};
  for (const r of rows) {
    const g = cleanGiven(r.ws);
    if (g > 0) {
      points += g;
      contributors += 1;
    }
    foldFirsts(firsts, r.ff);
  }
  return { points, stage: stageOf(points), contributors, firsts };
}
