/**
 * Exports the Killbox arenas and modes for the Godot project (godot-world-fracture/scripts/killbox/): every arena's roofs,
 * walkways, cover, ledges, shifters, spawns, zones, fracture event and kill plane (src/game/killbox-arenas.ts, the owner's
 * PvP maps board) and the modes (src/game/pvp.ts). The web game stays the source of truth; the JSON is small, so it is
 * committed (godot-world-fracture/data/killbox.json) and re-run whenever an arena changes.
 *
 * Godot-only modes ride along here (GODOT_MODES): Shard Harvest (the PvP doc's kill-confirmed mode, Nov 28) plays in the
 * Godot game (scripts/killbox/killbox_match.gd kind "harvest"); the web build does not field it, so it stays out of
 * pvp.ts and its activity list. Each is offered on every arena, after Clash. Convoy (the PvP doc's payload escort, Nov 28)
 * is offered only on an arena with a truck route (`convoy` in killbox-arenas.ts: Celestial Span).
 *
 *   bun scripts/export-godot-killbox.ts
 */
import { writeFileSync } from "node:fs";
import { ARENAS } from "../src/game/killbox-arenas";
import { PVP_MODES } from "../src/game/pvp";

const GODOT_MODES = [
  { id: "convoy", name: "Convoy", kind: "convoy", tagline: "6v6 payload escort", brief: "Escort the armoured truck down the route while the rivals try to stop it, then swap sides. Stand by it to push it; stand in their way to hold it. Whoever pushes it further wins.", teamSize: 6, players: 12, onField: 3, target: 2, timeLimit: 0, halfTime: 210, activity: "killbox-convoy", needs: "convoy" },
  { id: "harvest", name: "Shard Harvest", kind: "harvest", tagline: "6v6 kill confirmed", brief: "Every elimination drops a shard where the fighter fell. Take your rivals' shards to score; take your own team's to deny them. First to 60.", teamSize: 6, players: 12, onField: 3, target: 60, timeLimit: 600, activity: "killbox-harvest" },
];
const withGodotModes = (a: { modes: readonly string[]; convoy?: unknown }) => {
  const m = [...a.modes];
  for (const g of [...GODOT_MODES].reverse()) if (!m.includes(g.id) && (!("needs" in g) || (g.needs === "convoy" && a.convoy))) m.splice(Math.max(0, m.indexOf("clash")) + 1, 0, g.id);
  return m;
};

const out = {
  arenas: Object.values(ARENAS).map((a) => ({
    id: a.id, name: a.name, region: a.region, size: a.size, blurb: a.blurb, look: a.look, base: a.base, killPlane: a.killPlane,
    roofs: a.roofs, walks: a.walks, cover: a.cover, ledges: a.ledges, shifters: a.shifters, spawns: a.spawns, zones: a.zones, objective: a.objective, fracture: a.fracture, modes: withGodotModes(a), convoy: a.convoy ?? null,
  })),
  modes: [...Object.values(PVP_MODES), ...GODOT_MODES],
};
writeFileSync("godot-world-fracture/data/killbox.json", JSON.stringify(out));
console.log(`killbox.json: ${out.arenas.length} arenas, ${out.modes.length} modes`);
