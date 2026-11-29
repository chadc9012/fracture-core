/** Browser side of the one-claim Uniques (src/routes/api/unique-claims.ts). Every call fails soft: offline or signed out, the game
 * plays on and the server decides at the kill. Pure rules live in unique-claims.ts. */
import { supabase } from "@/integrations/supabase/client";
import { cleanCallsign, parseBoard, setLiveBoard, type ClaimBoard, type UniqueClaim } from "./unique-claims";

/** Reads the board and stores it for the summon gate. Null when the server cannot be reached (the old board stays). */
export async function refreshClaimBoard(): Promise<ClaimBoard | null> {
  try {
    const r = await fetch("/api/unique-claims");
    if (!r.ok) return null;
    const board = parseBoard(await r.json());
    setLiveBoard(board);
    return board;
  } catch { return null; }
}

export type ClaimResult =
  | { status: "won"; claim: UniqueClaim }
  | { status: "lost"; claim: UniqueClaim }
  /** signed out, offline or a server error: the claim is neither won nor lost */
  | { status: "unreachable" };

/** Asks the server to record this kill. The server accepts exactly one claim per Unique, ever. */
export async function claimUnique(uniqueId: string, callsign: string, party: string[] = []): Promise<ClaimResult> {
  try {
    const token = (await supabase.auth.getSession()).data.session?.access_token;
    if (!token) return { status: "unreachable" };
    const r = await fetch("/api/unique-claims", {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
      body: JSON.stringify({ uniqueId, callsign: cleanCallsign(callsign), party }),
    });
    if (!r.ok) return { status: "unreachable" };
    const body = (await r.json()) as { won?: boolean; claim?: unknown };
    const claim = parseBoard({ claims: [body.claim] })[uniqueId];
    if (!claim) return { status: "unreachable" };
    const board = parseBoard({ claims: [body.claim] });
    void refreshClaimBoard().then((b) => { if (!b) setLiveBoard(board); });
    return { status: body.won ? "won" : "lost", claim };
  } catch { return { status: "unreachable" }; }
}
