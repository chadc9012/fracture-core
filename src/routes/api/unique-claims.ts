import { createFileRoute } from "@tanstack/react-router";
import { cleanCallsign, cleanParty, isClaimable } from "@/game/unique-claims";

/** GET  /api/unique-claims            → { claims: [{ uniqueId, callsign, party, at }] }  every claimed Unique, public, no user ids
 * POST /api/unique-claims { uniqueId, callsign, party? } (Bearer token) → { won, claim }
 * The first accepted POST per Unique wins: unique_claims.unique_id is the primary key (drizzle/migrations/0003_unique_claims.sql), so
 * two parties finishing the same boss at once cannot both win. The kill itself is the client's word (the game has no shared sim), the
 * same trust level as the world-first record; the lock, the order and the name every player sees are the server's. */
type Row = { unique_id: string; user_id: string; callsign: string; party: unknown; claimed_at: string };
const toClaim = (r: Row) => ({ uniqueId: r.unique_id, callsign: r.callsign, party: Array.isArray(r.party) ? (r.party as string[]) : [r.callsign], at: Date.parse(r.claimed_at) });
const json = (body: unknown, status = 200, cache = "no-store") => Response.json(body, { status, headers: { "Cache-Control": cache } });

export const Route = createFileRoute("/api/unique-claims")({
  server: {
    handlers: {
      GET: async () => {
        try {
          const { supabaseAdmin } = await import("@/integrations/supabase/client.server");
          const { data, error } = await (supabaseAdmin as unknown as { from: (t: string) => { select: (c: string) => Promise<{ data: Row[] | null; error: Error | null }> } }).from("unique_claims").select("unique_id, user_id, callsign, party, claimed_at");
          if (error) throw error;
          return json({ claims: (data ?? []).map(toClaim) }, 200, "public, max-age=5");
        } catch (error) {
          console.error("unique-claims read failed", error instanceof Error ? error.message : error);
          return json({ claims: [], message: "The claim board is unavailable." }, 503);
        }
      },
      POST: async ({ request }) => {
        const token = /^Bearer ([^\s]+)$/.exec(request.headers.get("authorization") ?? "")?.[1];
        if (!token || token.split(".").length !== 3) return json({ message: "Sign in to claim a Unique." }, 401);
        let body: { uniqueId?: unknown; callsign?: unknown; party?: unknown };
        try { body = (await request.json()) as typeof body; } catch { return json({ message: "Bad request." }, 400); }
        const uniqueId = typeof body.uniqueId === "string" ? body.uniqueId : "";
        if (!isClaimable(uniqueId)) return json({ message: "That is not a claimable Unique." }, 400);
        const callsign = cleanCallsign(body.callsign);
        const party = cleanParty(callsign, body.party);
        try {
          const { supabaseAdmin } = await import("@/integrations/supabase/client.server");
          const who = await supabaseAdmin.auth.getUser(token);
          const userId = who.data.user?.id;
          if (who.error || !userId) return json({ message: "Sign in to claim a Unique." }, 401);
          const table = (supabaseAdmin as unknown as { from: (t: string) => { insert: (v: object) => { select: (c: string) => { single: () => Promise<{ data: Row | null; error: { code?: string; message: string } | null }> } }; select: (c: string) => { eq: (k: string, v: string) => { maybeSingle: () => Promise<{ data: Row | null; error: Error | null }> } } } }).from("unique_claims");
          const won = await table.insert({ unique_id: uniqueId, user_id: userId, callsign, party }).select("unique_id, user_id, callsign, party, claimed_at").single();
          if (!won.error && won.data) return json({ won: true, claim: toClaim(won.data) });
          if (won.error?.code !== "23505") throw new Error(won.error?.message ?? "insert failed");
          const held = await table.select("unique_id, user_id, callsign, party, claimed_at").eq("unique_id", uniqueId).maybeSingle();
          if (held.error || !held.data) throw held.error ?? new Error("claim vanished");
          return json({ won: false, claim: toClaim(held.data) });
        } catch (error) {
          console.error("unique-claims write failed", error instanceof Error ? error.message : error);
          return json({ message: "The claim could not be recorded. Try again." }, 503);
        }
      },
    },
  },
});
