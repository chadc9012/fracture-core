import { createFileRoute } from "@tanstack/react-router";
import { summarize } from "@/game/world-story-meter";

/** GET /api/world-story → { points, stage, contributors, firsts: { [blueprint]: { callsign, at, name } } }
 * The World Story's meter (src/game/world-story-meter.ts): what every save gave, summed, and the earliest Legendary forged of
 * each blueprint. The Godot build reads it (scripts/progress/world_story.gd fetch). Read-only, service role, no player ids
 * leave the server. The numbers are the clients' own word (no shared sim), capped per save so one save can't turn the world. */
export const Route = createFileRoute("/api/world-story")({
  server: {
    handlers: {
      GET: async () => {
        try {
          const { supabaseAdmin } = await import("@/integrations/supabase/client.server");
          const rows: { ws?: unknown; ff?: unknown }[] = [];
          const page = 1000;
          for (let from = 0; from < 20000; from += page) {
            const res = await supabaseAdmin
              .from("player_saves")
              .select("ws:data->godot->profile->data->world_story, ff:data->godot->profile->data->forge->firsts")
              .not("data->godot->profile->data->world_story", "is", null)
              .range(from, from + page - 1);
            if (res.error) throw res.error;
            const got = (res.data ?? []) as unknown as { ws?: unknown; ff?: unknown }[];
            rows.push(...got);
            if (got.length < page) break;
          }
          return Response.json(summarize(rows), { headers: { "Cache-Control": "public, max-age=60" } });
        } catch (error) {
          console.error("world-story failed", error instanceof Error ? error.message : error);
          return Response.json({ points: 0, stage: 0, contributors: 0, firsts: {}, message: "The World Story is unavailable." }, { status: 503 });
        }
      },
    },
  },
});
